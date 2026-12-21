# Changelog

## Unreleased

- **The C64 street in multicolor characters:** the play field has multicolor characters with colors for each band of the street, set by a raster interrupt with the KERNAL off. The lamps and the layers of the street are easy to see. The hills and the town of the title are in characters.
- **The street slides in:** at the edge of a screen, the next street slides in from the side, one column every 2 frames.
- **A version for the NES:** the folder `nes/` builds `build/lamplighter.nes` with `ztcl::nes`, with the same 5 levels.
- **One set of rules:** `game/rules.tcl` has the rules of the game once, for the C64 and the NES. Each version keeps only its own video, sound, and input.
- **Keys and music on the C64:** the arrow keys move the hero, and the SID plays music.

## 0.2.0 (2026-12-20)

- **The Commodore 64 version:** the folder `c64/` has the 5 hand levels in the 6502 subset of ztcl, with the physics of the core, the night, a score, and the sound of the SID. `c64/build.tcl` reads `core/levels.tcl` and compiles a `.prg` file with `ztcl::c64`. The game runs at 60 frames a second on the NTSC C64, and at the same speed on a PAL C64, with no late frame of play. It has stone in three tones, the light of the lamps on the stone and the water, a hero in the style of the main game, and a raster table for each stage of the night. The file runs in VICE (`x64sc -ntsc`) and on a C64. Each release has the file `lamplighter-c64.prg`. The docs site has the pages Commodore 64 and C64 techniques.
- **The top bar of the docs site:** the top bar of the beetlebug site kit of Flight Manual 1.0.0-alpha.3, with the search field at the center, the links Docs and Play in a sub-bar under it, and the GitHub mark. `docs/style/kit/` has a copy of the kit of Flight Manual. The workflow pins the action of release `v1.0.0-alpha.3`.
- **Title and pause (#2):** the title is a menu of Continue, All streets, Endless street, and Quit on a desktop. Escape, Enter, or the mark "II" pauses a level or a run, and the pause has Resume, Restart, and Title. A window that goes to the background pauses the game.
- **The docs site on Flight Manual:** Flight Manual builds the site from `site.fm`, in place of `tools/site.tcl`. Each page keeps its URL, and each old anchor of a heading stays. The site has the search panel of Flight Manual, with the filters `in:Play` and `in:Source`, completion, and the search by meaning. The plugin `docs/site/fm.tcl` writes the table of the streets from `core/levels.tcl`. The play page and its web build stay at `play/`.
- **The header of the site:** each page of the docs site and the play page have the header of the beetlebug site kit, with the menu of the projects and the theme button. `docs/site/kit/` has a copy of the kit. The colors of the site are the night of the game in dark and a dusk in light.

## 0.1.0 (unreleased)

- **The move from ztk:** the game of `docs/toys/lamplighter.tcl` of ztk, split into the core (`core/`), the view (`ui/`), and `main.tcl`, with the same play. The core has no Tk and gives the view its changes as events.
- **Tests:** 64 tests of the core with `ztcl test` (the physics, the hand levels, the generator, the save, the colors, and the rules of the core), and a headless test of the view with ztk.
- **Routes:** `tools/solve.tcl` finds a route for each hand level, and the tests replay each route to the gate.
- **The docs site:** the pages, the captures, and the play page with the web build, built by the workflow `pages.yml`.
- **Releases:** the workflow `release.yml` makes the files for Linux, macOS, Windows, Android, and the web.
- **License:** GNU AGPL 3.0 or later.
