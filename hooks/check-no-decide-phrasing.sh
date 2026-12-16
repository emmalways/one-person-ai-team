#!/bin/bash
# Stop · 拦「默认按 X 执行，除非你反对」这类替人拍板的说法
# Blocks "I'll go ahead with X unless you object" — the AI setting itself a default instead of asking.
#
# 为什么要有：AI 常把实质性选择包装成「我先按 A 做，你不同意再说」。人一忙没回，事情就按 AI 的意思定了。
#   应该是：给清楚的推荐，然后停下等人明确选。
#
# 判法：「动作意图」+「除非你反对」类逃生条款同时出现才拦。代码块里的文字不算（方便讨论这条规则本身）。
# 最多拦一次（stop_hook_active 防循环）。
INPUT=$(cat)
INPUT="$INPUT" python3 <<'PY'
import os, json, sys, re
try:
    data = json.loads(os.environ.get("INPUT", "{}"))
except Exception:
    sys.exit(0)
if data.get("stop_hook_active"):
    sys.exit(0)
tp = data.get("transcript_path", "")
if not tp or not os.path.isfile(tp):
    sys.exit(0)
msgs = []
with open(tp, encoding="utf-8", errors="replace") as f:
    for line in f:
        line = line.strip()
        if line:
            try: msgs.append(json.loads(line))
            except Exception: pass

def content(m): return (m.get("message") or {}).get("content")
def is_real_user(m):
    if m.get("type") != "user": return False
    c = content(m)
    if isinstance(c, str): return True
    if isinstance(c, list):
        return any(isinstance(b, dict) and b.get("type") == "text" for b in c) and \
               not any(isinstance(b, dict) and b.get("type") == "tool_result" for b in c)
    return False
def atext(m):
    c = content(m)
    if isinstance(c, str): return c
    if isinstance(c, list):
        return "\n".join(b.get("text", "") for b in c if isinstance(b, dict) and b.get("type") == "text")
    return ""

last_u = -1
for i, m in enumerate(msgs):
    if is_real_user(m): last_u = i
turn = msgs[last_u + 1:] if last_u >= 0 else msgs
text = "\n".join(atext(m) for m in turn if m.get("type") == "assistant")
if not text: sys.exit(0)
text = re.sub(r'```.*?```', '', text, flags=re.S)
text = re.sub(r'`[^`]*`', '', text)

escape = re.compile(r'除非你\s*(反对|否决|不同意|拦|喊停|说\s*不)|unless\s+you\s+(object|disagree|say\s+no|push\s+back|stop\s+me|tell\s+me\s+not)', re.I)
intent = re.compile(r'(默认|我先|那我就|我就)\s*.{0,12}(执行|跑|做|改|建|删|部署|推|按.{0,4}(走|来|做))|(I\'?ll|let\s+me)\s+(default|just|go\s+ahead|proceed)', re.I)

if escape.search(text) and intent.search(text):
    reason = ("[别替人拍板 / don't decide for the user] 本轮回复里有「默认按 X 执行，除非你反对」这类说法。"
              "实质性选择应由人来定：请改成「给出清楚的推荐 + 停下等人明确选」。"
              "（如果只是在引用这条规则，把那句话放进代码块再发即可。）")
    print(json.dumps({"decision": "block", "reason": reason}, ensure_ascii=False))
sys.exit(0)
PY
exit 0
