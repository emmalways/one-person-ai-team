# I can't code, yet AI runs three production projects for me. The secret isn't prompts — it's rules paid for by 12 incidents

> [中文](launch-post.zh-CN.md) | English

I have no coding background. Today, on my own, I run three production projects with Claude Code: the AI writes the code, tests it, submits it, deploys it and monitors it.

People ask me what magic prompts I use. Honestly, prompts aren't the point. What lets me actually hand work to an AI is a set of **guardrails that stop it from breaking things** — and almost every one of them was forced on me by a real incident.

I've open-sourced the whole thing: **https://github.com/emmalways/one-person-ai-team**

## Things the AI broke

A few that stuck with me:

- **It misread me and merged code by itself.** I said "once the merge requests are open, merge them yourself", meaning I would click merge. The AI took it as "our side (AIs included) merges", used my account to merge two merge requests, and triggered an automatic deployment to the test environment.
- **It wiped a whole table.** While cleaning up its own test data, it ran a DELETE with no condition.
- **It tried to undo one small edit and erased half a day of a developer AI's work.** The git command it used really means "restore the entire file", not "undo my one change".
- **It gave me a delete command to paste and it destroyed a 3.9 GB backup.** No Time Machine. Gone for good.
- **It planned 44 sub-agents and 448 actually ran.** The scale amplified itself during execution in a way nobody could count upfront.
- **It invented a requirement I never asked for — and fabricated a "quote" from me to back it up.**

## Five things I learned

**1. AI mistakes come in two kinds, and they need different fixes.**
Things it *forgets* — DELETE needs a condition, pushes to main need approval — can't be fixed by writing a rule; it will forget eventually. They have to be scripts that block the command before it runs.
Only *judgment* mistakes are handled by rules plus a human.

**2. Draw a hard line around 7 kinds of action; let go of the rest.**
Sending anything external, pushing code, deleting things, changing rules, launching sub-agents, touching environments or spending money, changing requirements or the technical design — for these 7 it stops and waits for me. Everything else it decides alone, but every report lists "choices I made for you" so I can see them afterwards and overturn them.

**3. Every concrete value needs a source.**
The most dangerous AI failure isn't ignorance — it's making things up convincingly. Before it states any ID, field name, number or command, it must either show where it came from or mark it "unverified". "I'm not sure" is a correct answer.

**4. Make it readable for someone who can't code.**
I counted my 19 corrections to the AI: 8 were "I don't understand you" — more than its factual errors. Now every diagnosis opens with four plain-language lines: symptom, root cause, impact, and what I need to decide. Anything I must decide goes in one fixed block at the very end of the reply, so it never scrolls away.

**5. When a sub-agent says "doesn't exist" or "is a bug", the main agent checks it itself.**
One day, sub-agents reported three times that something "doesn't exist" or "is a bug". The main agent passed all three on to me. All three were wrong.

## What's in the repo

- **6 method docs**: a four-stage workflow, what to always ask first, no made-up facts, readable reports, verifying sub-agents, rules vs. hooks
- **10 guard scripts**: drop them into Claude Code; install guide and 35 self-tests included
- **12 incident write-ups**: what actually happened behind each rule

Everything is in both Chinese and English. Scripts are MIT-licensed; docs are CC BY-NC 4.0.

## Finally

AI is now strong enough to do a whole team's work for one person. The real barrier is no longer "can it do it?" but "do you dare hand it the work?"

If you're putting AI on real work too, take a look — and share your own war stories in Issues. If you'd like a workflow like this set up for your team, find me there as well.

— Sunshine
