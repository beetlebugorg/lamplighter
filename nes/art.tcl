# The art of Lamplighter for the NES: the sprites, the palettes of the
# stages of the night, and the tune, as text and numbers. nes/build.tcl
# sources this file after c64/art.tcl, which has the font.
#
# A sprite is 8 by 16 (the PPU in its 8x16 mode). "." is clear, and 1,
# 2, and 3 are the colors of its palette. The hero is two sprites side by
# side and a third sprite for the flame on the pole.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# ---- The hero ----

# The hero in 16 by 16 pixels, as the main game draws it: a cloak (1),
# a face (2), a flat hat (3), and the pole (2) in front of the face, with
# the lean of the main game. The frames: stand, the face down and up for
# the bob of a walk, and a jump, 2 rows taller. The hero faces right; a
# mirror of the 16 pixels faces it left.
proc heroGrid {faceBottom stretch} {
    set g {}
    for {set y 0} {$y < 16} {incr y} { lappend g [string repeat . 16] }
    set put {{g x y c} {
        upvar $g grid
        if {$y < 0 || $y > 15 || $x < 0 || $x > 15} return
        set r [lindex $grid $y]
        lset grid $y [string replace $r $x $x $c]
    }}
    # The cloak: 9 wide, from row 7 - stretch to row 15, with a dark hem.
    for {set y [expr {7 - $stretch}]} {$y <= 15} {incr y} {
        for {set x 3} {$x <= 11} {incr x} { apply $put g $x $y 1 }
    }
    for {set x 3} {$x <= 11} {incr x 2} { apply $put g $x 15 3 }
    # The face: 5 wide, from under the hat to faceBottom.
    set ft [expr {3 - $stretch}]
    for {set y $ft} {$y <= $faceBottom - $stretch} {incr y} {
        for {set x 5} {$x <= 9} {incr x} { apply $put g $x $y 2 }
    }
    # An eye that looks ahead.
    apply $put g 8 [expr {$ft + 1}] 3
    # The hat: a brim 9 wide and a crown 5 wide.
    for {set x 3} {$x <= 11} {incr x} { apply $put g $x [expr {$ft - 1}] 3 }
    for {set x 5} {$x <= 9} {incr x} { apply $put g $x [expr {$ft - 2}] 3 }
    # The pole: from the hand at (12, 12) up to (14, 0), 1 pixel wide.
    for {set y [expr {-$stretch}]} {$y <= 12} {incr y} {
        set x [expr {int(round(14 - ($y + $stretch) * 2.0 / 12))}]
        apply $put g $x $y 2
    }
    # The hand on the pole.
    apply $put g 12 11 2
    apply $put g 11 11 2
    return $g
}

proc heroFrames {} { lmap {b s} {6 0 7 0 5 0 6 2} { heroGrid $b $s } }

# The flame on the top of the pole, 3 frames: rows 9 to 15 of the
# sprite. 1 is orange, 2 is gold, and 3 is white.
set flames {
    {
        "........" "........" "........" "........" "........" "........" "........" "........"
        "........" "...1...." "..121..." "..121..." ".12321.." ".12321.." "..121..." "........"
    }
    {
        "........" "........" "........" "........" "........" "........" "........" "........"
        "....1..." "...1...." "..121..." ".1221..." ".12321.." "..232..." "..121..." "........"
    }
    {
        "........" "........" "........" "........" "........" "........" "........" "........"
        "........" "..1....." "..11...." "..121..." ".12321.." ".12321.." "..121..." "........"
    }
}

# A spark of a new lamp: a small cross of gold and white.
set spark {
    "........" "........" "........" "........" "........" "........" "........" "........"
    "........" "...2...." "..232..." "...2...." "........" "........" "........" "........"
}

# The hull of a boat: the left end, the middle, and the right end, in
# rows 0 to 5. 1 is the dark wood, 2 the light wood, and 3 black.
set hulls {
    {
        "22222222" "12121212" ".1111111" "..111111" "...33333" "........" "........" "........"
        "........" "........" "........" "........" "........" "........" "........" "........"
    }
    {
        "22222222" "12121212" "11111111" "11111111" "33333333" "........" "........" "........"
        "........" "........" "........" "........" "........" "........" "........" "........"
    }
    {
        "22222222" "21212121" "1111111." "111111.." "33333..." "........" "........" "........"
        "........" "........" "........" "........" "........" "........" "........" "........"
    }
}

# Sprite 0: one pixel in the last row, behind the bar at the top. Its
# hit splits the screen while a street slides.
set dot {
    "........" "........" "........" "........" "........" "........" "........" "........"
    "........" "........" "........" "........" "........" "........" "........" "...1...."
}

# ---- The palettes ----
#
# The background has 4 palettes of 3 colors and the color of the sky at
# the horizon:
#   0 the sky: the top band, the middle band, and the stars;
#   1 the street: black, the hills and the shade of the stone, and the
#     stone, the windows, and the text;
#   2 the water: deep, the waves, and the glints;
#   3 the light of a lamp: dark brown, orange, and yellow.
# The sprites: the hero (teal, peach, black), the flame (orange, gold,
# white), the boats (brown, tan, black), and the sparks.
# Each stage of the night has its own 32 bytes. The colors are the
# numbers of the PPU of the NES.
set stages {
    {0x27 0x12 0x14 0x12  0x0f 0x03 0x31  0x0f 0x12 0x21  0x07 0x27 0x38}
    {0x26 0x02 0x13 0x02  0x0f 0x03 0x31  0x0f 0x02 0x21  0x07 0x27 0x38}
    {0x14 0x01 0x03 0x10  0x0f 0x01 0x31  0x0f 0x01 0x21  0x07 0x27 0x38}
    {0x03 0x0f 0x02 0x00  0x0f 0x0c 0x21  0x0f 0x01 0x11  0x07 0x27 0x38}
    {0x02 0x0f 0x01 0x10  0x0f 0x00 0x21  0x0f 0x01 0x11  0x07 0x27 0x38}
    {0x01 0x0f 0x0f 0x30  0x0f 0x00 0x21  0x0f 0x01 0x11  0x07 0x27 0x38}
}
set spritePal {0x0f 0x1c 0x37 0x0f  0x0f 0x27 0x38 0x30  0x0f 0x07 0x17 0x0f  0x0f 0x38 0x30 0x27}

# The 32 bytes of the palette of stage q.
proc paletteBytes {q} {
    set s [lindex $::stages $q]
    set bg [lindex $s 0]
    set out {}
    for {set p 0} {$p < 4} {incr p} {
        lappend out $bg {*}[lrange $s [expr {1 + 3 * $p}] [expr {3 + 3 * $p}]]
    }
    return [concat $out $::spritePal]
}

# The palette of the title: the dusk of stage 0.
proc titlePalette {} { paletteBytes 0 }

# ---- The tune ----
#
# A waltz in D minor of 16 bars, original to this game: the melody on
# pulse 2 and the bass on the triangle. A note is a name and a length in
# beats; "r" is a rest. A beat is 20 frames.
set melody {
    d4 2 f4 1  a4 2 g4 1  f4 2 e4 1  d4 3
    e4 2 f4 1  g4 2 a4 1  a#4 2 a4 1  a4 3
    d5 2 c5 1  a#4 2 a4 1  g4 2 f4 1  e4 3
    f4 2 e4 1  d4 2 c#4 1  d4 3  r 3
}
set bass {
    d3 3  d3 3  a#2 3  d3 3
    c3 3  c3 3  g2 3  a2 3
    a#2 3  f2 3  g2 3  a2 3
    d3 3  a2 3  d3 3  d3 3
}
set beat 20
