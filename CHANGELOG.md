# Changelog

## 0.2.0 (unreleased)

- **Best times (#7):** the bar shows the time in tenths and the best time of the level. **Best times** on the title lists each lit entry with its time and stars, and the sum of the hand levels.
- **Oil and goals (#6):** 2 drops of oil in each street of a hand level. Each level has a goal, each drop of oil or the gate before a time, and gives a star for the gate, the goal, and all the oil. The save keeps the most oil of a run and the goals met.
- **Hazards (#5):** wind, falling roof tiles with a shadow first, lifts on a rope, and drawbridges, each a function of the frame count. Rooftops, The Canal, Market Square, Old Wall, and Lantern Hill have them, with new routes.
- **Level files and 5 new levels (#4):** each hand level is a file of `levels/`, which the core checks part by part, with the file and the line in an error. Rooftops, The Canal, Market Square, Old Wall, and Lantern Hill are new. `tools/solve.tcl` found a route for each, and the tests replay the 10 routes.
- **Save and continue (#3):** the save goes through `ztk::game save` in the data folder of the app, and the play page keeps it in the local storage of the browser. Continue goes to the entry that the player started last, when it is open and not done. A save of 0.1.0 is read and moved, and a save of an unknown version or a bad save gives a new game.
- **Title and pause (#2):** the title is a menu of Continue, All streets, Endless street, and Quit on a desktop. Escape, Enter, or the mark "II" pauses a level or a run, and the pause has Resume, Restart, and Title. A window that goes to the background pauses the game.

## 0.1.0 (unreleased)

- **The move from ztk:** the game of `docs/toys/lamplighter.tcl` of ztk, split into the core (`core/`), the view (`ui/`), and `main.tcl`, with the same play. The core has no Tk and gives the view its changes as events.
- **Tests:** 64 tests of the core with `ztcl test` (the physics, the hand levels, the generator, the save, the colors, and the rules of the core), and a headless test of the view with ztk.
- **Routes:** `tools/solve.tcl` finds a route for each hand level, and the tests replay each route to the gate.
- **The docs site:** the pages, the captures, and the play page with the web build, built by the workflow `pages.yml`.
- **Releases:** the workflow `release.yml` makes the files for Linux, macOS, Windows, Android, and the web.
- **License:** GNU AGPL 3.0 or later.
