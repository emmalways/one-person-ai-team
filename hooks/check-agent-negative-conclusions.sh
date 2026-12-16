#!/bin/bash
# PostToolUse(Agent) · 子 AI 给出否定 / 实锤结论时，提醒主 AI 先自己验证再转告人
# When a sub-agent reports "X doesn't exist / X is a bug / confirmed", remind the main agent to verify first.
#
# 为什么要有：同一天里连续三次，子 AI 报「某字段不入库」「某组件不存在」「某检查是 bug」，
#   主 AI 原样转给人，事后查证三条全错。子 AI 常拿注释、目录清单当证据，没读真代码。
#
# 只提醒、不阻塞（exit 0），提醒内容注入到主 AI 的上下文里。
INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)
case "$TOOL_NAME" in Agent|Task) ;; *) exit 0 ;; esac

RESPONSE=$(echo "$INPUT" | jq -r '.tool_response.content // .tool_response // empty' 2>/dev/null | head -c 30000)

if echo "$RESPONSE" | grep -qiE '实锤|不存在|没有.{0,6}(表|字段|方法|类|路径|文件)|是.{0,6}bug|没生效|不入库|不持久化|完全.{0,4}没|does not exist|doesn.t exist|no such|is a bug|not (being )?(saved|persisted|called)|never (called|executed)|confirmed'; then
  jq -n --arg ctx "[交叉验证提醒 / cross-check] 子 AI 的结论里有否定或实锤性断言。转告人之前，请自己跑一条读文件 / 搜索命令验证：
- 「X 不存在」→ 在最新分支上搜索并打开真实文件
- 「X 是 bug / 没生效」→ 读方法体本身的代码，不接受注释或文档做证据
- 「已确认」→ 要求贴出真实代码或数据
验证不通过就让子 AI 补证据，不要直接转告。
转述前在回复里留一行：✅ 已验证[结论]：<命令> → <结果>  或  ⏭️ 验证豁免[结论]：<理由>。" \
    '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$ctx}}' 2>/dev/null
fi
exit 0
