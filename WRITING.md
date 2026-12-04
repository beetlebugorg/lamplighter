# Writing

These rules apply to commit messages, PR bodies, code comments, and docs.

Say what changed and why. Leave out summaries of the work, reflection on it, and statements of its significance.

## Avoid these constructions

- Reversals: "Pinned, not changed." State the thing and drop the contrast.
- Dramatic negatives: "And ran nothing."
- Aphorisms and figures of speech.
- Fragments for emphasis. Write the full sentence.
- Personified subjects: "The fix buys us."
- Filler verbs: carries, takes, brings, lands, sits. Use has, is, or goes in.
- Editorial asides: "Worth noting."
- Lists of three built for rhythm.
- Human verbs for code. Code does not know, say, want, decide, or refuse. Name the mechanism.

## Voice

Use US English. Write a number of five or more digits with commas between the groups of three digits: 10,000, 37,413, 1,000,000. Do not separate the groups with spaces. Leave numbers in code, in test data, and in program output as they are. Use present tense for what the code does and past tense for what it did. Keep sentences short and active, with one idea in each. Do not use em dashes. Do not join two clauses with a semicolon for effect.

## Terms

The limit of CPU work of ztcl is the compute limit, and it counts compute units. Do not call the limit a step limit or fuel. In this game, a step is one frame of the physics (`step` and `runStep`), and that use stays.

## Commit messages

Keep the subject under 72 characters. Wrap the body at 72. Give what changed and the one fact a reviewer needs. Add no attribution trailers or session links, and no references to ignored paths.

## PR bodies

Do not hard wrap. Put one paragraph on each line. Say what ran and what did not run.

## Before you publish

Search for these strings. Justify or remove each hit: `—`, `, not `, `nothing`, `would`, `carries`, `takes`, `worth`, `which is`.

## Scope

Do what the task asks. Ask before you fix an adjacent problem.

## Claims

Write only facts that you checked. If you cannot check a fact, say so in the sentence.

## Terms of this project

Use one name for one thing:

| Name | Meaning |
|---|---|
| level | One of the 5 levels made by hand in `levels` of `core/levels.tcl`: 2 or 3 streets and a gate. |
| street | One tab of a level, or one entry of `streets`: a run with a seed, a length, and a gate. |
| entry | One item of the picker: a level or a street. |
| run | Play on a street of the generator. The endless run is the run with no length. |
| piece | One part of a run that `genPiece` makes: flat, lamp, high, gap, up, down, board, or gate. |
| lamp | A lamp that the hero lights by touch. |
| gate | The end of a level or a street. |
| the night | `g(dark)`, from 0 (dusk) to 1 (the night falls). |
| frame | One call of `step` or `runStep`, 1/60 of a second. |
| route | A list of moves that finishes a level (`core/route.tcl`). |
| seed | The start value of the generator of a run, or of a theme. |
| core | The rules and the data of the game. It has no Tk. |
| view | The Tk code that draws the state of the core. |
| event | One item of `::events`: a change that the core gives to the view. |
