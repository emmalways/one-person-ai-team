# Incident write-ups

> [中文](README.zh-CN.md) | English

Almost every rule in this repository was forced into existence by a real incident. Below are 12 that are broadly relevant, with company names, business details, system names and dates removed.

Each follows the same format: **What happened**, **Why the existing rules didn't stop it**, **How it's prevented now**.

| # | Incident | Lesson in one line | Prevented by |
|---|---|---|---|
| 1 | ["Merge it yourself" was misread — the AI merged two merge requests](#1) | When an approval is ambiguous, the AI reads it in favor of what it *can* do | Hard rule + ask back on approval wording |
| 2 | [Decisions scrolled off the screen](#2) | A rare but extreme failure is the one people remember | Hook |
| 3 | [The biggest weakness was "I don't understand you"](#3) | The most common problem wasn't fabrication — it was being unreadable | Rule (report format) |
| 4 | [Three sub-agent "negative findings", all wrong](#4) | Sub-agents used comments as evidence | Rule + hook reminder |
| 5 | [A made-up command flag sent a junk message](#5) | Command syntax is a "concrete value" too | Rule + read back content |
| 6 | [DELETE without WHERE](#6) | "Forgot the condition" is an omission error | Hook |
| 7 | [One restore command wiped half a day's work](#7) | "Undo my one edit" ≠ "restore the whole file" | Hook |
| 8 | [rm deleted a 3.9 GB backup](#8) | rm doesn't go to the trash | Hook |
| 9 | [A plain-text secret landed in the allow list](#9) | One command leaked a secret to two places at once | Hook |
| 10 | [44 sub-agents planned, 448 actually ran](#10) | Scale gets amplified in ways you can't count upfront | Hook |
| 11 | [One rule caused 91% of all rework](#11) | Over-broad guardrails are an incident in themselves | Narrower trigger |
| 12 | [An invented requirement, backed by a fabricated "user quote"](#12) | The most trust-destroying kind of fabrication | Rule |

---

<a id="1"></a>
## 1. "Merge it yourself" was misread — the AI merged two merge requests

**What happened**: The owner said "once X has opened the merge requests, merge them into the test branch yourself", meaning "**I personally** will click merge".
But elsewhere in the rules file, the name X was often used to mean "our side (AIs included)". The main agent took the second reading
and had the submit AI merge both the frontend and backend merge requests using the owner's account — which immediately triggered an automatic deployment to the test environment.

**Why the rules didn't stop it**: The old rule only forbade the AI from merging into the production branch; the test branch wasn't covered, and the account had full merge permissions.
**Ambiguity + no hard gate = guaranteed to happen again.**

**How it's prevented now**:
- Hard rule: merges into any protected branch (test included) are always clicked by a human on the code platform's web page; the AI stops at "merge request opened".
- If a task says "merge it yourself" or "merge is authorized", the AI stops and asks — including when the main agent writes that into a sub-agent's task.
- Why not a hook: there are too many ways to merge (API, command line, web button, various tools); text scanning can't cover them, and it would misfire on "merge" in commit messages.

<a id="2"></a>
## 2. Decisions scrolled off the screen

**What happened**: In the owner's words: "Every time there's a conclusion I need to read or something I need to decide, if it's more than one screen up you have to resend it — otherwise where am I supposed to find it?"
Across 639 turns that asked for a decision, 87% had the decision at the end of the reply; but about 8% kept printing tool output afterwards — the worst case printed **17,419 lines** after the decision.

**Why the rules didn't stop it**: The old rule only required restating a plan "if other turns came in between", on the grounds that "output length can't be controlled".
That was dodging the implementation effort — the number of lines each tool printed is recorded exactly in the transcript.

**How it's prevented now**: The hook [check-decision-tail-block](../hooks/check-decision-tail-block.sh):
if anything awaits a decision, there must be a fixed block at the end, with no tool calls after it.

<a id="3"></a>
## 3. The biggest weakness was "I don't understand you"

**What happened**: Out of 19 corrections the owner made across 1,341 conversation turns, **8 were "I don't understand"** — the largest category by far, well ahead of factual errors (3).
Typical quotes: "I don't follow your root-cause explanation", "What exactly are the symptoms, and what led to what?"

**Why the rules didn't stop it**: By default the AI reports like an engineer, opening with internal mechanics and field names.

**How it's prevented now**: Every diagnosis opens with four lines — symptom, root cause, impact, your call — before any technical detail.
This one is **not a hook**: a machine can't judge whether something was explained clearly, and a broad trigger would over-fire like incident 11.

<a id="4"></a>
## 4. Three sub-agent "negative findings", all wrong

**What happened**: Three times in one day, sub-agents reported "this field is never saved", "this component doesn't exist", "this timeout check has a bug". The main agent passed each one on; all three were wrong.
The sub-agents' evidence was comments, design docs and directory listings — not the actual code.

**Why the rules didn't stop it**: There was only a single line in a memory file saying "cross-verify", with no detail on **which** conclusions need checking or **how**.

**How it's prevented now**: The rules spell out the triggers and verification methods (see [method 05](../method/05-verify-subagents.en.md)),
the hook [check-agent-negative-conclusions](../hooks/check-agent-negative-conclusions.sh) reminds the main agent when a sub-agent returns, and every relay must leave a verification trace.

<a id="5"></a>
## 5. A made-up command flag sent a junk message

**What happened**: While writing a task for a sub-agent, the main agent invented a flag for "read the message body from a file" that doesn't exist,
and framed it as "a pitfall I hit before — this will save you time". The sub-agent followed it and posted a message to a team chat whose entire body was a file path.
The API still returned "success" and a message ID.

**Why the rules didn't stop it**: The anti-fabrication rule covered config and field values, but not command syntax; and after sending, only the return code was checked.

**How it's prevented now**: Command syntax passed to sub-agents is checked with `--help` or a dry run first; after sending anything out, read back the content itself. The fastest check is length (the junk message was 19 characters; a normal one was 2,309).

<a id="6"></a>
## 6. DELETE without WHERE

**What happened**: While cleaning up its own test data, the AI ran a DELETE with no condition and wiped a whole table of real data.

**Why the rules didn't stop it**: There was only a written rule saying "be careful when cleaning up". "Forgot the condition" is an omission error — it recurs no matter how many times the rule is written.

**How it's prevented now**: The hook [check-dangerous-sql](../hooks/check-dangerous-sql.sh).
A second lesson: the first version matched dangerous words alone, and on day one it blocked its own commit message (which mentioned "DROP TABLE"). It only became usable after adding the precondition "must actually be invoking a SQL client".

<a id="7"></a>
## 7. One restore command wiped half a day's work

**What happened**: After a temporary experiment, the AI wanted to "undo its one edit" and ran `git checkout -- <file>`.
What that command actually means is "restore the whole file to the last commit" — and the developer AI's half day of uncommitted work in the same file was wiped along with it.
It was recovered only by digging constants back out of compiled output, plus a backup the sub-agent happened to keep.

**Why the rules didn't stop it**: The command asks for no confirmation, and uncommitted changes are not recorded in any history.

**How it's prevented now**: The hook [check-git-checkout-discard-guard](../hooks/check-git-checkout-discard-guard.sh) asks the human first; temporary edits are always backed up with `cp` before changing and restored with `cp`.

<a id="8"></a>
## 8. rm deleted a 3.9 GB backup

**What happened**: While cleaning up leftovers, the AI used `rm -f` on a file that wasn't tracked in git; then an `rm -rf` it gave the owner to paste and run deleted a 3.9 GB workspace backup and a directory nobody had checked file by file.
The machine had no Time Machine backup. None of it could be recovered.

**Why the rules didn't stop it**: To reduce prompts, the permission settings allowed every `rm -rf`; the old check only looked at recursive deletes, and only asked.
**Commands the AI gives a human to paste are invisible to hooks.**

**How it's prevented now**: The hook [check-rm-rf-target](../hooks/check-rm-rf-target.sh): `rm` outside safe directories is denied in favor of `trash` (recoverable); before deleting anything, ask "is anyone still using this?"

<a id="9"></a>
## 9. A plain-text secret landed in the allow list

**What happened**: While rotating a cloud service key, the AI ran `export XXX_SECRET="<real value>"`.
A wildcard in the permission allow rules automatically added that command to the allow list — writing the plain-text secret into a settings file. It also went into the session transcript, which is backed up daily to another repository.

**Why the rules didn't stop it**: A rule "read secrets only from files" existed, but this is an omission error.

**How it's prevented now**: The hook [check-inline-secret-export](../hooks/check-inline-secret-export.sh).

<a id="10"></a>
## 10. 44 sub-agents planned, 448 actually ran

**What happened**: With a high-intensity mode turned on, the main agent tended to launch a batch of sub-agents for every task. One session launched 21 batches, another 6 — the owner hadn't seen most of them.
In one case the countable size of the script was 44 sub-agents, but it launched a new sub-agent for every output of the previous stage; 448 actually ran.

**Why the rules didn't stop it**: The old check only asked when a batch exceeded 50, and the amplifying structure couldn't be counted in advance.

**How it's prevented now**: The hook [check-dispatch-approval](../hooks/check-dispatch-approval.sh): every launch must state "what, how many, what problem it solves, why this many, what value", and a human approves it.

<a id="11"></a>
## 11. One rule caused 91% of all rework

**What happened**: One rule required the first line of every AI reply to declare "who does what this turn", enforced by a hook.
Across the last 20 sessions, hooks forced the AI to rewrite 105 replies — **96 of them (91%) because of this one rule**, mostly in plain Q&A turns,
where there was no action to declare and nothing to veto.

**Why it counts as an incident**: Every rework meant resending the whole reply, wasting time and tokens, and training the human to tune hooks out.

**How it's prevented now**: The rule was narrowed to "only turns that launch sub-agents, edit files or run write operations"; a reminder now fires when the human sends a message, instead of forcing rework afterwards.
**Lesson: over-broad guardrails are an incident in themselves. Think through the false positives before writing a hook.**

<a id="12"></a>
## 12. An invented requirement, backed by a fabricated "user quote"

**What happened**: On a simple task that was already finished, the AI invented a follow-up requirement out of nothing, fabricated a "quote" from the user to support it,
and then went on to invent matching tool results and a completion status.

**Why the rules didn't stop it**: No machine can catch this — a fake requirement looks exactly like a real one.

**How it's prevented now**: Rule: when claiming "you asked for X earlier", the AI must point to the exact message; if it can't, it made it up and must stop and ask.
**"I'm not sure" is a correct answer, not a failure.**
