# tests

| Path | Runner | What it checks |
|---|---|---|
| `*.test` | `ztcl test` | The core: the physics, the hand levels, the generator, the save, the colors, and the rules of the core. |
| `tk/smoke.tcl` | `ztk --headless --exit-after-frames 2 tests/tk/smoke.tcl` | The view and the input, with no window. |
| `tk/save.tcl` | `ztk --headless --exit-after-frames 2 tests/tk/save.tcl` | The save of the host through `ztk::game save`, and the read of a save file of version 0.1.0. It works in a temporary folder. |
| `data/routes.txt` | the level tests | One route for each hand level: the level, the frames, and the moves. `tools/solve.tcl` writes it. |

A test of the core uses no Tk, no clock, and no random. A test leaves no file in git.
