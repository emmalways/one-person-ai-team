#!/bin/bash
# PreToolUse(Bash) · 拦「会抹掉未提交改动」的 git checkout -- <文件> / git restore <文件>，改为弹窗问人
# Asks before `git checkout -- <file>` / `git restore <file>`, which silently wipe uncommitted changes.
#
# 为什么要有：AI 想「撤销自己刚改的一小处」，跑了 git checkout -- 文件，
#   结果同一文件里另一个 AI 半天的未提交改动被一起抹回原样。这类改动不进 reflog、不进 stash，几乎救不回来。
#
# 放行：切分支 / 建分支（-b -B --orphan --track -t）、只动暂存区的 git restore --staged。
# 前置闸：只认「分段后段首就是 git checkout / restore」，避免误伤提交说明、echo 里的同样字样。
INPUT=$(cat)
INPUT="$INPUT" python3 <<'PY'
import os, json, re, sys
try:
    data = json.loads(os.environ.get("INPUT", "{}"))
except Exception:
    sys.exit(0)
cmd = ((data.get("tool_input") or {}).get("command")) or ""
if not cmd.strip():
    sys.exit(0)

segments = re.split(r'(?:&&|\|\|| \| |[;\n])', cmd)
inv = re.compile(r'^\s*(?:[A-Za-z_][A-Za-z0-9_]*=\S+\s+)*(?:sudo\s+)?git\s+(?:-C\s+\S+\s+)?(checkout|restore)\b')
branchy = re.compile(r'(?<![\w-])(?:-b|-B|--orphan|--track|-t)(?![\w-])')
co_file = re.compile(r'\bcheckout\b.*?\s--\s')
staged_only = re.compile(r'\brestore\b.*?(?<![\w-])(?:--staged|-S)(?![\w-])')
worktree_too = re.compile(r'(?<![\w-])(?:--worktree|-W)(?![\w-])')

hit = None
for seg in segments:
    m = inv.search(seg)
    if not m:
        continue
    sub = m.group(1)
    if branchy.search(seg):
        continue
    if sub == "restore" and staged_only.search(seg) and not worktree_too.search(seg):
        continue
    if sub == "checkout" and not co_file.search(seg):
        continue
    hit = seg.strip()
    break

if hit:
    reason = ("这条命令会把文件还原到上次提交的样子：同一文件里所有未提交改动会一起消失，且无法恢复。"
              "只想撤销自己那一处改动的话，请改前先 cp 备份、还原时 cp 回来。"
              "确认这个文件没有要保留的改动再放行。\n"
              "This restores the whole file to HEAD and wipes ALL uncommitted changes in it, unrecoverably. "
              "Approve only if nothing in it needs keeping.\n命中 / matched: " + hit[:140])
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "ask",
        "permissionDecisionReason": reason,
    }}, ensure_ascii=False))
sys.exit(0)
PY
exit 0
