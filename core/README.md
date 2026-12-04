# core

The rules and the data of the game. The core has no Tk, reads no clock, opens no file, and uses no random but the seeded generator `rnd`. `ztcl test` covers it with no window.

| File | What it has |
|---|---|
| `load.tcl` | Sources the other files in order. |
| `levels.tcl` | The check of a level file (`parseLevel`), the streets of the generator, and the facts of each entry. |
| `color.tcl` | The palette, the color math, and the themes with their rules of contrast. |
| `progress.tcl` | The best times, the stars, the open entries, and the save format. |
| `hazards.tcl` | Wind, falling tiles, lifts, and drawbridges: each one a function of the frame count. |
| `play.tcl` | The state, one frame of a hand level (`step`), the collisions, the lamps, and the events. |
| `run.tcl` | The physics of a run, the generator with its proof of each piece, and one frame of a run (`runStep`). |
| `route.tcl` | The moves of a route and its replay. |

The view reads `::events` after each call into the core. The head of `play.tcl` and of `run.tcl` lists the kinds of event.
