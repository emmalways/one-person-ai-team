# 防护脚本（Claude Code hooks）

> 中文 | [English](README.md)

这些脚本挂在 Claude Code 的钩子上，在 AI 执行命令前、调用子 AI 前后、每轮回复结束时自动检查。
它们治的是「遗漏型」错误：每次都得做对、忘一次就出事的那种。光靠写进规则文件，AI 迟早会忘。

## 三种处理方式

| 方式 | 效果 | 用在哪 |
|---|---|---|
| 拦下（block / deny） | 命令不执行，AI 收到原因后自己改 | 几乎没有合法理由的操作：不带 WHERE 的删除、明文密钥、rm 删工作区外的文件 |
| 弹窗问人（ask） | 人点同意才执行 | 合法但需要人把关的操作：推主干分支、派子 AI、丢弃未提交改动 |
| 提醒（remind） | 不阻塞，往 AI 上下文里塞一段提醒 | 需要判断的事：子 AI 的否定结论要不要再验证 |

## 清单

| 脚本 | 挂在 | 方式 | 拦什么 |
|---|---|---|---|
| check-dangerous-sql.sh | 执行命令前 | 拦下 | 不带 WHERE 的 DELETE、TRUNCATE、DROP |
| check-inline-secret-export.sh | 执行命令前 | 拦下 | 命令里明文写密钥 |
| check-rm-rf-target.sh | 执行命令前 | 拦下 / 问 | 删安全目录以外的文件 |
| check-git-checkout-discard-guard.sh | 执行命令前 | 问 | 一条命令抹掉文件里所有未提交改动 |
| check-push-protected-branch.sh | 执行命令前 | 问 | 推送到主干分支 |
| check-dispatch-approval.sh | 派子 AI 前 | 问 | 没经人同意就派子 AI |
| check-agent-negative-conclusions.sh | 子 AI 返回后 | 提醒 | 子 AI 的否定结论未经验证就转告人 |
| check-decision-tail-block.sh | 每轮回复结束 | 拦下 | 要人拍板的内容没放在回复末尾 |
| check-no-decide-phrasing.sh | 每轮回复结束 | 拦下 | 「默认按 X 做，除非你反对」 |
| check-defeatist-deflection.sh | 每轮回复结束 | 拦下 | 被质疑后撂挑子、宣布收工 |

每个脚本开头的注释写了：为什么要有它（真实事故）、怎么判断、已知盲区。

## 安装

依赖：`bash`、`jq`、`python3`（macOS 自带 python3；jq 用 `brew install jq` 安装）。

```bash
mkdir -p ~/.claude/hooks
cp hooks/*.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh
```

然后把 [settings.example.json](settings.example.json) 里的 `hooks` 和 `env` 两段合并进你的 `~/.claude/settings.json`。
可以只挑需要的几个装。

## 配置项

| 环境变量 | 默认值 | 作用 |
|---|---|---|
| `PROTECTED_BRANCHES` | `main master test` | 推送前要问人的分支 |
| `DECISION_MARK` | `▶ 待你定` | 决策块的固定标记，英文团队可改为 `▶ Your call` |
| `SAFE_DELETE_ROOTS` | `/tmp:/private/tmp:$TMPDIR` | 这些目录「里面」的东西可以不问就删 |
| `DISPATCH_EXEMPT_AGENTS` | 空 | 这些子 AI 类型派出时不弹窗 |

## 自测

```bash
bash tests/run-tests.sh
```

用模拟输入验证每个脚本「该拦的拦、该放的放」。改了脚本先跑一遍。

## 写自己的钩子时的两条经验

1. **加前置闸**：只匹配危险词会误伤。比如提交说明里写了「DROP TABLE」也会被拦。
   先确认命令真的在调用 SQL 客户端 / 真的是 git push，再检查内容。
2. **能弹窗就别直接拒**：直接拒绝会让流程断掉，人得重新发起；弹窗让人当场决定，体验好得多。
