# Guard scripts (Claude Code hooks)

> [中文](README.zh-CN.md) | English

These scripts hook into Claude Code and run automatically: before the AI executes a command, before and after it launches a sub-agent, and at the end of every reply.
They target *omission* errors — things that must be done right every single time, where forgetting once causes damage. Writing them into a rules file is not enough; sooner or later the AI forgets.

## Three ways to respond

| Response | Effect | Used for |
|---|---|---|
| Block (block / deny) | The command does not run; the AI gets the reason and fixes it | Actions with almost no legitimate use: DELETE without WHERE, plain-text secrets, `rm` outside the workspace |
| Ask the human (ask) | Runs only after a human approves | Legitimate actions that need a human check: pushing protected branches, launching sub-agents, discarding uncommitted work |
| Remind (remind) | Non-blocking; injects a reminder into the AI's context | Judgment calls: should a sub-agent's negative finding be re-verified? |

## The list

| Script | Runs at | Response | Catches |
|---|---|---|---|
| check-dangerous-sql.sh | Before a command | Block | DELETE without WHERE, TRUNCATE, DROP |
| check-inline-secret-export.sh | Before a command | Block | Secrets typed inline in a command |
| check-rm-rf-target.sh | Before a command | Block / ask | Deleting files outside safe directories |
| check-git-checkout-discard-guard.sh | Before a command | Ask | One command wiping every uncommitted change in a file |
| check-push-protected-branch.sh | Before a command | Ask | Pushing to protected branches |
| check-dispatch-approval.sh | Before a sub-agent launches | Ask | Launching sub-agents without human approval |
| check-agent-negative-conclusions.sh | After a sub-agent returns | Remind | Passing on a sub-agent's negative finding without checking |
| check-decision-tail-block.sh | End of each reply | Block | Decisions not placed at the end of the reply |
| check-no-decide-phrasing.sh | End of each reply | Block | "I'll default to X unless you object" |
| check-defeatist-deflection.sh | End of each reply | Block | Giving up or declaring the day over after criticism |

The header comment of each script explains why it exists (the real incident), how it decides, and its known blind spots. Header comments are in Chinese; the logic is plain bash / Python.

## Install

Requires `bash`, `jq` and `python3` (python3 ships with macOS; install jq with `brew install jq`).

```bash
mkdir -p ~/.claude/hooks
cp hooks/*.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh
```

Then merge the `hooks` and `env` sections of [settings.example.json](settings.example.json) into your `~/.claude/settings.json`.
You can install just the ones you need.

## Configuration

| Environment variable | Default | Purpose |
|---|---|---|
| `PROTECTED_BRANCHES` | `main master test` | Branches that require approval before a push |
| `DECISION_MARK` | `▶ 待你定` | The fixed marker for the decision block; English teams can use `▶ Your call` |
| `SAFE_DELETE_ROOTS` | `/tmp:/private/tmp:$TMPDIR` | Anything *inside* these directories may be deleted without asking |
| `DISPATCH_EXEMPT_AGENTS` | empty | Sub-agent types that can be launched without a prompt |

## Self-test

```bash
bash tests/run-tests.sh
```

Feeds simulated inputs to every script and checks that it blocks what it should and lets through what it should. Run it after any change.

## Two lessons for writing your own hooks

1. **Add a context gate.** Matching dangerous words alone causes false positives — a commit message mentioning "DROP TABLE" gets blocked too.
   First confirm the command really invokes a SQL client, or really is a `git push`, and only then inspect its content.
2. **Prefer asking over denying.** A hard deny breaks the flow and the human has to start over; a prompt lets them decide on the spot.
