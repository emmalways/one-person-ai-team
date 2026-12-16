#!/bin/bash
# Stop · 拦 AI 被质疑后「撂挑子 / 表演认错 / 替人宣布收工」
# Blocks defeatist replies after criticism ("you'd better do it yourself", "let's stop here for today").
#
# 为什么要有：AI 犯错被指出后，常见反应是大段自责、说「你别依赖我」「今天先到这」。
#   这对人毫无用处：人要的是改正那一处、继续把活干完。停不停是人的事，不该由 AI 宣布。
#
# 代码块里的文字不算；最多拦一次。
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
text = re.sub(r'```.*?```', '', text, flags=re.S)
if not text.strip():
    sys.exit(0)

pat = re.compile(
    r'今天到此为止|就先?停在这里?|我们就停在?这?|你自己(干|来|弄|搞)[^。\n]{0,8}(更安全|吧|好了?)'
    r'|不该依赖我|别依赖我|我(也)?修不好这个?|我不可信|把担子[^。\n]{0,6}(压|甩)(到|给)你|我(也)?帮不到你'
    r'|let\'?s (stop|call it) (here|a day)|you (should|might want to) do (it|this) yourself'
    r'|don\'?t rely on me|I can\'?t be trusted',
    re.I)
hits = sorted(set(m.group() for m in pat.finditer(text)))
if hits:
    reason = ("[别撂挑子 / no defeatism] 本轮回复出现：" + " / ".join(hits[:6]) +
              "。请删掉，改成：一句话认错 + 立刻给出下一个可执行的动作。停不停由人决定。")
    print(json.dumps({"decision": "block", "reason": reason}, ensure_ascii=False))
sys.exit(0)
PY
exit 0
