#!/bin/bash
# PreToolUse(Bash) · 删「安全目录」以外的文件时：rm 直接拦下（改用废纸篓），trash 弹窗问人，看不出删哪里也问
# Deleting outside safe directories: `rm` is denied (use trash instead), `trash` asks, unknown targets ask.
#
# 配置 / config：环境变量 SAFE_DELETE_ROOTS（冒号分隔），只有「在这些目录里面」的东西可以不问就删。
#   默认 / default：/tmp:/private/tmp:$TMPDIR
#   注意：只放行根目录「里面」的东西，不放行根目录本身。
#
# 为什么要有：一次清理遗留文件时，AI 用 rm -f 删了一个不在 git 里的文件；
#   它给负责人粘贴执行的 rm -rf 又删掉了 3.9G 的工作区备份。机器没开时间机器，全都找不回。
#   rm 是彻底删除；trash（macOS 14+ 自带，Linux 可装 trash-cli）进废纸篓，能还原。
#
# 前置闸：只认处在命令位置的 rm / trash；引号里、echo / printf、git commit 段、heredoc 正文里的不算。
# 不管：find -delete、git clean、脚本内部的删除、远程机器上的 rm——这些需要别的机制兜底。
INPUT=$(cat)
[[ $INPUT =~ (^|[^[:alnum:]_.-])(rm|trash)[[:space:]] ]] || exit 0
INPUT="$INPUT" python3 <<'PY'
import json, os, re, shlex, sys

try:
    data = json.loads(os.environ.get("INPUT", "{}"))
except Exception:
    sys.exit(0)
if data.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (data.get("tool_input") or {}).get("command") or ""
if not re.search(r"\b(rm|trash)\b", cmd):
    sys.exit(0)

HOME = os.path.expanduser("~")
cwd = data.get("cwd") or os.getcwd()
default_roots = "/tmp:/private/tmp:" + os.environ.get("TMPDIR", "")
ROOTS = []
for r in os.environ.get("SAFE_DELETE_ROOTS", default_roots).split(":"):
    r = os.path.expanduser(r.strip())
    if r:
        ROOTS.append(os.path.realpath(r).rstrip("/") + "/")
        ROOTS.append(os.path.normpath(r).rstrip("/") + "/")

def safe(p):
    p = p.rstrip("/")
    for root in ROOTS:
        if p.startswith(root) and len(p) > len(root):
            return True
    return False

def strip_heredocs(s):
    out, lines, i = [], s.split("\n"), 0
    while i < len(lines):
        line = lines[i]; out.append(line)
        m = re.search(r"<<-?\s*['\"]?([A-Za-z_]\w*)['\"]?", line)
        i += 1
        if m:
            end = m.group(1)
            while i < len(lines) and lines[i].strip() != end:
                i += 1
            i += 1
    return "\n".join(out)

text = strip_heredocs(cmd.replace("\\\n", " "))
SUBST = "__CMDSUBST__"
prev = None
while prev != text:
    prev = text
    text = re.sub(r"\$\([^()]*\)", SUBST, text)
text = re.sub(r"`[^`]*`", SUBST, text)
try:
    lex = shlex.shlex(text.replace("\n", " ; "), posix=True, punctuation_chars=";&|()")
    lex.whitespace_split = True
    toks = list(lex)
except ValueError:
    toks = None if re.search(r"(^|[;&|(\s])(rm|trash)\s", cmd) else []

rm_outside, unknown, trash_outside = [], [], []
if toks is None:
    unknown.append(("整条命令 / whole command", "引号不配对 / unbalanced quotes"))
else:
    SEP = {";", "&&", "||", "|", "&", "(", ")", ";;", "|&"}
    env = {"HOME": HOME}
    base = cwd

    def expand(t):
        if SUBST in t or "$(" in t or "`" in t:
            return None, "用了命令替换 / command substitution"
        def sub(m):
            name = m.group(1) or m.group(2)
            if name not in env:
                raise KeyError(name)
            return env[name]
        try:
            t = re.sub(r"\$\{(\w+)\}|\$(\w+)", sub, t)
        except KeyError as e:
            return None, f"变量 ${e.args[0]} 不在本条命令里赋值 / unknown variable"
        if t.startswith("~"):
            t = HOME + t[1:]
        return t, None

    def resolve(t):
        t, why = expand(t)
        if t is None:
            return None, why
        if not t.startswith("/"):
            if base is None:
                return None, "当前目录看不出 / unknown working directory"
            t = os.path.join(base, t)
        g = re.search(r"[*?\[]", t)
        if g:
            t = t[:g.start()]
            t = t if t.endswith("/") else os.path.dirname(t) + "/"
        return os.path.normpath(t) + ("/" if t.endswith("/") else ""), None

    segs, cur = [], []
    for t in toks:
        if t in SEP:
            if cur: segs.append(cur)
            cur = []
        else:
            cur.append(t)
    if cur: segs.append(cur)

    for seg in segs:
        i = 0
        while i < len(seg) and re.fullmatch(r"[A-Za-z_]\w*=.*", seg[i]):
            k, v = seg[i].split("=", 1)
            e, _ = expand(v)
            if e is None: env.pop(k, None)
            else: env[k] = e
            i += 1
        seg = seg[i:]
        if not seg:
            continue
        head = seg[0].split("/")[-1]
        if head in ("echo", "printf", "#") or (head == "git" and "commit" in seg[1:3]):
            continue
        if head == "export":
            for a in seg[1:]:
                if "=" in a:
                    k, v = a.split("=", 1)
                    e, _ = expand(v)
                    if e is None: env.pop(k, None)
                    else: env[k] = e
            continue
        if head in ("cd", "pushd", "popd"):
            args = [a for a in seg[1:] if not a.startswith("-")]
            if head == "popd" or (head == "cd" and seg[1:2] == ["-"]):
                base = None
            elif not args:
                base = HOME if head == "cd" else None
            else:
                r, _ = resolve(args[0])
                base = r.rstrip("/") if r else None
            continue
        while seg and seg[0].split("/")[-1] in ("sudo", "command", "builtin", "exec", "nohup", "time"):
            seg = seg[1:]
        if not seg:
            continue
        head = seg[0].split("/")[-1]
        def del_at(j):
            return j < len(seg) and seg[j].split("/")[-1] in ("rm", "trash")
        if head == "xargs" and any(del_at(j) for j in range(1, len(seg))):
            unknown.append((" ".join(seg)[:100], "xargs 删除，目标来自上游 / from upstream output")); continue
        if head == "find" and any(seg[j] in ("-exec", "-execdir") and del_at(j + 1) for j in range(len(seg))):
            unknown.append((" ".join(seg)[:100], "find -exec 删除 / from find results")); continue
        if head not in ("rm", "trash"):
            continue
        targets, after_dd = [], False
        for a in seg[1:]:
            if a == "--" and not after_dd:
                after_dd = True; continue
            if a.startswith("-") and not after_dd:
                continue
            targets.append(a)
        for t in targets:
            p, why = resolve(t)
            if p is None:
                unknown.append((t, why))
            elif not safe(p):
                (rm_outside if head == "rm" else trash_outside).append((t, p))

def fmt(items):
    return "\n".join(f"  · {a}  →  {b}" for a, b in items[:8])

def out(decision, reason):
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                             "permissionDecision": decision,
                                             "permissionDecisionReason": reason}}, ensure_ascii=False))

if rm_outside:
    out("deny",
        "这条命令用 rm 删除安全目录以外的东西：\n" + fmt(rm_outside) + "\n"
        "rm 是彻底删除、找不回。请改用 trash（进废纸篓、能还原），trash 会弹窗请人确认。不要换别的写法绕过。\n"
        "rm outside safe roots is denied. Use `trash` instead (recoverable; will ask for approval).")
elif unknown or trash_outside:
    parts = []
    if trash_outside:
        parts.append("要扔进废纸篓的东西不在安全目录里 / trash outside safe roots:\n" + fmt(trash_outside))
    if unknown:
        parts.append("看不出实际会删哪里 / cannot tell what will be deleted:\n" + fmt(unknown))
    out("ask", "\n".join(parts) + "\n删东西前要人点头：确认是本轮自己建的、或人同意删，再放行。")
sys.exit(0)
PY
exit 0
