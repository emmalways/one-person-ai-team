# one-person-ai-team · 一个人 + AI = 一支研发团队

> 中文 | [English](README.md)

一个没有代码背景的负责人，靠 Claude Code 同时推进三个线上项目的开发、测试、部署与运维。
这个仓库公开的不是「提示词技巧」，而是让 AI 团队**不闯祸、可托付**的那套规矩，以及每条规矩背后的真实事故。

## 目录

| 目录 | 内容 |
|---|---|
| [method/](method/) | 方法论：四阶段开发流程、什么事必须先问人、怎么防 AI 瞎编、AI 汇报怎么写才看得懂 |
| [hooks/](hooks/README.zh-CN.md) | 10 个可直接装进 Claude Code 的防护脚本，附安装方法、配置项、自测 |
| [incidents/](incidents/README.zh-CN.md) | 12 起事故复盘：每条规矩是被哪次事故逼出来的 |
| [articles/](articles/launch-post.zh-CN.md) | 发布文章：我不会写代码，却让 AI 撑起了三个线上项目 |

## 核心思路（五句话）

1. **AI 会犯的错分两类**：「忘了做」靠脚本强制拦，「判断失误」靠规则 + 人把关。别指望 AI 记住每一条。
2. **对外、删除、推代码、花钱、改规则——一律先问人**，其余放手让 AI 干，但汇报时列出「我替你做的选择」。
3. **AI 说出的每个具体值都要有出处**，没出处就标「待核实」。「我不确定」是正确答案。
4. **要人拍板的事放在回复最末尾的固定块**，不被后面的输出冲出屏幕。
5. **子 AI 说「不存在」「是 bug」时，主 AI 必须自己验证一遍**再转告人。

## 方法论

1. [四阶段开发流程](method/01-four-stage-workflow.md)
2. [什么事必须先问人](method/02-ask-first.md)
3. [防瞎编：每个具体值要么有出处，要么标「待核实」](method/03-source-or-flag.md)
4. [让不懂代码的人也能看懂 AI 的汇报](method/04-readable-reports.md)
5. [子 AI 的结论，主 AI 要自己验一遍](method/05-verify-subagents.md)
6. [这条规矩该写进规则，还是做成脚本强制？](method/06-hook-or-rule.md)

## 防护脚本

| 脚本 | 拦什么 |
|---|---|
| check-decision-tail-block | 要人拍板的内容没放在回复末尾 |
| check-dispatch-approval | 未经人同意就派子 AI（防 token 失控） |
| check-dangerous-sql | 不带条件的删除、清表、删库 |
| check-rm-rf-target | 删除安全目录以外的文件（改走废纸篓） |
| check-inline-secret-export | 命令行里明文写密钥 |
| check-push-protected-branch | 直接推主干分支 |
| check-git-checkout-discard-guard | 一条命令抹掉未提交的改动 |
| check-agent-negative-conclusions | 子 AI 给出否定结论时提醒交叉验证 |
| check-defeatist-deflection | AI 被质疑后撂挑子、宣布收工 |
| check-no-decide-phrasing | AI 用「除非你反对就默认执行」替人做决定 |

安装与配置见 [hooks/README.zh-CN.md](hooks/README.zh-CN.md)。

## 适合谁

- 想让 AI 真正承担开发、运维工作，但担心它闯祸的小团队或个人
- 已经在用 Claude Code，想把「口头叮嘱」变成「机制保障」的人

## 交流与落地

有问题、有自己的踩坑经验，欢迎在 [Issues](../../issues) 里提。
想在自己的团队或业务流程里搭一套这样的 AI 工作流，也可以在 Issues 里留言。

## 许可

- 代码（`hooks/`、`tests/`）：[MIT](LICENSE)
- 文档（其余全部）：[CC BY-NC 4.0](LICENSE-docs)，可非商业转载改编，须署名；商业使用请先联系
