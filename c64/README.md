# Lamplighter for the Commodore 64

This folder has a version of Lamplighter for the Commodore 64. The script `lamplighter.tcl` has the rules of the hand levels of the main game in the 6502 subset of Tcl. The C64 compiler of ztcl (`ztcl::c64`) compiles the script to 6502 machine code in a `.prg` file. The code runs on a C64 or in the VICE emulator, with no interpreter.

## The game

Night falls on a hill town, and you carry the last flame. Light each lamp of a street before the night comes.

- The 5 hand levels of the main game: Lantern Lane, Mill Steps, The Ford, Bell Tower, and Hilltop, with their 14 streets.
- Blocks, ledges, water, springs, boats that swing, and boards that break, from the data of `core/levels.tcl`.
- The physics of `core/play.tcl`: the speed-up and the slow-down of a walk, the high and the low jump, the jump buffer, and the coyote time.
- The night comes in 100 seconds, and each lamp pushes it back. The bands of the sky go from dusk to black in 6 steps, and the stars come out. The bar at the top right shows the light that is left, to the pixel.
- A fall into the water puts you back at the start of the street, and the night comes a little closer.
- When each lamp of a level is lit, the gate at the right of the last street opens. Walk through it to finish the level.
- The score: 10 for each lamp, and a bonus at the gate for the light that is left.
- Sound on the SID: a jump, a chime for a lamp, a splash, and a tune at the end of a level.

## The look

- A character set of its own: a font for the text and multicolor tiles for the cobbles, the bricks, the ledges, the boards, the water, the springs, the gate, and the lamps. No character comes from the ROM of the C64.
- A raster interrupt changes the colors of the background on 15 lines of each frame. The bar at the top is black. The sky has 10 bands from dusk to the ground, with a row of dots between two bands, so the colors go from one to the next with no hard edge. Each stage of the night has a raster table of its own.
- The stone has three tones, with the light from the top left: the light of the cell, a grey shadow, and a black edge.
- A backdrop in two layers: far hills in grey and a town of black roofs with gold windows, and the glow of the sky on the top of each roof. Each street shows the layers at its own place, and the hills move less than the roofs from one street to the next.
- The water moves and has glints, and the flame flickers.
- The hero is a multicolor sprite in the style of the main game: a black hat, a face, a cloak, and a pole. It has a frame to stand, 4 frames of a walk, and a frame of a jump, to the left and to the right. The cloak is brighter in the light of a lamp.
- A lit lamp has a halo sprite behind it. Its light falls on the stone and the water near it, in yellow near the lamp and in red at the edge, and spreads over some frames.
- The title has a logo of characters in gold and orange with a shadow, the town at dusk, and a line of text that moves one pixel at a time with the fine scroll of the VIC-II.
- The screen fades to black and back between the streets and the levels.

## Controls

| Input | What it does |
|---|---|
| Joystick in port 2, left and right | Walk |
| Joystick up or fire | Jump. Hold it for a high jump. |
| A and D | Walk |
| W or Space | Jump |
| Fire or Space | Start, and go on after the end of a level |

The game reads the rows of the keyboard itself, so a jump while you walk works with the keys too. In VICE, the menu Settings, Input devices, Joystick maps the keys of the host to the joystick in port 2.

## Build

Get ztcl 1.0.0-beta.26 or later: the first release with `ztcl::board::peek`, `peekw`, `poke`, `copy`, `fill`, `data`, and `raster`. The build uses only ztcl:

```sh
ztcl --allow file,channels,package --tclsh c64/build.tcl
```

The build writes `build/lamplighter.prg`. `-o FILE` writes another file. The `.prg` file is not in git.

| Command | What it does |
|---|---|
| `ztcl --allow file,channels,package --tclsh c64/build.tcl` | Builds `build/lamplighter.prg`. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -check ?FRAMES? ?LEVEL?` | Runs the game in the 6502 simulator of ztcl with a fixed input: the hero runs to the right and jumps at a wall. The game prints each lamp, street, and level. FRAMES is the most frames of a level, and LEVEL the first level. From level 1, the check fails when level 1 is not lit. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -demo ?LEVEL? ?DARK?` | Builds `build/lamplighter-demoLEVEL.prg`, which plays by itself with the input of `-check` from LEVEL (1 to 5). DARK (0 to 5999) starts the night later, as `build/lamplighter-demoLEVEL-night.prg`. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -script FILE` | Writes the whole script of the subset, with the data. `ztcl c64 check FILE` checks it. |

`build.tcl` reads the levels of `core/levels.tcl` and changes them to tables of ints. It turns the text art of `art.tcl` into the bytes of the character set, the sprites, the backdrop, and the logo. The tables go in memory at the load with `ztcl::board::data`. Then it puts the data in front of `lamplighter.tcl` and compiles the script.

The memory of the C64:

| Address | What it has |
|---|---|
| $0801 to the tables | The code, the static RAM, and the stack. The program turns the BASIC ROM off. |
| The tables to $BFFF | The levels, the layers of the backdrop, the logo, the hulls of the boats, the colors of the night, and the raster tables. |
| $C000 | The screen. The VIC-II uses bank 3. |
| $C400 | The sprites: the hero, the flame, and the light of a lamp. |
| $C800 | The character set. |
| $E000 | The sprites of the boats, in the RAM under the KERNAL. |

## Run in VICE

Use `x64sc`, the C64 of VICE 3.x. The game is for the NTSC C64, and runs on a PAL C64 at the same speed:

```sh
x64sc -ntsc -autostart build/lamplighter.prg
```

On a C64, copy the file to a disk, then type `LOAD "LAMPLIGHTER",8` and `RUN`.

To take a picture with no window, for a test, run VICE on a virtual display. `-autostartprgmode 1` puts the file in the memory with no load from the disk drive. `-limitcycles` stops VICE after a count of cycles of the C64, about 1,000,000 a second.

```sh
Xvfb :97 -screen 0 1024x768x24 &
DISPLAY=:97 x64sc -default -ntsc -sounddev dummy -autostartprgmode 1 \
    -autostart build/lamplighter.prg -limitcycles 6000000 -exitscreenshot title.png
DISPLAY=:97 x64sc -default -ntsc -sounddev dummy -autostartprgmode 1 \
    -autostart build/lamplighter-demo1.prg -limitcycles 9000000 -exitscreenshot street.png
```

The first picture shows the title. The second shows the first street of Lantern Lane.

## Differences from the main game

- The street shows at 2/3 of its size, in the characters of the C64: 40 columns and 25 rows. A block, a ledge, a lamp, and the water are characters. The hero, the flame, the boats, and the light of the lamps are sprites. The edges of a part are on the grid of the characters, so a part can show up to 4 pixels from its place in the physics.
- A street shows all at once, as in the main game, so the screen does not scroll.
- The game has the hand levels only. It has no generator, no endless street, no picker, no stars, and no save.
- The game has no pause and no touch input.
- The game has no particles, no shake, and no music during a level.
- The physics uses ints in 1/32 of a pixel of the screen, so the speeds round to the nearest 1/32.
- The game runs at the 60 frames a second of the NTSC C64, as the main game: line 250 of the raster sets a flag, and each frame waits for it. A frame has 17,095 cycles. A usual frame of play needs from 7,000 to 12,000, and the worst frame of each level fits in the frame. A PAL C64 shows 50 frames a second: there, each fifth frame has two steps, so the game has the same speed. [The techniques](../docs/c64-tech.md) has the cost of each part of a frame.

## Licenses

The code of this folder is part of Lamplighter and is under the [GNU AGPL 3.0 or later](../LICENSE), as the rest of the repository.

The lamplighter, the character, is not under the AGPL. Its name and its look are Copyright (C) 2026 Jeremy Collins, with all rights reserved, as the [README](../README.md#license) says.

The compiler is [ztcl](https://github.com/beetlebugorg/ztcl), under the BSD 2-Clause license. ztcl is a tool of the build and is not part of this repository. The `.prg` file has the code of the game and the routines of the runtime of ztcl::c64.
