# Sets up one scene of the game for a capture. Run it with ztk:
#
#     ztk --headless --exit-after-frames 3 --screenshot out.png tools/shot.tcl NAME
#
# NAME is title, lamp, tabs, night, run, street, picker, phone, pause, or
# times,
# or `level N MOVES`: hand level N after MOVES moves of its route. The script
# plays the frames of the scene at once, with no timer, and writes no
# save. tools/shots.sh makes each capture of the docs.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set here [file dirname [info script]]
source [file join $here .. levels load.tcl]
foreach f {view input} { source [file join $here .. ui $f.tcl] }
wm title . Lamplighter

# Plays n frames of the current state.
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
# Plays the route of hand level n for at most m moves.
proc route {n m} {
    set f [open [file join $::here .. tests data routes.txt]]
    set lines [split [read $f] \n]
    close $f
    set r [lindex [lsearch -inline -index 0 $lines $n] 2]
    set prev -
    foreach mv [lrange $r 0 [expr {$m - 1}]] {
        applyMove $prev $mv; set prev $mv
        frames $::SEG
    }
}

set name [expr {[llength $argv] ? [lindex $argv 0] : "title"}]
set app(quit) 1
title
switch $name {
    title { frames 40 }
    lamp { start 1; route 1 22 }
    tabs { start 2; route 2 70 }
    night { start 3; route 3 30; set g(dark) 0.8; paint $g(scene); frames 2 }
    run { set app(seed) 7; runStart; frames 420 }
    street { playLevel 23; frames 260 }
    picker { restore {unlocked 5 best {0 21.4 1 30.2 2 44.9}}; picker 5 }
    phone { set app(touch) 1; playLevel 12; frames 200 }
    pause { start 1; route 1 22; pause }
    times { restore {unlocked 6 best {0 5.7 1 12.3 2 14.0 3 13.1 4 15.2} streets {0 {40.5 2} 1 {38.0 3}} goals {0 1 2 1} oil {0 4}}; times 0 }
    level { start [lindex $argv 1]; route [lindex $argv 1] [lindex $argv 2] }
}
