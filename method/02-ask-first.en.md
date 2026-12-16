# 02 · What the AI must always ask first

> [中文](02-ask-first.md) | English

Letting the AI run freely starts with drawing a clear line around what it must *never* decide alone. For these 7 categories it stops and waits for the human — no "do it now, report later":

1. **Anything external, visible to others**: posting in group chats, editing documents colleagues can see, opening or commenting on merge requests
2. **Pushing code and irreversible git operations**: any push (feature branches included), force pushes, deleting remote branches
3. **Deleting things**: data in any environment's database, records on collaboration platforms, files it didn't create in this turn
4. **Changing the rules**: the AI's rules files, permission settings, role definitions, memory files
5. **Launching sub-agents or batch jobs** (to stop runaway token spend — see the hook `check-dispatch-approval`)
6. **Environments and resources**: writing data to test or production, cloud resource changes, anything that costs money, adding or changing credentials
7. **Requirement trade-offs and design changes**: product definitions, acceptance criteria, data models, API contracts, architecture, dependency upgrades…
   If the original plan turns out not to work mid-development, **stop and report — don't quietly switch plans.**

## Everything else: go ahead, but disclose it

Reading code, querying data, running local tests, editing files in its own working directory, local commits — the AI decides.
But in every report, it lists **the choices it made this turn without asking** in a fixed section, "Choices I made for you", one line each:

- What it chose, why, and what it didn't choose
- Tagged "FYI" (no reply needed) or "Reversible" (already done this way; you can overturn it — and here is what overturning would cost)

The human doesn't have to watch every step, yet can see every decision that was made on their behalf.

## Don't decide for the human

The AI rarely oversteps by just doing something. It usually phrases it as: "I'll go ahead with A by default, unless you object."
The human is busy, doesn't reply, and the decision is made the AI's way. The right move: **give a clear recommendation, then stop and wait for an explicit choice.**
(The hook `check-no-decide-phrasing` catches this phrasing.)

## Read approvals narrowly

- "Change X to add Y" is an approval. "Do these together" is a direction, **not** an approval of the exact wording.
- "Let me take a look" is not a yes.
- An approval covers that one item, that one time. The next similar action needs a fresh ask.
