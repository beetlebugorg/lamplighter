# Lamplighter for the NES

This folder has a version of Lamplighter for the NES. The rules of the hand levels of the main game are in `../game/rules.tcl`, in the 6502 subset of Tcl, the same file for the C64 and the NES. The script `lamplighter.tcl` has the NES part: the screen, the sound, the input, and the interrupts. The build puts the rules in the script. The 6502 compiler of ztcl (`ztcl::c64`, with the board `nes`) compiles the script to machine code for the 2A03 in a `.nes` file. The code runs on an NES or in an NES emulator, with no interpreter.

## The game

Night falls on a hill town, and you carry the last flame. Light each lamp of a street before the night comes.

- The 5 hand levels of the main game, with their 14 streets, from the data of `core/levels.tcl`: blocks, ledges, water, springs, boats that swing, and boards that break.
- The physics of the C64 version, in the same units: the speed-up and the slow-down of a walk, the high and the low jump, the jump buffer, and the coyote time.
- The night comes in 100 seconds, and each lamp pushes it back. The bar at the top right shows the light that is left.
- When each lamp of a level is lit, the gate at the right of the last street opens. Walk through it to finish the level.
- The score: 10 for each lamp, and a bonus at the gate for the light that is left.
- Sound on the APU: a jump, a chime for a lamp, a hurt, and a short waltz in D minor on the title and at the end of a level. The tune is new for this version.

## The look

- One street fills one screen. The street slides to the next street with the hardware scroll: 8 pixels in each frame, for 32 frames. In each frame of the slide, one column of tiles of the next street goes into the other nametable.
- The bar of text at the top stays still while the street slides: the handler of the NMI waits for the hit of sprite 0 and then sets the scroll.
- The sky is three bands of color, with stars. The 6 stages of the night change only the palettes: the sky goes from dusk to black, and the stars come out.
- Bricks in the cold color of the moon. A lit lamp has a gold glass with an orange flame, and its light turns the stone and the water near it to the colors of the flame. The light spreads over some frames.
- The flames flicker, and the water glints: both are a change of a color of the palette, with no change of a tile.
- The hero is two sprites of 8 by 16 pixels, with the cloak, the face, the hat, and the pole of the main game, and a flame sprite on the pole. Each boat is a row of sprites. A new lamp sends 4 sparks out.
- The title has the logo on the hills and the town at dusk.

## Controls

| Input | What it does |
|---|---|
| D-pad left and right | Walk |
| A, B, or up | Jump. Hold it for a high jump. |
| Start | Start, and go on after the end of a level |

## Build and run

The build needs a `ztcl` program with the board `nes-uxrom` of `ztcl::c64`.

```sh
ztcl --allow file,channels,package --tclsh nes/build.tcl
```

The build writes `build/lamplighter.nes`. Open it in an NES emulator, or put it on a flash cartridge.

| Option | What it does |
|---|---|
| `-o FILE` | Writes the cartridge to FILE. |
| `-check ?FRAMES? ?LEVEL?` | Plays each level in the simulator of ztcl with a fixed input, and prints the cost of the worst frame. The check fails when level 1 does not end at its gate, or when a level has a late frame or a write to the PPU while it draws. |
| `-shots ?LEVEL?` | Writes pictures of frames of a level to `build/shots/`. |
| `-demo ?LEVEL?` | Writes `build/lamplighter-demo.nes`, which plays a level with the fixed input. |
| `-script FILE` | Writes the script with its data, as the compiler gets it. |
| `-tiles` | Prints the count of the tiles and the size of the data. |

## The cartridge

UxROM (mapper 2): 128 KB of PRG ROM in 8 banks of 16 KB, and 8 KB of CHR RAM, with vertical mirroring. The code and the small tables are in bank 0 and the fixed bank 7. The streets are in bank 1, and the tiles in bank 6: the start copies the tiles to the CHR RAM, with the tiles of the streets and the bar at $0000 and the sprites and the title at $1000.

[docs/nes.md](../docs/nes.md) has the techniques and the numbers.
