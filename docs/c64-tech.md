# The C64 version: the techniques and their cost

This page lists each technique of the C64 version of Lamplighter, with its cost in cycles of the 6502 and the measurement that keeps it. The game targets the NTSC C64: 263 lines of 65 cycles, 17,095 cycles in each frame of 60 a second. A frame of play must end before the next frame starts: a late frame is a fail.

## How the numbers come

- **The simulator.** `ztcl::c64::run` counts the cycles of each instruction. `-profile 1` gives the cycles of each proc and each routine of the runtime. The simulator has no VIC-II, so its counts leave out the bad lines, the sprites, and the raster interrupt.
- **VICE.** A build for the measurement starts timer A of CIA 2 as a free counter and reads its high byte after each wait for the frame and before the next wait. The difference is the time of the work of the frame in units of 256 cycles, with the interrupts and the bad lines. The build keeps the largest value of the frames of play of one street, and shows it in place of the score. A frame that changes the street, and a frame that writes the value on the screen, do not count.
- **The pictures.** The commands of the [README of the folder](https://github.com/beetlebugorg/lamplighter/blob/main/c64/README.md) take a picture of VICE with no window. The pictures of a build are in `build/shots/`: `title.png`, `level1.png` to `level5.png`, `night.png`, and `sheet.png` with all of them.

## The budget of a frame

The worst frame of play of each level, in a run of 60 seconds of the demo in VICE (`x64sc -ntsc`), against the 17,095 cycles of an NTSC frame:

| Level | Worst frame | Work of the schedule in the frame |
|---|---|---|
| 1 Lantern Lane | 10,500 | None: the physics and the drawing |
| 2 Mill Steps | 9,700 | The bar of the light |
| 3 The Ford | 13,600 | None: the physics and the drawing |
| 4 Bell Tower | 11,500 | None: the physics and the drawing |
| 5 Hilltop | 13,100 | The bar of the light |

A usual frame of play needs from 5,600 to 9,000 cycles. On PAL (`x64sc -pal`, 19,656 cycles in a frame) the worst frame is 17,400 cycles: a frame with two steps and a fall in the water. A frame with two steps does no work of the schedule.

## The frame

### The frame flag of the raster table

The last entry of the raster table, at line 250, writes 1 to the byte at $02. The loop of play waits for that byte, then writes 0 to it. The game runs at the 60 frames a second of NTSC, as the main game, with no clock of the KERNAL.

- Cost: 1 entry of the raster table, and a loop of 9 cycles while the game waits.
- Prior art: a flag that a raster interrupt sets is a usual way to sync a game to the frame.

### PAL at the same speed

At the start, the game reads the raster line above line 255. The last line of PAL is 311, so the low byte goes to 55; the last line of NTSC is 262, so it goes to 6. On PAL, the fifth frame has two steps of the physics and two ticks of the sound, so the game has the same speed in seconds. A PAL frame has 19,656 cycles, so the frame with two steps fits.

- Cost: a compare in each frame, and one step of the physics (about 5,000 cycles) in each fifth frame on PAL.
- Prior art: the test of the last raster line is a known way to tell PAL from NTSC.

### The timer of the CIA off

The game turns off the interrupt of timer A of CIA 1. The KERNAL does not read the keyboard or count the clock, and each frame gets back the time of that interrupt. The game reads the rows of the keyboard itself: A, D, W, and Space, and a jump while you walk works with the keys.

- Prior art: usual in games and demos of the C64.

### The jobs of the odd frames

The work that does not need each frame goes in its own frame. The even frames light 3 cells of the light of a new lamp. The odd frames have one job each: a job of an event first, then the stage of the night, the bar of the light, the stars, the waves, and the light on the hero. An event of the physics, such as a lamp or the water, gives jobs, and a frame with an event does no other work of the schedule:

| Job | Work |
|---|---|
| 1 | The color of the head of the lamp, and the start of its light |
| 2 | The halo sprite of the lamp |
| 4, 32 | The two columns of the gate |
| 8 | A message in row 2 |
| 16 | One row of the dither of a new stage of the night |

- Gain: the frame of the last lamp of a level went from 26,500 to 12,500 cycles in the simulator. The frame of a fall in the water went from 16,800 to 13,200.
- Prior art: work spread over frames is a usual technique of games.

### A raster table for each stage of the night

The build makes 6 raster tables, one for each stage of the night. A new stage gives the address of its table, and the loop of play starts it with `raster on` at the top of the next frame, before line 30, so no frame shows two tables. The fades between the streets change a table of their own.

- Gain: a new stage went from 7,300 cycles (a loop over the 11 bands) to 0. The tables use 366 bytes.
- Prior art: two display lists, with a switch at the top of the frame, are a known technique.

### The stars, the bar, and the gate in parts

- The stars take the color of a new stage 8 at a time, in the odd frames: 3,650 cycles in one frame before.
- The bar of the light pokes only the cells from its old end to its new end. A new color is a fill of the color RAM of its 15 cells: 5,340 cycles before, at the change of color.
- The score adds 10 with a carry along its 5 digits, with no divide and no print of the KERNAL. A message is a copy of a row of 40 screen codes.

## The raster interrupt

The game has 13 raster interrupts in each frame: line 30 for the top bar, 10 bands of the sky, line 235 for the ground, and line 250 for the flag of the frame.

The first handler took the interrupt two lines before the line of a write. It read the table through a pointer in the zero page, waited for the line before, waited 15 cycles more, and wrote. Each interrupt used about 250 cycles: 3,250 cycles in each frame.

The handler now works one interrupt ahead. Each interrupt loads the register and the value of the next writes into the operands of two `LDA #` and two `STA abs` at the top of the handler. The next interrupt comes one line before the line of its writes and writes at once, with no wait and no read of the table. The two writes fall in the right border of the line before and in the blank after it, before the bad line stops the 6502. When a line has one write, the second `STA` writes it again. The handler reads the table with `LDA abs,Y`, and the start puts the address of the table in those operands, so the handler saves no pointer of the zero page.

- Cost: about 165 cycles for each interrupt: 2,150 cycles in each frame, 1,100 less than before.
- Check: a test table that changes the border and the background on each of 10 lines, with a third write on one line. In VICE (`x64sc -ntsc`) the border changes at x = 369 or 377 of the 384 pixels of the line before, or in the blank after it. The background changes from the first pixel of the line, with no split in the line.
- A first try wrote the patched `LDA #` with the usual call of the assembler. The assembler took A for the value 0 after it and dropped a later `LDA #`. The patched instructions are now raw bytes.
- Prior art: a raster interrupt that loads its next value ahead, and code that changes its own operands, are both old techniques of the C64.

## The look

### Three tones for each material

The multicolor characters have 3 colors of their own: $D022 is dark grey for the shadow and the far hills, $D023 is black for the edges, and the color RAM gives the light of each cell. The light comes from the top left. The cobbles, the bricks, the ledges, and the boards have a lit top, a grey side, and a black edge.

- Cost: none in a frame.

### The light of a lamp

A lit lamp brightens the stone and the water near it, in yellow near the lamp and in red at the edge of the light. The build computes a table of 10 rows and 11 columns of the light: an ellipse, wider than high. A lamp that lights spreads its light over 40 frames, 3 cells in each even frame. A cell only gets brighter.

- Cost: about 1,300 cycles in an even frame for 40 frames after a lamp.
- Prior art: color writes from a table, spread over frames.

### The light on the hero

The cloak of the hero is cyan on a cell of yellow light, and light blue in the dark: a read of the color RAM under the feet in one odd frame of 8.

- Cost: about 200 cycles in one frame of 8.

## The compiler

Each change below is in `ztcl::c64`, with a test in the tests of ztcl.

| Change | Measured gain |
|---|---|
| Constant operands of ADC, SBC, AND, ORA, and EOR, and immediate compares | Level 3: 12,243 to 10,402 cycles in a frame. Code: 41,808 to 38,530 bytes. |
| A proc with no variables has no frame | Part of the line above |
| Two adds of one line share one stop of an overflow | 558 bytes |
| The globals with the most uses in the zero page at $39 to $72, a use in a loop counted 8 times | 659 bytes, and a cycle for each access |
| The globals start at 0, and a `set` of a constant writes the bytes with no copy in ACC | 1,556 bytes |
| A static frame for each proc that is not recursive: frames of procs that are not in one chain of calls share bytes | 3 % of the cycles of the check run |
| The value numbers of A and of the bytes that an LDA or an STA used: no LDA of a value that A holds, no STA of A to a byte that holds it, and no load of a variable that ACC holds | 2.3 % of the cycles, and 1,103 bytes |
| `min` and `max` with the operands of a binary operator: no push and no pop | 3.1 % of the cycles |
| The arguments of a call go into the static frame; a divide or a shift by 256 is a move of a byte | 2.4 % of the cycles |
| A constant condition has no test; a store of X or Y keeps the flags of A | 1.7 % of the cycles |
| A compare in a condition reads a constant, a global, or a variable of a static frame in place, with no copy to ACC or B | 10 % of the cycles: 11.58 to 10.43 million |
| `incr` and an add of a constant or a variable to a variable in the memory of the variable | 5 % of the cycles: 10.43 to 9.90 million |
| A multiply by a constant from 3 to 255 in a short routine | `12 * $q`: from about 800 to about 150 cycles |
| `fill` and `copy` count in the Y register | 13 cycles for each byte of a fill, 18 of a copy: from about 35 |

- Prior art: each of these is a known technique of compilers. KickC puts the variables of a function that is not recursive in fixed memory and shares the memory of functions that are not live at one time. cc65 has static locals and an optimizer that follows the contents of the registers. Local value numbering and the multiply by a constant as shifts and adds are in the books on compilers.

## The log of the tries

Each try, with its result. A try stays only with a gain that is real and stable.

| Try | Result |
|---|---|
| Constant operands and immediate compares | Kept: see the table of the compiler. |
| Inline procs of one expression | Dropped: the code got larger, and the frames got no faster. |
| A HUD that draws in a frame of its own | Dropped at first: no gain while the KERNAL printed the HUD. The digits of the score with no print replaced it. |
| 50 frames a second on PAL | Replaced: the target is the NTSC C64. The game now runs at 60 on NTSC, and PAL has two steps in each fifth frame. |
| The writes of the raster table in the border | Kept: no step at the right edge of a band. |
| The sprites in the RAM under the KERNAL, to free 1 KB at $C400 | Dropped: the `.prg` file loads in one block below $D000, so data above it needs a copy at the start. |
| The bar of the light with a divide in each call | Replaced: the bar moves one step with a compare, and at most one cell in a call. A step went from 2,340 to 1,550 cycles. |
| A loop of the bands with local variables | Dropped: 5,700 cycles for 11 bands. A table for each stage replaced it. |
| Static frames for procs that are not recursive | Kept: 3 %. |
| The value numbers of A and of the memory | Kept: 2.3 % and 1,103 bytes. A first version that followed only A gave 0.1 %. |
| A multiply by a constant as an inline chain of doubles and adds | Replaced by the short routine: the inline chain added 289 bytes for a small gain. |

No technique on this page is new. Each one has prior art in the public notes on the VIC-II, in KickC and cc65, or in the books on compilers.
