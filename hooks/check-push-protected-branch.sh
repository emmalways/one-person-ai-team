#!/bin/bash
# PreToolUse(Bash) · 推送到受保护分支前，强制弹窗问人
# Asks before any `git push` that targets a protected branch.
#
# 配置 / config：环境变量 PROTECTED_BRANCHES（空格分隔），默认 "main master test"。
#
# 为什么要有：两个会话在测试验收、人确认之前，就把代码直接推进了测试主干。
#   不硬拦（合法推送照样能过），只保证每一次都由人当场把关。
#
# 判法：按 shell 引号规则拆词，认得 git 和 push 之间夹的全局参数（-C 路径、-c 配置等）；
#   新判法没命中再用简单正则兜一次——只会多问，不会少问。
#   前置闸：只认「段首就是 git push」，避免误伤提交说明、echo 里的同样字样。
INPUT=$(cat)
INPUT="$INPUT" python3 <<'PY'
import os, json, re, sys, shlex
try:
    data = json.loads(os.environ.get("INPUT", "{}"))
except Exception:
    sys.exit(0)
cmd = ((data.get("tool_input") or {}).get("command")) or ""
if not cmd.strip():
    sys.exit(0)

branches = os.environ.get("PROTECTED_BRANCHES", "main master test").split()
if not branches:
    sys.exit(0)
alt = "|".join(re.escape(b) for b in branches)

# 简单判法 / simple regex fallback
segments = re.split(r'(?:&&|\|\|| \| |[;\n])', cmd)
push_inv = re.compile(r'^\s*(?:[A-Za-z_][A-Za-z0-9_]*=\S+\s+)*(?:sudo\s+)?git\s+(?:-C\s+\S+\s+)?push\b')
target = re.compile(r'(?::(?:refs/heads/)?|[\s"\'])(?:%s)(?![\w./-])' % alt)

def old_hit():
    for seg in segments:
        if push_inv.search(seg) and target.search(seg):
            return seg.strip()
    return None

# 拆词判法 / tokenizer-based check
OPT_WITH_ARG = {'-C', '-c', '--git-dir', '--work-tree', '--namespace', '--exec-path', '--config-env'}
PUNCT = ';&|()\n'
TGT_TOKEN = re.compile(r'^(?:\+?(?:[^:]*:)?(?:refs/heads/)?)(?:%s)$' % alt)

def shell_segments(text):
    lex = shlex.shlex(text, posix=True, punctuation_chars=PUNCT)
    lex.whitespace = ' \t\r'
    lex.whitespace_split = True
    seg = []
    for tok in lex:
        if tok and set(tok) <= set(PUNCT):
            if seg:
                yield seg
            seg = []
        else:
            seg.append(tok)
    if seg:
        yield seg

def new_hit():
    try:
        segs = list(shell_segments(cmd))
    except ValueError:
        return None
    for seg in segs:
        i = 0
        while i < len(seg) and re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', seg[i]):
            i += 1
        if i < len(seg) and seg[i] == 'sudo':
            i += 1
        if i >= len(seg) or seg[i].rsplit('/', 1)[-1] != 'git':
            continue
        i += 1
        while i < len(seg) and seg[i].startswith('-'):
            i += 2 if seg[i] in OPT_WITH_ARG else 1
        if i < len(seg) and seg[i] == 'push' and any(TGT_TOKEN.match(t) for t in seg[i + 1:]):
            return ' '.join(seg)
    return None

hit = new_hit() or old_hit()
if hit:
    reason = ("检测到推送到受保护分支（%s）。按流程，推送前应当：① 测试已通过并有报告；② 人已明确同意推送。"
              "两步都完成再放行，否则请拒绝。\n"
              "Push to a protected branch detected. Approve only after tests passed and a human agreed.\n命中 / matched: %s"
              % (" / ".join(branches), hit[:140]))
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "ask",
        "permissionDecisionReason": reason,
    }}, ensure_ascii=False))
sys.exit(0)
PY
exit 0
