#!/bin/bash
# PreToolUse(Bash) · 拦危险 SQL：不带 WHERE 的 DELETE、TRUNCATE、DROP TABLE / DATABASE
# Blocks dangerous SQL: DELETE without WHERE, TRUNCATE, DROP TABLE / DATABASE.
#
# 为什么要有：AI 清理测试数据时写了一条不带 WHERE 的 DELETE，把正式数据整表删掉了。
# 规则写在说明里没用——「忘了加 WHERE」是遗漏型错误，只能靠脚本拦。
#
# 前置闸：只检查真正调用 SQL 客户端（mysql / mariadb / psql / sqlite3）的命令，
#   否则 git commit 说明、echo、grep 里出现 DROP / TRUNCATE 字样也会被误拦（上线当天就拦了自己的提交说明）。
# 盲区：SQL 写在文件里（mysql < x.sql）看不到内容，拦不到。
INPUT=$(cat)
CMD=$(echo "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
[ -z "$CMD" ] && exit 0

echo "$CMD" | grep -qiE '(^|[^a-z])(mysql|mariadb|psql|sqlite3)([^a-z]|$)' || exit 0

if echo "$CMD" | grep -qiE 'truncate +(table )?|drop +(table|database)'; then
  echo "❌ 检测到 TRUNCATE / DROP，必须由人明确确认后自己执行。" >&2
  echo "❌ TRUNCATE / DROP detected. A human must confirm and run it themselves." >&2
  exit 2
fi

if echo "$CMD" | grep -qiE 'delete +from +' && ! echo "$CMD" | grep -qiE 'where'; then
  echo "❌ 检测到不带 WHERE 的 DELETE FROM，禁止删整表。请带上只匹配本次数据的条件，或先列出预览给人确认。" >&2
  echo "❌ DELETE FROM without WHERE. Add a condition that matches only the intended rows, or show a preview first." >&2
  exit 2
fi

exit 0
