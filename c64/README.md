# Lamplighter for the Commodore 64

This folder has a version of Lamplighter for the Commodore 64. The script `lamplighter.tcl` has the rules of the hand levels of the main game in the 6502 subset of Tcl. The C64 compiler of ztcl (`ztcl::c64`) compiles the script to 6502 machine code in a `.prg` file. The code runs on a C64 or in the VICE emulator, with no interpreter.

## The game

Night falls on a hill town, and you carry the last flame. Light each lamp of a street before the night comes.

- The 5 hand levels of the main game: Lantern Lane, Mill Steps, The Ford, Bell Tower, and Hilltop, with their 14 streets.
- Blocks, ledges, water, springs, boats that swing, and boards that break, from the data of `core/levels.tcl`.
- The physics of `core/play.tcl`: the speed-up and the slow-down of a walk, the high and the low jump, the jump buffer, and the coyote time.
- The night comes in 100 seconds, and each lamp pushes it back. The border and the sky go from dusk to black. The bar at the top right shows the light that is left.
- A fall into the water puts you back at the start of the street, and the night comes a little closer.
- When each lamp of a level is lit, the gate at the right of the last street opens. Walk through it to finish the level.
- The score: 10 for each lamp, and a bonus at the gate for the light that is left.
- Sound on the SID: a jump, a chime for a lamp, a splash, and a tune at the end of a level.

## Controls

| Input | What it does |
|---|---|
| Joystick in port 2, left and right | Walk |
| Joystick up or fire | Jump. Hold it for a high jump. |
| A and D | Walk |
| W or Space | Jump |
| Fire or Space | Start, and go on after the end of a level |

The KERNAL reads one key at a time. With the keys, a jump stops the walk. Use the joystick for a jump while you walk. In VICE, the menu Settings, Input devices, Joystick maps the keys of the host to the joystick in port 2.

## Build

Get ztcl 1.0.0-beta.26 or later: the first release with `ztcl::board::peek` and `ztcl::board::poke`. The build uses only ztcl:

```sh
ztcl --allow file,channels,package --tclsh c64/build.tcl
```

The build writes `build/lamplighter.prg`. `-o FILE` writes another file. The `.prg` file is not in git.

| Command | What it does |
|---|---|
| `ztcl --allow file,channels,package --tclsh c64/build.tcl` | Builds `build/lamplighter.prg`. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -check ?FRAMES? ?LEVEL?` | Runs the game in the 6502 simulator of ztcl with a fixed input: the hero runs to the right and jumps at a wall. The game prints each lamp, street, and level. FRAMES is the most frames of a level, and LEVEL the first level. From level 1, the check fails when level 1 is not lit. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -demo` | Builds `build/lamplighter-demo.prg`, which plays by itself with the input of `-check`. |
| `ztcl --allow file,channels,package --tclsh c64/build.tcl -script FILE` | Writes the whole script of the subset, with the data. `ztcl c64 check FILE` checks it. |

`build.tcl` reads the levels of `core/levels.tcl` and changes them to lists of ints. It draws the sprites from the text art in the file. Then it puts the data in front of `lamplighter.tcl` and compiles the script.

## Run in VICE

Use `x64sc`, the C64 of VICE 3.x:

```sh
x64sc -autostart build/lamplighter.prg
```

On a C64, copy the file to a disk, then type `LOAD "LAMPLIGHTER",8` and `RUN`.

To take a picture with no window, for a test, run VICE on a virtual display. `-autostartprgmode 1` puts the file in the memory with no load from the disk drive. `-limitcycles` stops VICE after a count of cycles of the C64, about 1,000,000 a second.

```sh
Xvfb :97 -screen 0 1024x768x24 &
DISPLAY=:97 x64sc -default -sounddev dummy -autostartprgmode 1 \
    -autostart build/lamplighter.prg -limitcycles 6000000 -exitscreenshot title.png
DISPLAY=:97 x64sc -default -sounddev dummy -autostartprgmode 1 \
    -autostart build/lamplighter-demo.prg -limitcycles 14000000 -exitscreenshot street.png
```

The first picture shows the title. The second shows the second street of Lantern Lane, with its lamps lit and the gate open.

## Differences from the main game

- The street shows at 2/3 of its size, in the characters of the C64: 40 columns and 25 rows. A block, a ledge, a lamp, and the water are characters. The hero, the flame, and the boats are sprites. The edges of a part are on the grid of the characters, so a part can show up to 4 pixels from its place in the physics.
- The game has the hand levels only. It has no generator, no endless street, no picker, no stars, and no save.
- The game has no pause and no touch input.
- The game has no particles, no shake, and no music during a level.
- The physics uses ints in 1/16 of a pixel, so the speeds round to the nearest 1/16.
- The KERNAL clock gives the frames: 60 a second, as the main game. A frame of the physics uses from 11,000 to 15,000 cycles of the 6502 in the simulator, and a tick of the clock is about 16,400 cycles. A frame that uses more time than a tick makes the game slower, and the night comes later in seconds.

## Licenses

The code of this folder is part of Lamplighter and is under the [GNU AGPL 3.0 or later](../LICENSE), as the rest of the repository.

The lamplighter, the character, is not under the AGPL. Its name and its look are Copyright (C) 2026 Jeremy Collins, with all rights reserved, as the [README](../README.md#license) says.

The compiler is [ztcl](https://github.com/beetlebugorg/ztcl), under the BSD 2-Clause license. ztcl is a tool of the build and is not part of this repository. The `.prg` file has the code of the game and the routines of the runtime of ztcl::c64.
