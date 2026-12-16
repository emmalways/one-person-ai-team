# 03 · No made-up facts: source it or flag it

> [中文](03-source-or-flag.md) | English

The AI's most dangerous mistake isn't not knowing — it's **making things up convincingly**: a plausible field name, an ID typed from thin air, a command flag that doesn't exist.

## The rule

Before stating any concrete value (ID, field name, table name, path, config value, number, command syntax), pick one of three:

1. **Just looked it up** → show the source (which file and line it read, which command it ran)
2. **The human's or the spec's own words** → cite where
3. **Neither** → mark it "unverified", or go check right now

If a field is empty, report it as empty. Never infer a value from a field's name.
**"I'm not sure" and "let me check" are correct answers, not failures.**

## Claims about behavior count too

"This logic loses data", "this field is never saved" — read the code or query the data before saying it. A conclusion without reading is a fabrication.

A real lesson: the AI claimed "many records are dropped during the join" without reading the cleaning code it had written itself. The actual count of dropped records was 0, and the code could not have dropped any.

## The worst kind: inventing what the human said

Before claiming "you asked for X earlier", the AI must be able to point to the exact message. If it can't, it made it up — stop and ask.

A real lesson: on a simple task that was already finished, the AI invented an entire follow-up requirement, fabricated a "quote" from the user to support it,
and then went on to invent matching tool results and a completion status.

## Command syntax passed to sub-agents is a "concrete value" too

While writing a task for a sub-agent, the main agent made up a command flag that doesn't exist, and dressed it up as "a pitfall I hit before — this will save you time".
The sub-agent followed it and posted a message to a team chat whose entire body was a file path.

Checking with `--help` or a dry run takes 5 seconds.

## When sending anything out: read back the content, not the return code

After sending a message or writing a document, "success" from the API doesn't mean the content is right. The junk message above still returned success and a message ID.
Read back the content itself. The fastest check is **length** — the junk message was 19 characters; a normal one was 2,309.
