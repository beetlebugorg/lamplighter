# Finds a route for each hand level: a beam search over the moves of
# core/route.tcl. Each node is the state after a move. Two states with
# the same street, place (in cells of 6 pixels), speed, lit lamps, and
# boards are the same node (with a moving part: in the same 24 frames), and the first one wins. The beam keeps the
# WIDTH nodes with the best score: the count of lit lamps first, then the
# distance to the next dark lamp, or to the gate when all are lit. The
# first node that finishes the level gives the route.
#
#     ztcl --allow file,channels tools/solve.tcl ?LEVEL ...?
#
# Prints one line for each level: the level, the frames, and the route.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

source [file join [file dirname [info script]] .. levels load.tcl]

proc snap {} { list [array get ::g] [array get ::h] [array get ::hold] [array get ::lit] [array get ::crumb] }
proc unsnap {s} {
    foreach name {g h hold lit crumb} v $s { array unset ::$name; array set ::$name $v }
    loadStreet
}
proc key {} {
    global g h hold lit crumb
    set moving [expr {[llength [data boats]] + [llength [data tiles]] + [llength [data lifts]] + [llength [data bridges]] + [llength [data winds]]}]
    list [expr {$moving ? $g(frames) / 24 : 0}] $g(scene) [expr {int($h(x) / 6)}] [expr {int($h(y) / 6)}] [expr {round($h(vx))}] [expr {$h(vy) < 0}] $h(ground) $hold(jump) \
        [lsort [array names lit]] [lsort [array names crumb]]
}

# The score of the state: higher is better.
proc score {} {
    global g h lit W
    set at [expr {$g(scene) * $W + $h(x)}]
    set i 0; set n 0
    set target ""
    foreach st [lvl] {
        set k 0
        foreach l [lindex $st 3] {
            if {[info exists lit($i,$k)]} { incr n } elseif {$target eq ""} { set target [list [expr {$i * $W + [lindex $l 0]}] [lindex $l 1]] }
            incr k
        }
        incr i
    }
    if {$target eq ""} { set target [list [expr {[llength [lvl]] * $W}] $h(y)] }
    lassign $target tx ty
    expr {$n * 10000 - abs($at - $tx) - 1.5 * abs($h(y) - 4 - $ty)}
}

proc solve {n {width 300} {layers 1200}} {
    global g SEG
    startLevel $n
    array set ::hold {left 0 right 0 jump 0}
    set queue [list [list [snap] {} -]]
    array set seen {}
    for {set layer 0} {$layer < $layers && [llength $queue]} {incr layer} {
        set next {}
        foreach node $queue {
            lassign $node s route prev
            foreach m {R RJ L LJ - J} {
                unsnap $s
                applyMove $prev $m
                for {set f 0} {$f < $SEG && $g(state) eq "play"} {incr f} { step }
                set ::events {}; set ::app(sfx) {}
                if {$g(state) eq "clear"} { return [list $g(frames) [concat $route $m]] }
                if {$g(state) ne "play"} continue
                set k [key]
                if {[info exists seen($k)]} continue
                set seen($k) 1
                lappend next [list [score] [snap] [concat $route $m] $m]
            }
        }
        if {[info exists ::env(SOLVE_DEBUG)] && $layer % 20 == 0 && [llength $next]} { set b [lindex [lsort -real -decreasing -index 0 $next] 0]; unsnap [lindex $b 1]; puts "layer $layer score [lindex $b 0] scene $g(scene) x [format %.0f $::h(x)] y [format %.0f $::h(y)] lit [array names ::lit] dark [format %.2f $g(dark)]" }
        set queue [lmap e [lrange [lsort -real -decreasing -index 0 $next] 0 [expr {$width - 1}]] { lrange $e 1 end }]
    }
    return [list -1 {}]
}

set which [expr {[info exists argv] && [llength $argv] ? $argv : [lsearch -all [lrepeat [handCount] x] x]}]
foreach n $which {
    lassign [solve $n] frames route
    puts [list $n $frames $route]
}
