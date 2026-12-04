# Changelog

## 0.1.0 (unreleased)

- **The move from ztk:** the game of `docs/toys/lamplighter.tcl` of ztk, split into the core (`core/`), the view (`ui/`), and `main.tcl`, with the same play. The core has no Tk and gives the view its changes as events.
- **Tests:** 64 tests of the core with `ztcl test` (the physics, the hand levels, the generator, the save, the colors, and the rules of the core), and a headless test of the view with ztk.
- **Routes:** `tools/solve.tcl` finds a route for each hand level, and the tests replay each route to the gate.
- **The docs site:** the pages, the captures, and the play page with the web build, built by the workflow `pages.yml`.
- **Releases:** the workflow `release.yml` makes the files for Linux, macOS, Windows, Android, and the web.
- **License:** GNU AGPL 3.0 or later.
