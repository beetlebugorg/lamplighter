# The art of Lamplighter for the Commodore 64: the font, the tiles, the
# sprites, the layers of the backdrop, and the logo of the title, as
# text. c64/build.tcl sources this file and turns the art into bytes for
# ztcl::board::data. The colors follow the look of ui/view.tcl: a dusk
# sky in bands, blue hills, black roofs with gold windows, purple stone,
# and a hero in a blue cloak with a flame on a pole.
#
# A tile is a multicolor character: 4 wide pixels in each of 8 rows.
# "." is the background, "a" the color $D022, "b" the color $D023
# (black), and "c" the color of the cell. A letter of the font is a
# hires character: 8 pixels in each of 8 rows, "#" for a set pixel.
# A sprite is multicolor, 12 by 21: "." is clear, "k" is $D025 (black),
# "o" is the color of the sprite, and "s" is $D026.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# ---- The font: capitals, digits, and the marks of the text ----

# Each glyph is 7 rows of 5 pixels; the bytes put it at the left of the
# cell with a row of space on top.
set font {
    A {.###. #...# #...# ##### #...# #...# #...#}
    B {####. #...# #...# ####. #...# #...# ####.}
    C {.###. #...# #.... #.... #.... #...# .###.}
    D {####. #...# #...# #...# #...# #...# ####.}
    E {##### #.... #.... ####. #.... #.... #####}
    F {##### #.... #.... ####. #.... #.... #....}
    G {.###. #...# #.... #.### #...# #...# .####}
    H {#...# #...# #...# ##### #...# #...# #...#}
    I {.###. ..#.. ..#.. ..#.. ..#.. ..#.. .###.}
    J {..### ...#. ...#. ...#. ...#. #..#. .##..}
    K {#...# #..#. #.#.. ##... #.#.. #..#. #...#}
    L {#.... #.... #.... #.... #.... #.... #####}
    M {#...# ##.## #.#.# #.#.# #...# #...# #...#}
    N {#...# ##..# #.#.# #..## #...# #...# #...#}
    O {.###. #...# #...# #...# #...# #...# .###.}
    P {####. #...# #...# ####. #.... #.... #....}
    Q {.###. #...# #...# #...# #.#.# #..#. .##.#}
    R {####. #...# #...# ####. #.#.. #..#. #...#}
    S {.#### #.... #.... .###. ....# ....# ####.}
    T {##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..}
    U {#...# #...# #...# #...# #...# #...# .###.}
    V {#...# #...# #...# #...# #...# .#.#. ..#..}
    W {#...# #...# #...# #.#.# #.#.# ##.## #...#}
    X {#...# #...# .#.#. ..#.. .#.#. #...# #...#}
    Y {#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..}
    Z {##### ....# ...#. ..#.. .#... #.... #####}
    0 {.###. #..## #.#.# #.#.# ##..# #...# .###.}
    1 {..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.}
    2 {.###. #...# ....# ..##. .#... #.... #####}
    3 {####. ....# ....# .###. ....# ....# ####.}
    4 {...#. ..##. .#.#. #..#. ##### ...#. ...#.}
    5 {##### #.... ####. ....# ....# #...# .###.}
    6 {.###. #.... #.... ####. #...# #...# .###.}
    7 {##### ....# ...#. ..#.. .#... .#... .#...}
    8 {.###. #...# #...# .###. #...# #...# .###.}
    9 {.###. #...# #...# .#### ....# ....# .###.}
    . {..... ..... ..... ..... ..... .##.. .##..}
    , {..... ..... ..... ..... .##.. ..#.. .#...}
    : {..... .##.. .##.. ..... .##.. .##.. .....}
    ! {..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..}
    ' {..#.. ..#.. .#... ..... ..... ..... .....}
    - {..... ..... ..... .###. ..... ..... .....}
    / {....# ...#. ...#. ..#.. .#... .#... #....}
    ( {...#. ..#.. .#... .#... .#... ..#.. ...#.}
    ) {.#... ..#.. ...#. ...#. ...#. ..#.. .#...}
}

# The screen code of a glyph: the code that CHROUT writes for the
# character in the lowercase set. A letter has two codes, one for each
# case, with the same glyph.
proc glyphCodes {ch} {
    if {[string is alpha $ch]} {
        set n [expr {[scan $ch %c] - 64}]
        return [list $n [expr {$n + 64}]]
    }
    return [list [scan $ch %c]]
}

# The 8 bytes of a glyph.
proc glyphBytes {rows} {
    set out {0}
    foreach r $rows {
        set b 0
        foreach c [split $r ""] { set b [expr {($b << 1) | ($c eq "#")}] }
        lappend out [expr {$b << 2}]
    }
    return $out
}

# ---- The tiles ----

# The bytes of a multicolor tile: 8 rows of 4 wide pixels.
proc mcBytes {rows} {
    if {[llength $rows] != 8} { error "a tile has 8 rows: $rows" }
    set out {}
    foreach r $rows {
        if {[string length $r] != 4} { error "a row of a tile has 4 pixels: $r" }
        set b 0
        foreach c [split $r ""] { set b [expr {($b << 2) | [string first $c ".abc"]}] }
        lappend out $b
    }
    return $out
}

# The bytes of a hires tile: 8 rows of 8 pixels.
proc hiBytes {rows} {
    set out {}
    foreach r $rows {
        set b 0
        foreach c [split $r ""] { set b [expr {($b << 1) | ($c eq "#")}] }
        lappend out $b
    }
    return $out
}

# The named tiles of the street. The game draws a cell with the code of
# a tile and a color: 8 + the color of "c" for a multicolor tile.
# Each solid tile, from cobble to water, has a code from the first code
# of the solid tiles on, so a lamp post stops at the first of them.
set tiles {
    dither  {c.c. .c.c c.c. .c.c .c.. ...c .... ....}
    star1   {.... .... ..c. .... .... .... .... ....}
    star2   {.... .c.. .... .... .... .... ..c. ....}
    post    {.b.. .b.. .b.. .b.. .b.. .b.. .b.. .b..}
    lamp    {.bb. bbbb bccb bccb bccb .bb. .b.. .b..}
    spring  {cccc .bb. cccc .bb. cccc .bb. bbbb ....}
    gate    {b.c. b.c. b.c. b.c. b.c. b.c. b.c. b.c.}
    gatetop {bbbb b.c. b.c. b.c. b.c. b.c. b.c. b.c.}
    cobble  {cccc caac aaab abbb ccac aaab baab bbbb}
    brick   {cccb aaab aaab bbbb cbcc abaa abaa bbbb}
    brick2  {cbcc abaa abaa bbbb cccb aaab aaab bbbb}
    ledge   {cccc caaa aaab bbbb .bb. .b.. .... ....}
    board   {cccc aaca aaaa bbbb .... .... .... ....}
    water   {aaaa .a.a c... ..c. .... .b.. .... b...}
    water2  {aaaa a.a. ..c. c... .... ...b .... ..b.}
    deep    {.... ..c. .... b... .... .... ...b ....}
    deep2   {.... c... .... ..b. .... ...b .... ....}
}
# The second frame of each animated tile: water and deep swap with
# water2 and deep2 every 8 frames.
set solid {cobble brick brick2 ledge board water water2 deep deep2}

# The cells of the bar of the light: 0 to 8 pixels of 8 set, hires.
proc barBytes {n} {
    set row [expr {(0xff00 >> $n) & 0xff}]
    return [list 0 255 [expr {$row | 0x81}] [expr {$row | 0x81}] [expr {$row | 0x81}] [expr {$row | 0x81}] 255 0]
}

# ---- The backdrop ----

# The far hills: a line of round hills in dark grey, with a period of 32
# columns, rows 12 to 16 of the screen. The near town: black roofs with
# gold windows, a period of 48 columns, rows 17 to 21. Each layer is a
# picture of wide pixels that build.tcl cuts into tiles.
proc hillHeight {x} {
    # x in wide pixels, 0 to 127; the height in rows of pixels, 0 to 40.
    set t [expr {$x * 6.283185307 / 128.0}]
    expr {int(round(20 + 8 * sin($t) + 5 * sin(3 * $t + 1.0) + 2 * sin(5 * $t + 2.0)))}
}

# The far layer as a list of 40 rows of 128 wide pixels.
proc farPicture {} {
    set rows {}
    for {set y 0} {$y < 40} {incr y} {
        set r ""
        for {set x 0} {$x < 128} {incr x} {
            append r [expr {40 - $y <= [hillHeight $x] ? "a" : "."}]
        }
        lappend rows $r
    }
    return $rows
}

# The houses of the near layer: {x width wall-top} in wide pixels and
# rows of pixels; the picture is 192 wide pixels by 40 rows.
set houses {
    {2 18 14} {24 14 20} {42 22 10} {68 12 22} {84 20 16} {108 16 12}
    {128 24 18} {156 14 8} {174 16 20}
}

proc nearPicture {} {
    global houses
    for {set y 0} {$y < 40} {incr y} { set row($y) [string repeat . 192] }
    foreach h $houses {
        lassign $h x0 w top
        set peak [expr {$top - $w / 3}]
        for {set x $x0} {$x < $x0 + $w} {incr x} {
            set mid [expr {$x0 + $w / 2.0}]
            # The roof: a slope from the peak at the middle.
            set ry [expr {int($peak + abs($x + 0.5 - $mid) * 2.0 * ($top - $peak) / $w)}]
            for {set y [expr {max(0, $ry)}]} {$y < 40} {incr y} {
                # The top of the roof catches the glow of the sky.
                set row($y) [string replace $row($y) $x $x [expr {$y == max(0, $ry) ? "a" : "b"}]]
            }
        }
        # Two windows with a gold light, 2 by 4 wide pixels.
        foreach wx [list [expr {$x0 + $w / 4}] [expr {$x0 + 3 * $w / 4 - 2}]] {
            for {set y [expr {$top + 4}]} {$y < $top + 9 && $y < 40} {incr y} {
                set row($y) [string replace $row($y) $wx [expr {$wx + 1}] cc]
            }
        }
        # A chimney.
        set cx [expr {$x0 + $w / 4}]
        for {set y [expr {$peak - 3}]} {$y < $peak + 4} {incr y} {
            if {$y >= 0} { set row($y) [string replace $row($y) $cx [expr {$cx + 1}] bb] }
        }
    }
    set rows {}
    for {set y 0} {$y < 40} {incr y} { lappend rows $row($y) }
    return $rows
}

# ---- The sprites ----

# The hero, as ui/view.tcl draws it, at 2/3 of its size, in three
# sprites on top of each other, so each part gets the mix of two colors
# that is nearest to the color of the main game. The body is a
# multicolor sprite: the cloak in light blue, the face in light red, and
# the hat in black. Two hires sprites in front of it put a checker on
# the body: dark grey on the cloak gives its teal, yellow on the face
# its peach, and yellow and dark grey give the tan of the pole.
# The shapes are the rectangles of the main game: the cloak 10 pixels
# wide and 10 rows high, the face 6 pixels wide and 4 rows high over
# the top of the cloak, the hat of the first C64 version, 10 pixels wide
# and 1 row high, and the pole from the hand up past the hat, with the
# lean of the main game. Each shape has its middle at pixel 13 of the 24
# pixels, so a mirror about that pixel faces the hero left with no
# shift. The hero has no legs: a walk moves the bottom of the face up
# and down, and a jump stretches the hero 2 rows taller.

# The pixels of the hero in hires columns 0 to 23: a dict of "x,y" to
# o (cloak), s (face), k (hat), or p (pole).
proc heroPixels {faceBottom stretch} {
    set px [dict create]
    for {set y [expr {11 - $stretch}]} {$y <= 20} {incr y} {
        for {set x 8} {$x <= 17} {incr x} { dict set px $x,$y o }
    }
    set ft [expr {8 - $stretch}]
    for {set y $ft} {$y <= $faceBottom - $stretch} {incr y} {
        for {set x 10} {$x <= 15} {incr x} { dict set px $x,$y s }
    }
    for {set x 8} {$x <= 17} {incr x} { dict set px $x,[expr {$ft - 1}] k }
    # The pole of the main game goes from 3 pixels in front of the
    # middle, 4 above the feet, to 7 in front, 6 above the head: at 2/3,
    # from (15, 17.3) to (17.7, 3.3), in wide pixels.
    for {set y [expr {3 - $stretch}]} {$y <= 17} {incr y} {
        set x [expr {2 * (int(round(15 + (17.3 - $y) * 2.67 / 14)) / 2)}]
        dict set px $x,$y p
        dict set px [expr {$x + 1}],$y p
    }
    return $px
}

proc heroAt {px x y} { expr {[dict exists $px $x,$y] ? [dict get $px $x,$y] : "."} }

# The multicolor rows of the body: a wide pixel takes the shape of its
# left hires pixel. The pole is in the hires sprites only.
proc heroFill {px} {
    set rows {}
    for {set y 0} {$y < 21} {incr y} {
        set r ""
        for {set c 0} {$c < 12} {incr c} {
            append r [string map {p .} [heroAt $px [expr {2 * $c}] $y]]
        }
        lappend rows $r
    }
    return $rows
}

# The hires rows of a checker on the parts in the list: the pixels with
# an odd x + y, or with odd 0 an even x + y.
proc heroChecker {px parts {odd 1}} {
    set rows {}
    for {set y 0} {$y < 21} {incr y} {
        set r ""
        for {set x 0} {$x < 24} {incr x} {
            append r [expr {[heroAt $px $x $y] in $parts && (($x + $y + 1 + $odd) & 1) ? "#" : "."}]
        }
        lappend rows $r
    }
    return $rows
}

# The mirror of a sprite about pixel 13: wide pixel c goes to 12 - c,
# and hires pixel x to 25 - x.
proc mirrorFill {rows} { lmap r $rows { string range [string reverse "$r."] 0 11 } }
proc mirrorLine {rows} { lmap r $rows { string range [string reverse "$r.."] 0 23 } }

# The 63 bytes of a hires sprite from 21 rows of 24 pixels.
proc lineBytes {rows} {
    set out {}
    foreach r $rows {
        set v 0
        foreach c [split $r ""] { set v [expr {($v << 1) | ($c eq "#")}] }
        lappend out [expr {($v >> 16) & 255}] [expr {($v >> 8) & 255}] [expr {$v & 255}]
    }
    lappend out 0
    return $out
}

# The frames of the hero: stand, the face down and up for the bob of a
# walk, and a jump. Each frame has 3 sprites: the body, the yellow
# checker, and the dark grey checker.
proc heroShapes {} { lmap {b s} {11 0 12 0 10 0 11 2} { heroPixels $b $s } }
proc heroFrames {} { lmap px [heroShapes] { heroFill $px } }
proc heroYellow {} { lmap px [heroShapes] { heroChecker $px {s p} } }
proc heroGrey {} { lmap px [heroShapes] { heroChecker $px {o p} 0 } }

# The frames of the flame: an oval of orange (the color of the sprite)
# with light red tips. Its base is at row 20 and column 5; the game puts
# it at the top of the pole. The color of the sprite also goes to gold
# now and then, as the core of the main game.
set flameShapes {
    {.....s...... ....sos..... ....ooo..... ...soooos... ....ooo..... .....o......}
    {......s..... .....ss..... ....sos..... ....ooo..... ...soooos... ...soooos... ....ooo..... .....o......}
    {....s....... ....os...... ...sooo..... ...ooooos... ....ooo..... .....o......}
}
set flames [lmap f $flameShapes {
    concat [lrepeat [expr {21 - [llength $f]}] ............] $f
}]

# The light of a lamp: a disc, yellow in the middle and light red at the
# edge. The sprite is twice as wide and twice as high on the screen, and
# behind the roofs and the stone.
proc haloArt {} {
    set rows {}
    for {set y 0} {$y < 21} {incr y} {
        set r ""
        for {set x 0} {$x < 12} {incr x} {
            # A gold core, then an ordered dither of gold and the clear
            # pixels to the edge: the light fades with no hard ring.
            set d [expr {hypot(($x - 5.5) * 2, ($y - 10) * 1.0) / 11.0}]
            set t [bay $x $y]
            if {$d < 0.3 || ($d < 1.0 && $t > ($d - 0.3) / 0.7)} {
                append r o
            } else {
                append r .
            }
        }
        lappend rows $r
    }
    return $rows
}

# The 63 bytes of a multicolor sprite from 21 rows of 12 wide pixels.
proc spriteBytes {rows} {
    if {[llength $rows] != 21} { error "a sprite has 21 rows" }
    set out {}
    foreach r $rows {
        if {[string length $r] != 12} { error "a row of a sprite has 12 pixels: $r" }
        set v 0
        foreach c [split $r ""] { set v [expr {($v << 2) | [string first $c ".kos"]}] }
        lappend out [expr {($v >> 16) & 255}] [expr {($v >> 8) & 255}] [expr {$v & 255}]
    }
    lappend out 0
    return $out
}

proc mirror {rows} { lmap r $rows { string reverse $r } }


# ---- The logo of the title ----

# The letters of the logo, 6 by 7 big pixels each; a big pixel is 2 wide
# pixels by 4 rows, so a letter is 3 columns and 3.5 rows of characters.
set logoFont {
    L {##.... ##.... ##.... ##.... ##.... ##.... ######}
    A {.####. ##..## ##..## ######  ##..## ##..## ##..##}
    M {##...# ###.## ###### ##.#.# ##...# ##...# ##...#}
    P {#####. ##..## ##..## #####. ##.... ##.... ##....}
    I {.####. ..##.. ..##.. ..##.. ..##.. ..##.. .####.}
    G {.####. ##.... ##.... ##.### ##..## ##..## .#####}
    H {##..## ##..## ##..## ###### ##..## ##..## ##..##}
    T {###### ..##.. ..##.. ..##.. ..##.. ..##.. ..##..}
    E {###### ##.... ##.... #####. ##.... ##.... ######}
    R {#####. ##..## ##..## #####. ##.##. ##..## ##..##}
}

# The logo as a picture of wide pixels: 7 big rows of 4 pixel rows. The
# top of each letter is gold ("c"), the bottom orange ("a"), and a black
# shadow ("b") falls down and to the right.
proc logoPicture {word} {
    global logoFont
    set w [expr {[string length $word] * 14}]
    for {set y 0} {$y < 32} {incr y} { set row($y) [string repeat . $w] }
    set lx 0
    foreach ch [split $word ""] {
        set rows [dict get $logoFont $ch]
        for {set by 0} {$by < 7} {incr by} {
            set r [lindex $rows $by]
            for {set bx 0} {$bx < 6} {incr bx} {
                if {[string index $r $bx] ne "#"} continue
                for {set dy 0} {$dy < 4} {incr dy} {
                    set y [expr {$by * 4 + $dy}]
                    set x [expr {$lx + $bx * 2}]
                    set c [expr {$y < 14 ? "c" : "a"}]
                    set row($y) [string replace $row($y) $x [expr {$x + 1}] $c$c]
                    # The shadow, 1 wide pixel right and 2 rows down.
                    set sy [expr {$y + 2}]
                    set sx [expr {$x + 2}]
                    if {$sy < 32 && $sx < $w && [string index $row($sy) $sx] eq "."} {
                        set row($sy) [string replace $row($sy) $sx $sx b]
                    }
                }
            }
        }
        incr lx 14
    }
    set rows {}
    for {set y 0} {$y < 32} {incr y} { lappend rows $row($y) }
    return $rows
}
