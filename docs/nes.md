# NES

Lamplighter runs on the NES, from a cartridge of 128 KB. The game is the script `nes/lamplighter.tcl` in the 6502 subset of Tcl. The 6502 compiler of ztcl compiles it to machine code for the 2A03, with no interpreter. [nes/README.md](../nes/README.md) has the game, the look, the controls, and the build.

## The rules and the port

The rules of the game are in `game/rules.tcl`, the same file as the C64 version: the hero, the floors, the boats, the boards, the springs, the lamps, the night, the water, and the edges. `nes/build.tcl` puts the file in the script at the line `# @rules@` of `nes/lamplighter.tcl`. The NES file keeps the PPU, the APU, the pad, the NMI, the banks, and the procs that the rules call: `input`, `enter`, `boatOfs`, `crumbDraw`, `lampShow`, `hurtShow`, `sfxJump`, and `sfxHurt`. [docs/c64-tech.md](c64-tech.md) has the list of these procs.

- The check run (`nes/build.tcl -check`) gives the same events as before the split, and the shots of the simulator are the same to the pixel.
- The code is 24,130 bytes, 243 bytes more than the build before the split with the same compiler. The compiler changes of the same step save more than that: the build before the split with the compiler before them had 25,514 bytes.

## Build and run

```sh
ztcl --allow file,channels,package --tclsh nes/build.tcl
```

The build writes `build/lamplighter.nes`. Open it in an NES emulator, or put it on a flash cartridge. `nes/build.tcl -check` plays each level in the simulator of ztcl with a fixed input.

## The cartridge

The cartridge is UxROM (mapper 2): 128 KB of PRG ROM in 8 banks of 16 KB, and 8 KB of CHR RAM.

| Part | Where |
|---|---|
| The code | Bank 0 and the fixed bank 7, from $8000 |
| The small tables: the levels, the lamps, the floors, the texts, the palettes, and the tune | The top of the fixed bank, below $FF00 |
| The streets: the metatiles and the attributes | Bank 1 |
| The tiles | Bank 6. The start copies them to the CHR RAM. |
| The routines that change the bank | The fixed area at $FF00 |

The code reads a byte of a street with `ztcl::board::farpeek`. The routine of the fixed area selects bank 1, reads the byte, and selects bank 0 again.

## The frame

The game runs at 60 frames each second on an NTSC NES. A frame has 29,780 cycles of the CPU, and the vblank has about 2,270. The handler of the NMI copies the sprites with the OAM DMA, then the update list of the frame to the PPU, then sets the scroll. The game writes the update list in the frame before.

`nes/build.tcl -check` plays each level with a fixed input: the hero runs to the right and jumps at a wall. The simulator of ztcl counts the cycles from the start of each vblank to the end of the work of the frame, with the handler of the NMI.

| Level | Frames | Worst frame (cycles) | Late frames | Last write in the vblank (cycles) |
|---|---|---|---|---|
| 1 | 515 | 26,064 | 0 | 2,267 |
| 2 | 1,249 | 25,521 | 0 | 2,267 |
| 3 | 994 | 25,521 | 0 | 2,267 |
| 4 | 1,076 | 25,521 | 0 | 2,267 |
| 5 | 1,962 | 25,521 | 0 | 2,267 |

The fixed input lights level 1. In the other levels the night falls before the gate.

A slide is the most work: the column of tiles, 2 rows of attributes, and the wait of the handler of the NMI for the hit of sprite 0, about 6,000 cycles. The game writes the score with a digit array, with no divide in a frame of play.

## The techniques

### One street, one screen

A street is 16 columns of 13 metatiles of 16 by 16 pixels. A metatile is 4 tiles. Each level has its own set of metatiles, at most 255, and the tiles are shared by all the levels, at most 256.

### The slide between streets

The nametables have vertical mirroring, so the two nametables are side by side. At the edge of a street, the game draws one column of 26 tiles of the next street in each frame into the other nametable, with the attributes of the column, and moves the scroll by 8 pixels. After 32 frames the next street fills the screen.

### The bar at the top

The bar of text is in rows 0 to 3 of both nametables. Sprite 0 is a dot behind the last line of the bar. The handler of the NMI shows the bar at scroll 0, waits for the hit of sprite 0, and then sets the scroll of the street. So the bar stays still while the street slides.

### The night by palettes

The 6 stages of the night are 6 sets of palettes. The tiles do not change: a stage writes 32 bytes of palette in one vblank.

### The light of a lamp

The light of a lamp is palette 3: dark brown, orange, and yellow. A lit lamp sets the attributes of the areas of 16 by 16 pixels near it to palette 3, a few areas in each frame, so the light spreads. The glass of a lamp is gold when it is lit.

### Flames and water

The flames flicker by a change of a color of the palette every 4 frames, and the water glints by a change of two colors every 16 frames. Each change is 1 or 2 bytes in the update list.

### Sprites

The hero is 2 sprites of 8 by 16 pixels, and its flame is a third sprite. A boat is a row of 2 to 4 sprites. The sparks of a new lamp are 4 sprites. A line has at most 8 sprites: the hero, the flame, and a boat are at most 7 on one line.

### Sound

The APU plays the jump and the chime of a lamp on pulse 1, the hurt on the noise channel, and the tune on pulse 2 and the triangle. The tune is a waltz in D minor, new for this version.
