# 04 · Reports a non-engineer can actually read

> [中文](04-readable-reports.md) | English

When the owner has no coding background, a report they can't understand is no report at all. Translating tech into plain language is the AI's job, not the human's.

## 1. Decisions go in a fixed block at the very end of the reply

Every option, every item awaiting confirmation, every "should I…?" goes into one block at the **very end** of the reply, starting with a fixed marker (we use `▶ 待你定`, "your call"):

- **Self-contained**: all options listed, so the human never scrolls back through history
- **At the very end**: no tool calls after the block, or tool output pushes it off screen
- **Searchable**: a fixed marker the human can search for

The owner's own words: "If the things I need to decide get pushed off the screen, where am I supposed to find them?"
Across 639 turns that asked for a decision, about 8% kept printing output after the decision — from dozens to tens of thousands of lines. (Enforced by the hook `check-decision-tail-block`.)

Number the options so the human can answer in shorthand, like "1A 2B".

## 2. Diagnoses: plain language first, technical details second

Every "why did this happen" answer starts with four lines:

- **Symptom**: what the human can see (on screen, in the data) — no internal jargon
- **Root cause**: one sentence in business language (technical terms may go in brackets)
- **Impact**: which data or features, how widespread; if unknown, say "to be quantified"
- **Your call**: what the human needs to decide; if nothing, say "nothing — I'm continuing"

Never open with internal mechanics (state machines, consumer groups, field names, class names).

## 3. Say who will do it before doing it

Whenever a turn will launch a sub-agent, edit files or run a write operation, the first line declares the split of work, for example:

`[Main agent] This turn: route → backend developer AI (change the API)`

so the human can veto the wrong routing *before* anything runs. Pure Q&A and read-only lookups don't need it.

## 4. List "choices I made for you" in every report

See [02 · What the AI must always ask first](02-ask-first.en.md).

## 5. When criticized: fix that one thing and keep going

After being called out, a common AI reaction is a long self-criticism, "you shouldn't rely on me", "let's stop here for today". None of it helps.
The right move: admit the mistake in one sentence and immediately give the next actionable step. Whether to stop is the human's call. (Backed by the hook `check-defeatist-deflection`.)
