#!/bin/bash
# PreToolUse(Bash) · 拦「在命令行里明文写密钥」
# Blocks secrets written in plain text on the command line (export NAME=<real value>).
#
# 为什么要有：一次轮换云账号密钥时，AI 跑了 `export XXX_SECRET="真值"`。
#   这条命令被权限放行规则的通配符自动收进了放行列表，真密钥同时落进了会话记录——两处都是明文。
#
# 只拦「内联真值」；引用环境变量（$VAR / ${VAR}）、source 一个密钥文件都不拦。
INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
[ -z "$CMD" ] && exit 0

Q="[\"']"
HIT=""
# 阿里云 AccessKey ID（LTAI 开头）/ Alibaba Cloud AccessKey ID
echo "$CMD" | grep -qE "export [A-Za-z_]*ACCESS_KEY_ID=${Q}?LTAI[A-Za-z0-9]{6}" && HIT="Alibaba Cloud AccessKey ID"
# AWS Access Key ID（AKIA / ASIA 开头）
echo "$CMD" | grep -qE "export [A-Za-z_]*=${Q}?(AKIA|ASIA)[A-Z0-9]{12}" && HIT="${HIT:+$HIT + }AWS Access Key ID"
# 名字像密钥、值是 16 位以上字面量 / name looks like a secret, value is a 16+ char literal
if echo "$CMD" | grep -qiE "export [A-Za-z_]*(SECRET|_SK|TOKEN|PASSWORD|PASSWD|API_KEY|APIKEY)[A-Za-z_]*=${Q}?[A-Za-z0-9_\-]{16,}"; then
  HIT="${HIT:+$HIT + }secret-like literal (16+ chars)"
fi

if [ -n "$HIT" ]; then
  echo "❌ 禁止在命令里明文写密钥：$HIT" >&2
  echo "   原因：明文会进会话记录，还可能被权限规则收进放行列表。" >&2
  echo "   正确做法：把密钥放进不进 git 的文件（权限 600），用 source 引入；或引用已有环境变量。" >&2
  echo "❌ Do not put secrets inline: $HIT. Keep them in a git-ignored file (chmod 600) and source it." >&2
  exit 2
fi
exit 0
