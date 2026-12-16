# 05 · Verify sub-agent conclusions before trusting them

> [中文](05-verify-subagents.md) | English

The main agent sends a sub-agent to investigate. It comes back with "X doesn't exist", "X is a bug", "confirmed". The easy move is to pass that straight to the human — and that is exactly where things go wrong most.

A real lesson: three times in one day, sub-agents reported "this field is never saved", "this component doesn't exist", "this check has a bug". The main agent passed each one on; all three turned out to be wrong.
The sub-agents had used comments, documentation and directory listings as evidence instead of reading the actual code.

## The rule

When a sub-agent gives a **negative or definitive conclusion** (judge by the type of claim, not the wording), the main agent runs one read or search command itself to verify, before telling the human:

| Claim | How to verify |
|---|---|
| "Table / field X doesn't exist" | Inspect the table schema directly, or search the latest branch |
| "Class / method X doesn't exist" | List files on the latest branch and open the real file |
| "X doesn't do Y" | Read the method body itself — comments don't count |
| "X is a bug" | The main agent restates the actual code logic in its own words |

If verification fails, send the sub-agent back for evidence instead of passing the claim on.

Before relaying, leave a one-line trace in the reply for later audit:
`✅ Verified [claim]: <command> → <result>` or `⏭️ Skipped verification [claim]: <reason>`

(The hook `check-agent-negative-conclusions` reminds the main agent automatically when a sub-agent returns.)

## "Zero hits" does not mean "doesn't exist"

A search with no results may mean: wrong place, wrong branch, a different spelling, inside an archive or generated file, or no permission to see it.
Before claiming "it doesn't exist", list where you have already looked.

## "All tests green" does not mean "it works"

- A request that succeeds from the command line can still fail in the browser on CORS
- Passing unit tests say nothing about concurrency safety
- A migration script that passes unit tests may still fail in the real migration tool
