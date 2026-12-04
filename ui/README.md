# ui

The view of the game in Tk, for ztk. It draws the state of the core and reads the input.

| File | What it has |
|---|---|
| `view.tcl` | The notebook of streets, the canvas paint, the sky, the hero, the particles, the title, the picker, the pause, and the frame timer (`tick`). |
| `input.tcl` | The buttons of the game (`input`), the taps, and the keys. |
| `host.tcl` | The save through `ztk::game save`, the touch screen, and the fit of the game to a phone screen. |

The particles and the shake use `rand()`. They change no state of the core.
