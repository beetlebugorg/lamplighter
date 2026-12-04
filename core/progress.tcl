# The progress of the player and its save format. The best time of each
# hand level is in `best`, the best {seconds stars} of each street in
# `sbest`, and the endless run has its best score and the seed of the
# next run in `run`. `save` writes the text of the save into app(save),
# and the host stores that text. No Tk, no clock, no file, no random.
#
# The save is a dict: version 2 unlocked N best {LEVEL SECONDS ...} run
# SCORE seed SEED streets {INDEX {SECONDS STARS} ...} last ENTRY oil
# {LEVEL COUNT ...} goals {LEVEL 1 ...}. last is the entry that the
# player started last, for Continue. oil has the most drops of oil in
# one run of each hand level, and goals the hand levels with a goal met. A save of
# version 1 has no version key and no last key, and reads the same.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

array set best {}
array set sbest {}
array set oilBest {}
array set goalDone {}
set lastEntry -1

# Gives the save text of the current progress, and puts it in app(save).
proc save {} {
    set ::app(save) [list version 2 unlocked $::g(unlocked) best [array get ::best] run $::run(best) seed $::run(next) streets [array get ::sbest] last $::lastEntry oil [array get ::oilBest] goals [array get ::goalDone]]
}

# Keeps n as the entry of Continue, and saves.
proc startedEntry {n} {
    set ::lastEntry $n
    save
}

# Reads a save text. A save with no "unlocked" key changes no state and
# gives 0. A bad value of one key leaves the value of that key as it is.
proc restore {data} {
    global g best
    if {[catch {dict size $data}]} { return 0 }
    if {[dict exists $data version] && [dict get $data version] ni {1 2}} { return 0 }
    if {[catch {dict get $data unlocked} u]} { return 0 }
    if {![string is integer -strict $u]} { return 0 }
    set g(unlocked) [expr {max(1, min([handCount], $u))}]
    if {![catch {dict get $data best} b]} { catch { array set best $b } }
    if {![catch {dict get $data run} r] && [string is integer -strict $r]} { set ::run(best) $r }
    if {![catch {dict get $data seed} r] && [string is integer -strict $r]} { set ::run(next) $r }
    if {![catch {dict get $data streets} r]} { catch { array set ::sbest $r } }
    if {![catch {dict get $data oil} r]} { catch { array set ::oilBest $r } }
    if {![catch {dict get $data goals} r]} { catch { array set ::goalDone $r } }
    if {![catch {dict get $data last} r] && [string is integer -strict $r] && $r >= -1 && $r < [count]} { set ::lastEntry $r }
    return 1
}

proc done {n} { expr {$n < [handCount] ? [info exists ::best($n)] : [info exists ::sbest([expr {$n - [handCount]}])]} }
proc stars {n} {
    if {$n < [handCount]} { return [handStars $n] }
    set i [expr {$n - [handCount]}]
    expr {[info exists ::sbest($i)] ? [lindex $::sbest($i) 1] : 0}
}
# The stars of hand level n: one for the gate, one for the goal, and one
# for each drop of oil in one run.
proc handStars {n} {
    if {![info exists ::best($n)]} { return 0 }
    set all 0
    foreach s [lindex $::levels $n 1] { incr all [llength [lindex $s 12]] }
    expr {1 + [info exists ::goalDone($n)] + ([info exists ::oilBest($n)] && $::oilBest($n) >= $all)}
}
proc doneCount {} { set k 0; for {set n 0} {$n < [count]} {incr n} { if {[done $n]} { incr k } }; return $k }
# A level opens when one of the three before it is done.
proc isOpen {n} {
    if {$n < 3} { return 1 }
    for {set k [expr {$n - 3}]} {$k < $n} {incr k} { if {[done $k]} { return 1 } }
    return 0
}
proc openCount {} { set k 0; for {set n 0} {$n < [count]} {incr n} { if {[isOpen $n]} { incr k } }; return $k }
# The entry of Continue: the entry that the player started last when it
# is open and not done, else the first entry that is open and not done,
# else 0.
proc continueAt {} {
    set n $::lastEntry
    if {$n >= 0 && $n < [count] && [isOpen $n] && ![done $n]} { return $n }
    for {set n 0} {$n < [count]} {incr n} { if {[isOpen $n] && ![done $n]} { return $n } }
    return 0
}

# A time of frames (60 a second) as M:SS.T, with the tenths cut, not
# rounded, so the time on the screen never runs ahead.
proc timeText {frames} {
    set tenths [expr {int($frames) / 6}]
    format %d:%02d.%d [expr {$tenths / 600}] [expr {($tenths / 10) % 60}] [expr {$tenths % 10}]
}
# A time of seconds as M:SS.T.
proc secsText {secs} { timeText [expr {round($secs * 60)}] }

# The best times: {ENTRY NAME SECONDS STARS} for each entry that is done,
# in the order of the picker.
proc bestRows {} {
    set out {}
    for {set n 0} {$n < [count]} {incr n} {
        if {![done $n]} continue
        if {$n < [handCount]} { set secs $::best($n) } else { set secs [lindex $::sbest([expr {$n - [handCount]}]) 0] }
        lappend out [list $n [levelName $n] $secs [stars $n]]
    }
    return $out
}

# The sum of the best times of the hand levels, or "" while one of them
# is not done.
proc handTotal {} {
    set sum 0.0
    for {set n 0} {$n < [handCount]} {incr n} {
        if {![info exists ::best($n)]} { return "" }
        set sum [expr {$sum + $::best($n)}]
    }
    format %.1f $sum
}
