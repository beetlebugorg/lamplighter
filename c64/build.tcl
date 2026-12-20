# Builds Lamplighter for the Commodore 64 with ztcl::c64. Reads the
# levels of core/levels.tcl and turns them into lists of ints in 1/32 of
# a pixel of the screen. Turns the art of c64/art.tcl into the bytes of
# the character set, the sprites, and the backdrop. Puts the two in
# front of c64/lamplighter.tcl, and compiles the script to a .prg file.
#
#   ztcl --allow file,channels,package --tclsh c64/build.tcl ?-o FILE?
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -check ?FRAMES? ?LEVEL?
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -script FILE
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -demo ?LEVEL? ?DARK?
#
# With no option the build writes build/lamplighter.prg. -check runs the
# game in the simulator of ztcl::c64 with a fixed input: the hero runs to
# the right and jumps, and the game prints each lamp, street, and level.
# FRAMES is the most frames of a level, and LEVEL the first level, 1 to
# 5. With level 1 the check needs level 1 to be lit.
# -script writes the whole script of the subset, for `ztcl c64 check`.
# -demo ?LEVEL? ?DARK? writes build/lamplighter-demoLEVEL.prg, which
# plays by itself with the input of -check from LEVEL, with the night at
# DARK (0 to 5999), for a capture in VICE.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

package require ztcl::c64

set here [file dirname [file normalize [info script]]]
set root [file dirname $here]
source [file join $root core levels.tcl]

source [file join $here art.tcl]

# ---- The memory of the graphics ----
#
# The VIC-II reads bank 3: the screen at $C000, the sprites at $C400
# (blocks 16 to 31), and the character set at $C800. The boats use
# blocks 128 and 129 at $E000, in the RAM under the KERNAL: the CPU
# writes there, and the VIC-II reads it. The tables (the layers of the
# backdrop, the logo, the hulls of the boats, the frames of the water,
# the colors of the night, and the raster tables) go at the top of the
# RAM of the program, below $C000, and the stack of the program starts
# below them. ztcl::board::data puts each part in place at the load.
array set addr {screen 0xc000 sprites 0xc400 chars 0xc800}
# The rows and the widths of the layers.
set skyRows 10;  # rows 2 to 11
set farRows 5;   # rows 12 to 16, a period of 32 columns
set nearRows 5;  # rows 17 to 21, a period of 48 columns
set farW [expr {32 + 40}]
set nearW [expr {48 + 40}]

# The codes of the character set. A code that CHROUT writes for a
# character of the text keeps its glyph; the tiles take the other codes.
proc charset {} {
    global font tiles solid C chars tileOf
    set chars [lrepeat 2048 0]
    set used {}
    foreach {ch rows} $font {
        foreach code [glyphCodes $ch] {
            setChar $code [glyphBytes $rows]
            lappend used $code
        }
    }
    lappend used 32
    set free {}
    for {set c 1} {$c < 256} {incr c} { if {$c ni $used} { lappend free $c } }
    set C(free) $free
    # The solid tiles take the last codes, in a run, and the cells of
    # the bar take a run of 9 codes before them.
    set nsolid [llength $solid]
    set C(fg) [expr {256 - $nsolid}]
    for {set n 0} {$n <= 8} {incr n} {
        set C(bar$n) [expr {$C(fg) - 9 + $n}]
        setChar $C(bar$n) [barBytes $n]
    }
    set k $C(fg)
    foreach t $solid {
        set C($t) $k
        setChar $k [mcBytes [dict get $tiles $t]]
        incr k
    }
    set C(free) [lsearch -all -inline -not -exact [lmap c $C(free) { expr {$c < $C(bar0) ? $c : -1} }] -1]
    foreach {t rows} $tiles {
        if {$t in $solid} continue
        set C($t) [take]
        setChar $C($t) [mcBytes $rows]
    }
    set tileOf [dict create]
}

proc take {} {
    global C
    if {![llength $C(free)]} { error "the character set is full" }
    set c [lindex $C(free) 0]
    set C(free) [lrange $C(free) 1 end]
    return $c
}

proc setChar {code bytes} {
    global chars
    set chars [lreplace $chars [expr {8 * $code}] [expr {8 * $code + 7}] {*}$bytes]
}

# The code of a cut of a picture: the same 8 rows give the same code.
# An empty cut is a space.
proc tileCode {rows} {
    global tileOf
    if {[string map {. ""} [join $rows ""]] eq ""} { return 32 }
    set key [join $rows ""]
    if {![dict exists $tileOf $key]} {
        set c [take]
        setChar $c [mcBytes $rows]
        dict set tileOf $key $c
    }
    return [dict get $tileOf $key]
}

# Cuts a picture of wide pixels into tiles: a list of rows of codes.
proc cut {pic} {
    set h [expr {[llength $pic] / 8}]
    set w [expr {[string length [lindex $pic 0]] / 4}]
    set out {}
    for {set r 0} {$r < $h} {incr r} {
        set row {}
        for {set c 0} {$c < $w} {incr c} {
            set rows {}
            for {set y 0} {$y < 8} {incr y} {
                lappend rows [string range [lindex $pic [expr {8 * $r + $y}]] [expr {4 * $c}] [expr {4 * $c + 3}]]
            }
            lappend row [tileCode $rows]
        }
        lappend out $row
    }
    return $out
}

# A layer: the codes of a picture of one period, repeated to the width,
# with the dither on the empty cells of each first row of a band. The
# bands start at the even rows of the screen. first is the screen row of
# the top of the layer. The result is the codes, then the colors.
proc layer {codes width first color} {
    global C
    set ch {}
    set co {}
    set period [llength [lindex $codes 0]]
    set r $first
    foreach row $codes {
        for {set x 0} {$x < $width} {incr x} {
            set code [lindex $row [expr {$x % $period}]]
            lappend ch $code
        }
        incr r
    }
    return $ch
}

# The stars in rows 3 to 9, from a fixed seed: the screen offset and
# the code of each star, 3 bytes. The game draws the dither of the
# bands.
proc sky {} {
    global C stars
    set seed 7
    set pos {}
    for {set k 0} {$k < 22} {incr k} {
        set seed [expr {($seed * 1103 + 4271) % 9973}]
        set r [expr {3 + $seed % 7}]
        set c [expr {($seed / 7) % 40}]
        if {$r % 2 == 0} { incr r }
        dict set pos [expr {40 * $r + $c}] [expr {$k % 3 ? $C(star1) : $C(star2)}]
    }
    set ch {}
    set co {}
    set stars {}
    for {set r 2} {$r < 12} {incr r} {
        for {set c 0} {$c < 40} {incr c} {
            set o [expr {40 * $r + $c}]
            if {[dict exists $pos $o]} {
                lappend ch [dict get $pos $o]
                lappend stars [expr {$o & 255}] [expr {$o >> 8}] [dict get $pos $o]
            } elseif {$r % 2 == 0 && $r >= 4} {
                lappend ch $C(dither)
            } else {
                lappend ch 32
            }
        }
    }
    return $ch
}

# The colors of the bands for each of 6 stages of the night: the HUD,
# then 10 bands of 2 rows from row 2, then the band of the water at
# row 23. The last byte of a stage is the color of the stars. The sky
# goes from the dark at the top to the glow of the town at the bottom.
# Bands 0 to 3 have colors 0 to 7: the dither of the next band is in
# the color of the cell, and a multicolor cell has only these colors.
set stageColors {
    {6 6 4 4 4 4 10 10 8 8 6 6}
    {6 6 6 4 4 4 4 10 10 8 6 6}
    {0 6 6 6 4 4 4 4 10 10 6 4}
    {0 0 6 6 6 6 4 4 4 10 6 4}
    {0 0 0 6 6 6 6 4 4 4 6 1}
    {0 0 0 0 6 6 6 6 4 4 6 1}
}
# The color one step darker, for the fades: the index is the color.
set darker {0 15 9 14 6 4 0 15 9 0 2 0 11 5 6 12}

# The raster table of the street: {line register value} for each write.
# The HUD is black. Each band sets the sky ($D021), and the last band
# the blue of the water in rows 23 and 24. Line 250 sets the byte at
# $02: the start of a frame for the game. $D022 is the shadow
# of the stone and $D023 its edge, the same on each row, so a tile has
# 3 tones and the sky: the light (the color of the cell), the shadow,
# and the edge.
proc gameTable {{q 0}} {
    global stageColors
    set c [lindex $stageColors $q]
    set out [list 30 0x21 0xd0 0 30 0x22 0xd0 11 30 0x23 0xd0 0]
    for {set k 0} {$k < 10} {incr k} {
        lappend out [expr {51 + 8 * (2 + 2 * $k)}] 0x21 0xd0 [lindex $c $k]
    }
    lappend out 235 0x21 0xd0 [lindex $c 10] 250 2 0 1 0
    return $out
}

# The light of a lamp on the stone, for 10 rows from 3 rows above the
# lamp and 11 columns: yellow (7) near the lamp, red (2) further out,
# and 0 for no light. The light falls more down than up.
proc poolTable {} {
    set out {}
    for {set dy -3} {$dy < 7} {incr dy} {
        for {set dx -5} {$dx <= 5} {incr dx} {
            set d [expr {hypot($dx, $dy < 0 ? 1.5 * $dy : 0.8 * $dy)}]
            lappend out [expr {$d <= 3.3 ? 7 : ($d <= 5.2 ? 2 : 0)}]
        }
    }
    return $out
}

# The raster table of the title: a black sky over the logo, then bands.
proc titleTable {} {
    set out [list 30 0x21 0xd0 0 30 0x22 0xd0 8 30 0x23 0xd0 0]
    foreach {line color} {115 6 131 6 147 4 163 4 179 10 195 10} {
        lappend out $line 0x21 0xd0 $color $line 0x22 0xd0 $color
    }
    lappend out 227 0x21 0xd0 0 227 0x22 0xd0 14
    # Row 23: 38 columns and the fine scroll, then 40 columns again.
    lappend out 234 0x16 0xd0 16 243 0x16 0xd0 24 250 2 0 1 0
    return $out
}

# A message as the 40 screen codes of row 2: col spaces, the text, and
# spaces to the end.
proc msgRow {text col} {
    set row [string repeat " " $col]$text
    append row [string repeat " " [expr {40 - [string length $row]}]]
    return [lrange [screenCodes $row] 0 39]
}

# The messages of a street, in row 2.
set msg1 "The gate is open. Walk to the right."
set msg2 "The water put out the flame."

# The text that moves in row 23 of the title, as screen codes that end
# with a 0.
set scrollText "LAMPLIGHTER FOR THE COMMODORE 64.   Light each lamp of a street, then walk through the gate before the night falls. Jump on the boats, and keep the flame out of the water.   Five levels and fourteen streets wait for you.          "

proc screenCodes {text} {
    set out {}
    foreach ch [split $text ""] {
        set n [scan $ch %c]
        if {$n >= 97 && $n <= 122} {
            lappend out [expr {$n - 96}]
        } else {
            lappend out $n
        }
    }
    lappend out 0
    return $out
}

# The 64 bytes of the sprite of a hull w pixels wide on the screen: w / 4
# wide pixels of a sprite that is twice as wide. The deck is light red
# ($D026), the hull brown (the color of the sprite) with a black edge
# ($D025).
proc hullBytes {w} {
    set n [expr {max(3, min(12, $w / 4))}]
    set rows {}
    set deck [string repeat s $n]
    set hull k[string repeat o [expr {$n - 2}]]k
    set keel .k[string repeat o [expr {$n - 4}]]k.
    set foot ..[string repeat k [expr {$n - 4}]]..
    if {$n < 4} { set keel .k.; set foot ... }
    foreach r [list $deck $hull $keel $foot] { lappend rows [format %-12s $r] }
    while {[llength $rows] < 21} { lappend rows [string repeat . 12] }
    return [spriteBytes [lmap r $rows { string map {" " .} $r }]]
}

# A signed int of 16 bits for an address, for expr in the subset.
proc signed {a} { expr {$a > 32767 ? $a - 65536 : $a} }

# The ztcl::board::data commands of the graphics, and the map of the
# names of the codes for the script: @name@ in lamplighter.tcl.
proc graphics {} {
    global msg1 msg2 addr C chars far near tiles hero flames farW nearW stageColors darker stars scrollText boatWidths levelTables
    charset
    set far [layer [cut [farPicture]] $farW 12 14]
    set near [layer [cut [nearPicture]] $nearW 17 15]
    sky
    set logo [cut [logoPicture LAMPLIGHTER]]
    set logoBytes {}
    foreach row $logo { lappend logoBytes {*}$row {*}[lrepeat [expr {40 - [llength $row]}] 32] }
    # The sprites: the hero to the right (16 to 21) and to the left (22
    # to 27), the flame (28 to 30), and the light of a lamp (31). The
    # hulls of the boats are tables.
    set spr {}
    foreach f [heroFrames] { lappend spr {*}[spriteBytes $f] }
    foreach f [heroFrames] { lappend spr {*}[spriteBytes [mirror $f]] }
    foreach f $flames { lappend spr {*}[spriteBytes $f] }
    lappend spr {*}[spriteBytes [haloArt]]
    set water {}
    foreach t {water deep water2 deep2} { lappend water {*}[mcBytes [dict get $tiles $t]] }
    set hulls {}
    foreach w $boatWidths { lappend hulls {*}[lrange [hullBytes $w] 0 11] }
    set tables [list {*}$levelTables far $far near $near logo $logoBytes waves $water hulls $hulls \
        stages [concat {*}$stageColors] fade $darker stars $stars scroll [screenCodes $scrollText] \
        gametbl [gameTable] stagetbl [concat {*}[lmap q {0 1 2 3 4 5} { gameTable $q }]] titletbl [titleTable] pool [poolTable] \
        msg1 [msgRow $msg1 2] msg2 [msgRow $msg2 6]]
    # The tables end at $C000.
    set total 0
    foreach {name bytes} $tables { incr total [llength $bytes] }
    set at [expr {0xc000 - $total}]
    foreach {name bytes} $tables {
        set addr($name) $at
        incr at [llength $bytes]
    }
    set out ""
    foreach {name bytes} [concat [list chars $chars sprites $spr] $tables] {
        append out "ztcl::board::data $addr($name) {$bytes}\n"
    }
    set map {}
    foreach name [array names C] {
        if {$name eq "free"} continue
        lappend map @$name@ $C($name)
    }
    foreach name [array names addr] { lappend map @$name@ [signed $addr($name)] }
    # The value of the fine scroll of row 23 in the table of the title.
    lappend map @scrollv@ [signed [expr {$addr(titletbl) + [llength [titleTable]] - 10}]]
    lappend map @gtsize@ [llength [gameTable]]
    lappend map @nstars@ [expr {[llength $stars] / 3}] @starsEnd@ [signed [expr {$addr(stars) + [llength $stars]}]] @farW@ $farW @nearW@ $nearW
    return [list $out $map]
}

# The levels: each kind of part in one flat table, and the offset of
# the first int of each street in a list *At. A position is in units of
# 1/32 of a pixel of the screen, 64/3 of a pixel of the main game. A
# board that breaks is a crumble, and a boat is {x0 y x1 dx frames}.
# The list flr has each floor that is not a boat as {x0 y x1 c}: c is
# the index of the crumble, or -1.
proc u {v} { expr {int(round($v * 64 / 3.0))} }

proc flat {} {
    global levels boatWidths
    set boatWidths {}
    set out {}
    foreach k {blk led crm boat lamp spr wat flr} { set L($k) {}; set A($k) {} }
    set lvlAt {}
    set s 0
    set ncrm 0
    set streetNames {}
    set levelNames {}
    foreach level $levels {
        lassign $level name streets
        lappend lvlAt $s
        lappend levelNames $name
        foreach st $streets {
            lassign $st sname blocks ledges lamps springs boats crumbles water
            lappend streetNames $sname
            foreach k [array names L] { lappend A($k) [llength $L($k)] }
            foreach {k parts} [list blk $blocks led $ledges crm $crumbles lamp $lamps spr $springs wat $water] {
                foreach p $parts { foreach v $p { lappend L($k) [u $v] } }
            }
            foreach b $boats {
                lassign $b x0 y x1 dx per
                lappend L(boat) [u $x0] [u $y] [u $x1] [u $dx] $per
                lappend boatWidths [expr {([u $x1] - [u $x0]) / 32}]
            }
            foreach p [concat $blocks $ledges] {
                lappend L(flr) {*}[lmap v $p {u $v}] -1
            }
            foreach p $crumbles {
                lappend L(flr) {*}[lmap v $p {u $v}] $ncrm
                incr ncrm
            }
            incr s
        }
    }
    lappend lvlAt $s
    # Each list is a table of ints of 2 bytes, the low byte first, for
    # ztcl::board::peekw. The lists *At have the offset in bytes of the
    # first int of each street.
    global levelTables
    set levelTables {}
    foreach k [lsort [array names L]] {
        lappend A($k) [llength $L($k)]
        set bytes {}
        foreach v $L($k) { lappend bytes [expr {$v & 255}] [expr {($v >> 8) & 255}] }
        lappend levelTables L$k $bytes
        append out "set ${k}At {[lmap v $A($k) {expr {2 * $v}}]}\n"
    }
    append out "set lvlAt {$lvlAt}\n"
    append out [names levelName $levelNames]
    append out [names streetName $streetNames]
    return $out
}

# A proc that prints name n of a list: the subset has text only in puts.
proc names {proc list} {
    set out "proc $proc {n} {\n    switch \$n {\n"
    set i 0
    foreach name $list {
        append out "        $i { puts -nonewline \"$name\" }\n"
        incr i
    }
    append out "    }\n}\n"
    return $out
}

# The sine of 64 steps of a turn, times 64, for the boats.
proc sines {} {
    set out {}
    for {set i 0} {$i < 64} {incr i} {
        lappend out [expr {int(round(64 * sin($i * 6.283185307 / 64)))}]
    }
    return $out
}

proc script {tst frames {demo 0} {start 0} {dark 0}} {
    global here
    set f [open [file join $here lamplighter.tcl]]
    set game [read $f]
    close $f
    set levelData [flat]
    lassign [graphics] gfx map
    set data "# The data of build.tcl.\nset tst $tst\nset demo $demo\nset tframe $frames\nset start $start\nset startDark $dark\n"
    append data "set sinTable {[sines]}\n"
    append data $levelData
    append data $gfx
    set game [string map $map $game]
    if {[regexp {@[a-zA-Z0-9]+@} $game m]} { error "no code for $m" }
    # The data goes after the import, at the top of the game.
    set at [string first "namespace import ztcl::board::*\n" $game]
    set n [string length "namespace import ztcl::board::*\n"]
    return [string range $game 0 [expr {$at + $n - 1}]]$data[string range $game [expr {$at + $n}] end]
}

set out [file join $root build lamplighter.prg]
switch -- [lindex $argv 0] {
    -check {
        set frames [expr {[llength $argv] > 1 ? [lindex $argv 1] : 30000}]
        set start [expr {[llength $argv] > 2 ? [lindex $argv 2] - 1 : 0}]
        set r [ztcl::c64::run [script 1 $frames 0 $start] -max-cycles 4000000000]
        puts [dict get $r out]
        puts "status [dict get $r status], [dict get $r cycles] cycles"
        exit [expr {[dict get $r status] ne "done" || ($start == 0 && ![string match "*level 1 lit*" [dict get $r out]])}]
    }
    -script {
        set f [open [lindex $argv 1] w]
        puts -nonewline $f [script 0 0]
        close $f
        exit
    }
    -o { set out [lindex $argv 1] }
    -demo {
        # -demo ?LEVEL? ?DARK?: the demo starts at LEVEL with the night
        # at DARK, 0 to 5999.
        set level [expr {[llength $argv] > 1 ? [lindex $argv 1] : 1}]
        set dark [expr {[llength $argv] > 2 ? [lindex $argv 2] : 0}]
        set out [file join $root build lamplighter-demo$level.prg]
        if {$dark} { set out [file join $root build lamplighter-demo$level-night.prg] }
    }
}
if {[lindex $argv 0] eq "-demo"} {
    set prg [ztcl::c64::build [script 0 0 1 [expr {$level - 1}] $dark] -board c64]
} else {
    set prg [ztcl::c64::build [script 0 0] -board c64]
}
file mkdir [file dirname $out]
set f [open $out wb]
puts -nonewline $f $prg
close $f
puts "wrote $out: [string length $prg] bytes"
