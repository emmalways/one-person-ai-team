#!/bin/bash
# Stop · 要人拍板的内容，必须放进回复「最末尾」的固定块，且该块之后不许再跑工具
# Anything the user must decide goes into one fixed block at the very END of the reply, with no tool calls after it.
#
# 配置 / config：环境变量 DECISION_MARK，默认 "▶ 待你定"（英文团队可设为 "▶ Your call"）。
#
# 为什么要有：负责人的原话是「要我决策的东西被冲出屏幕，我上哪翻」。
#   实测 639 个含决策请求的回合：87% 决策点之后没有再输出；但约 8% 之后又刷了几十到上万行工具输出，
#   最极端的一次决策点之后刷了 17419 行。低频，但每次都很伤。
#
# 判定：本轮回复出现「要人拍板」的信号 →
#   ① 回复里必须有固定块标记（否则拦下，要求补发）
#   ② 最后一个标记之后不许再有工具调用（否则拦下，要求把块重发到最后）
# 豁免：stop_hook_active、本轮没有文字、信号只出现在代码块里。
INPUT=$(cat)
INPUT="$INPUT" python3 <<'PY'
import os, json, sys, re

MARK = os.environ.get("DECISION_MARK", "▶ 待你定")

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
    if isinstance(c, str): return bool(c.strip())
    if isinstance(c, list):
        return (any(isinstance(b, dict) and b.get("type") == "text" for b in c)
                and not any(isinstance(b, dict) and b.get("type") == "tool_result" for b in c))
    return False

last_u = -1
for i, m in enumerate(msgs):
    if is_real_user(m): last_u = i
turn = msgs[last_u + 1:] if last_u >= 0 else msgs

events = []   # ("text", 文本) / ("tool", 工具名)
for m in turn:
    if m.get("type") != "assistant": continue
    for b in (content(m) or []):
        if not isinstance(b, dict): continue
        if b.get("type") == "text" and b.get("text", "").strip():
            events.append(("text", b["text"]))
        elif b.get("type") == "tool_use":
            events.append(("tool", b.get("name", "?")))

texts = [t for k, t in events if k == "text"]
if not texts:
    sys.exit(0)

def strip_code(s):
    return re.sub(r'```.*?```', '', s, flags=re.S)

def norm(s):
    # 去掉 markdown 强调和空白再比对：实际常写成「▶ **待你定**」，只认字面量会漏判
    return re.sub(r'[*_`\s]+', '', s)

MARK_N = norm(MARK)

SIGNAL = re.compile(
    r'你定\b|你来定|你拍板|你说了算|待你定|等你(确认|拍板|明确|回)|确认后我|你确认'
    r'|要不要我|需要我.{0,6}吗|选\s*(A|B|C|D|哪)|你选'
    r'|should I\b|do you want me to|want me to\b|which (option|one) do you|your call|please (confirm|choose|pick)',
    re.I)

if not SIGNAL.search(strip_code("\n".join(texts))):
    sys.exit(0)

mark_idx = -1
for i, (k, t) in enumerate(events):
    if k == "text" and MARK_N in norm(strip_code(t)):
        mark_idx = i

def block(reason):
    print(json.dumps({"decision": "block", "reason": reason}, ensure_ascii=False))
    sys.exit(0)

if mark_idx < 0:
    block(f"[决策落位 / decision block] 本轮有要人拍板的内容，但末尾没有「{MARK}」块。"
          f"请补发：以「{MARK}」开头，把所有待定事项和完整选项列全（人不用往回翻），放在回复最末尾。")

after = [n for k, n in events[mark_idx + 1:] if k == "tool"]
if after:
    block(f"[决策落位 / decision block]「{MARK}」块之后又跑了 {len(after)} 次工具"
          f"（{', '.join(dict.fromkeys(after))}），决策会被工具输出冲出屏幕。"
          f"请把这个块完整重发到最末尾，之后不要再跑工具。")
sys.exit(0)
PY
exit 0
