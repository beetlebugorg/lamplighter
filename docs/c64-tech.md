# The C64 version: the techniques and their cost

This page lists each technique of the C64 version of Lamplighter, with its cost in cycles of the 6502 and the measurement that keeps it. The game targets the NTSC C64: 263 lines of 65 cycles, 17,095 cycles in each frame of 60 a second. A frame of play must end before the next frame starts: a late frame is a fail.

## How the numbers come

- **The simulator.** `ztcl::c64::run` counts the cycles of each instruction. `-profile 1` gives the cycles of each proc and each routine of the runtime. The simulator has no VIC-II, so its counts leave out the bad lines, the sprites, and the raster interrupt.
- **VICE.** A build for the measurement starts timer A of CIA 2 as a free counter and reads its high byte after each wait for the frame and before the next wait. The difference is the time of the work of the frame in units of 256 cycles, with the interrupts and the bad lines. The build keeps the largest value of the frames of play of one street, and shows it in place of the score. A frame that changes the street, and a frame that writes the value on the screen, do not count.
- **The pictures.** The commands of the [README of the folder](https://github.com/beetlebugorg/lamplighter/blob/main/c64/README.md) take a picture of VICE with no window. The pictures of a build are in `build/shots/`: `title.png`, `level1.png` to `level5.png`, `night.png`, and `sheet.png` with all of them.

## The budget of a frame

The worst frame of play of each level, in a run of 60 seconds of the demo in VICE (`x64sc -ntsc`), against the 17,095 cycles of an NTSC frame. The build `c64/build.tcl -time LEVEL DARK OUT` makes the demo with the meter of the CIA timer, and shows the worst frame in units of 256 cycles in place of the score:

| Level | Worst frame | Work of the schedule in the frame |
|---|---|---|
| 1 Lantern Lane | 13,600 to 13,800 | A new stage of the night: the table of its colors |
| 2 Mill Steps | 13,600 to 13,800 | A new stage of the night |
| 3 The Ford | 16,600 to 16,900 | A new stage of the night |
| 4 Bell Tower | 15,100 to 15,400 | A new stage of the night |
| 5 Hilltop | 14,600 to 14,800 | The light of a lamp: 3 cells |

The bitmap costs no cycles in a usual frame, but the sky has more raster lines, and its jobs change more cells than the old character set. On PAL (`x64sc -pal`, 19,656 cycles in a frame) the frame with two steps of the physics is the largest: 20,700 cycles on level 3, so one frame in some seconds is late on PAL. Level 5 needs 12,800 to 13,100 cycles on PAL. The numbers of NTSC come from a build with one more raster line than the last build.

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

The game has 16 raster interrupts in each frame: line 30 for the text of the top bar, line 75 for the bitmap and the color of row 3, one line for each row of the sky from row 4 to row 16, and line 250 for the flag of the frame.

The first handler took the interrupt two lines before the line of a write. It read the table through a pointer in the zero page, waited for the line before, waited 15 cycles more, and wrote. Each interrupt used about 250 cycles: 3,250 cycles in each frame.

The handler now works one interrupt ahead. Each interrupt loads the register and the value of the next writes into the operands of two `LDA #` and two `STA abs` at the top of the handler. The next interrupt comes one line before the line of its writes and writes at once, with no wait and no read of the table. The two writes fall in the right border of the line before and in the blank after it, before the bad line stops the 6502. When a line has one write, the second `STA` writes it again. The handler reads the table with `LDA abs,Y`, and the start puts the address of the table in those operands, so the handler saves no pointer of the zero page.

- Cost: about 165 cycles for each interrupt: 2,150 cycles in each frame, 1,100 less than before.
- Check: a test table that changes the border and the background on each of 10 lines, with a third write on one line. In VICE (`x64sc -ntsc`) the border changes at x = 369 or 377 of the 384 pixels of the line before, or in the blank after it. The background changes from the first pixel of the line, with no split in the line.
- A first try wrote the patched `LDA #` with the usual call of the assembler. The assembler took A for the value 0 after it and dropped a later `LDA #`. The patched instructions are now raw bytes.
- Prior art: a raster interrupt that loads its next value ahead, and code that changes its own operands, are both old techniques of the C64.

## The look

### Multicolor characters with the colors of each band

Release r8 (branch `c64-r8`) shows rows 3 to 24 in multicolor characters, not in the bitmap. A change of a cell is 2 writes, and the slide of a street moves the codes, not the pixels. The font stays at $E000 for rows 0 to 2 ($D018 = $18). The characters of the street are at $E800: line 75 writes $D018 = $1A. The start of play copies the characters to $E800 from the tables.

A multicolor character has the background, $D022, $D023, and its color RAM. The color RAM holds 0 to 7 only: bit 3 turns on multicolor for the cell. A cell with bit 3 off is hires, and its one color is also 0 to 7. So light grey, orange, brown, light blue, and light red can only come from the 3 shared registers. The raster table sets them for each band of rows:

- The sky, rows 3 to 11: the background and $D022 are the 2 colors of the dither of the row. Step i of the ramp of the stage is in $D022 when i is even, else in the background. A star is the color RAM: white. $D023 is mid grey for the tiles.
- The hills, rows 12 to 14: the sky as the background, light red in $D022, mid grey in $D023. The blue and the purple of the hills are the color RAM. Rows 15 and 16 have the colors of the town.
- The town, rows 15 to 21: blue, mid grey in $D022, and black in $D023. The windows are yellow and the roofs red in the color RAM.
- The street, rows 22 to 24: the water blue (the glints change it), dark grey, and mid grey. The top of the cobbles is white in the color RAM; the light of a lamp turns it red, then yellow. The top of the water is cyan in the color RAM.

The VIC-II shows a sprite in front of the background and $D022, and behind $D023 and the color RAM. So the black of the houses is in $D023, a post is only the color RAM, and a lamp has no $D022: the halo stays behind them. The sky uses only the background and $D022, so a halo, the moth, and the hero stay in front of the sky.

A tile has 3 characters: in the town, in the street, and high (rows 3 to 14: mid grey in $D023 and the color RAM). The table vmap gives the character of each code in each band; blitCell and over read it. A tile with no high character (only a post, a lamp, a ledge, and a board go high) uses its town character. The build fits each code of the bitmap to the colors of its band: each color goes to the nearest of the values, with the brightness first. The characters after the last tile are a pool: a post or a bar of the gate over the backdrop takes a character of the pool, which the game makes from the 2 characters. The stars are only in rows 3 to 10, so the sky has 8 codes of stars, not 20.

A raster interrupt costs about 250 cycles. The scheduler of the table (`chars.tcl`) puts each write on any line from the row after the last row that shows the old color to the row that shows the new one, and puts the writes on as few lines as it can. Line 250 sets the text of rows 0 to 2 for the next frame and the shared colors of row 3, so line 30 has no interrupt. The table of stage 0 has 8 lines, r7 had 7. Each stage keeps its table less line 75 in the tables, so a new stage is one copy of about 70 bytes.

- Cost: a new stage changes the cells only when the stars come out. A gate job does a third of a cell: the backdrop, or half of the bars.
- The raster interrupt runs with the KERNAL ROM off: the compiler puts the handler in the vector at $FFFE, and the handler does the first reads of the table in the time that the KERNAL used. Before that, the meter gave NTSC 62, 47, 58, 53, 61.
- Meter (VICE x64sc, units of 256 cycles, levels 1 to 5): NTSC 48, 42, 54, 49, 54; PAL 49, 50, 65, 45, 57. The compiler size pass cut the work of a frame too. Before it: NTSC 54, 46, 56, 52, 58; PAL 52, 53, 71, 49, 60. The budget is 66.8 on NTSC and 76.8 on PAL. r7 on the same meter: NTSC 60, 46, 59, 54, 58; PAL 74, 45, 68, 47, 58.
- The compiler puts the software stack in the free RAM at $0334 to $07FF when 320 bytes are left there after the arrays and the frames. That gave the 320 bytes for the characters of the bands.
- Not possible in this mode: orange frames of the windows, light grey posts, and a light blue top of the water. Each needs a fourth shared color in a band that has 3. The light of a lamp shows only in the color RAM, so a white step looks like an unlit cobble: the steps are red, yellow, yellow.

### The slide from street to street

The new street comes in from the side in 40 steps, one column in each step. The rows of the street (17 to 24) move in each step, and the hills (rows 12 to 16) move 8 columns in all, one row in each step: the far layer goes at a fifth of the speed. Play stops during the slide, and the hero sprite moves with the street. The halos and the tiles of rows 3 to 16 go off at the start and come back at the end.

- The buffers are in the RAM under the KERNAL, at $F000 to $FEDF: the new street (screen and color RAM), the street rows, and the hills. The raster interrupt runs with the KERNAL off, so the game reads this RAM.
- A buffer of 9 rows of 40 bytes holds the street rows. Before each step, each row gets one column of the new street at its end or its start. Then the 40 bytes from row r at the offset of the step are row r of the screen. So one `copy` of 320 bytes moves the screen codes, and one more moves the color RAM.
- Each street uses half of the pool of characters, so the characters of the old street stay right during the slide.
- A step takes 2 frames: 80 frames in all, 1.3 s on NTSC and 1.6 s on PAL. The first frame moves the hero and copies the rows from the top down, before the beam gets to them. The second frame moves a row of the hills and writes the next column to the buffers. The music plays in each frame.
- Cost (VICE x64sc meter, units of 256 cycles): the first frame of a step is 54 on NTSC and 54 on PAL. One step in one frame took 86: the 2 copies of 320 bytes are 40 of it, at about 12 cycles a byte of CPU time, and the VIC and the raster interrupt take about a fifth of the frame.

### A multicolor bitmap under a text bar (r7)

Rows 0 to 2 are text, and rows 3 to 24 are a multicolor bitmap. $D018 is $18 in both modes: the screen at $C400, and the characters and the bitmap at $E000. So the change of mode at line 75 is one write of $D011. The font is the first 800 bytes of the bitmap, under the rows of text. Each cell of the bitmap has 3 colors of its own and the background, in place of 1 color and 3 shared colors in a multicolor character set.

The game keeps the code of each cell in a "virtual screen" at $C000 that the VIC-II does not read. A code is 8 bytes of a pattern, a byte of the screen, and a color, from tables that the build makes. A change of a cell copies the 8 bytes to the bitmap and writes the 2 colors. The bitmap is under the KERNAL, so the CPU reads the codes, not the bitmap.

- Cost: none in a usual frame. 8 bytes of a copy and 2 writes for each cell that changes: about 300 cycles. A street draws all 880 cells of the bitmap while the screen is off.
- Pictures: `shots/r2-before-after.png` in the tree of ztcl: the character set on the left, the bitmap on the right.
- Prior art: the bitmap under a text bar with a split of $D011, and a table of cells in place of a read of the bitmap, are both known techniques of the C64.

### Clean bands of color in the sky

The sky is a ramp of colors for each stage of the night. Each row of the sky has a place on the ramp at its top and at its foot. Each line of a row has one color: the background of the row, then the color of the screen, then the color RAM. So the sky changes color in clean steps from line to line, with no dither. The rows from row 12 down have one color each, the background, so the roofs and the hills show the sky around their edges with no seam. The stars are the fourth color of the cells of the top rows: grey and then white as the night falls.

- Cost: 1 raster interrupt for each change of the background from row to row, about 165 cycles each: 3 or 4 in a frame. A row with the color of the row above it has no entry in the raster table. A new stage writes its table in its own frame, then changes the colors of the cells of the rows, a quarter of a row in each odd frame.
- Pictures: `shots/r2-level1.png` (dusk), `shots/r2-level3.png`, `shots/r2-night.png` (the last stage).
- Prior art: raster bars of color and a split of colors inside a cell are known techniques.

### A backdrop with a rim of light

The far ridge is purple with a rim of light red where the low sun lights it, and darker at its foot. The near ridge is blue, and the town stands on its foot: the background of the rows under the near ridge is the same blue, so a gap between two houses shows the hill and not the sky. The houses are black, with a warm rim on the roofs, lit windows in gold with an orange frame, and some dark windows. The build cuts the pictures into cells and puts each color in the slot of the cell with the nearest color.

- Cost: none in a frame. 155 codes of the 256.
- Pictures: `shots/r2-level3.png`.

### Bricks and cobbles across two cells

A brick is 8 wide pixels: 2 cells. Each solid tile has 2 codes, one for the even columns and one for the odd columns, and the rows of bricks are offset by half a brick. Each tile has 4 steps of light, each with its own 3 colors: the moon in blue, then red, orange, and yellow near a lamp.

- Cost: none in a frame. A street fills each row with the first code, then writes the second code in each odd column.
- Pictures: `shots/r2-before-after.png`.

### The halo

The halo of a lamp is a solid gold disc in an expanded sprite. The halo is behind the bitmap: it shows only on the background and on the color of the screen. Three lamps of a street can have a halo at a time.

- Cost: none in a frame.

### The light of a lamp

A lit lamp brightens the stone and the water near it, in yellow near the lamp and in red at the edge of the light. The build computes a table of 10 rows and 11 columns of the light: an ellipse, wider than high. A lamp that lights spreads its light over 40 frames, 3 cells in each even frame. A cell only gets brighter.

- Cost: about 1,300 cycles in an even frame for 40 frames after a lamp.
- Prior art: color writes from a table, spread over frames.
- In the bitmap, the step of light of a cell comes from a read of its color RAM through a table: a cell only gets brighter.

### Glints on the water and the light of the lamps on it

The raster table has an entry at line 235 for the background of the water rows. The gaps between the waves show that color, and in each fourth frame it goes from blue to light blue and cyan, so the water twinkles. Under a lamp that has a halo, 2 cells of the water flicker between yellow and white with the flame. A new halo flashes white for 6 frames, then goes to gold, and the flame goes from orange to gold and light red.

- Cost: 1 raster interrupt in each frame, about 165 cycles, and about 400 cycles in each fourth frame.
- The governor: the glints and the light on the water go at the end of a frame, and only when the raster is above line 180 or below line 250. A late frame skips them.
- Pictures: `shots/r6-sheet.png`.

### The hero

The hero has the shapes of the main game at 2/3 of its size: the cloak 10 pixels wide, the face 6 pixels wide, the flat hat of the first C64 version, and the pole with the lean of the main game. Each shape has its middle at pixel 13 of the sprite, so the mirror for the left has no shift. The hero is 2 sprites: a multicolor body (sprite 4) and a hires pole (sprite 0) in front of it. Each part has the solid color of the VIC-II that is nearest to the color of the main game in CIELAB:

| Part | Main game | C64 | Distance |
|---|---|---|---|
| Cloak | teal | light blue | 30 |
| Face | peach | light grey | 24 |
| Pole | tan | mid grey | 27 |
| Hat | near black | black | 16 |

A try with a checker of two colors on each part came nearer (about 10), but the dither did not look clean. The hat goes dark grey in front of a cell with black, such as a house: a read of the screen under the hat in one odd frame of 8.

- Cost: about 300 cycles in one frame of 8.
- Pictures: `shots/r5-hero.png`: the main game, the first C64 version, r3, and r5, at 4 times the size.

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
| The arrays and the static frames in the free RAM from $0334 to $07FF, out of the image | The 594 bytes of the arrays and the frames: the image holds only the code and the tables |
| A left shift or a multiply by a power of two, by 1 to 7 bits: one check of the overflow, then 12 cycles a bit with the high byte in A; a right shift: 16 cycles a bit | In a profile of level 3: the left shifts 391,000 to 243,000 cycles, the right shifts 356,000 to 298,000 |
| The line for a stop in 2 bytes of the zero page | 2 bytes and 2 cycles at each of 93 places: about 190 bytes |
| The build computes an expression of constants; a `poke` of a simple value is one LDA, and a `poke` of two sides with no effect keeps the value on the stack of the 6502; a `fill` or a `copy` with a constant count needs no stack | About 1,500 bytes of code. A loop of 15 writes to a raster table: 3,903 to 2,464 cycles |

| `copy` with its operands in the code: a loop of 4 copies of LDA abs,X and STA abs,X (not on the NES, where the code is in ROM) | About 12 cycles for each byte of a copy, not 18 |
| An overflow stop calls its own routine, with no byte for the code | About 320 bytes |
| A `return` at the end of a proc needs no jump to the exit, and no value of 0 after it | About 90 bytes |
| With no recursion in the script, one check of the 6502 stack at the start covers the longest chain of calls, and a proc has no check of its own | 11 bytes for each proc: about 900 bytes |

- Prior art: each of these is a known technique of compilers. KickC puts the variables of a function that is not recursive in fixed memory and shares the memory of functions that are not live at one time. cc65 has static locals and an optimizer that follows the contents of the registers. Local value numbering and the multiply by a constant as shifts and adds are in the books on compilers.

## One set of rules for the C64 and the NES

The rules of the game are in one file, `game/rules.tcl`: the run and the jump of the hero, the blocks, the floors, the boats, the boards that break, the springs, the lamps, the night, the water, and the edges of a street and of a level. The build of each port reads the file and puts it in the script of the port at the line `# @rules@`. The rules come after the procs of the port that they call, because the compiler needs a proc before its first call.

The port keeps the screen, the sound, the input, the interrupts, and the memory. The rules call only these procs of the port:

| Proc | What it does |
|---|---|
| `input` | Gives the keys and the stick as a mask: 1 right, 2 left, 4 jump |
| `enter s x d` | Shows street s with the hero at x: d is 1 or -1 for a slide from the side, 0 for a new start |
| `boatOfs k` | Gives the swing of boat k now |
| `crumbDraw i k on` | Shows a board broken (on 0) or back (on 1) |
| `lampShow k` | Shows a new lit lamp: the score, the light, and the sound |
| `hurtShow` | Shows a fall in the water |
| `sfxJump`, `sfxHurt` | Play the sounds of a jump and of a fall |

Both ports use the same units (1/32 of a pixel of the C64 screen) and the same tables of the levels. The C64 waits with a lamp while it has light jobs to do (`jobs`); the NES sets `jobs` to 0.

- Cost on the C64, with the same compiler: 201 bytes more than the build before the split, from the calls of the 7 procs. The compiler changes of this step (a `return` at the end of a proc, and one check of the stack) save about 1,000 bytes, so the image of the split needs 41,521 bytes, against 43,503 before this step. 2,135 bytes are free.
- The check run gives the same events. The meter (VICE x64sc, levels 1 to 5): NTSC 45, 40, 53, 47, 52; PAL 51, 36, 65, 42, 57.

## The log of the tries

Each try, with its result. A try stays only with a gain that is real and stable.

| Try | Result |
|---|---|
| Constant operands and immediate compares | Kept: see the table of the compiler. |
| Inline procs of one expression | Dropped: the code got larger, and the frames got no faster. |
| A HUD that draws in a frame of its own | Dropped at first: no gain while the KERNAL printed the HUD. The digits of the score with no print replaced it. |
| 50 frames a second on PAL | Replaced: the target is the NTSC C64. The game now runs at 60 on NTSC, and PAL has two steps in each fifth frame. |
| The writes of the raster table in the border | Kept: no step at the right edge of a band. |
| The sprites in the RAM under the KERNAL, to free 1 KB at $C400 | Replaced: the sprites load in free places below $D000, and the start copies them to the RAM under the I/O at $D000, with the I/O off for the copy. This freed about 1,100 bytes. |
| A hero of 3 sprites: a multicolor body and 2 hires checkers | Dropped: nearer colors, but the owner found the dither too much. |
| A dither in the sky, the ridges, and the halo | Dropped: the bands of solid color look cleaner. |
| Moths, sparks as sprites, fog bands | Moths kept: a moth in sprite 3 goes round the last lit lamp when the street has fewer than 2 boats. It moves at the end of the frame, only before line 150. A new halo twinkles white and gold in place of sparks. Fog bands: not done, no code space. |
| The gate in one job | Replaced: the last lamp of level 1 made a frame of 90 units on NTSC, which is late. The gate now draws half a cell in each job, in 16 jobs: 57 units. |
| The music | A step of the melody is 477 cycles, the bass in the next frame 301, and the other frames 72. The steps go in the odd frames, and the light of a lamp in the even frames. |
| Names as text in a switch of `puts` | Replaced: a table of screen codes and one proc that copies a name to the screen. This freed the bytes for the moth. |
| A slide from street to street | Done in r8 with the street in characters: 2 frames a column (see the slide above). Before r8: a shift of 8 pixels of the bitmap costs about 80,000 cycles: 18 cycles for each byte with `copy`. A slide of only the street rows 17 to 24 needs 3,200 bytes for each 8 pixels: 57,600 cycles, more than 3 frames. A slide in 0.6 s needs 8 pixels in each frame. A character mode for the street, or VSP, is the way to it, and each needs a new layout of the memory. |
| The effects in the frame of the move of the hero | Replaced: they made the worst frame of level 3 on NTSC 65 units. At the end of the frame, with the governor: 57. |
| The cause of the slow second step on PAL | Measured with a fixed loop of 300 adds in VICE on PAL: 130 units of 256 cycles with no interrupt, 139 with 8 raster interrupts, 147 to 167 with 17, and 152 with 8 interrupts and 8 sprites on. The interrupts and the sprites take about 4,000 cycles of a frame, and all of them fall in the second step, which runs while the raster draws the screen. The compact raster table removed 9 of the interrupts. |
| Two steps in each fifth frame on PAL, always | Replaced: the second step goes in the next frame when the first step ends more than 100 lines after line 250. |
| The bar of the light with a divide in each call | Replaced: the bar moves one step with a compare, and at most one cell in a call. A step went from 2,340 to 1,550 cycles. |
| A loop of the bands with local variables | Dropped: 5,700 cycles for 11 bands. A table for each stage replaced it. |
| Static frames for procs that are not recursive | Kept: 3 %. |
| The value numbers of A and of the memory | Kept: 2.3 % and 1,103 bytes. A first version that followed only A gave 0.1 %. |
| A multiply by a constant as an inline chain of doubles and adds | Replaced by the short routine: the inline chain added 289 bytes for a small gain. |
| Tiles over the backdrop with a mask, the pixels under them from the code under them | Kept for the post and the gate. The lamps and the springs now cover their cells: the mask of a cell with 3 colors used about 700 bytes of code. |
| A sky with a dither in all 20 rows | Dropped: the roofs and the hills showed notches where a cell of a layer met a cell of the dither. The rows under row 12 have one color each. |
| The sky of the dusk to the ground behind the town | Dropped: the gaps between the houses were bars of light grey and yellow. The town now stands on the foot of the near hill. |
| A raster write for each row of the sky | Replaced: one entry for each change of color. The worst frame of level 3 went from 60 to 56 units of 256 cycles on NTSC, and from 78 to 53 on PAL. |
| A raster write for each row down to row 23 | Replaced: the rows under the near hill have one color, so the entry of row 16 holds to the end of the screen. A halo sprite on the line of a write made the write late, and a line of the old color showed across the screen. |
| The colors of a new stage in a whole row of the sky in one frame | Replaced: 26,600 cycles in the worst frame. A quarter of a row in each call, and only the rows with a dither or a star: 16,900. |

No technique on this page is new. Each one has prior art in the public notes on the VIC-II, in KickC and cc65, or in the books on compilers.
