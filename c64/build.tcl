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

source [file join $here bitmap.tcl]
source [file join $here chars.tcl]

# ---- The memory of the graphics ----
#
# The VIC-II reads bank 3. The game keeps the code of each cell of the
# screen at $C000; the VIC-II does not read it. The screen of the VIC-II
# is at $C400: the screen codes of the text in rows 0 to 2, and the
# colors of the cells of the bitmap in rows 3 to 24. The sprites are at
# $D000 (blocks 64 to 91), and the boats at $E340 (blocks 141 and 142),
# after the font.
# The bitmap is at $E000, in the RAM under the KERNAL: the CPU writes
# there, and the VIC-II reads it. Rows 0 to 2 of the bitmap are not on
# the screen, so the font is there, at $E000: with $D018 = $18 the
# characters and the bitmap start at $E000, and a split of the modes
# is one write of $D011. The font loads at $C000, and the start copies
# it to $E000. The tables go at the top of the RAM of the program,
# below $C000.
# The font loads at $C000 and the sprites at $C400, $C320, and $C800:
# the start copies them to the bitmap and to the RAM under the I/O at
# $D000, where the CPU does not read them.
array set addr {vscreen 0xc000 sprites 0xc400 sprites2 0xc320 sprites3 0xc800}

# The rows and the widths of the layers.
set farW 32
set nearW 48

# The font: the screen codes of the text, and the cells of the bar of
# the light at codes 91 to 99. 100 codes, 800 bytes.
proc fontBytes {} {
    global font C
    set chars [lrepeat 800 0]
    foreach {ch rows} $font {
        foreach code [glyphCodes $ch] {
            set chars [lreplace $chars [expr {8 * $code}] [expr {8 * $code + 7}] {*}[glyphBytes $rows]]
        }
    }
    for {set n 0} {$n <= 8} {incr n} {
        set C(bar$n) [expr {91 + $n}]
        set chars [lreplace $chars [expr {8 * (91 + $n)}] [expr {8 * (91 + $n) + 7}] {*}[barBytes $n]]
    }
    return $chars
}

# The stars in rows 3 to 9, from a fixed seed: the offset in the screen
# and the code of each star, 3 bytes.
proc starList {} {
    global B
    set seed 7
    set out {}
    set seen {}
    for {set k 0} {$k < 26} {incr k} {
        set seed [expr {($seed * 1103 + 4271) % 9973}]
        set r [expr {3 + $seed % 8}]
        set c [expr {($seed / 7) % 40}]
        set o [expr {40 * $r + $c}]
        if {$o in $seen} continue
        lappend seen $o
        lappend out [expr {$o & 255}] [expr {$o >> 8}] [expr {$B(star) + $r - 3}]
    }
    return $out
}

# The colors of the rows 3 to 23 of the sky for each stage, and the
# color one step darker, for the fades: the index is the color.
set darker {0 15 9 14 6 4 0 15 9 0 2 0 11 5 6 12}

# The raster table of the street for stage q of the night. Line 30
# starts the text mode for rows 0 to 2 on black, and line 75 the
# multicolor bitmap for rows 3 to 24 with the background of row 3. Each
# row of the sky from row 4 to row 23 has its own background. Line 250
# sets the byte at $02: the start of a frame for the game. Two lines of
# the table are at least 8 lines apart: an interrupt takes 2.5 lines.
# The backgrounds are the entries of rows 3 to hillRow, so the value of
# row r is at 4 r + 3.
proc gameTable {{q 0}} {
    # The text of rows 0 to 2 with the font at $E000, on black; then the
    # characters of the street at $E800 from line 75, and the shared
    # colors of chars.tcl. The water starts with row 22 (line 227): the
    # glints change its background. Line 250 starts a frame.
    set out [list 75 0x18 0xd0 0x1a]
    lassign [chTable $q] main end
    lappend out {*}$main
    # Line 250 is in the border: it sets the text of rows 0 to 2 for the
    # next frame, with no interrupt of its own at line 30, and the shared
    # colors of row 3.
    lappend out 250 0x11 0xd0 0x1b 250 0x18 0xd0 0x18 250 0x21 0xd0 0 {*}$end 250 2 0 1 0
    return $out
}

# The music of the night: a loop of 64 steps of 12 frames, a melody in
# A minor on voice 2 and a bass on voice 3. In the melody, a note name
# plays the note, "." holds it, and "-" ends it.
set melody {
    A4 . C5 . E5 . . . D5 . C5 . A4 . . -
    G4 . A4 . C5 . D5 . E5 . . . . . . -
    C5 . D5 . E5 . G5 . E5 . D5 . C5 . . -
    A4 . G4 . E4 . G4 . A4 . . . . . . -
}
# The bass: a note each 8 steps.
set bass {A2 F2 C3 G2 A2 F2 E2 A2}
# The notes of the parts, from 2: 0 holds and 1 ends.
proc musicNotes {} {
    set names {}
    foreach n [concat $::melody $::bass] {
        if {$n ni {. -} && $n ni $names} { lappend names $n }
    }
    return $names
}
# The 64 bytes of the melody, then the 8 bytes of the bass.
proc musicBytes {} {
    set names [musicNotes]
    set out {}
    foreach n [concat $::melody $::bass] {
        lappend out [expr {$n eq "." ? 0 : ($n eq "-" ? 1 : 2 + [lsearch $names $n])}]
    }
    return $out
}
# The low or the high byte of the SID value of each note, for the clock of
# the NTSC C64 (1,022,727 Hz): a PAL C64 plays 4 % lower.
proc musicFreqs {hi} {
    set semi {C 0 D 2 E 4 F 5 G 7 A 9 B 11}
    set out {0 0}
    foreach n [musicNotes] {
        set k [expr {[dict get $semi [string index $n 0]] + 12 * [string index $n 1] - 57}]
        set v [expr {int(round(440.0 * pow(2, $k / 12.0) * 16777216 / 1022727.0))}]
        lappend out [expr {$hi ? $v >> 8 : $v & 255}]
    }
    return $out
}

# A raster table with only the start of a frame: the screen is off.
proc blankTable {} { list 250 2 0 1 0 }

# The raster table of the title: text in rows 0 to 2, the logo in the
# bitmap in rows 3 to 6, text in rows 7 to 11 on bands of the dusk, the
# hills, the town, and the cobbles in the copy of the characters of the
# street at $F000 in rows 12 to 22, with the colors of stage 0, then text again: row 23
# moves with the fine scroll of $D016.
proc titleTable {} {
    # $D011 and $D018 keep the values of lines 107 and 235 to the next
    # frame, and $D023 the mid grey of line 227.
    set out [list 30 0x21 0xd0 0]
    lappend out 75 0x11 0xd0 0x3b 107 0x11 0xd0 0x1b 107 0x21 0xd0 6
    lappend out 131 0x21 0xd0 4
    # The text of row 11 is hires, so $D022 of row 12 can come one row
    # early.
    lappend out 139 0x22 0xd0 10
    lappend out 147 0x18 0xd0 0x1c 147 0x21 0xd0 [lindex [skyBands 0] 9]
    foreach {l a b v} [lindex [chTable 0] 0] {
        # The background of the water is the blue of the town here.
        if {$l > 147 && $l < 235 && !($l == 227 && $a == 0x21)} { lappend out $l $a $b $v }
    }
    lappend out 235 0x18 0xd0 0x18
    lappend out 235 0x16 0xd0 16 243 0x16 0xd0 24 250 2 0 1 0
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
set scrollText "LAMPLIGHTER FOR THE C64.   Light each lamp, then walk through the gate before the night falls.      "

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
    global msg1 msg2 addr C B CH bm far near tiles hero flames farW nearW darker scrollText boatWidths levelTables
    set fontB [fontBytes]
    bmBuild
    chBuild
    set stars [starList]
    # The logo of the title, in gold with an orange foot and a black
    # shadow, as cells of the bitmap.
    # The logo has codes of its own, from 0, in tables of its own: the
    # title shows no street, and the street no logo.
    set saved [array get bm]
    set bm(n) 0; set bm(pat) {}; set bm(scr) {}; set bm(col) {}; set bm(key) [dict create]
    set e [bmNew {.... .... .... .... .... .... .... ....} 0 0 0]
    set logo {}
    foreach row [cutPicture [logoColors] 3 $e] { lappend logo {*}$row {*}[lrepeat [expr {40 - [llength $row]}] $e] }
    set logoTabs [list lpat $bm(pat) lscr $bm(scr) lcol $bm(col)]
    array set bm $saved
    # The sprites at $D000: the body of the hero to the right (64 to 67)
    # and to the left (68 to 71), the pole to the right (72 to 75) and to
    # the left (76 to 79), the flame (80 to 82), and the light of a lamp
    # (83). The hulls of the boats are tables.
    set spr {}
    foreach f [heroFrames] { lappend spr {*}[spriteBytes $f] }
    foreach f [heroFrames] { lappend spr {*}[spriteBytes [mirrorFill $f]] }
    foreach f [heroPole] { lappend spr {*}[lineBytes $f] }
    foreach f [heroPole] { lappend spr {*}[lineBytes [mirrorLine $f]] }
    foreach f $flames { lappend spr {*}[spriteBytes $f] }
    lappend spr {*}[spriteBytes [haloArt]]
    if {[llength $spr] != 20 * 64} { error "the sprites need 20 blocks" }
    set hulls {}
    foreach w $boatWidths { lappend hulls {*}[lrange [hullBytes $w] 0 11] }
    # The raster table of each stage, each stgL bytes long, and the
    # offset of the background of the water in each.
    set stgL 0
    foreach q {0 1 2 3 4 5} { set stgL [expr {max($stgL, [llength [gameTable $q]])}] }
    set stgTabs {}
    set wofs {}
    foreach q {0 1 2 3 4 5} {
        set t [gameTable $q]
        set i 0
        # The value of the last write of the background: the water.
        set w 0
        foreach {l a b v} $t { if {$a == 0x21 && $l < 250} { set w [expr {$i + 3}] }; incr i 4 }
        lappend wofs $w
        lappend stgTabs {*}$t {*}[lrepeat [expr {$stgL - [llength $t]}] 0]
    }
    # The tables of the stages keep all but the 4 bytes of line 75, which
    # are the same in each: bandsTo copies the rest after them.
    set stgOut {}
    foreach q {0 1 2 3 4 5} { lappend stgOut {*}[lrange $stgTabs [expr {$stgL * $q + 4}] [expr {$stgL * ($q + 1) - 1}]] }
    set tables [list {*}$levelTables far $far near $near logo $logo hulls $hulls \
        stars $stars scroll [screenCodes $scrollText] \
        chars $CH(chars) {*}$logoTabs \
        gametbl [lrange $stgTabs 0 $stgL-1] stagetbl [lrange $stgTabs 0 $stgL-1] \
        titletbl [titleTable] pool [bmPool] \
        stgtabs $stgOut \
        sin [lmap v [sines] { expr {$v + 64}}] names $::nameTab nameoff $::nameOff \
        music [musicBytes] mflo [musicFreqs 0] mfhi [musicFreqs 1] \
        msg1 [msgRow $msg1 2] msg2 [msgRow $msg2 6]]
    set hiTables [list ccol $CH(ccol) litc $B(litCol) vmap $CH(vmap) \
        overpat $B(overPat) wofs $wofs]
    # The tables end at $C000.
    # Small tables at $C880, after the sprites that load at $C800, and in
    # the free bytes at the ends of the
    # two screens: the CPU reads there too. The largest tables of the
    # list below $C000 that fit go after them, up to $D000.
    set addr(rank) 0xc3e8
    set addr(fade) 0xc7e8
    set at 0xc880
    foreach {name bytes} $hiTables {
        set addr($name) $at
        incr at [llength $bytes]
    }
    if {$at > 0xd000} { error "the tables at \$C880 end at [format %04x $at]" }
    set sizes {}
    foreach {name bytes} $tables { lappend sizes [list $name [llength $bytes]] }
    foreach p [lsort -integer -decreasing -index 1 $sizes] {
        lassign $p name n
        if {$at + $n <= 0xd000} {
            set addr($name) $at
            incr at $n
            set moved($name) 1
        }
    }
    set at0 $at
    set total 0
    foreach {name bytes} $tables { if {![info exists moved($name)]} { incr total [llength $bytes] } }
    set at [expr {0xc000 - $total}]
    foreach {name bytes} $tables {
        if {[info exists moved($name)]} continue
        set addr($name) $at
        incr at [llength $bytes]
    }
    puts stderr "tables: $total bytes from [format %04x [expr {0xc000 - $total}]], hi to [format %04x $at0]"
    set out ""
    foreach {name bytes} [concat [list vscreen $fontB sprites [lrange $spr 0 959] sprites2 [lrange $spr 960 1151] sprites3 [lrange $spr 1152 end] rank $B(rank) fade $darker] $hiTables $tables] {
        append out "ztcl::board::data $addr($name) {$bytes}\n"
    }
    set map {}
    foreach name [array names C] { lappend map @$name@ $C($name) }
    foreach name {sky star sky1 over empty} { lappend map @$name@ $B($name) }
    # The calls of skyStep: two for each row down to the last row with a
    # dither or a star. The stars are in rows 3 to 10.
    set last 10
    for {set r 3} {$r < 23} {incr r} { if {[string match {*[ac]*} [skyRows $r]]} { set last [expr {max($last, $r)}] } }
    lappend map @skyDk@ [expr {4 * ($last - 2)}]
    lappend map @nbands@ [expr {$::hillRow - 2}]
    # The blank table is the end of the table of the title.
    set addr(blanktbl) [expr {$addr(titletbl) + [llength [titleTable]] - [llength [blankTable]]}]
    foreach name [array names addr] { lappend map @$name@ [signed $addr($name)] }
    # The tables of the light from code 0: lit + 4 * code + step.
    lappend map @litcB@ [signed [expr {$addr(litc) - 4 * $C(fg)}]]
    lappend map @overB@ [signed [expr {$addr(overpat) - 8 * $B(over)}]]
    # The value of the fine scroll of row 23 in the table of the title.
    lappend map @scrollv@ [signed [expr {$addr(titletbl) + [llength [titleTable]] - 10}]]
    lappend map @gtsize@ [llength [gameTable]]
    lappend map @pool0@ $CH(pool) @stgL@ $stgL
    # The character of tile k in the town is at vmapB + k in vmap, then
    # the street and high, n bytes apart.
    set n [expr {$bm(n) - $B(over)}]
    lappend map @vmapB@ [signed [expr {$addr(vmap) - $B(over)}]] @vS@ $n @vH@ [expr {2 * $n}]
    lappend map @nchars@ [expr {[llength $CH(chars)]}]
    lappend map @nlevels@ $::nLevels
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
    # The names of the levels, then of the streets, as screen codes
    # that end with a 0, and the offset of each name.
    global nameTab nameOff nLevels
    set nameTab {}
    set nameOff {}
    foreach name [concat $levelNames $streetNames] {
        set o [llength $nameTab]
        lappend nameOff [expr {$o & 255}] [expr {$o >> 8}]
        lappend nameTab {*}[screenCodes $name] 0
    }
    set nLevels [llength $levelNames]
    return $out
}

# The sine of 64 steps of a turn, times 64, for the boats and the moth:
# the table "sin" holds each plus 64, from 0 to 128.
proc sines {} {
    set out {}
    for {set i 0} {$i < 64} {incr i} {
        lappend out [expr {int(round(64 * sin($i * 6.283185307 / 64)))}]
    }
    return $out
}

proc script {tst frames {demo 0} {start 0} {dark 0} {street 0} {lit 0}} {
    global here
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
    set levelData [flat]
    lassign [graphics] gfx map
    set data "# The data of build.tcl.\nset tst $tst\nset demo $demo\nset tframe $frames\nset start $start\nset startDark $dark\nset shotStreet $street\nset shotLit $lit\n"
    set lists "$levelData$gfx"
    set game [string map $map $game]
    if {[regexp {@[a-zA-Z0-9]+@} $game m]} { error "no code for $m" }
    # The numbers go after the import, at the top of the game, and the
    # lists after the numbers of the game: the compiler puts a number of
    # the first run of numbers in the image, with no code.
    set at [string first "namespace import ztcl::board::*\n" $game]
    set n [string length "namespace import ztcl::board::*\n"]
    set game [string range $game 0 [expr {$at + $n - 1}]]$data[string range $game [expr {$at + $n}] end]
    set at [string first "\nztcl::board::array" $game]
    return [string range $game 0 $at]$lists[string range $game [expr {$at + 1}] end]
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
        # -script FILE ?LEVEL?: the script of the game, or of the demo
        # from LEVEL, for tools that change it before a build.
        set f [open [lindex $argv 1] w]
        if {[llength $argv] > 2} {
            puts -nonewline $f [script 0 0 1 [expr {[lindex $argv 2] - 1}] 0]
        } else {
            puts -nonewline $f [script 0 0]
        }
        close $f
        exit
    }
    -o { set out [lindex $argv 1] }
    -shot {
        # -shot LEVEL STREET DARK LIT OUT: the hero stands at the start
        # of a street, for a picture; LIT 1 lights each lamp.
        lassign [lrange $argv 1 end] level street dark lit out
        set prg [ztcl::c64::build [script 0 0 2 [expr {$level - 1}] $dark $street $lit] -board c64]
        set f [open $out wb]
        puts -nonewline $f $prg
        close $f
        exit
    }
    -time {
        # -time LEVEL ?DARK? OUT: the demo with a meter of the work of a
        # frame. Timer A of CIA 2 runs free; the loop of play reads its
        # high byte after the wait for the frame and at the end of the
        # work. The largest difference, in units of 256 cycles, shows in
        # place of the score. A frame that changes the street does not
        # count.
        lassign [lrange $argv 1 end] level dark out
        set game [script 0 0 1 [expr {$level - 1}] $dark]
        set map {
            "    while \{1\} \{\n        waitFrame\n        if \{$gtNext"
            "    poke 56580 255\n    poke 56581 255\n    poke 56590 17\n    set mx 0\n    while \{1\} \{\n        waitFrame\n        set m0 [peek 56581]\n        set glowOn0 [expr \{$glowK >= 0\}]\n        set ms $scene\n        if \{$gtNext"
            "        if \{$r == 1\} \{ return 1 \}\n        if \{$r == 2\} \{ return 0 \}\n        if \{$tst"
            "        set m1 [expr \{($m0 - [peek 56581]) & 255\}]\n        if \{$ms == $scene && $m1 > $mx\} \{\n            set mx $m1\n            poke -15323 [expr \{48 + $mx / 10\}]\n            poke -15322 [expr \{48 + $mx % 10\}]\n            poke -15326 [expr \{1 + $t\}]\n            poke -15325 [expr \{1 + $ready\}]\n            poke -15324 [expr \{48 + $r + 4 * $glowOn0\}]\n            poke -15321 [expr \{48 + $two\}]\n        \}\n        if \{$r == 1\} \{ return 1 \}\n        if \{$r == 2\} \{ return 0 \}\n        if \{$tst"
        }
        set map [lmap x $map { subst -nocommands -novariables $x }]
        set g2 [string map $map $game]
        if {$g2 eq $game} { error "no loop of play to time" }
        set g2 [string map [list "proc showScore \{\} \{\n" "proc showScore \{\} \{\n    return\n"] $g2]
        # The tune of the end and the text of the title do not fit with
        # the meter.
        set a [string first "proc tune \{up\} \{\n" $g2]
        set b [string first "\n\}\n" $g2 $a]
        set g2 [string replace $g2 $a [expr {$b + 2}] "proc tune \{up\} \{\}\n"]
        set g2 [string map {"Night falls on a hill town, and you" "" "carry the last flame. Light each lamp" "" "of a street before the night comes." ""} $g2]
        set prg [ztcl::c64::build $g2 -board c64]
        set f [open $out wb]
        puts -nonewline $f $prg
        close $f
        exit
    }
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
