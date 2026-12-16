#!/bin/bash
# PreToolUse(Agent) · 每次派子 AI 前，必须写「派出说明」，弹窗由人点头才派
# Every sub-agent dispatch needs a short "dispatch brief" and a human's approval.
#
# 配置 / config：环境变量 DISPATCH_EXEMPT_AGENTS（空格分隔的子 AI 类型名），这些类型免问。
#
# 为什么要有：开了高强度模式后，主 AI 倾向于每个任务都先派一批子 AI。
#   实测一个会话派了 21 批、另一个派了 6 批，大部分负责人都没看过——token 白白烧掉。
#   而且曾有一次脚本数出的基础规模是 44 个，实际跑了 448 个。
#
# 说明块写在这次派出的任务说明（prompt）最前面：
#
#   〔派出说明〕                     [Dispatch Brief]
#   干什么：……                       What: ...
#   派多少：……                       How many: ...
#   解决什么问题：……                 Problem: ...
#   为什么需要这么多：……             Why this many: ...
#   价值：……                         Value: ...
#
# 为什么读任务说明、不读会话记录：写在同一条回复正文里的说明，在钩子运行时常常还没写进会话记录，读不到。
# 缺说明 / 缺项也照样弹窗（不直接拒）：直接拒绝会让这一步断掉，比多弹一次窗更糟。
INPUT="$(cat)"
INPUT="$INPUT" python3 <<'PY' 2>/dev/null
import json, os, re, sys

try:
    data = json.loads(os.environ.get("INPUT", "{}"))
except Exception:
    sys.exit(0)

tool = data.get("tool_name") or ""
ti = data.get("tool_input") or {}
if tool not in ("Agent", "Task"):
    sys.exit(0)
atype = ti.get("subagent_type") or ""
if atype and atype in os.environ.get("DISPATCH_EXEMPT_AGENTS", "").split():
    sys.exit(0)

ZH = ["干什么", "派多少", "解决什么问题", "为什么需要这么多", "价值"]
EN = ["What", "How many", "Problem", "Why this many", "Value"]

prompt = ti.get("prompt") or ""
i = max(prompt.find("〔派出说明〕"), prompt.find("[Dispatch Brief]"))
block = prompt[i:] if i >= 0 else ""

vals = {}
for zh, en in zip(ZH, EN):
    m = re.search(r"(?:%s|%s)\s*[：:]\s*(.+)" % (re.escape(zh), re.escape(en)), block, re.I)
    v = m.group(1).strip() if m else ""
    vals[zh] = "" if v in ("", "……", "...", "…") else v
missing = [k for k in ZH if not vals[k]]

lines = ["即将派出子 AI / About to dispatch: 「%s」（类型 type: %s）" % (ti.get("description") or "未写描述", atype or "default"), ""]
if i < 0:
    lines += ["⚠️ 没写派出说明，只能看任务内容判断 / No dispatch brief.", ""]
elif missing:
    lines += ["⚠️ 派出说明缺 / missing: " + "、".join(missing), ""]
if i >= 0:
    for zh, en in zip(ZH, EN):
        lines.append("【%s / %s】%s" % (zh, en, vals[zh] or "（没写 / empty）"))
p = prompt.strip().replace("\n", " ")
n = 120 if i >= 0 else 400
lines += ["", "任务开头 / prompt: %s%s" % (p[:n], "…" if len(p) > n else ""), "",
          "同意就放行；不同意就拒绝，并告诉 AI 怎么改（少派 / 换做法 / 先别做）。"]

print(json.dumps({"hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "ask",
    "permissionDecisionReason": "\n".join(lines),
}}, ensure_ascii=False))
sys.exit(0)
PY
exit 0
