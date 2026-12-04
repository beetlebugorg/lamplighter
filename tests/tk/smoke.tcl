# A headless test of the view and the input with ztk:
#
#     ztk --headless --exit-after-frames 2 tests/tk/smoke.tcl
#
# It plays the title, a hand level by its route through the view, the
# picker, a street, the endless run, and the pause, with the events of
# the core drawn at each frame. It prints one line for each check and
# exits with 1 when a check fails.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set here [file dirname [info script]]
source [file join $here .. .. levels load.tcl]
foreach f {view input} { source [file join $here .. .. ui $f.tcl] }
set fails 0
proc check {name got want} {
    if {$got ne $want} { incr ::fails; puts "FAIL $name: got {$got} want {$want}" } else { puts "ok $name" }
}
proc frames {n} {
    for {set i 0} {$i < $n} {incr i} {
        if {$::g(state) eq "title"} { titleTick; continue }
        # A freeze holds the view still for a few frames. The step
        # count stays the same, so a route plays as in core/route.tcl.
        set ::g(freeze) 0
        if {$::g(state) eq "play"} { step }
        if {$::g(state) eq "run"} { botTap; runStep }
        flush
        draw
    }
}
set f [open [file join $here .. data routes.txt]]
set routes {}
foreach line [split [string trim [read $f]] \n] { dict set routes [lindex $line 0] [lindex $line 2] }
close $f

title
check title-state $g(state) title
check title-tabs [llength [.nb tabs]] 1
input right press; input right release
check title-right $g(pick) levels
input left press; input left release
input a press; input a release
check continue-starts $g(state) play
check level-tabs [llength [.nb tabs]] 2
set prev -
foreach m [dict get $routes 0] { applyMove $prev $m; set prev $m; frames $SEG; if {$g(state) ne "play"} break }
check level-1-clear $g(state) clear
check tab-dots [string match "*●*" [.nb tab 1 -text]] 1
input a press; input a release
check next-level $g(level) 1
tap 236 120
check mouse-tap-play $g(state) play
set app(touch) 1
title
set best(0) 5.7; set best(1) 12.3
tap 236 [menuY title 2]
check times-state [list $g(state) [.nb tab 0 -text]] {times {Best times}}
check times-rows [llength [.nb.s0 find all]] 14
input pause press
check times-back $g(state) title
title
tap 236 [menuY title 1]
check tap-entry-picker $g(state) pick
tap 150 40
check tap-card-plays [list $g(state) $g(level)] {play 1}
check auto-mode $g(auto) 1
tap 450 10
check pause $g(paused) 1
tap 236 [menuY pause 0]
check tap-resume $g(paused) 0
keys::press Escape 1; keys::press Escape 0
check escape-pauses $g(paused) 1
input down press; input down release
input a press; input a release
check restart [list $g(paused) $g(state) $g(frames) $g(level)] {0 play 0 1}
frames 30
input start press; input start release
check start-pauses $g(paused) 1
input pause press; input pause release
check pause-key-resumes $g(paused) 0
input pause press; input down press; input down press; input a press
check pause-title $g(state) title
check title-menu [llength [.nb.s0 find withtag menu]] [llength [titleEntries]]
playLevel [handCount]
check street-run $g(state) run
frames 4000
check street-done $g(state) streetclear
set app(seed) 7
runStart
frames 900
check endless-run $g(state) run
check items [expr {[llength [.nb.s0 find all]] < 320}] 1
set app(touch) 0
set app(quit) 1
title
check quit-entry [lindex [titleEntries] end] quit
set app(quit) 0
puts "smoke: $fails failed"
exit [expr {$fails > 0}]
