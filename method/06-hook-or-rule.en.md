# 06 · Should this rule be a written rule or an enforced hook?

> [中文](06-hook-or-rule.md) | English

Every time the AI makes a mistake, the first instinct is to "add a line to the rules file". Add enough lines and you'll notice the same mistakes keep coming back.

## The test: is it an omission or a judgment call?

| Type | Signs | Fix |
|---|---|---|
| **Omission** | Must be right every time; forgetting once causes damage — especially when the tool's default is itself wrong | **Enforce it with a hook script.** Reading a rule every turn doesn't mean remembering to apply it every turn |
| **Judgment** | Whether to do it depends on context | Put it in the rules file and rely on the AI's understanding |

Examples:
- "DELETE must have a WHERE" → omission → hook blocks it
- "Ask a human before pushing to main" → omission → hook prompts
- "Should this be split into two merge requests?" → judgment → written rule

## Two lessons for writing hooks

1. **Add a context gate to narrow the trigger.** Matching dangerous words alone misfires on commit messages, `echo`, `grep` and docs containing the same words.
   Our dangerous-SQL check blocked its own commit message on day one. Confirm the command really invokes a SQL client before inspecting its content.
2. **Prefer asking over denying.** A hard deny breaks the flow and the human has to start over; a prompt lets them decide on the spot.
   Deny outright only actions that have almost no legitimate use.

## Manage the rules file itself

- Before the AI changes a rules file, permission settings or role definitions, it shows the human a draft of the change and waits for an explicit yes.
- Next to each rule, keep one line on why it exists and when it was added, so anyone wanting to overturn it can see what it cost the first time.
- Keep only the rules themselves in the rules file; move incident details elsewhere. The rules file is loaded into the AI's context every turn — the longer it gets, the more it gets ignored.
