# one-person-ai-team · One person + AI = a software team

> [中文](README.zh-CN.md) | English

One owner with no coding background runs development, testing, deployment and operations for three production projects — with Claude Code doing the work.
This repository is not a collection of prompt tricks. It is the set of guardrails that makes an AI team **safe to trust with real work**, plus the real incident behind every rule.

## Contents

| Folder | What's inside |
|---|---|
| [method/](method/) | The method: a four-stage workflow, what the AI must always ask first, how to stop it from making things up, how to make its reports readable |
| [hooks/](hooks/) | 10 guard scripts you can drop into Claude Code, with install steps, config and self-tests |
| [incidents/](incidents/) | 12 incident write-ups: which failure forced each rule into existence |
| [articles/](articles/launch-post.en.md) | Launch post: I can't code, yet AI runs three production projects for me |

## The core idea in five sentences

1. **AI mistakes come in two kinds**: things it *forgets* to do are blocked by scripts; *judgment* calls are handled by rules plus a human. Don't expect the AI to remember everything.
2. **Anything external, destructive, irreversible, costly or rule-changing — ask the human first.** Let the AI run with everything else, but have it list "choices I made for you" in every report.
3. **Every concrete value the AI states needs a source**; without one it must say "unverified". "I'm not sure" is a correct answer.
4. **Anything the human must decide goes in one fixed block at the very end of the reply**, so it never scrolls off the screen.
5. **When a sub-agent says "X doesn't exist" or "X is a bug", the main agent verifies it itself** before passing it on.

## The method

1. [The four-stage workflow](method/01-four-stage-workflow.en.md)
2. [What the AI must always ask first](method/02-ask-first.en.md)
3. [No made-up facts: source it or flag it](method/03-source-or-flag.en.md)
4. [Reports a non-engineer can actually read](method/04-readable-reports.en.md)
5. [Verify sub-agent conclusions before trusting them](method/05-verify-subagents.en.md)
6. [Should this rule be a written rule or an enforced hook?](method/06-hook-or-rule.en.md)

## Guard scripts

| Script | What it catches |
|---|---|
| check-decision-tail-block | Decisions for the human not placed at the end of the reply |
| check-dispatch-approval | Sub-agents launched without human approval (runaway token spend) |
| check-dangerous-sql | Unconditional DELETE, TRUNCATE, DROP |
| check-rm-rf-target | Deleting files outside safe directories (use the trash instead) |
| check-inline-secret-export | Secrets typed in plain text on the command line |
| check-push-protected-branch | Pushing straight to protected branches |
| check-git-checkout-discard-guard | One command wiping out uncommitted work |
| check-agent-negative-conclusions | Reminds the main agent to cross-check a sub-agent's negative findings |
| check-defeatist-deflection | The AI giving up or "calling it a day" after being criticized |
| check-no-decide-phrasing | "I'll go ahead with X unless you object" — deciding on the human's behalf |

See [hooks/README.md](hooks/README.md) for installation and configuration.

> The scripts' messages are bilingual (Chinese / English). The default decision marker is `▶ 待你定`; set `DECISION_MARK="▶ Your call"` for English-speaking teams.

## Who this is for

- Small teams or individuals who want AI to genuinely take on development and operations work, but worry about it breaking things
- Claude Code users who want to turn verbal reminders into mechanisms that actually hold

## Questions and adoption

Questions or your own war stories are welcome in [Issues](../../issues).
If you'd like help setting up a workflow like this for your own team or business, leave a note in Issues too.

## License

- Code (`hooks/`, `tests/`): [MIT](LICENSE)
- Documentation (everything else): [CC BY-NC 4.0](LICENSE-docs) — free to share and adapt for non-commercial use with attribution; contact us for commercial use
