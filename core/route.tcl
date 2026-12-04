# Routes: the inputs of a hand level as text, and the replay of a route.
# A route is a list of moves. Each move holds its keys for SEG frames:
# R (right), L (left), J (jump), RJ, LJ, or - (no key). A move with J
# after a move with no J is a new press of the jump key. The solver in
# tools/solve.tcl finds the routes, and tests/levels.test replays them.
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set SEG 6

# The keys of a move: {left right jump}.
proc moveKeys {m} {
    list [expr {[string first L $m] >= 0}] [expr {[string first R $m] >= 0}] [expr {[string first J $m] >= 0}]
}

# Gives the input of one move to the hero, as presses and releases.
proc applyMove {prev m} {
    lassign [moveKeys $prev] pl pr pj
    lassign [moveKeys $m] l r j
    if {$l != $pl} { playInput left $l }
    if {$r != $pr} { playInput right $r }
    if {$j != $pj} { playInput a $j }
}

# Plays hand level n with a route and no auto mode. Gives the state at
# the end: clear when the route finishes the level.
proc replay {n route} {
    global g app SEG
    set touch $app(touch); set app(touch) 0
    startLevel $n
    set app(touch) $touch
    array set ::hold {left 0 right 0 jump 0}
    set prev -
    foreach m $route {
        applyMove $prev $m
        set prev $m
        for {set f 0} {$f < $SEG && $g(state) eq "play"} {incr f} { step; set ::events {} }
        if {$g(state) ne "play"} break
    }
    set ::app(sfx) {}
    return $g(state)
}
