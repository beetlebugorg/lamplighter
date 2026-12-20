# The bitmap art of Lamplighter for the Commodore 64. Rows 3 to 24 of
# the screen of a street are a multicolor bitmap: each cell of 4 wide
# pixels by 8 rows has 3 colors of its own and the background of the
# raster line. build.tcl sources this file. It makes the cells of the
# sky, the far hills, the near town, and the tiles of the street, and
# gives each different cell a code. The game keeps the code of each
# cell of the screen at $C000, and a copy of the code puts the 8 bytes
# of the cell in the bitmap and its colors in the screen at $C400 and
# in the color RAM.
#
# A cell is 8 rows of 4 slots: "." is the background ($D021), "a" the
# high half of the byte of the screen, "b" the low half, and "c" the
# color RAM. A picture is a list of rows of colors, 0 to 15, with -1
# for the sky.
#
# The look:
# - The sky has its own background on each row of characters from the
#   raster table, and an ordered dither (Bayer 4 by 4) from the color of
#   the row to the color of the next row through a middle color, so the
#   bands of the old sky become a smooth gradient.
# - The hills and the town are pictures in up to 2 colors and black in
#   each cell, with a light rim on the edges that face the sky.
# - Each tile of the street has 4 steps of light: the dark, and 3 steps
#   of the light of a lamp, each with its own 3 colors.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The C64 palette (the colors of the "Pepto" measurement), for the
# nearest color and the middle color of a dither.
set rgb {
    {0 0 0} {255 255 255} {104 55 43} {112 164 178} {111 61 134} {88 141 67}
    {53 40 121} {184 199 111} {111 79 37} {67 57 0} {154 103 89} {68 68 68}
    {108 108 108} {154 210 132} {108 94 181} {149 149 149}
}

proc cdist {a b} {
    global rgb
    lassign [lindex $rgb $a] r1 g1 b1
    lassign [lindex $rgb $b] r2 g2 b2
    expr {($r1 - $r2) ** 2 * 3 + ($g1 - $g2) ** 2 * 4 + ($b1 - $b2) ** 2 * 2}
}

# The color of the palette nearest to the mean of a and b, if it is
# nearer to that mean than a and b are; else -1.
proc midColor {a b} {
    global rgb
    if {$a == $b} { return $a }
    lassign [lindex $rgb $a] r1 g1 b1
    lassign [lindex $rgb $b] r2 g2 b2
    set m [list [expr {($r1 + $r2) / 2.0}] [expr {($g1 + $g2) / 2.0}] [expr {($b1 + $b2) / 2.0}]]
    set best -1
    set bd 1e9
    for {set c 0} {$c < 16} {incr c} {
        lassign [lindex $rgb $c] r g bb
        set d [expr {($r - [lindex $m 0]) ** 2 * 3 + ($g - [lindex $m 1]) ** 2 * 4 + ($bb - [lindex $m 2]) ** 2 * 2}]
        if {$d < $bd} { set bd $d; set best $c }
    }
    if {$best == $a || $best == $b} { return -1 }
    # The middle must lie between the two: nearer to each end than the
    # ends are to each other.
    if {[cdist $best $a] >= [cdist $a $b] || [cdist $best $b] >= [cdist $a $b]} { return -1 }
    return $best
}

# The Bayer matrix of 4 by 4, as thresholds from 0 to 15.
set bayer {{0 8 2 10} {12 4 14 6} {3 11 1 9} {15 7 13 5}}
proc bay {x y} {
    global bayer
    expr {([lindex $bayer [expr {$y & 3}] [expr {$x & 3}]] + 0.5) / 16.0}
}

# ---- The codes ----

# Each code: the 8 bytes of its pattern, the byte of the screen, and
# the color RAM. bmCode gives the code of a cell, and makes a new code
# for a new cell.
set bm(n) 0
set bm(pat) {}
set bm(scr) {}
set bm(col) {}
set bm(key) [dict create]

proc slotBytes {rows} {
    set out {}
    foreach r $rows {
        set b 0
        foreach ch [split $r ""] { set b [expr {($b << 2) | [string first $ch ".abc"]}] }
        lappend out $b
    }
    return $out
}

proc bmNew {rows a b c} {
    global bm
    set code $bm(n)
    incr bm(n)
    if {$bm(n) > 256} { error "more than 256 codes of cells" }
    lappend bm(pat) {*}[slotBytes $rows]
    lappend bm(scr) [expr {($a << 4) | $b}]
    lappend bm(col) $c
    return $code
}

proc bmCode {rows a b c} {
    global bm
    set key [list $rows $a $b $c]
    if {![dict exists $bm(key) $key]} { dict set bm(key) $key [bmNew $rows $a $b $c] }
    return [dict get $bm(key) $key]
}

# A cell of a picture to slots: black goes to "b", the two most used
# other colors to "a" and "c", and each other color to the nearest of
# the colors of the cell. -1 is the background.
proc fitCell {pix} {
    set count [dict create]
    foreach p $pix { if {$p >= 0} { dict incr count $p } }
    set cols [lmap {k v} [lsort -stride 2 -index 1 -integer -decreasing $count] { set k }]
    set slot [dict create]
    set a 0; set b 0; set c 0
    set free {a c}
    if {0 in $cols} {
        dict set slot 0 b
        set cols [lsearch -all -inline -not -exact $cols 0]
    } else {
        lappend free b
    }
    foreach col $cols {
        if {[llength $free]} {
            set s [lindex $free 0]
            set free [lrange $free 1 end]
            dict set slot $col $s
            set $s $col
        }
    }
    set rows {}
    for {set y 0} {$y < 8} {incr y} {
        set r ""
        for {set x 0} {$x < 4} {incr x} {
            set p [lindex $pix [expr {4 * $y + $x}]]
            if {$p < 0} { append r . ; continue }
            if {![dict exists $slot $p]} {
                # The nearest color that the cell has.
                set best ""
                set bd 1e9
                dict for {k s} $slot {
                    set d [cdist $k $p]
                    if {$d < $bd} { set bd $d; set best $s }
                }
                append r $best
                continue
            }
            append r [dict get $slot $p]
        }
        lappend rows $r
    }
    # The same colors in "a" and "c" in the other order give the same
    # cell: one order for each, so the two share a code.
    if {[string first a [join $rows ""]] >= 0 && [string first c [join $rows ""]] >= 0 && $a > $c} {
        set rows [lmap r $rows { string map {a c c a} $r }]
        lassign [list $c $a] a c
    }
    list $rows $a $b $c
}

# Cuts a picture (rows of colors) into the codes of its cells.
proc cutPicture {pic {row0 3} {empty ""}} {
    set h [expr {[llength $pic] / 8}]
    set w [expr {[llength [lindex $pic 0]] / 4}]
    set out {}
    for {set r 0} {$r < $h} {incr r} {
        set row {}
        for {set c 0} {$c < $w} {incr c} {
            set pix {}
            for {set y 0} {$y < 8} {incr y} {
                lappend pix {*}[lrange [lindex $pic [expr {8 * $r + $y}]] [expr {4 * $c}] [expr {4 * $c + 3}]]
            }
            if {[lsort -unique $pix] eq "-1"} {
                lappend row [expr {$empty eq "" ? $::B(sky) + $row0 + $r - 3 : $empty}]
            } else {
                lappend row [bmCode {*}[fitCell $pix]]
            }
        }
        lappend out $row
    }
    return $out
}

# ---- The sky ----

# The sky is one ramp of colors for each stage of the night. Each row
# of characters from 3 to 22 has a place on the ramp at its top and at
# its foot: a line y of the row is at u between the two, and a pixel
# takes the color of step floor(u + 0.5): each line has one color, and
# the colors change in clean steps from line to line. A row
# spans at most 3 steps: the background of the row is the first ("."),
# then "a", then "c". The pattern of a row is the same in each stage;
# only the colors change. Rows 12 to 22 hold one step each: the hills
# and the roofs show the background of the row round their edges, so
# the sky there has no dither. Row 23 is the band of the water.
set skyPlace {
    {0 0.67} {0.67 1.33} {1.33 2} {2 2.67} {2.67 3.33} {3.33 4} {4 4.67} {4.67 5.33} {5.33 6}
    {6 6} {6 6} {6 6} {6 6} {6 6} {7 7} {8 8} {9 9} {10 10} {11 11} {12 12}
}
set skyRamps {
    {6 6 4 4 4 10 10 10 10 10 7 7 7 7 7}
    {6 6 6 4 4 4 10 10 10 10 8 8 8 8 8}
    {0 6 6 6 4 4 4 4 10 10 10 2 2 2 2}
    {0 0 6 6 6 6 4 4 4 4 2 2 9 9 9}
    {0 0 0 6 6 6 6 6 4 4 9 9 9 9 9}
    {0 0 0 0 0 6 6 6 6 6 6 9 9 0 0}
}
set waterBand 6
# The first row under the near ridge: the town stands on its blue foot.
set hillRow 16

# The place of line y of row r on the ramp.
proc skyU {r y} {
    lassign [lindex $::skyPlace [expr {$r - 3}]] u0 u1
    expr {$u0 + ($u1 - $u0) * $y / 8.0}
}

# The first step of row r, 3 to 22.
proc skyK {r} { expr {int(floor([lindex $::skyPlace [expr {$r - 3}] 0]))} }

# The pattern of row r.
proc skyRows {r} {
    set k [skyK $r]
    set rows {}
    for {set y 0} {$y < 8} {incr y} {
        set line ""
        for {set x 0} {$x < 4} {incr x} {
            set v [expr {int(floor([skyU $r [expr {$y + 0.5}]] + 0.5)) - $k}]
            append line [string index ".ac" [expr {max(0, min(2, $v))}]]
        }
        lappend rows $line
    }
    return $rows
}

# A star: one pixel of "b" in a row of the sky.
proc starRows {r x y} {
    set rows [skyRows $r]
    lset rows $y [string replace [lindex $rows $y] $x $x b]
    return $rows
}

# The backgrounds of rows 3 to 23 for stage q.
proc skyBands {q} {
    set ramp [lindex $::skyRamps $q]
    set out {}
    for {set r 3} {$r < 23} {incr r} {
        lappend out [expr {$r < $::hillRow ? [lindex $ramp [skyK $r]] : 6}]
    }
    lappend out $::waterBand
    return $out
}

# The colors of a row of the sky for a stage: the background, then the
# byte of the screen ("a", and the color of the stars in "b"), then the
# color RAM ("c").
proc skyColors {q r} {
    set ramp [lindex $::skyRamps $q]
    set k [skyK $r]
    lassign [lrange $ramp $k [expr {$k + 2}]] c0 c1 c2
    # The stars come out in the dark: none at dusk, grey, then white.
    set star [lindex {-1 -1 12 15 1 1} $q]
    if {$star < 0 || $c0 ni {0 6}} { set star $c1 }
    list $c0 [expr {($c1 << 4) | $star}] $c2
}

# ---- The far hills ----

# Two ridges of hills, 128 wide pixels for a period, in 40 rows: a far
# ridge in dark blue with a rose rim where the sky lights it, and a near
# ridge in purple with a light blue rim, which goes to dark blue at its
# foot. Each rim has a lighter luma than the colors on its two sides.
proc ridge {x period amp phase base} {
    set t [expr {$x * 6.283185307 / $period}]
    expr {int(round($base - $amp * (0.55 * sin($t + $phase) + 0.3 * sin(3 * $t + 1.0 + $phase) + 0.15 * sin(5 * $t + 2.0))))}
}

proc farPic {} {
    set pic {}
    for {set y 0} {$y < 40} {incr y} {
        set row {}
        for {set x 0} {$x < 128} {incr x} {
            set t1 [ridge $x 128 10 0.0 14]
            set t2 [ridge [expr {$x + 37}] 64 5 1.7 27]
            if {$y >= $t2} {
                # The near ridge: a light blue rim, purple, then blue.
                # The town stands on the blue of its foot.
                set c [expr {$y - $t2 < 1 ? 14 : ($y - $t2 < 7 ? 4 : 6)}]
            } elseif {$y >= $t1} {
                # The far ridge in dark blue, with a rim of light red
                # where the low sun lights it.
                set d [expr {$y - $t1}]
                set c [expr {$d < 1 ? 10 : 6}]
            } else {
                set c -1
            }
            lappend row $c
        }
        lappend pic $row
    }
    return $pic
}

# ---- The near town ----

# The houses: {x width wall-top} in wide pixels and rows, in a picture
# 192 wide pixels by 40 rows. Black walls and roofs, a warm rim on each
# slope of a roof, lit windows in gold with an orange frame, and a dark
# brown door.
proc townPic {} {
    global houses
    for {set y 0} {$y < 40} {incr y} { set row($y) [lrepeat 192 -1] }
    set k 0
    foreach h $houses {
        lassign $h x0 w top
        set peak [expr {$top - $w / 3}]
        set mid [expr {$x0 + $w / 2.0}]
        for {set x $x0} {$x < $x0 + $w} {incr x} {
            set ry [expr {int($peak + abs($x + 0.5 - $mid) * 2.0 * ($top - $peak) / $w)}]
            for {set y [expr {max(0, $ry)}]} {$y < 40} {incr y} {
                set c 0
                if {$y == $ry} {
                    # The rim of the roof catches the glow of the sky:
                    # brighter on the side of the setting sun (the left).
                    set c [expr {$x < $mid ? 10 : 2}]
                } elseif {$y == $ry + 1 && $x < $mid && ($x & 1)} {
                    set c 2
                } elseif {$y >= $top && $y < $top + 2} {
                    # The eaves: a line of dark brown.
                    set c [expr {($x & 1) ? 9 : 0}]
                }
                lset row($y) $x $c
            }
        }
        # A chimney with a light top.
        set cx [expr {$x0 + $w / 4}]
        for {set y [expr {$peak - 3}]} {$y < $peak + 4} {incr y} {
            if {$y >= 0} {
                lset row($y) $cx [expr {$y == $peak - 3 ? 2 : 0}]
                lset row($y) [expr {$cx + 1}] 0
            }
        }
        # Two windows: gold, with a black frame and a cross bar; one
        # house in three has one dark window.
        set n 0
        foreach wx [list [expr {$x0 + $w / 4}] [expr {$x0 + 3 * $w / 4 - 2}]] {
            set lit [expr {($k + $n) % 3 != 2}]
            for {set y [expr {$top + 4}]} {$y < $top + 10 && $y < 40} {incr y} {
                for {set x $wx} {$x < $wx + 2} {incr x} {
                    set edge [expr {$y == $top + 4 || $y == $top + 9}]
                    # Gold panes with a black frame and bar: the cell of a
                    # character has one color of its own.
                    if {$lit} {
                        set c [expr {$edge || $y == $top + 6 ? 0 : 7}]
                    } else {
                        set c 0
                    }
                    lset row($y) $x $c
                }
            }
            # The light of the window on the wall under it.
            set y [expr {$top + 10}]

            incr n
        }
        # A red door at the foot of the house.
        set dx [expr {int($mid) - 1}]
        for {set y [expr {$top + 13}]} {$y < 40} {incr y} {
            if {$y < $top + 22} {
                lset row($y) $dx 2
                lset row($y) [expr {$dx + 1}] 2
            }
        }
        incr k
    }
    set pic {}
    for {set y 0} {$y < 40} {incr y} { lappend pic $row($y) }
    return $pic
}

# ---- The tiles of the street ----

# Each tile: its pattern, and the colors {a b c} for each of the 4 steps
# of light: the dark, then the edge, the middle, and the heart of the
# light of a lamp. The color RAM ("c") of steps 1, 2, and 3 is 10, 7,
# and 1: the game reads the step of a cell from its color.
# The surfaces to walk on are lighter than the town and the hills: mid
# grey with a light grey top in the moon, and brighter near a lamp.
set bmTiles {
    cobble  {{cccc aaca bbbb cbcc abaa abaa bbbb bbbb}
             {{12 11 15} {15 11 10} {15 8 7} {7 15 1}}}
    cobble2 {{cccc acaa bbbb cccb aaab aaab bbbb bbbb}
             {{12 11 15} {15 11 10} {15 8 7} {7 15 1}}}
    brick   {{cccb caab aaab bbbb cccc caaa aaaa bbbb}
             {{12 0 15} {15 0 10} {15 8 7} {7 8 1}}}
    brick2  {{cccc caaa aaaa bbbb cccb caab aaab bbbb}
             {{12 0 15} {15 0 10} {15 8 7} {7 8 1}}}
    ledge   {{cccc caca aaaa abab bbbb .bb. .b.. ....}
             {{12 11 15} {15 11 10} {15 8 7} {7 15 1}}}
    board   {{cccc aaca acaa bbbb .... .... .... ....}
             {{8 9 15} {8 9 10} {10 9 7} {7 8 1}}}
    water   {{cccc ac.a aaaa a.aa aaab abaa abbb bbbb}
             {{6 0 14} {6 0 10} {6 0 7} {6 0 1}}}
    water2  {{cccc a.ac aaaa aa.a baaa aaba bbba bbbb}
             {{6 0 14} {6 0 10} {6 0 7} {6 0 1}}}
    deep    {{aaab a.aa abbb bbab baab bbbb bbbb bbbb}
             {{6 0 14} {6 0 10} {6 0 7} {6 0 1}}}
    deep2   {{abaa aaa. bbba babb bbab bbbb bbbb bbbb}
             {{6 0 14} {6 0 10} {6 0 7} {6 0 1}}}
}

# The tiles over the backdrop: "." keeps the cell under the tile, and
# "b" is black.
set bmOver {
    post    {.c.. .c.. .c.. .c.. .c.. .c.. .c.. .c..}
    gate    {b.b. b.b. b.b. b.b. b.b. b.b. b.b. b.b.}
    gatetop {bbbb b..b b.b. b.b. b.b. b.b. b.b. b.b.}
}

# The order of the codes: the sky, the backdrop, the tiles over the
# backdrop, then the solid tiles. A post stops at the first solid tile.
proc bmBuild {} {
    global bm bmTiles bmOver C far near farW nearW B
    array set bm [list n 0 pat {} scr {} col {} key [dict create]]
    # The sky: one code for a row with no star, and 4 stars.
    set B(sky) $bm(n)
    for {set r 3} {$r < 23} {incr r} { bmNew [skyRows $r] 0 0 0 }
    set B(star) $bm(n)
    # The stars are in rows 3 to 10 (starList of build.tcl).
    for {set r 3} {$r < 11} {incr r} { bmNew [starRows $r [expr {$r % 4}] [expr {(3 * $r) % 8}]] 0 0 0 }
    set B(sky1) $bm(n)
    set B(empty) [bmNew {.... .... .... .... .... .... .... ....} 0 0 0]
    # The backdrop.
    set f [cutPicture [farPic] 12]
    set n [cutPicture [townPic] 17]
    set far {}
    foreach row $f { for {set x 0} {$x < $farW} {incr x} { lappend far [lindex $row [expr {$x % [llength $row]}]] } }
    set near {}
    foreach row $n { for {set x 0} {$x < $nearW} {incr x} { lappend near [lindex $row [expr {$x % [llength $row]}]] } }
    set B(over) $bm(n)
    # The tiles over the backdrop: the pattern, then the mask of the
    # pixels to keep, in a table of their own.
    set B(overPat) {}
    foreach {name rows} $bmOver {
        set C($name) [bmNew $rows 0 0 0]
        foreach r $rows {
            set m 0
            foreach ch [split $r ""] { set m [expr {($m << 2) | ($ch eq "." ? 3 : 0)}] }
            lappend B(overPat) $m
        }
    }
    # The lamps and the springs cover their cells: the background shows
    # round them, and a ring of light round a lit lamp.
    # An unlit lamp has a light grey frame and dark glass; a lit lamp
    # has white glass and a yellow ring.
    set C(lamp) [bmNew {.bb. bccb bccb abba .bb. .b.. .b.. .b..} 12 15 11]
    set C(lampOn) [bmNew {abba bccb bccb abba abba .b.. .b.. .b..} 7 15 1]
    set C(spring) [bmNew {.... cccc abba cccc abba cccc bbbb ....} 5 0 13]
    set C(fg) $bm(n)
    set B(lit) {}
    set B(litCol) {}
    foreach {name spec} $bmTiles {
        lassign $spec rows steps
        lassign [lindex $steps 0] a b c
        set C($name) [bmNew $rows $a $b $c]
        foreach s $steps {
            lassign $s a b c
            lappend B(lit) [expr {($a << 4) | $b}]
            lappend B(litCol) $c
        }
    }
    # The step of light of a color of the color RAM.
    set B(rank) [lrepeat 16 0]
    # The color RAM of a step in multicolor characters: red, then
    # yellow, each with bit 3 on. Step 3 is yellow too.
    foreach {col s} {10 1 15 2} { lset B(rank) $col $s }
    # The sky of each stage: for rows 3 to 22 the byte of the screen and
    # the color RAM.
    set B(skyTab) {}
    for {set q 0} {$q < 6} {incr q} {
        for {set r 3} {$r < 23} {incr r} {
            lassign [skyColors $q $r] bg s c
            lappend B(skyTab) $s $c
        }
    }
    # Pad the patterns of the codes to 8 bytes for each code.
    puts stderr "bitmap codes: $bm(n) (sky [expr {$B(sky1)}], backdrop [expr {$B(over) - $B(sky1)}], tiles [expr {$bm(n) - $B(over)}])"
}

# The pool of a lamp: the step of light for 10 rows from 3 rows above
# the lamp and 11 columns.
proc bmPool {} {
    set out {}
    for {set dy -3} {$dy < 7} {incr dy} {
        for {set dx -5} {$dx <= 5} {incr dx} {
            set d [expr {hypot($dx, $dy < 0 ? 1.5 * $dy : 0.8 * $dy)}]
            lappend out [expr {$d <= 2.3 ? 3 : ($d <= 3.8 ? 2 : ($d <= 5.3 ? 1 : 0))}]
        }
    }
    return $out
}

# The logo of the title in colors: each letter goes from a white top
# edge through gold to orange and red at its foot in an ordered dither,
# with the black shadow of logoPicture.
proc logoColors {} {
    set pic {}
    set y 0
    foreach r [logoPicture LAMPLIGHTER] {
        set row {}
        set x 0
        foreach ch [split $r ""] {
            switch $ch {
                . { lappend row -1 }
                b { lappend row 0 }
                default {
                    set t [expr {$y / 27.0}]
                    set d [bay $x $y]
                    if {$y < 2} {
                        set c 1
                    } elseif {$t < 0.45} {
                        set c [expr {$d < ($t - 0.1) / 0.35 * 0.5 ? 8 : 7}]
                    } elseif {$t < 0.8} {
                        set c [expr {$d < ($t - 0.45) / 0.35 ? 2 : 8}]
                        if {$t < 0.55 && $c == 8 && $d > 0.6} { set c 7 }
                    } else {
                        set c [expr {$d < 0.5 ? 2 : 9}]
                    }
                    lappend row $c
                }
            }
            incr x
        }
        lappend pic $row
        incr y
    }
    return $pic
}
