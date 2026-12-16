#!/bin/bash
# 用模拟输入逐个验证钩子：该拦的拦、该放的放。依赖 bash、jq、python3。
# Feeds fake hook inputs to every hook and checks block / ask / allow. Requires bash, jq, python3.
set -u
DIR="$(cd "$(dirname "$0")/../hooks" && pwd)"
TMP="$(mktemp -d)"
PASS=0; FAIL=0

# 结果分类：block（exit 2 或 decision=block 或 deny）/ ask / allow
classify() {
  local out="$1" code="$2"
  if [ "$code" = 2 ] || echo "$out" | grep -q '"decision": "block"' || echo "$out" | grep -q '"permissionDecision": "deny"'; then echo block
  elif echo "$out" | grep -q '"permissionDecision": "ask"'; then echo ask
  elif echo "$out" | grep -q 'additionalContext'; then echo remind
  else echo allow; fi
}
check() {  # check <名字> <期望> <钩子> <输入JSON>
  local name="$1" want="$2" hook="$3" input="$4" out code got
  out=$(echo "$input" | bash "$DIR/$hook" 2>&1); code=$?
  got=$(classify "$out" "$code")
  if [ "$got" = "$want" ]; then PASS=$((PASS+1)); echo "  ✅ $name"
  else FAIL=$((FAIL+1)); echo "  ❌ $name：期望 $want，实际 $got"; echo "$out" | head -3 | sed 's/^/     /'; fi
}
bash_in() { jq -cn --arg c "$1" --arg d "${2:-/Users/x/project}" '{tool_name:"Bash",tool_input:{command:$c},cwd:$d}'; }

# 生成只含「一条用户消息 + 一条助手回复」的假会话记录
transcript() {  # transcript <文件> <回复文字> [工具名…（跟在文字后面）]
  local f="$1" text="$2"; shift 2
  local tools="[]"
  for t in "$@"; do tools=$(echo "$tools" | jq -c --arg n "$t" '. + [{type:"tool_use",name:$n,input:{}}]'); done
  { jq -cn '{type:"user",message:{content:"hi"}}'
    jq -cn --arg t "$text" --argjson tools "$tools" '{type:"assistant",message:{content:([{type:"text",text:$t}] + $tools)}}'
  } > "$f"
}
stop_in() { jq -cn --arg p "$1" '{transcript_path:$p,stop_hook_active:false}'; }

echo "check-dangerous-sql"
check "无 WHERE 的 DELETE 拦"      block check-dangerous-sql.sh "$(bash_in 'mysql -e "DELETE FROM orders"')"
check "带 WHERE 的 DELETE 放"      allow check-dangerous-sql.sh "$(bash_in 'mysql -e "DELETE FROM orders WHERE id=3"')"
check "DROP TABLE 拦"             block check-dangerous-sql.sh "$(bash_in 'psql -c "drop table t"')"
check "提交说明里的 DROP 放"       allow check-dangerous-sql.sh "$(bash_in 'git commit -m "docs: explain DROP TABLE"')"

echo "check-inline-secret-export"
check "明文 SECRET 拦"            block check-inline-secret-export.sh "$(bash_in 'export MY_API_SECRET="abcdefghijklmnop1234"')"  # gitleaks:allow 假密钥，测试用
check "引用变量放"                allow check-inline-secret-export.sh "$(bash_in 'export MY_API_SECRET="$VAULT_VALUE"')"
check "AWS Key ID 拦"             block check-inline-secret-export.sh "$(bash_in 'export AWS_ACCESS_KEY_ID=AKIAABCDEFGHIJKLMNOP')"  # gitleaks:allow 假密钥，测试用

echo "check-git-checkout-discard-guard"
check "checkout -- 文件 问"        ask   check-git-checkout-discard-guard.sh "$(bash_in 'git checkout -- src/a.ts')"
check "restore 文件 问"            ask   check-git-checkout-discard-guard.sh "$(bash_in 'git restore src/a.ts')"
check "切分支 放"                  allow check-git-checkout-discard-guard.sh "$(bash_in 'git checkout -b feat/x')"
check "restore --staged 放"        allow check-git-checkout-discard-guard.sh "$(bash_in 'git restore --staged a.ts')"

echo "check-push-protected-branch"
check "push main 问"              ask   check-push-protected-branch.sh "$(bash_in 'git push origin main')"
check "带 -C 的 push test 问"      ask   check-push-protected-branch.sh "$(bash_in 'git -C /r -c a.b=c push origin HEAD:test')"
check "push feature 放"           allow check-push-protected-branch.sh "$(bash_in 'git push origin feat/test-login')"
check "echo 里的 push main 放"     allow check-push-protected-branch.sh "$(bash_in 'echo "git push origin main"')"

echo "check-rm-rf-target"
check "rm 家目录文件 拦"           block check-rm-rf-target.sh "$(bash_in 'rm -rf ~/Documents/backup')"
check "rm /tmp 里面 放"            allow check-rm-rf-target.sh "$(bash_in 'rm -rf /tmp/build-123')"
check "trash 家目录文件 问"        ask   check-rm-rf-target.sh "$(bash_in 'trash ~/Documents/old.txt')"
check "rm 未知变量 问"             ask   check-rm-rf-target.sh "$(bash_in 'rm -rf "$TARGET"')"
check "echo 里的 rm 放"            allow check-rm-rf-target.sh "$(bash_in 'echo "rm -rf /"')"

echo "check-dispatch-approval"
BRIEF=$'〔派出说明〕\n干什么：查日志\n派多少：1 个\n解决什么问题：定位报错\n为什么需要这么多：一个够\n价值：省时间\n正文…'
check "有说明 问"                  ask   check-dispatch-approval.sh "$(jq -cn --arg p "$BRIEF" '{tool_name:"Agent",tool_input:{description:"查日志",prompt:$p}}')"
check "没说明 也问"                ask   check-dispatch-approval.sh "$(jq -cn '{tool_name:"Agent",tool_input:{description:"x",prompt:"do it"}}')"
DISPATCH_EXEMPT_AGENTS=sync check "免问类型 放" allow check-dispatch-approval.sh "$(jq -cn '{tool_name:"Agent",tool_input:{subagent_type:"sync",prompt:"x"}}')"
check "非派出工具 放"              allow check-dispatch-approval.sh "$(bash_in 'ls')"

echo "check-agent-negative-conclusions"
check "否定结论 提醒"              remind check-agent-negative-conclusions.sh "$(jq -cn '{tool_name:"Agent",tool_response:{content:"该字段不入库，确认是 bug"}}')"
check "普通结论 放"                allow  check-agent-negative-conclusions.sh "$(jq -cn '{tool_name:"Agent",tool_response:{content:"已完成，共改 3 处"}}')"

echo "Stop 钩子 / stop hooks"
T="$TMP/t.jsonl"
transcript "$T" $'方案如下。\n要不要我继续？'
check "有待定信号但没决策块 拦"     block check-decision-tail-block.sh "$(stop_in "$T")"
transcript "$T" $'方案如下。\n▶ 待你定\n1. 要不要我继续？甲：要；乙：不要'
check "决策块在末尾 放"            allow check-decision-tail-block.sh "$(stop_in "$T")"
transcript "$T" $'▶ **待你定**\n要不要我继续？' Bash
check "决策块后又跑工具 拦"        block check-decision-tail-block.sh "$(stop_in "$T")"
transcript "$T" "已完成，测试全部通过。"
check "没有待定信号 放"            allow check-decision-tail-block.sh "$(stop_in "$T")"

transcript "$T" "我先默认按方案 A 执行，除非你反对。"
check "替人设默认 拦"              block check-no-decide-phrasing.sh "$(stop_in "$T")"
transcript "$T" "推荐方案 A，等你选。"
check "给推荐等人选 放"            allow check-no-decide-phrasing.sh "$(stop_in "$T")"

transcript "$T" "抱歉，这件事你自己来更安全吧，今天到此为止。"
check "撂挑子 拦"                  block check-defeatist-deflection.sh "$(stop_in "$T")"
transcript "$T" "这里我错了，已改正，接着跑测试。"
check "认错继续 放"                allow check-defeatist-deflection.sh "$(stop_in "$T")"
check "stop_hook_active 放"        allow check-defeatist-deflection.sh "$(jq -cn --arg p "$T" '{transcript_path:$p,stop_hook_active:true}')"

rm -rf "$TMP"
echo
echo "通过 ${PASS}，失败 ${FAIL} / passed $PASS, failed $FAIL"
[ "$FAIL" = 0 ]
