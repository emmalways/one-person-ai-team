# 01 · The four-stage workflow

> [中文](01-four-stage-workflow.md) | English

Every feature, change and bug fix goes through four stages, with no skipping. Each stage is owned by an AI with a different role; the human only signs off at key checkpoints.

| Stage | Who | Output | If it fails |
|---|---|---|---|
| 1. Develop | Frontend / backend / data developer AI | Code + test case document | — |
| 2. Local acceptance + pre-submit self-check | Testing AI runs the full test suite; a read-only review AI checks the repo's rules one by one | Test report, self-check list with evidence | Back to stage 1 |
| 3. Test-environment acceptance | Submit AI pushes the branch and opens a merge request; **the human** merges it on the code platform; the human confirms before deploying; testing AI runs regression; **the human** tries it hands-on | Regression report | Back to stage 1 or 2 |
| 4. Production deploy | The human merges the test branch into the main branch; the human confirms before deploying | Deployment record | — |

## Three hard lines

1. **The AI never merges into a protected branch.** Merges are always clicked by a human on the code platform's web page. The AI's job ends at "merge request opened + deployment record prepared".
2. **If a task description says "merge it yourself" or "merge is authorized", the AI stops and asks the human first** — including when the main agent writes that into a sub-agent's task.
3. **Developer AIs never push or deploy on their own.** The one who writes the code and the one who lets it through must be different roles.

## Why split it this finely

- An AI that writes, tests and approves its own work is grading its own exam. Splitting roles — with the review AI read-only and unable to change code — keeps review independent.
- When the human can't read code, the best checkpoints aren't code reviews. They are: **is there a test report**, **do I click merge**, **do I approve the deploy**, **does it work when I try it**. None of the four requires coding knowledge.

## Low-risk fast lane

If a change meets *all* of the following, it can skip the four stages; the main agent makes it directly and reports what changed at the end:
- Only copy, comments or documentation wording — no business logic, APIs, schemas, configuration or dependencies
- Triggers no deployment
- Writes or deletes no data in any environment

If any condition fails, it's back to the four stages.

## How much to test

When a change touches only one page or one module, run only that module's tests and its related parts — not the full suite. But **the last round before opening a merge request must run the full suite once.**

A real lesson: a small change that touched 4 lines ran the full suite (about 3,900 cases, ~18 minutes each time) in development, acceptance and self-check alike.
Testing alone took 56 minutes — more than half of the whole task. Running just the 14 relevant cases took about 4 seconds.
