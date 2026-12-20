# The characters of Lamplighter for the Commodore 64. Rows 3 to 24 of
# a street are multicolor characters. A character has 4 wide pixels by
# 8 rows. Its 4 values are the background ($D021), the 2 shared colors
# ($D022 and $D023), and the color RAM of its cell, from 0 to 7. The
# raster table sets the 3 shared colors for each band of rows, so each
# band has its own greys, blues, and oranges from the 16 colors.
#
# build.tcl sources this file after bitmap.tcl. The codes of bitmap.tcl
# stay the codes of the cells: a code of the sky or the backdrop is the
# character of its number. A tile has a character for each band: the
# table vmap gives the character of a tile in the town, in the street,
# and high: in the sky and the hills, rows 3 to 16. The free characters after those are the
# pool: the game composes a post or a bar of the gate over the backdrop
# in a character of the pool.
#
# The VIC-II shows a sprite in front of the background and $D022, and
# behind $D023 and the color RAM. The halo of a lamp is a sprite, so the
# black of the houses, a post, and a lamp are in $D023 or the color RAM.
#
# The bands:
# - The sky, rows 3 to 11: the background and $D022 are the 2 colors of
#   the dither of the row, so a sprite (a halo, the moth, the hero) is
#   in front of the sky. Step i of the ramp of the stage is in $D022
#   when i is even, else in the background: a step down the ramp is one
#   write. A star is the color RAM: white. $D023 is mid grey for the
#   tiles, as in the hills.
# - The hills, rows 12 to 14: the sky as the background, light red in
#   $D022, and mid grey for the tiles in $D023. Rows 15 and 16: blue as
#   the background, and purple in the color RAM.
# - The town, rows 17 to 21: blue, mid grey, and black. The windows are
#   yellow and the roofs red in the color RAM.
# - The street, rows 22 to 24: the water blue (the glints change it),
#   dark grey, and mid grey. The top of the cobbles is white in the
#   color RAM; the light of a lamp turns it red, then yellow.
#
# Copyright (c) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The shared colors of the town and the street, the grey of the tiles
# in rows 3 to 16, and the background of the town.
set chTown {12 0}
set chStreet {11 12}
set chHigh 12
set chBg 6
# The top of the water in the color RAM: light blue (14) is not one of
# the 8 colors of the color RAM.
set chWaterTop 3

# The colors of a code that its pattern uses, with the count of pixels.
proc codeColors {k} {
    global bm
    set pat [lrange $bm(pat) [expr {8 * $k}] [expr {8 * $k + 7}]]
    set s [lindex $bm(scr) $k]
    set slots [list -1 [expr {$s >> 4}] [expr {$s & 15}] [lindex $bm(col) $k]]
    set n [dict create]
    foreach byte $pat {
        for {set i 6} {$i >= 0} {incr i -2} {
            set v [expr {($byte >> $i) & 3}]
            if {$v} { dict incr n [lindex $slots $v] }
        }
    }
    return $n
}

# The colors as VICE shows them, for the distance of two colors in the
# fit of a character: the brightness counts most, then the hue.
set chRgb {
    {0 0 0} {255 255 255} {174 71 93} {128 233 209} {145 90 188} {120 188 99}
    {16 79 165} {255 248 148} {195 96 69} {143 68 0} {236 133 155} {98 98 98}
    {148 148 148} {204 255 183} {88 151 236} {205 205 205}
}
proc chDist {a b} {
    lassign [lindex $::chRgb $a] r1 g1 b1
    lassign [lindex $::chRgb $b] r2 g2 b2
    set y [expr {0.299 * ($r1 - $r2) + 0.587 * ($g1 - $g2) + 0.114 * ($b1 - $b2)}]
    set u [expr {($b1 - $b2) - $y}]
    set v [expr {($r1 - $r2) - $y}]
    expr {2 * $y * $y + ($u * $u + $v * $v)}
}

# The best value for color x: 1 or 2 for a shared color, 0 for the
# background, 3 for the color RAM c. bg is -1 when it changes.
proc chPick {x bg s1 s2 c} {
    set best 0
    set bd 1e12
    foreach v {1 2 0 3} col [list $s1 $s2 $bg $c] {
        if {$col < 0} continue
        set d [chDist $x $col]
        if {$d < $bd} { set bd $d; set best $v }
    }
    list $best $bd
}

# The best color RAM, 0 to 7, for the colors n of a code with shared
# colors s1 and s2: the color and the error.
proc chFit {n bg s1 s2} {
    set best 0
    set be 1e18
    for {set c 0} {$c < 8} {incr c} {
        set e 0
        dict for {x k} $n { set e [expr {$e + $k * [lindex [chPick $x $bg $s1 $s2 $c] 1]}] }
        if {$e < $be} { set be $e; set best $c }
    }
    list $best $be
}

# The character of code k with the background bg and the shared colors
# s1 and s2 (-1: not for this code): its 8 bytes and its color RAM, with
# bit 3 on for multicolor. c, when it is given, is the color RAM, and
# the third color of the code ("c" of its pattern) goes there.
proc chChar {k bg s1 s2 {c -1}} {
    global bm
    set n [codeColors $k]
    set own [expr {$c >= 0}]
    if {!$own} { set c [lindex [chFit $n $bg $s1 $s2] 0] }
    set s [lindex $bm(scr) $k]
    set slots [list -1 [expr {$s >> 4}] [expr {$s & 15}] [lindex $bm(col) $k]]
    set map {0}
    foreach x [lrange $slots 1 end] { lappend map [lindex [chPick $x $bg $s1 $s2 $c] 0] }
    if {$own} { lset map 3 3 }
    set out {}
    foreach byte [lrange $bm(pat) [expr {8 * $k}] [expr {8 * $k + 7}]] {
        set b 0
        for {set i 6} {$i >= 0} {incr i -2} {
            set b [expr {($b << 2) | [lindex $map [expr {($byte >> $i) & 3}]]}]
        }
        lappend out $b
    }
    list $out [expr {$c | 8}]
}

# Adds a character to CH(chars) and CH(ccol), and gives its number.
proc chAdd {bytes col} {
    global CH
    lappend CH(chars) {*}$bytes
    lappend CH(ccol) $col
    expr {[llength $CH(ccol)] - 1}
}

# Builds the characters: CH(chars) the bytes, CH(ccol) the color RAM of
# each, CH(vmap) the character of each tile in the town, the street,
# and high, and CH(pool) the first character of the pool.
proc chBuild {} {
    global bm B C CH far chTown chStreet chHigh chBg
    set CH(chars) {}
    set CH(ccol) {}
    chSky
    # The backdrop: the hills of rows 12 to 14 on the sky with light red
    # in $D022, the hills of rows 15 and 16 on blue, and the town.
    set n [expr {[llength $far] / $::farW}]
    # The group of rows of each code of the hills: 0 for rows 12 to 14,
    # 1 for rows 15 and 16, 2 for a code in both.
    for {set i 0} {$i < [llength $far]} {incr i} {
        set k [lindex $far $i]
        set g [expr {$i / $::farW >= 3}]
        set row($k) [expr {[info exists row($k)] && $row($k) != $g ? 2 : $g}]
    }
    for {set k [expr {$B(sky1) + 1}]} {$k < $B(over)} {incr k} {
        if {![info exists row($k)]} {
            lassign [chChar $k $chBg {*}$chTown] bytes col
        } elseif {$row($k) == 0} {
            lassign [chChar $k -1 10 -1] bytes col
        } elseif {$row($k) == 1} {
            lassign [chChar $k $chBg -1 -1] bytes col
        } else {
            # A code in both groups: only the color RAM.
            lassign [chChar $k -1 -1 -1] bytes col
        }
        if {[chAdd $bytes $col] != $k} { error "chars: code $k" }
    }
    # The tiles. A post and a lamp stay in front of the halo: no $D022.
    # A post is only the color RAM.
    set front [list $C(post) $C(lamp) $C(lampOn)]
    set high [list $C(post) $C(lamp) $C(lampOn) $C(ledge) $C(board)]
    set CH(vmap) {}
    foreach band {town street high} {
        for {set k $B(over)} {$k < $bm(n)} {incr k} {
            switch $band {
                town { lassign $chTown s1 s2; set bg $chBg }
                street { lassign $chStreet s1 s2; set bg $chBg }
                high { set s1 -1; set s2 $chHigh; set bg -1 }
            }
            if {$band eq "high" && $k ni $high} {
                lappend CH(vmap) [lindex $CH(vmap) [expr {$k - $B(over)}]]
                continue
            }
            if {$k in $front} { set s1 -1 }
            if {$k == $C(post)} { set s2 -1 }
            set c -1
            if {$k in [list $C(water) $C(water2)]} {
                # The water: the blue background, its dark waves in
                # $D022, and its light top in the color RAM, which the
                # light of a lamp changes.
                set s2 -1
                set c $::chWaterTop
            }
            lassign [chChar $k $bg $s1 $s2 $c] bytes col
            if {$band eq "town" && $k != [llength $CH(ccol)]} { error "chars: tile $k" }
            lappend CH(vmap) [chAdd $bytes $col]
        }
    }
    # The color RAM of the steps of light of each tile: its own, then
    # red, yellow, and yellow.
    set B(litCol) {}
    for {set k $C(fg)} {$k < $bm(n)} {incr k} {
        lappend B(litCol) [lindex $CH(ccol) $k] 10 15 15
    }
    set CH(pool) [llength $CH(ccol)]
    if {$CH(pool) > 240} { error "chars: $CH(pool) characters, and the pool needs 16" }
    puts stderr "chars: $CH(pool) characters, the pool from $CH(pool)"
}

# The characters of the sky, codes 0 to B(sky1), to CH(chars) and
# CH(ccol). Step i of the ramp is in $D022 (1) when i is even, else in
# the background (0). A star, "b", is the color RAM: white. From row 12
# "." is the background.
proc chSky {} {
    global B CH bm
    for {set k 0} {$k <= $B(sky1)} {incr k} {
        if {$k < $B(star)} {
            set r [expr {3 + $k - $B(sky)}]
        } elseif {$k < $B(sky1)} {
            set r [expr {3 + $k - $B(star)}]
        } else {
            set r 23
        }
        if {$r < 12} {
            set s [skyK $r]
            set map [list [expr {1 - $s % 2}] [expr {$s % 2}] 3 2]
        } else {
            set map {0 1 3 2}
        }
        set bytes {}
        foreach byte [lrange $bm(pat) [expr {8 * $k}] [expr {8 * $k + 7}]] {
            set b 0
            for {set i 6} {$i >= 0} {incr i -2} {
                set b [expr {($b << 2) | [lindex $map [expr {($byte >> $i) & 3}]]}]
            }
            lappend bytes $b
        }
        chAdd $bytes 9
    }
}

# ---- The raster table ----
#
# An interrupt of the raster costs about 250 cycles, so the table has
# as few lines as it can. The need of row r for stage q is a list of 3
# values for the background, $D022, and $D023: a color, or "-" when the
# row does not show that register. A write can go on any line from the
# row after the last row that shows the old color to the row that shows
# the new one; the scheduler puts the writes on as few lines as it can.

# The need of rows 3 to 24 for stage q.
proc chNeeds {q} {
    global chTown chStreet chHigh chBg
    set ramp [lindex $::skyRamps $q]
    set bands [skyBands $q]
    set out {}
    for {set r 3} {$r <= 24} {incr r} {
        if {$r < 12} {
            set k [skyK $r]
            set px [join [skyRows $r] ""]
            set row [list - - $chHigh]
            if {[string first . $px] >= 0} { lset row [expr {1 - $k % 2}] [lindex $ramp $k] }
            if {[string first a $px] >= 0} { lset row [expr {$k % 2}] [lindex $ramp [expr {$k + 1}]] }
        } elseif {$r <= 14} {
            set row [list [lindex $bands [expr {$r - 3}]] 10 $chHigh]
        } elseif {$r <= 16} {
            set row [list $chBg - $chHigh]
        } elseif {$r <= 21} {
            set row [list $chBg {*}$chTown]
        } else {
            # The background of rows 22 to 24 is the water: the glints
            # change it, so it has a write of its own (16 + the color).
            set row [list [expr {16 + $::waterBand}] {*}$chStreet]
        }
        lappend out $row
    }
    return $out
}

# The writes of a stage: {row register color} with the window of rows
# where it can go: {first last register color}, then the lines.
proc chWrites {needs} {
    set ws {}
    for {set j 0} {$j < 3} {incr j} {
        # $D022 and $D023 keep their color of row 24 from the frame
        # before: rows 0 to 2 are text. Line 30 sets the background.
        set have [expr {$j ? [lindex $needs end $j] : 0}]
        set free 3
        set r 3
        foreach row $needs {
            set v [lindex $row $j]
            if {$v ne "-"} {
                if {$v ne $have} { lappend ws [list $free $r $j $v] }
                set have $v
                set free [expr {$r + 1}]
            }
            incr r
        }
    }
    return $ws
}

# Puts the writes on lines: row 3 (line 75) is a line in any case. Then
# each write whose window has no line takes the last row of its window.
proc chLines {ws} {
    set rows {3}
    foreach w [lsort -integer -index 1 $ws] {
        lassign $w a b
        set ok 0
        foreach r $rows { if {$r >= $a && $r <= $b} { set ok 1; break } }
        if {!$ok} { lappend rows $b }
    }
    set out {}
    foreach w $ws {
        lassign $w a b j v
        # The first line in the window.
        set best 99
        foreach r $rows { if {$r >= $a && $r <= $b && $r < $best} { set best $r } }
        lappend out [list $best $j $v]
    }
    list [llength $rows] [lsort -integer -index 0 [lsort -integer -index 1 $out]]
}

# The raster table of stage q: the writes from line 75, and the writes
# of line 250, as {line register 0xd0 value}.
proc chTable {q} {
    lassign [chLines [chWrites [chNeeds $q]]] n ws
    set out {}
    set end {}
    foreach w $ws {
        lassign $w r j v
        set e [list [expr {0x21 + $j}] 0xd0 [expr {$v & 15}]]
        # $D022 and $D023 for row 3 go on line 250 of the frame before:
        # line 75 has the time for 2 writes before the first pixel.
        if {$r == 3 && $j > 0} {
            lappend end 250 {*}$e
        } else {
            lappend out [expr {51 + 8 * $r}] {*}$e
        }
    }
    list $out $end
}
