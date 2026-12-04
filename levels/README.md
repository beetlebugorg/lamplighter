# levels

One file for each hand level, in the order of `files` in `load.tcl`. A file calls `level NAME BODY`. The body is a list of `street NAME {PART LIST ...}`:

| Part | Each item |
|---|---|
| `blocks` | `{x0 top x1}`: solid ground from the top to the floor. |
| `ledges` | `{x0 y x1}`: a floor that the hero jumps up through. |
| `lamps` | `{x y}` |
| `springs` | `{x y}`, with y on a floor. |
| `boats` | `{x0 y x1 dx frames}`: a floor that swings by dx in the given frames. |
| `crumbles` | `{x0 y x1}`: a board that breaks 40 frames after a step. |
| `water` | `{x0 x1}` |

A street is 472 by 232. A level has 1 to 3 streets, and the gate is at the right of the last one. `parseLevel` of `core/levels.tcl` checks each part. A new level gets a route from `tools/solve.tcl` in `tests/data/routes.txt`.
