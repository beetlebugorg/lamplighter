# A headless test of the save of the host (ui/host.tcl) with ztk:
#
#     ztk --headless --exit-after-frames 2 tests/tk/save.tcl
#
# It works in a new temporary folder. It stores a save through
# `ztk::game save`, reads it back, and reads a save file of version
# 0.1.0. It prints one line for each check and exits with 1 when a
# check fails.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set here [file normalize [file dirname [info script]]]
source [file join $here .. .. levels load.tcl]
foreach f {view input host} { source [file join $here .. .. ui $f.tcl] }
cd [file tempdir]
set fails 0
proc check {name got want} {
    if {$got ne $want} { incr ::fails; puts "FAIL $name: got {$got} want {$want}" } else { puts "ok $name" }
}
proc fresh {} {
    array unset ::best; array unset ::sbest
    set ::g(unlocked) 1; set ::run(best) 0; set ::run(next) 1; set ::lastEntry -1
}

title
trace add variable ::app(save) write host::store
set best(0) 19.5; set g(unlocked) 2
startedEntry 1
check game-save [dict get [ztk::game load lamplighter {}] last] 1
fresh
host::load
check load [list $best(0) $g(unlocked) $lastEntry [continueAt]] {19.5 2 1 1}

# A save file of version 0.1.0, with no save of ztk::game.
ztk::game save lamplighter {}
fresh
set f [open lamplighter.save w]
puts -nonewline $f {unlocked 3 best {0 21.4 1 30.2} run 0 seed 2 streets {}}
close $f
host::load
check old-file [list $g(unlocked) $best(1) [continueAt]] {3 30.2 2}
check old-file-moves [dict get [ztk::game load lamplighter {}] unlocked] 3

puts "save: $fails failed"
exit [expr {$fails > 0}]
