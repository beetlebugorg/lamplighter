# Builds Lamplighter for the Commodore 64 with ztcl::c64. Reads the
# levels of core/levels.tcl, turns them into lists of ints in 1/32 of a
# pixel of the screen, draws the sprites from the text art below, puts the two in
# front of c64/lamplighter.tcl, and compiles the script to a .prg file.
#
#   ztcl --allow file,channels,package --tclsh c64/build.tcl ?-o FILE?
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -check ?FRAMES? ?LEVEL?
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -script FILE
#   ztcl --allow file,channels,package --tclsh c64/build.tcl -demo
#
# With no option the build writes build/lamplighter.prg. -check runs the
# game in the simulator of ztcl::c64 with a fixed input: the hero runs to
# the right and jumps, and the game prints each lamp, street, and level.
# FRAMES is the most frames of a level, and LEVEL the first level, 1 to
# 5. With level 1 the check needs level 1 to be lit.
# -script writes the whole script of the subset, for `ztcl c64 check`.
# -demo writes build/lamplighter-demo.prg, which plays by itself with
# the input of -check, for a capture in VICE.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

package require ztcl::c64

set here [file dirname [file normalize [info script]]]
set root [file dirname $here]
source [file join $root core levels.tcl]

# The art of the sprites: 21 rows of 24 pixels, X for a set pixel.
set art(hero) {
    ........................
    ........................
    ........................
    ........................
    ........................
    ........................
    ........................
    ........................
    ........................
    ...........XX...........
    ..........XXXX..........
    .........XXXXXX.........
    .........XX..XX.........
    .........XX..XX.........
    ........XXXXXXXX........
    ........XXXXXXXXX.......
    ........XXXXXXXXX.......
    .........XXXXXX.........
    .........XXXXXX.........
    .........XX..XX.........
    ........XXX..XXX........
}
set art(flame) {
    ........................
    ........................
    ..................X.....
    .................XX.....
    ................XXXX....
    ................XXXX....
    .................XX.....
    .................X......
    .................X......
    .................X......
    .................X......
    .................X......
    .................X......
    .................X......
    .................X......
    ........................
    ........................
    ........................
    ........................
    ........................
    ........................
}

# The 63 bytes of a sprite from its art.
proc sprite {rows} {
    set out {}
    foreach row $rows {
        foreach i {0 8 16} {
            set b 0
            foreach c [split [string range $row $i [expr {$i + 7}]] ""] {
                set b [expr {($b << 1) | ($c eq "X")}]
            }
            lappend out $b
        }
    }
    if {[llength $out] != 63} { error "a sprite has 21 rows of 24 pixels" }
    return $out
}

# The levels: each kind of part in one flat list, and the index of the
# first int of each street in a list *At. A position is in units of
# 1/32 of a pixel of the screen, 64/3 of a pixel of the main game. A
# board that breaks is a crumble, and a boat is {x0 y x1 dx frames}.
# The list flr has each floor that is not a boat as {x0 y x1 c}: c is
# the index of the crumble, or -1.
proc u {v} { expr {int(round($v * 64 / 3.0))} }

proc flat {} {
    global levels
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
    foreach k [lsort [array names L]] {
        lappend A($k) [llength $L($k)]
        append out "set $k {$L($k)}\nset ${k}At {$A($k)}\n"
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

proc script {tst frames {demo 0} {start 0}} {
    global here art
    set f [open [file join $here lamplighter.tcl]]
    set game [read $f]
    close $f
    set data "# The data of build.tcl.\nset tst $tst\nset demo $demo\nset tframe $frames\nset start $start\n"
    append data "set sprHero {[sprite $art(hero)]}\nset sprFlame {[sprite $art(flame)]}\n"
    append data "set sinTable {[sines]}\n"
    append data [flat]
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
    -demo { set out [file join $root build lamplighter-demo.prg] }
}
set prg [ztcl::c64::build [script 0 0 [expr {[lindex $argv 0] eq "-demo"}]] -board c64]
file mkdir [file dirname $out]
set f [open $out wb]
puts -nonewline $f $prg
close $f
puts "wrote $out: [string length $prg] bytes"
