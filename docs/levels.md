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

The tests replay a route through each hand level and check that it finishes the level. `tools/solve.tcl` finds the routes.

## The streets of the generator

The generator makes each street from a seed, so a seed gives the same street on each platform. Before it adds a piece, it runs the physics of the game over the piece and proves that a tap gets the hero past it. The tests walk each street with those taps.

<!-- streets -->
