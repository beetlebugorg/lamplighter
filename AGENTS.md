# Rules of the work

Lamplighter is a platform game in Tcl and Tk. It runs on ztk on Linux, macOS, Windows, Android, iOS, and the web. The rules of the game are in `core/` and have tests with no window. The view is in `ui/`, and the hand levels are in `levels/`.

Read [WRITING.md](WRITING.md) before you write comments, commits, or PRs. Read [PROCESS.md](PROCESS.md) for the work model.

## Commands

Use ztcl and ztk 1.0.0-beta.8 or later. `tools/get-tools.sh` downloads them and checks their SHA256SUMS.

| Command | What it does |
|---|---|
| `ztcl test` | Runs the tests of `tests/*.test`: the physics, the levels, the generator, the save, the colors, and the rules of the core. |
| `ztk --headless --exit-after-frames 2 tests/tk/smoke.tcl` | Plays the view and the input with no window. |
| `ztk --headless --exit-after-frames 2 tests/tk/save.tcl` | Checks the save of the host in a temporary folder. |
| `ztk main.tcl` | Starts the game. |
| `ztcl --allow file,channels --tclsh tools/solve.tcl ?LEVEL ...?` | Finds a route for each hand level. Its output goes in `tests/data/routes.txt`. |
| `tools/shots.sh OUT` | Makes the captures of the docs. |
| `ztcl --allow file,channels --tclsh tools/site.tcl OUT` | Builds the docs site. |

## Rules

1. Run `ztcl test` and the headless view test before each commit. The tests must pass.
2. `core/` calls no Tk command, reads no clock, opens no file, and uses no random but the seeded `rnd`. `tests/rules.test` checks it. A change that the view must show goes into `::events`.
3. The same seed and the same inputs give the same frames. A test runs a function that must be stable twice.
4. Each hand level is a file of `levels/` in the list of `levels/load.tcl`. Each hand level has a route in `tests/data/routes.txt` that finishes it. A new or changed level gets a new route from `tools/solve.tcl`.
5. Each source file starts with a comment that explains what it does, the copyright line `Copyright (C) 2026 Jeremy Collins`, and `SPDX-License-Identifier: AGPL-3.0-or-later`.
6. No binary file and no generated file goes into git. The captures, the web build, and the bundles come from a build.
7. Add no dependency. ztcl and ztk are the only tools.
8. Copy no code, art, level, or name from another game. The art comes from code.
9. ztcl and ztk do not accept code under a copyleft license. Move no code from this repository into ztcl or ztk. The one-file version of the game in ztk (`docs/toys/lamplighter.tcl`) stays there under its own license, and the two versions change apart from each other.
10. The project accepts no code from outside. Changes come from the work of the project only.

## Commits and merges

- Follow the commit rules in WRITING.md.
- Add no attribution lines, co-author lines, or session links.
- One pull request for each issue. The owner reviews and merges by rebase.
