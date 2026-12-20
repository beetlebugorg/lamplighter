# Builds Lamplighter for the NES with the NES board of ztcl::c64. Reads
# the levels of core/levels.tcl, draws each street (nes/draw.tcl), cuts
# the pictures into the tiles of the CHR ROM and the columns of the
# nametables, and puts the tables in the PRG ROM in front of
# nes/lamplighter.tcl. The cartridge is NROM-256: 32 KB of PRG ROM and
# 8 KB of CHR ROM.
#
#   ztcl --allow file,channels,package --tclsh nes/build.tcl ?-o FILE?
#   ztcl --allow file,channels,package --tclsh nes/build.tcl -check ?FRAMES? ?LEVEL?
#   ztcl --allow file,channels,package --tclsh nes/build.tcl -shots ?LEVEL?
#   ztcl --allow file,channels,package --tclsh nes/build.tcl -script FILE
#   ztcl --allow file,channels,package --tclsh nes/build.tcl -demo ?LEVEL?
#
# With no option the build writes build/lamplighter.nes. -check runs the
# game in the simulator of ztcl::c64 (the NES board) with a fixed input:
# the hero runs to the right and jumps at a wall. The game prints each
# lamp, street, and level, and the check prints the cycles of the worst
# frame of each level and the late frames. FRAMES is the most frames of
# a level, and LEVEL the first level, 1 to 5; with no LEVEL the check
# runs each level on its own. -shots writes pictures of the simulator to
# build/shots/. -script writes the whole script of the subset. -demo
# writes build/lamplighter-demo.nes, which plays by itself with the input
# of -check, from LEVEL.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set here [file dirname [file normalize [info script]]]
set root [file dirname $here]
source [file join $root core levels.tcl]
source [file join $root c64 art.tcl]
source [file join $here art.tcl]
source [file join $here draw.tcl]

# ---- The tiles ----
#
# The background uses the pattern table at $0000 and the sprites the one
# at $1000. Tile 0 is empty (the sky), tile 1 is solid black (color 1).

# Two sets of tiles: set 0 is the table at $0000, for the streets and
# the bar; set 1 is the table at $1000, for the sprites and the title.
# The title shows the table at $1000 as its background.
set tileList {}
set tileList1 {}
array set tileIdx {}
array set tileIdx1 {}
set tileSet 0

proc tileOf {bytes} {
    if {$::tileSet} {
        upvar #0 tileList1 list tileIdx1 idx
    } else {
        upvar #0 tileList list tileIdx idx
    }
    if {[info exists idx($bytes)]} { return $idx($bytes) }
    set n [llength $list]
    lappend list $bytes
    set idx($bytes) $n
    return $n
}

tileOf [lrepeat 16 0]
tileOf [concat [lrepeat 8 255] [lrepeat 8 0]]

# A glyph of the font: color 3 on black (color 1).
proc glyphTile {rows} {
    set lo {255}
    set hi {0}
    foreach r $rows {
        set b 0
        foreach c [split $r ""] { set b [expr {($b << 1) | ($c eq "#")}] }
        set b [expr {$b << 2}]
        lappend lo 255
        lappend hi $b
    }
    return [concat $lo $hi]
}

# The tile of each character of the text: a space is black.
array set charTile {}
set charTile(\ ) 1
array set glyphs $font
# The digits come first, in order; a letter gets its tile at its first
# use in a text.
foreach ch {0 1 2 3 4 5 6 7 8 9 /} { set charTile($ch) [tileOf [glyphTile $glyphs($ch)]] }

# The cells of the bar of the light: 0 to 8 pixels of gold on black,
# with a frame of color 2.
for {set n 0} {$n <= 8} {incr n} {
    set fill [expr {(0xff00 >> $n) & 0xff}]
    set lo {}
    set hi {}
    foreach y {0 1 2 3 4 5 6 7} {
        if {$y == 0 || $y == 7} {
            lappend lo 255
            lappend hi 0
        } elseif {$y == 1 || $y == 6} {
            lappend lo 0
            lappend hi 255
        } else {
            lappend lo [expr {255}]
            lappend hi [expr {$fill}]
        }
    }
    set barTile($n) [tileOf [concat $lo $hi]]
}

# The tile bytes of a text.
proc textTiles {text} {
    set out {}
    foreach ch [split [string toupper $text] ""] {
        if {![info exists ::charTile($ch)]} { set ::charTile($ch) [tileOf [glyphTile $::glyphs($ch)]] }
        lappend out $::charTile($ch)
    }
    return $out
}

# ---- The sprites ----

# The 16 bytes of a tile of a sprite from 8 rows of "." and digits.
proc spriteTile {rows} {
    set lo {}
    set hi {}
    foreach r $rows {
        set l 0
        set h 0
        foreach c [split $r ""] {
            set v [expr {$c eq "." ? 0 : $c}]
            set l [expr {($l << 1) | ($v & 1)}]
            set h [expr {($h << 1) | ($v >> 1)}]
        }
        lappend lo $l
        lappend hi $h
    }
    return [concat $lo $hi]
}

# The sprite table: pairs of tiles for the 8x16 mode. The hero: 4
# frames of a left and a right half; then the flames, the spark, the 3
# hull pieces, and the dot of sprite 0.
proc spriteTable {} {
    global flames spark hulls dot S
    set out {}
    set n 0
    foreach g [heroFrames] {
        foreach half {0 1} {
            set rows [lmap r $g { string range $r [expr {8 * $half}] [expr {8 * $half + 7}] }]
            lappend out {*}[spriteTile [lrange $rows 0 7]] {*}[spriteTile [lrange $rows 8 15]]
        }
    }
    set S(hero) 1
    set n 16
    set S(flame) [expr {$n + 1}]
    foreach f $flames {
        lappend out {*}[spriteTile [lrange $f 0 7]] {*}[spriteTile [lrange $f 8 15]]
        incr n 2
    }
    set S(spark) [expr {$n + 1}]
    lappend out {*}[spriteTile [lrange $spark 0 7]] {*}[spriteTile [lrange $spark 8 15]]
    incr n 2
    set S(hull) [expr {$n + 1}]
    foreach h $hulls {
        lappend out {*}[spriteTile [lrange $h 0 7]] {*}[spriteTile [lrange $h 8 15]]
        incr n 2
    }
    set S(dot) [expr {$n + 1}]
    lappend out {*}[spriteTile [lrange $dot 0 7]] {*}[spriteTile [lrange $dot 8 15]]
    return $out
}

# ---- The streets ----

# The tile numbers of a cut picture: 26 rows of 32.
proc tileNumbers {tiles} { lmap row $tiles { lmap t $row { tileOf $t } } }

# The code of a column of 26 tile numbers. A byte c from 1 to 63 and
# a tile is a run of c copies of the tile; c from 64 to 127 and two
# tiles is c - 63 copies of the pair, as the rows of the bricks; c from
# 128 to 255 has c - 127 tiles after it.
proc rle {col} {
    set out {}
    set lit {}
    set i 0
    set n [llength $col]
    while {$i < $n} {
        set t [lindex $col $i]
        set j $i
        while {$j < $n && [lindex $col $j] == $t && $j - $i < 63} { incr j }
        set run [expr {$j - $i}]
        set pairs 0
        if {$i + 1 < $n} {
            set u [lindex $col [expr {$i + 1}]]
            set j2 $i
            while {$j2 + 1 < $n && [lindex $col $j2] == $t && [lindex $col [expr {$j2 + 1}]] == $u && $pairs < 64} {
                incr j2 2
                incr pairs
            }
        }
        if {$run >= 3 && $run >= 2 * $pairs} {
            if {$lit ne ""} { lappend out [expr {127 + [llength $lit]}] {*}$lit; set lit {} }
            lappend out $run $t
            incr i $run
        } elseif {$pairs >= 2} {
            if {$lit ne ""} { lappend out [expr {127 + [llength $lit]}] {*}$lit; set lit {} }
            lappend out [expr {63 + $pairs}] $t [lindex $col [expr {$i + 1}]]
            incr i [expr {2 * $pairs}]
        } else {
            lappend lit $t
            incr i
        }
    }
    if {$lit ne ""} { lappend out [expr {127 + [llength $lit]}] {*}$lit }
    return $out
}

# The changes of tiles between two cut pictures, in the rows and the
# columns of the box: a list of {offset tile}, offset = 32 * row + col of
# the nametable.
proc tileDiff {base other} {
    set out {}
    for {set r 0} {$r < 26} {incr r} {
        set a [lindex $base $r]
        set b [lindex $other $r]
        for {set c 0} {$c < 32} {incr c} {
            if {[lindex $a $c] != [lindex $b $c]} {
                lappend out [expr {32 * ($r + 4) + $c}] [tileOf [lindex $b $c]]
            }
        }
    }
    return $out
}

# The areas of light of a lamp at x, y of the main game: the areas of
# 16 by 16 within reach, nearest first, as bytes 4 * attribute + quarter,
# with the areas of the head first. An area of the sky gets no light.
proc lightList {pic x y} {
    set cx [sx $x]
    set cy [sy $y]
    set out {}
    for {set gy 5} {$gy < 15} {incr gy} {
        for {set gx 0} {$gx < 16} {incr gx} {
            set dx [expr {16 * $gx + 8 - $cx}]
            set dy [expr {(16 * $gy + 8 - $cy) * 1.5}]
            set d [expr {sqrt($dx * $dx + $dy * $dy)}]
            set head [expr {abs($dx) <= 11 && abs(16 * $gy + 8 - $cy) <= 12}]
            if {$d > 44 && !$head} continue
            if {!$head && [areaClass $pic [expr {16 * $gx}] [expr {16 * $gy - 32}]] == 0} continue
            set q [expr {($gx & 1) | (($gy & 1) << 1)}]
            set at [expr {8 * ($gy >> 1) + ($gx >> 1)}]
            lappend out [list [expr {$head ? -1 : $d}] [expr {4 * $at + $q}]]
        }
    }
    return [lmap e [lsort -real -index 0 $out] { lindex $e 1 }]
}

# Draws and cuts each street, and the changes of its lamps, its boards,
# and its gate. Fills the arrays ST (the columns and the attributes of
# each street) and the lists of the patches.
proc streets {} {
    global levels ST lampPatch lampLight crmBreak crmFix gateOpen streetCount
    set s 0
    set lampPatch {}
    set lampLight {}
    set crmBreak {}
    set crmFix {}
    set gateOpen {}
    foreach level $levels {
        lassign $level name sts
        set at 0
        foreach st $sts {
            lassign $st sname blocks ledges lamps springs boats crumbles water
            set last [expr {$at == [llength $sts] - 1}]
            set nl [llength $lamps]
            set nc [llength $crumbles]
            set lit0 [lrepeat $nl 0]
            set br0 [lrepeat $nc 0]
            set gs [expr {$last ? 0 : -1}]
            set place [expr {$s * 3 + $at}]
            set pic [streetPicture $st $place $lit0 $br0 $gs]
            lassign [cut $pic] tiles attr
            set ST($s,nums) [tileNumbers $tiles]
            set ST($s,attr) $attr
            for {set k 0} {$k < $nl} {incr k} {
                set p2 [streetPicture $st $place [lreplace $lit0 $k $k 1] $br0 $gs]
                lappend lampPatch [tileDiff $tiles [lindex [cut $p2] 0]]
                lassign [lindex $lamps $k] x y
                lappend lampLight [lightList $pic $x $y]
            }
            for {set k 0} {$k < $nc} {incr k} {
                set p2 [streetPicture $st $place $lit0 [lreplace $br0 $k $k 1] $gs]
                set t2 [lindex [cut $p2] 0]
                lappend crmBreak [tileDiff $tiles $t2]
                lappend crmFix [tileDiff $t2 $tiles]
            }
            if {$last} {
                set p2 [streetPicture $st $place $lit0 $br0 1]
                lappend gateOpen [tileDiff $tiles [lindex [cut $p2] 0]]
            }
            incr s
            incr at
        }
    }
    set streetCount $s
}

# ---- The title ----

# The logo: the letters of the font with a pixel of 4 by 4, so each tile
# is one of the 16 tiles of 2 by 2 blocks. Gold (color 3 of the street)
# with a black shadow 4 pixels down and right.
proc logo {picVar text x y} {
    upvar $picVar pic
    global font
    set fd [dict create {*}$font]
    foreach pass {1 3} {
        set off [expr {$pass == 1 ? 4 : 0}]
        set cx $x
        foreach ch [split $text ""] {
            if {$ch ne " "} {
                set j 0
                foreach r [dict get $fd $ch] {
                    set i 0
                    foreach b [split $r ""] {
                        if {$b eq "#"} {
                            set px0 [expr {$cx + 4 * $i + $off}]
                            set py0 [expr {$y + 4 * $j + $off}]
                            rect pic $px0 $py0 [expr {$px0 + 4}] [expr {$py0 + 4}] [px 1 $pass]
                        }
                        incr i
                    }
                    incr j
                }
            }
            incr cx 24
        }
    }
}

# A line of text in the font, in gold on a black band.
proc textPixels {picVar text x y} {
    upvar $picVar pic
    global glyphs
    rect pic [expr {$x - 4}] [expr {$y - 3}] [expr {$x + 8 * [string length $text] + 2}] [expr {$y + 10}] [px 1 1]
    foreach ch [split $text ""] {
        if {$ch ne " "} {
            set j 0
            foreach r $glyphs($ch) {
                set i 0
                foreach b [split $r ""] {
                    if {$b eq "#"} { dot pic [expr {$x + $i}] [expr {$y + $j}] [px 1 3] }
                    incr i
                }
                incr j
            }
        }
        incr x 8
    }
}

proc titlePicture {} {
    set pic [blankPicture]
    sky pic
    ridge pic 7
    town pic 7
    rect pic 0 216 256 240 {} $::stone
    rect pic 0 216 256 217 [px 1 3]
    rect pic 0 217 256 218 [px 1 1]
    logo pic LAMP 80 72
    logo pic LIGHTER 44 112
    textPixels pic "PRESS START" 84 184
    return $pic
}

# ---- The levels ----
#
# The tables of the C64 version, in the same units: each kind of part in
# one flat table, and the offset in bytes of the first int of each
# street in a table *At. A board that breaks is a crumble, and a boat is
# {x0 y x1 dx frames}. The table flr has each floor that is not a boat
# as {x0 y x1 c}: c is the index of the crumble, or -1.
proc u {v} { expr {int(round($v * 64 / 3.0))} }

proc flat {} {
    global levels L A lvlAt hullWs
    foreach k {blk led crm boat lamp spr wat flr} { set L($k) {}; set A($k) {} }
    set lvlAt {}
    set hullWs {}
    set s 0
    set ncrm 0
    foreach level $levels {
        lassign $level name streets
        lappend lvlAt $s
        foreach st $streets {
            lassign $st sname blocks ledges lamps springs boats crumbles water
            foreach k [array names L] { lappend A($k) [expr {2 * [llength $L($k)]}] }
            foreach {k parts} [list blk $blocks led $ledges crm $crumbles lamp $lamps spr $springs wat $water] {
                foreach p $parts { foreach v $p { lappend L($k) [u $v] } }
            }
            foreach b $boats {
                lassign $b x0 y x1 dx per
                lappend L(boat) [u $x0] [u $y] [u $x1] [u $dx] $per
                lappend hullWs [expr {max(2, int(round(([sx $x1] - [sx $x0]) / 8.0)))}]
            }
            foreach p [concat $blocks $ledges] { lappend L(flr) {*}[lmap v $p {u $v}] -1 }
            foreach p $crumbles {
                lappend L(flr) {*}[lmap v $p {u $v}] $ncrm
                incr ncrm
            }
            incr s
        }
    }
    lappend lvlAt $s
    foreach k [array names L] { lappend A($k) [expr {2 * [llength $L($k)]}] }
}

# ---- The ROM ----
#
# The data goes in one block at the top of the PRG ROM, below $FFD2. Each
# item is a name and its bytes; a word can be the address of another
# item: {@ NAME}. The script gets the address of each item as @NAME@.

proc words {list} {
    set out {}
    foreach v $list { lappend out [expr {$v & 255}] [expr {($v >> 8) & 255}] }
    return $out
}

proc item {name bytes} {
    global items
    lappend items $name $bytes
}

# An item in bank 1 of the PRG ROM: the code reads it with farpeek.
proc farItem {name bytes} {
    global farItems
    lappend farItems $name $bytes
}

# Lays out the items from the top down; gives the base address and the
# bytes. A word {@ NAME} becomes the address of item NAME.
proc layout {} {
    global items farItems addr
    set size 0
    foreach {n b} $items {
        set addr($n) $size
        foreach v $b { incr size [expr {[llength $v] == 2 ? 2 : 1}] }
    }
    # The near items end below the fixed area of the cartridge at $FF00.
    set base [expr {0xff00 - $size}]
    foreach {n b} $items { incr addr($n) $base }
    # The far items start at $8000 in bank 1.
    set at 0x8000
    foreach {n b} $farItems {
        set addr($n) $at
        foreach v $b { incr at [expr {[llength $v] == 2 ? 2 : 1}] }
    }
    if {$at > 0xc000} { error "the far data needs [expr {$at - 0x8000}] bytes: a bank has 16384" }
    set lists {}
    foreach list [list $items $farItems] {
        set out {}
        foreach {n b} $list {
            foreach v $b {
                if {[llength $v] == 2} {
                    set a $addr([lindex $v 1])
                    lappend out [expr {$a & 255}] [expr {$a >> 8}]
                } else {
                    lappend out $v
                }
            }
        }
        lappend lists $out
    }
    return [list $base {*}$lists]
}

# The int of 16 bits as the subset reads it.
proc signed {a} { expr {$a > 32767 ? $a - 65536 : $a} }

# The tables of a text: its length and its tiles.
proc textItem {name text} { item $name [concat [llength [textTiles $text]] [textTiles $text]] }

# Builds every table. Gives the map of @NAME@ to values.
proc tables {} {
    global items addr L A lvlAt hullWs ST streetCount lampPatch lampLight crmBreak crmFix gateOpen
    global levels melody bass beat S barTile charTile
    set items {}
    set ::farItems {}
    flat
    streets
    # The title is street number streetCount.
    # The sprites take the first tiles of set 1, then the title.
    set ::tileSet 1
    set ::tileList1 {}
    array unset ::tileIdx1
    set spr [spriteTable]
    for {set i 0} {$i < [llength $spr]} {incr i 16} { lappend ::tileList1 [lrange $spr $i [expr {$i + 15}]] }
    set ::blackB [tileOf [concat [lrepeat 8 255] [lrepeat 8 0]]]
    lassign [cut [titlePicture]] tiles attr
    set ST($streetCount,nums) [tileNumbers $tiles]
    set ::tileSet 0
    set ST($streetCount,attr) $attr

    foreach k [lsort [array names L]] {
        item L$k [words $L($k)]
        item ${k}At [words $A($k)]
    }
    item lvlAt [words $lvlAt]
    item hullW $hullWs
    set sines {}
    for {set i 0} {$i < 64} {incr i} { lappend sines [expr {int(round(64 * sin($i * 6.283185307 / 64)))}] }
    item sin64 [words $sines]
    # The streets: a record of the address of a set of metatiles, the
    # 13 metatiles of each of the 16 columns of 16 pixels, and the 64
    # bytes of the attributes. A metatile is 2 by 2 tiles. A set is its
    # count N and 4 tables of N bytes: top left, top right, bottom left,
    # and bottom right. Each level has its own set, and the title too.
    set groups {}
    set s 0
    foreach level $levels {
        set g {}
        foreach st [lindex $level 1] { lappend g $s; incr s }
        lappend groups $g
    }
    lappend groups [list $streetCount]
    set recs {}
    array set recOf {}
    set gi 0
    foreach g $groups {
        set mts {}
        array unset mtIdx
        array set mtIdx {}
        foreach s $g {
            set grid $ST($s,nums)
            set rec [list [list @ mtset$gi]]
            for {set mc 0} {$mc < 16} {incr mc} {
                for {set mr 0} {$mr < 13} {incr mr} {
                    set c [expr {2 * $mc}]
                    set r [expr {2 * $mr}]
                    set key [list [lindex $grid $r $c] [lindex $grid $r [expr {$c + 1}]] [lindex $grid [expr {$r + 1}] $c] [lindex $grid [expr {$r + 1}] [expr {$c + 1}]]]
                    if {![info exists mtIdx($key)]} {
                        set mtIdx($key) [llength $mts]
                        lappend mts $key
                    }
                    lappend rec $mtIdx($key)
                }
            }
            set recOf($s) [concat $rec $ST($s,attr)]
        }
        if {[llength $mts] > 255} { error "group $gi needs [llength $mts] metatiles: the most is 255" }
        set set [list [llength $mts]]
        foreach q {0 1 2 3} { lappend set {*}[lmap m $mts { lindex $m $q }] }
        farItem mtset$gi $set
        incr gi
    }
    for {set s 0} {$s <= $streetCount} {incr s} {
        farItem rec$s $recOf($s)
        lappend recs [list @ rec$s]
    }
    item stRec [twoBytes $recs]
    # The patches: a count, then {offset tile} with a word offset.
    foreach {name list} [list lampPatch $lampPatch crmBreak $crmBreak crmFix $crmFix gateOpen $gateOpen] {
        set refs {}
        set k 0
        foreach p $list {
            set b [list [expr {[llength $p] / 2}]]
            foreach {off t} $p { lappend b [expr {$off & 255}] [expr {$off >> 8}] $t }
            item $name.$k $b
            lappend refs [list @ $name.$k]
            incr k
        }
        if {$refs eq ""} { set refs [list 0] }
        item $name [twoBytes $refs]
    }
    set refs {}
    set k 0
    foreach l $lampLight {
        item light.$k [concat [llength $l] $l]
        lappend refs [list @ light.$k]
        incr k
    }
    item lampLight [twoBytes $refs]
    # The palettes of the 6 stages.
    set pal {}
    for {set q 0} {$q < 6} {incr q} { lappend pal {*}[paletteBytes $q] }
    item pal $pal
    # The texts.
    set refs {}
    set k 0
    foreach level $levels {
        textItem name.$k [lindex $level 0]
        lappend refs [list @ name.$k]
        incr k
    }
    item names [twoBytes $refs]
    set refs {}
    set k 0
    foreach t {"Press start" "Lamps " "All lit! To the gate" "Into the water" "The street is lit" "Night fell" "The town is lit"} {
        textItem text.$k $t
        lappend refs [list @ text.$k]
        incr k
    }
    item texts [twoBytes $refs]
    # The tune: the period of each note on the NTSC clock.
    item melody [noteBytes $melody 16]
    item bass [noteBytes $bass 32]
    layout
}

# The bytes of a list of references and numbers, 2 bytes each: a
# reference stays one entry here and becomes 2 bytes in layout, so a
# reference is followed by nothing and a number becomes 2 bytes.
proc twoBytes {list} {
    set out {}
    foreach v $list {
        if {[llength $v] == 2} { lappend out $v } else { lappend out [expr {$v & 255}] [expr {($v >> 8) & 255}] }
    }
    return $out
}

# The notes of a tune: the low and the high byte of the period of the
# pulse (div 16) or the triangle (div 32), and the frames. A rest has a
# high byte of 255.
proc noteBytes {notes div} {
    set names {c c# d d# e f f# g g# a a# b}
    set out {}
    foreach {n beats} $notes {
        set fr [expr {$beats * $::beat}]
        if {$n eq "r"} {
            lappend out 0 255 $fr
            continue
        }
        set o [string index $n end]
        set semi [lsearch $names [string range $n 0 end-1]]
        set m [expr {12 * ($o + 1) + $semi}]
        set hz [expr {440.0 * pow(2, ($m - 69) / 12.0)}]
        set p [expr {int(round(1789773.0 / ($div * $hz))) - 1}]
        lappend out [expr {$p & 255}] [expr {$p >> 8}] $fr
    }
    return $out
}

# ---- The script ----

# The whole script of the subset: the settings, the tables, and the game.
proc script {tst frames {start 0} {one 0} {dark 0}} {
    global here addr tileList S barTile charTile melody bass streetCount levels
    lassign [tables] base bytes far
    if {[llength $tileList] > 256} { error "the background needs [llength $tileList] tiles: the most is 256" }
    if {[llength $::tileList1] > 256} { error "the sprites and the title need [llength $::tileList1] tiles: the most is 256" }
    set chr {}
    foreach t $tileList { lappend chr {*}$t }
    set spr {}
    foreach t $::tileList1 { lappend spr {*}$t }
    set map {}
    foreach n [array names addr] { lappend map @$n@ [signed $addr($n)] }
    lappend map @dig0@ $charTile(0) @slash@ $charTile(/) @bar0@ $barTile(0)
    lappend map @dotTile@ $S(dot) @flameTile@ $S(flame) @hullTile@ $S(hull) @sparkTile@ $S(spark)
    lappend map @levels@ [llength $levels] @titleS@ $streetCount @blackB@ $::blackB
    lappend map @melodyN@ [expr {[llength $melody] / 2}] @bassN@ [expr {[llength $bass] / 2}]
    lappend map @msgs@ [signed [expr {$addr(texts) + 4}]] @pressText@ [signed $addr(texts)] @lampsText@ [signed [expr {$addr(texts) + 2}]]
    for {set d 1} {$d < 10} {incr d} {
        if {$charTile($d) != $charTile(0) + $d} { error "the tiles of the digits are not in order" }
    }
    set f [open [file join $here lamplighter.tcl]]
    set game [read $f]
    close $f
    # The rules of the game, shared with the other port, go in at the
    # line "# @rules@".
    set f [open [file join $here .. game rules.tcl]]
    set rules [read $f]
    close $f
    set at [string first "\n# @rules@\n" $game]
    if {$at < 0} { error "lamplighter.tcl has no line # @rules@" }
    set game [string replace $game [expr {$at + 1}] [expr {$at + 10}] $rules]
    # The settings go after the header of the game.
    set cut [string first "namespace import" $game]
    set head [string range $game 0 [expr {$cut - 1}]]
    set body [string map $map [string range $game $cut end]]
    if {[regexp {@[A-Za-z0-9.]+@} $body m]} { error "no value for $m" }
    set out $head
    append out "set tst $tst\nset tframe $frames\nset start $start\nset one $one\nset startDark $dark\n"
    append out "ztcl::board::chr 0 {$chr}\n"
    append out "ztcl::board::chr 4096 {$spr}\n"
    append out "ztcl::board::data $base {$bytes}\n"
    append out "ztcl::board::far 1 0x8000 {$far}\n"
    append out $body
    return $out
}

proc writeFile {path data {binary 0}} {
    file mkdir [file dirname $path]
    set f [open $path w]
    if {$binary} { fconfigure $f -translation binary }
    puts -nonewline $f $data
    close $f
}

set out [file join $root build lamplighter.nes]
set mode build
set args $argv
if {[llength $args] > 0} {
    switch -- [lindex $args 0] {
        -o { set out [lindex $args 1] }
        -check { set mode check }
        -script { set mode script }
        -shots { set mode shots }
        -demo { set mode demo }
        -tiles { set mode tiles }
        default { error "usage: nes/build.tcl ?-o FILE? | -check ?FRAMES? ?LEVEL? | -shots ?LEVEL? | -script FILE | -demo ?LEVEL?" }
    }
}

switch $mode {
    tiles {
        lassign [tables] base bytes far
        puts "tiles: [llength $tileList] and [llength $tileList1], data: [llength $bytes] bytes from [format %04X $base], [llength $far] bytes in bank 1"
    }
    script {
        writeFile [lindex $args 1] [script 0 0]
    }
    build {
        package require ztcl::c64
        set rom [ztcl::c64::build [script 0 0] -board nes-uxrom]
        writeFile $out $rom 1
        puts "$out: [string length $rom] bytes"
    }
    demo {
        package require ztcl::c64
        set lv [expr {[llength $args] > 1 ? [lindex $args 1] - 1 : 0}]
        set rom [ztcl::c64::build [script 1 30000 $lv] -board nes-uxrom]
        set out [file join $root build lamplighter-demo.nes]
        writeFile $out $rom 1
        puts "$out: [string length $rom] bytes"
    }
    check {
        package require ztcl::c64
        set frames [expr {[llength $args] > 1 ? [lindex $args 1] : 3000}]
        set levelsToRun [expr {[llength $args] > 2 ? [list [expr {[lindex $args 2] - 1}]] : {0 1 2 3 4}}]
        set fails 0
        foreach lv $levelsToRun {
            set r [ztcl::c64::run [script 1 $frames $lv 1] -board nes-uxrom -max-cycles [expr {($frames + 600) * 29781}]]
            puts -nonewline [dict get $r out]
            puts [format "level %d: %s, %d frames, worst frame %d cycles of 29780, %d late, vblank writes to %d cycles of 2273, %d writes while drawing" \
                [expr {$lv + 1}] [dict get $r status] [dict get $r frames] [dict get $r work_max] [dict get $r late] [dict get $r vblank_max] [dict get $r bad_writes]]
            # The fixed input lights level 1; each level must keep each
            # frame in its time and each write to the PPU in the vblank.
            if {[dict get $r status] ne "done" || [dict get $r late] > 0 || [dict get $r bad_writes] > 0} { incr fails }
            if {$lv == 0 && ![string match "*level 1 lit*" [dict get $r out]]} { incr fails }
        }
        if {$fails} { puts "FAIL: $fails levels"; exit 1 }
        puts "ok"
    }
    shots {
        package require ztcl::c64
        set lv [expr {[llength $args] > 1 ? [lindex $args 1] - 1 : 0}]
        set at {60 200 400 700 1000 1400}
        set r [ztcl::c64::run [script 1 1500 $lv 1] -board nes-uxrom -shots $at -frames 1500 -max-cycles [expr {1600 * 29781}]]
        foreach {fr png} [dict get $r shots] {
            set p [file join $root build shots level[expr {$lv + 1}]-$fr.png]
            writeFile $p $png 1
            puts $p
        }
    }
}
