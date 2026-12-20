# The characters of Lamplighter for the Commodore 64. Rows 3 to 24 of
# a street are multicolor characters. A character has 4 wide pixels by
# 8 rows. Its 4 values are the background ($D021), the 2 shared colors
# ($D022 and $D023), and the color RAM of its cell, from 0 to 7. The
# raster table sets the 3 shared colors for each band of rows, so each
# band has its own greys, blues, and oranges from the 16 colors.
#
# build.tcl sources this file after bitmap.tcl. The codes of bitmap.tcl
# stay the codes of the cells: a code is the character of its number.
# The tiles, the lamps, and the tiles over the backdrop have a second
# character for the band of the street, after the last code. The free
# characters after those are the pool: the game composes a post or a
# bar of the gate over the backdrop in a character of the pool.
#
# The bands:
# - The sky, rows 3 to 11: the background and the 2 shared colors are
#   the 3 steps of the ramp of the row, for each stage of the night. A
#   star is a pixel of the color RAM.
# - The hills, rows 12 to 16, the town, rows 17 to 21, and the street,
#   rows 22 to 24: 2 shared colors for each band, which the build fits
#   to the codes of the band. The background of the hills is the sky.
#
# Copyright (c) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The bands of rows with fixed shared colors: name, first row, last row,
# and the shared colors, or {} for the build to fit them. The hills
# and the town share the light red in $D022: one write less. The VIC-II
# shows a sprite in front of the background and of $D022, and behind
# $D023 and the color RAM. The halo of a lamp is a sprite, so the black
# of the houses is $D023, and the light red of the roofs is $D022. The
# street has dark grey and mid grey: the cobbles, with a white top in
# the color RAM that the light of a lamp turns red, then yellow.
set chBands {hills 12 16 {10 4} town 17 21 {10 0} street 22 24 {11 12}}
# The background of the town and the street: dark blue.
set chBg 6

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

# The 2 shared colors with the least error over the codes ks, each
# with weight w.
proc chShared {ks bg} {
    set ns {}
    foreach {k w} $ks { lappend ns [codeColors $k] $w }
    set best {0 0}
    set be 1e18
    for {set s1 0} {$s1 < 16} {incr s1} {
        for {set s2 [expr {$s1 + 1}]} {$s2 < 16} {incr s2} {
            set e 0
            foreach {n w} $ns {
                set e [expr {$e + $w * [lindex [chFit $n $bg $s1 $s2] 1]}]
                if {$e >= $be} break
            }
            if {$e < $be} { set be $e; set best [list $s1 $s2] }
        }
    }
    return $best
}

# The character of code k with the shared colors s1 and s2: its 8 bytes
# and its color RAM, with bit 3 on for multicolor.
proc chChar {k bg s1 s2} {
    global bm
    set n [codeColors $k]
    set c [lindex [chFit $n $bg $s1 $s2] 0]
    set s [lindex $bm(scr) $k]
    set slots [list -1 [expr {$s >> 4}] [expr {$s & 15}] [lindex $bm(col) $k]]
    set map {0}
    foreach x [lrange $slots 1 end] { lappend map [lindex [chPick $x $bg $s1 $s2 $c] 0] }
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

# Builds the characters: CH(chars) the bytes, CH(ccol) the color RAM of
# each, CH(shared) the 2 shared colors of each band, and CH(street) the
# number of the first character of the street band.
proc chBuild {} {
    global bm B C CH far near chBands chBg
    # The codes of each band: the hills and the town from their
    # pictures, and the tiles in the town and the street.
    set tiles {}
    for {set k $B(over)} {$k < $bm(n)} {incr k} { lappend tiles $k 4 }
    set use(hills) {}
    foreach k [lsort -unique $far] { lappend use(hills) $k 1 }
    set use(town) $tiles
    foreach k [lsort -unique $near] { lappend use(town) $k 1 }
    set use(street) $tiles
    foreach {name r0 r1 fixed} $chBands {
        set CH(shared,$name) [expr {[llength $fixed] ? $fixed : [chShared $use($name) [expr {$name eq "hills" ? -1 : $chBg}]]}]
        puts stderr "chars: $name rows $r0-$r1 shared $CH(shared,$name)"
    }
    set CH(chars) {}
    set CH(ccol) {}
    chSky
    # The backdrop: the far codes in the hills, the others in the town.
    set farSet [lsort -unique $far]
    for {set k [expr {$B(sky1) + 1}]} {$k < $B(over)} {incr k} {
        if {$k in $farSet} {
            lassign $CH(shared,hills) s1 s2
            lassign [chChar $k -1 $s1 $s2] bytes col
        } else {
            lassign $CH(shared,town) s1 s2
            lassign [chChar $k $chBg $s1 $s2] bytes col
        }
        lappend CH(chars) {*}$bytes
        lappend CH(ccol) $col
    }
    # The tiles in the town, then in the street.
    foreach band {town street} {
        if {$band eq "street"} { set CH(street) [llength $CH(ccol)] }
        lassign $CH(shared,$band) s1 s2
        for {set k $B(over)} {$k < $bm(n)} {incr k} {
            # A post and a lamp stay in front of the halo: no $D022.
            set f1 [expr {$k in [list $C(post) $C(lamp) $C(lampOn)] ? -1 : $s1}]
            lassign [chChar $k $chBg $f1 $s2] bytes col
            lappend CH(chars) {*}$bytes
            lappend CH(ccol) $col
        }
    }
    # The color RAM of the steps of light of each tile: its own, then
    # red, yellow, and white.
    set B(litCol) {}
    for {set k $C(fg)} {$k < $bm(n)} {incr k} {
        lappend B(litCol) [lindex $CH(ccol) $k] 10 15 15
    }
    # The values that the characters of each row of the hills use.
    for {set r 12} {$r <= 16} {incr r} {
        set u {}
        set i [expr {($r - 12) * $::farW}]
        foreach k [lrange $far $i [expr {$i + $::farW - 1}]] {
            foreach b [lrange $CH(chars) [expr {8 * $k}] [expr {8 * $k + 7}]] {
                for {set j 0} {$j < 8} {incr j 2} { lappend u [expr {($b >> $j) & 3}] }
            }
        }
        set CH(hillUse,$r) [lsort -unique $u]
    }
    if {$::chSearchOn} {
        chSearch
        # The sky again with the new map.
        set rest [lrange $CH(chars) [expr {8 * ($B(sky1) + 1)}] end]
        set restc [lrange $CH(ccol) [expr {$B(sky1) + 1}] end]
        set CH(chars) {}
        set CH(ccol) {}
        chSky
        lappend CH(chars) {*}$rest
        lappend CH(ccol) {*}$restc
    }
    set CH(pool) [llength $CH(ccol)]
    if {$CH(pool) > 240} { error "chars: $CH(pool) characters, and the pool needs 16" }
    puts stderr "chars: $CH(pool) characters, the pool from $CH(pool)"
}

# The characters of the sky, codes 0 to B(sky1), to CH(chars) and
# CH(ccol).
proc chSky {} {
    global B CH bm
    # The sky: "." and "a" of row r take the registers of chMap. A star,
    # "b", is the color RAM: white. From row 12 "." is the background.
    for {set k 0} {$k <= $B(sky1)} {incr k} {
        set r [expr {$k < $B(sky1) ? 3 + ($k - $B(sky)) % 20 : 23}]
        if {$r < 12} {
            lassign [lindex $::chMap [expr {$r - 3}]] d a
            set map [list $d $a 3 [expr {3 - $d - $a}]]
        } else {
            set map {0 1 3 2}
        }
        foreach byte [lrange $bm(pat) [expr {8 * $k}] [expr {8 * $k + 7}]] {
            set b 0
            for {set i 6} {$i >= 0} {incr i -2} {
                set b [expr {($b << 2) | [lindex $map [expr {($byte >> $i) & 3}]]}]
            }
            lappend CH(chars) $b
        }
        lappend CH(ccol) 9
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

# The values of "." and "a" in the sky characters of rows 3 to 11:
# registers 0, 1, or 2. chSearch found this map; `build.tcl -skymap`
# runs the search again and prints the map. The search takes 2 minutes.
set chMap {{0 2} {1 2} {2 1} {2 1} {1 2} {1 2} {2 1} {0 1} {1 0}}
set chSearchOn 0

# The need of rows 3 to 24 for stage q.
proc chNeeds {q} {
    global CH chMap
    set ramp [lindex $::skyRamps $q]
    set bands [skyBands $q]
    lassign $CH(shared,hills) h1 h2
    lassign $CH(shared,town) t1 t2
    lassign $CH(shared,street) s1 s2
    set out {}
    for {set r 3} {$r <= 24} {incr r} {
        if {$r < 12} {
            set k [skyK $r]
            set px [join [skyRows $r] ""]
            lassign [lindex $chMap [expr {$r - 3}]] d a
            set row {- - -}
            if {[string first . $px] >= 0} { lset row $d [lindex $ramp $k] }
            if {[string first a $px] >= 0} { lset row $a [lindex $ramp [expr {$k + 1}]] }
        } elseif {$r <= 16} {
            # A register that no character of the row of the hills uses
            # is free.
            set row {- - -}
            foreach j {0 1 2} v [list [lindex $bands [expr {$r - 3}]] $h1 $h2] {
                if {$j in $CH(hillUse,$r)} { lset row $j $v }
            }
        } elseif {$r <= 21} {
            set row [list $::chBg $t1 $t2]
        } else {
            # The background of rows 22 to 24 is the water: the glints
            # change it, so it has a write of its own (16 + the color).
            set row [list [expr {16 + $::waterBand}] $s1 $s2]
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
        set have -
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

# The cost of a map of the sky: the lines of all the stages.
proc chCost {} {
    set n 0
    foreach q {0 1 2 3 4 5} { incr n [lindex [chLines [chWrites [chNeeds $q]]] 0] }
    return $n
}

# Searches the map of the sky: each row takes the best of its 6 pairs
# of registers with the other rows fixed, until no row gets better.
proc chSearch {} {
    global chMap
    set chMap {}
    for {set r 3} {$r < 12} {incr r} {
        set k [skyK $r]
        lappend chMap [list [expr {$k % 3}] [expr {($k + 1) % 3}]]
    }
    set start [chCost]
    set pairs {{0 1} {0 2} {1 0} {1 2} {2 0} {2 1}}
    set top $start
    set topMap $chMap
    # Starts from the rotation, then from maps of a fixed sequence of
    # numbers.
    set seed 11
    for {set run 0} {$run < 12} {incr run} {
        if {$run > 0} {
            set chMap {}
            for {set i 0} {$i < 9} {incr i} {
                set seed [expr {($seed * 1103 + 4271) % 9973}]
                lappend chMap [lindex $pairs [expr {$seed % 6}]]
            }
        }
        set best [chCost]
        set more 1
        while {$more} {
            set more 0
            for {set i 0} {$i < 9} {incr i} {
                foreach pair $pairs {
                    set old [lindex $chMap $i]
                    lset chMap $i $pair
                    set c [chCost]
                    if {$c < $best} { set best $c; set more 1 } else { lset chMap $i $old }
                }
            }
        }
        if {$best < $top} { set top $best; set topMap $chMap }
    }
    set chMap $topMap
    puts stderr "chars: the sky needs $top raster lines in 6 stages, from $start: $chMap"
}

# The raster table of stage q from line 75: {line register value} for
# each write, then the line of the water and the end of the frame.
proc chTable {q} {
    lassign [chLines [chWrites [chNeeds $q]]] n ws
    set out {}
    foreach w $ws {
        lassign $w r j v
        lappend out [expr {51 + 8 * $r}] [expr {0x21 + $j}] 0xd0 [expr {$v & 15}]
    }
    return $out
}
