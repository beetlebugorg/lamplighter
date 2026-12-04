# Levels

![The picker of the streets](images/picker.png)

## The levels made by hand

| # | Level | Streets | Parts |
|---|---|---|---|
| 1 | Lantern Lane | Gatehouse, Bakery | Blocks and a step up. |
| 2 | Mill Steps | Millrace, Mill, Granary | Water, ledges, and a spring. |
| 3 | The Ford | Bank, Shallows, Far Bank | Boats over the water. |
| 4 | Bell Tower | Square, Stairwell, Belfry | Boards that break, and a high climb. |
| 5 | Hilltop | Orchard, Ridge, Summit | Each part of the levels before it. |
| 6 | Rooftops | Chimneys, Gutters, Weathervane | Roofs at many heights, and gutters over the water. |
| 7 | The Canal | Lock, Towpath, Footbridge | A boat, a spring to a ledge, and a bridge of boards. |
| 8 | Market Square | Stalls, Fountain, Clock | Awnings, a spring to a high lamp, and a climb. |
| 9 | Old Wall | Gate Arch, Rampart, Watchtower | A board under an arch, a moat, and a spring to a ledge. |
| 10 | Lantern Hill | Path, Terraces, Crown | Steps, a boat and a board over the water, and the crown of the hill. |

Each level is a file of `levels/`. A file is a list of `street NAME {PART LIST ...}`, with the parts blocks, ledges, lamps, springs, boats, crumbles (boards), water, winds, tiles, lifts, and bridges (drawbridges). The core checks each part when the game reads the file, and a fault gives the file and the line.

The tests replay a route through each hand level and check that it finishes the level. `tools/solve.tcl` finds the routes.

## The streets of the generator

The generator makes each street from a seed, so a seed gives the same street on each platform. Before it adds a piece, it runs the physics of the game over the piece and proves that a tap gets the hero past it. The tests walk each street with those taps.

<!-- streets -->
