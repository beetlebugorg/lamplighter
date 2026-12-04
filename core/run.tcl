# The endless run and the streets of the generator. One street with no
# end: a generator adds a piece of street ahead of the view, and a piece
# that scrolls off the left goes. The pieces are the parts of the levels:
# flat ground, a lamp at walking height, a high lamp that a jump reaches,
# a gap of water, a step up, a step down, and a board over the water that
# breaks. The hero walks by itself at the speed of its piece, and a tap
# (or A) jumps, always the full height.
#
# The generator is seeded (run(seed)), so a seed gives the same street on
# each platform. Before it adds a piece, it proves that the piece can be
# passed: `trial` runs the physics of the run (`physics`, the code of the
# game itself) over the piece for each frame of a tap, and the piece
# needs a span of at least MINTAP frames where a tap passes it, or no tap
# at all. A piece that fails gets easier and is tried again. The middle
# of the span goes in run(taps), the taps of the bot of the tests.
#
# The night comes faster with the distance, the speed goes up from 1.7 to
# 2.6 pixels a frame, and the pieces get harder, so a run ends: the night
# falls, or the hero falls into the water. The score is 10 for each lamp
# and 1 for each 10 pixels.
#
# A street of the list `streets` is a run with a length: a gate comes
# after its last piece.
#
# Events for the view (see core/play.tcl for the list ::events):
#
#   piece N SEGS WATER LAMP GATE ROOFS SHIFT   draw piece N
#   unpiece N                                   remove piece N
#   scroll DX                                   move the street by DX
#   runlamp N                                   the lamp of piece N is lit
#   crumbhide 0 ID, crumbshow 0 ID              a board breaks, comes back
#   nopause                                     hide the mark of the pause
#
# No Tk, no clock, no file. The only random is the seeded `rnd`.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

array set run {best 0 next 1}
set MINTAP 8

# The generator of the run: a linear congruential generator on run(rs).
proc rnd {} {
    global run
    set run(rs) [expr {($run(rs) * 1103515245 + 12345) % 2147483648}]
    expr {$run(rs) / 2147483648.0}
}
proc speedAt {x} { expr {min(2.6 + $::run(fast), 1.7 + $::run(fast) + $x / 12000.0)} }
# The mix of the pieces of each style: the share of flat, high lamp,
# gap, step up, step down, and board, as running sums.
set styles {
    mixed {0.16 0.36 0.64 0.76 0.86 1}
    roofs {0.08 0.22 0.36 0.62 0.84 1}
    canal {0.08 0.22 0.62 0.70 0.78 1}
    orchard {0.14 0.56 0.74 0.84 0.92 1}
}

# One frame of the physics of the run on the array hv, over the floors
# segs ({x0 top x1 kind id}: kind solid goes to the bottom, crumble is a
# board). cv is the array of the boards that broke. press is 1 for a tap
# in this frame. Gives the events of the frame.
proc physics {hv segs cv v press} {
    upvar 1 $hv h $cv cr
    set ev {}
    if {$press} { set h(buffer) 7 }
    if {$h(buffer) > 0} { incr h(buffer) -1 }
    if {$h(ground)} { set h(coyote) 6 } elseif {$h(coyote) > 0} { incr h(coyote) -1 }
    if {$h(buffer) > 0 && $h(coyote) > 0} {
        set h(vy) -6.3; set h(buffer) 0; set h(coyote) 0; set h(ground) 0
        lappend ev jump
    }
    set h(vy) [expr {min(6.0, $h(vy) + ($h(vy) < 0 ? 0.30 : 0.42))}]
    set nx [expr {$h(x) + $v}]
    set h(wall) 0
    foreach s $segs {
        lassign $s x0 top x1 kind
        if {$kind eq "solid" && $h(y) + 7 > $top + 2 && $nx + 5 > $x0 && $h(x) + 5 <= $x0 + 1} { set nx [expr {$x0 - 5}]; set h(wall) 1 }
    }
    set h(x) $nx
    set oy $h(y)
    set h(y) [expr {$h(y) + $h(vy)}]
    set was $h(ground)
    set h(ground) 0
    if {$h(vy) >= 0} {
        foreach s $segs {
            lassign $s x0 top x1 kind id
            if {$kind eq "crumble" && [info exists cr($id)] && $cr($id) >= 40} continue
            if {$oy + 7 <= $top + 1 && $h(y) + 7 >= $top && $h(x) + 4 > $x0 && $h(x) - 4 < $x1} {
                set h(y) [expr {$top - 7}]
                if {!$was && $h(vy) > 2.5} { lappend ev land }
                set h(vy) 0; set h(ground) 1
                if {$kind eq "crumble" && ![info exists cr($id)]} { set cr($id) 0 }
                break
            }
        }
    }
    # A board breaks 40 frames after a step and comes back after 3 s.
    foreach id [array names cr] {
        set t [incr cr($id)]
        if {$t == 40} { lappend ev [list break $id] }
        if {$t > 220} { unset cr($id); lappend ev [list mend $id] }
    }
    return $ev
}

# Runs the hero over a piece, from the state st (an array get) and the
# boards cst, with a tap in the first frame when press is 1. Gives 1
# when the hero stands at or past x1 in time, with the lamp {x y}
# passed in reach when a lamp is given.
proc trial {segs x1 v st cst press lamp} {
    array set s $st
    array set cr $cst
    set lit [expr {$lamp eq ""}]
    set stuck 0
    set limit [expr {int(($x1 - $s(x)) / $v) + 60}]
    for {set t 0} {$t < $limit} {incr t} {
        physics s $segs cr $v [expr {$press && $t == 0}]
        if {!$lit} { lassign $lamp lx ly; if {abs($s(x) - $lx) < 11 && abs($s(y) - 4 - $ly) < 22} { set lit 1 } }
        # Feet under the lowest floor, or a stop of 12 frames at a wall:
        # no pass.
        set stuck [expr {$s(wall) ? $stuck + 1 : 0}]
        if {$s(y) + 7 > 200 || $stuck > 12} { return 0 }
        if {$s(x) >= $x1 && $s(ground)} { return $lit }
    }
    return 0
}

# The longest span of tap frames that pass a piece from x0 to the place
# x1 past its hazard, on the top top, for a tap while the hero is between
# from and to: {x count}, with x the place of the hero at the middle frame
# of the span. The walk with no tap gives the state of each frame, and a
# trial goes on from it with a tap: first at each 4th frame, which finds
# each span of 8 frames or more, then at each frame out from a hit to the
# ends of its span.
proc tapSpan {segs x0 x1 top v from to {lamp {}}} {
    array set s [list x $x0 y [expr {$top - 7}] vy 0 ground 1 coyote 0 buffer 0 wall 0]
    array set cr {}
    set states {}
    set limit [expr {int(($to - $x0) / $v) + 30}]
    while {$s(x) < $to && $s(y) < $::H && [incr limit -1] > 0} {
        if {$s(x) >= $from} { lappend states [list [array get s] [array get cr]] }
        physics s $segs cr $v 0
    }
    set n [llength $states]
    set best {0 0}
    set done -1
    for {set i 0} {$i < $n} {incr i 4} {
        if {$i <= $done} continue
        if {![trial $segs $x1 $v {*}[lindex $states $i] 1 $lamp]} continue
        set lo $i; set hi $i
        while {$lo > 0 && [trial $segs $x1 $v {*}[lindex $states [expr {$lo - 1}]] 1 $lamp]} { incr lo -1 }
        while {$hi < $n - 1 && [trial $segs $x1 $v {*}[lindex $states [expr {$hi + 1}]] 1 $lamp]} { incr hi }
        set done $hi
        if {$hi - $lo + 1 > [lindex $best 1]} {
            array set m [lindex $states [expr {($lo + $hi) / 2}] 0]
            set best [list $m(x) [expr {$hi - $lo + 1}]]
        }
    }
    return $best
}

# Makes the next piece at run(genX) and adds it to the street.
proc genPiece {} {
    global run MINTAP H
    set x $run(genX); set top $run(top); set v [speedAt $x]; set n $run(count)
    set d [expr {min(1.0, $run(diff) + $x / 15000.0)}]
    # The kind of piece: the first two teach a walk to a lamp and a gap.
    # A street has its gate after its last piece, and flat ground after
    # the gate.
    set gate 0
    if {$run(limit) && $n >= $run(limit)} {
        set kind [expr {$n == $run(limit) ? "gate" : "flat"}]
    } elseif {$n == 0} { set kind lamp } elseif {$n == 1} { set kind gap } else {
        set r [rnd]
        lassign [dict get $::styles $run(style)] a b c e f
        set kind [expr {$r < $a ? "flat" : $r < $b ? "high" : $r < $c ? "gap" : $r < $e ? "up" : $r < $f ? "down" : "board"}]
        if {$kind eq "down" && $top >= 196} { set kind up }
        if {$kind eq "up" && $top <= 140} { set kind down }
        if {$kind eq "board" && $x < ($run(style) eq "canal" ? 600 : 2000)} { set kind gap }
    }
    set p [expr {$n == 1 ? 0.0 : [rnd] * (0.35 + 0.65 * $d)}]
    for {set try 0} {1} {incr try} {
        set lead [expr {50 + int([rnd] * 40)}]
        set lamp {}; set water {}; set new $top; set need 1
        switch $kind {
            gate {
                set len 260; set need 0
                set segs [list [list $x $top [expr {$x + $len}] solid]]
                set gate [expr {$x + 120}]
            }
            flat - lamp {
                set len [expr {150 + int([rnd] * 80)}]
                # The first piece gives 4 s to read the line of the start.
                if {$n == 0} { set len 320 }
                set segs [list [list $x $top [expr {$x + $len}] solid]]
                if {$kind eq "lamp" || ([rnd] < 0.5 && !($run(limit) && $n > $run(limit)))} { set lamp [list [expr {$x + $len / 2}] [expr {$top - 30}]] }
                set need 0
            }
            high {
                set len 200
                set segs [list [list $x $top [expr {$x + $len}] solid]]
                set lamp [list [expr {$x + 120}] [expr {$top - 64 - int($p * 14)}]]
            }
            gap {
                set w [expr {24 + int($p * 50)}]
                if {$x > 4000 && [rnd] < 0.4} { set new [expr {max(140, min(196, $top + (int([rnd] * 3) - 1) * 16))}] }
                set a [expr {$x + $lead}]; set b [expr {$a + $w}]; set len [expr {$lead + $w + 90}]
                set segs [list [list $x $top $a solid] [list $b $new [expr {$x + $len}] solid]]
                set water [list $a $b]
            }
            up {
                set new [expr {max(132, $top - 18 - int($p * 22))}]
                set a [expr {$x + $lead}]; set len [expr {$lead + 110}]
                set segs [list [list $x $top $a solid] [list $a $new [expr {$x + $len}] solid]]
                if {[rnd] < 0.5} { set lamp [list [expr {$a + 60}] [expr {$new - 30}]] }
            }
            down {
                set new [expr {min(196, $top + 16 + int($p * 24))}]
                set a [expr {$x + $lead}]; set len [expr {$lead + 110}]
                set segs [list [list $x $top $a solid] [list $a $new [expr {$x + $len}] solid]]
                set need 0
            }
            board {
                # The board must be crossed in less than 40 frames.
                set w [expr {min(int(36 * $v) - 10, 50 + int($p * 40))}]
                set a [expr {$x + $lead}]; set b [expr {$a + $w}]; set len [expr {$lead + $w + 90}]
                set id [incr run(crid)]
                set segs [list [list $x $top $a solid] [list $a $top $b crumble $id] [list $b $top [expr {$x + $len}] solid]]
                set water [list $a $b]
                set need 0
            }
        }
        set x1 [expr {$x + $len}]
        set tap {}
        set walk [trial $segs [expr {$x1 - 8}] $v [list x $x y [expr {$top - 7}] vy 0 ground 1 coyote 0 buffer 0 wall 0] {} 0 {}]
        # The place of the hazard: the tap comes before it, and the
        # hero must stand past its end. A jump goes at most 110 pixels.
        set at [expr {$kind eq "high" ? [lindex $lamp 0] : $x + $lead}]
        set past [expr {$kind eq "high" ? $at + 12 : $water ne "" ? [lindex $water 1] + 6 : $at + 6}]
        set ok $walk
        if {!$walk || $kind eq "high"} {
            lassign [tapSpan $segs $x $past $top $v [expr {$at - 110}] [expr {$at + 10}] [expr {$kind eq "high" ? $lamp : ""}]] f0 cnt
            set ok [expr {$cnt >= $MINTAP}]
            if {$ok} { set tap $f0 }
            if {$kind eq "high" && !$walk} { set ok 0 }
        }
        if {$ok} break
        # Too hard at this speed: make it easier, and at the end flat.
        set p [expr {$p * 0.5}]
        if {$try > 4} { set kind flat }
    }
    incr run(count)
    set run(genX) $x1; set run(top) $new
    lappend run(pieces) [list $x $x1 $v $n]
    lappend run(segs) {*}$segs
    if {$tap ne ""} { lappend run(taps) $tap }
    if {$lamp ne ""} { lappend run(lamps) [list {*}$lamp $n]; incr run(lampsAll) }
    if {$gate} { set run(gateX) $gate }
    # The roofs of the town behind the piece: {x width top}, from the
    # same generator, so a seed gives the same picture.
    set roofs {}
    for {set rx [lindex $segs 0 0]} {$rx < [lindex $segs end 2] - 30} {incr rx 70} {
        set w [expr {30 + int([rnd] * 20)}]; set rt [expr {146 + int([rnd] * 22)}]
        lappend roofs [list $rx $w $rt]
    }
    emit piece $n $segs $water $lamp $gate $roofs $run(shift)
    emit paint 0 $::g(dark)
}

# The start of a run: the state only. street is {name seed length style
# mods theme diff}, or empty for the endless run.
proc runBegin {{street {}}} {
    global g h run app W
    array set g {state run scene 0 dark 0 frames 0 shake 0 freeze 0 msgT 150 cam 0 paused 0 auto 1}
    lassign [expr {[llength $street] ? $street : {"Endless street" 0 0 mixed {} 0 0}}] sname sseed slen sstyle smods stheme sdiff
    array set run [list limit $slen style $sstyle mods $smods diff $sdiff gateX 0 lampsAll 0 \
        fast [expr {"fast" in $smods ? 0.3 : 0}] night [expr {"short" in $smods ? 1.6 : 1.0}] name $sname theme $stheme]
    useTheme $stheme
    set app(music) play
    if {[llength $street]} { set run(seed) $sseed } elseif {[info exists app(seed)] && [string is integer -strict $app(seed)]} { set run(seed) $app(seed) } else {
        set run(seed) $run(next)
        set run(next) [expr {$run(next) % 99999 + 1}]
        save
    }
    array set run [list rs $run(seed) genX 0 top 196 count 0 segs {} lamps {} pieces {} taps {} shift 0 lit 0 press 0 crid 0]
    array unset ::crumbR
    foreach k {name blocks ledges lamps springs boats crumbles water} { set ::cur($k) {} }
    array set h {x 30 y 189 vx 2 vy 0 ground 1 coyote 0 buffer 0 face 1 sx 1 sy 1 ride -1 wall 0}
}

# The first pieces of a run and its message. The view calls it after it
# draws the empty street.
proc runFill {} {
    global run W
    while {$run(genX) < $W + 200} genPiece
    if {$run(limit)} {
        say $run(name) [join [concat [list [dict get $::styleName $run(style)]] [lmap m $run(mods) { dict get $::modName $m }]] ", "]
    } else {
        say "Endless street" "Tap to jump. Light the lamps. Seed $run(seed)"
    }
}

# One frame of the run.
proc runStep {} {
    global g h run app W H
    incr g(frames)
    set v [speedAt 0]
    foreach p $run(pieces) { lassign $p a b pv; if {$h(x) >= $a && $h(x) < $b} { set v $pv; break } }
    set press $run(press); set run(press) 0
    set ev [physics h $run(segs) ::crumbR $v $press]
    set h(vx) $v
    foreach e $ev {
        switch [lindex $e 0] {
            jump { set h(sx) 0.7; set h(sy) 1.35; sfx jump; burst $h(x) [expr {$h(y) + 7}] 4 #c8b8e0 }
            land { set h(sx) 1.35; set h(sy) 0.7; sfx land; burst $h(x) [expr {$h(y) + 7}] 4 #c8b8e0 }
            break { sfx crash; emit crumbhide 0 [lindex $e 1] }
            mend { emit crumbshow 0 [lindex $e 1] }
        }
    }
    # The lamps in reach light.
    set keep {}
    foreach l $run(lamps) {
        lassign $l lx ly n
        if {abs($h(x) - $lx) < 11 && abs($h(y) - 4 - $ly) < 22} {
            incr run(lit)
            emit runlamp $n
            set g(dark) [expr {max(0.0, $g(dark) - 0.18)}]
            burst $lx $ly 16 #ffd27a 0.5
            set g(freeze) 3; set g(shake) 3; sfx light
            emit paint 0 $g(dark)
        } else { lappend keep $l }
    }
    set run(lamps) $keep
    # The night comes faster with the distance.
    set g(dark) [expr {min(1.0, $g(dark) + $run(night) * (1 + $h(x) / 8000.0) / 2400.0)}]
    # With the modifier every lamp, a lamp behind the hero ends the try.
    if {"every" in $run(mods) && [llength $run(lamps)] && [lindex $run(lamps) 0 0] < $h(x) - 14} { runOver lamp; return }
    if {$run(gateX) && $h(x) >= $run(gateX)} { streetDone; return }
    if {$g(frames) % 20 == 0} { emit paint 0 $g(dark) }
    if {$g(dark) >= 1.0} { runOver night; return }
    if {$h(y) > $H + 10} { runOver water; return }
    if {$h(ground) && [incr h(step)] % 14 == 0} { sfx step }
    # The camera keeps the hero at 140 pixels from the left.
    set g(cam) [expr {$h(x) - 140}]
    emit scroll [expr {$run(shift) - $g(cam)}]
    set run(shift) $g(cam)
    # New pieces ahead, and the pieces behind the view go.
    while {$run(genX) < $g(cam) + $W + 200} genPiece
    while {[llength $run(pieces)] && [lindex $run(pieces) 0 1] < $g(cam) - 40} {
        emit unpiece [lindex $run(pieces) 0 3]
        set run(pieces) [lrange $run(pieces) 1 end]
    }
    set first [lindex $run(pieces) 0 0]
    set run(segs) [lmap s $run(segs) { if {[lindex $s 2] < $first} continue; set s }]
    set run(lamps) [lmap l $run(lamps) { if {[lindex $l 0] < $first} continue; set l }]
    set run(taps) [lmap t $run(taps) { if {$t < $h(x) - 20} continue; set t }]
}

proc runScore {} { expr {$::run(lit) * 10 + int($::h(x) / 10)} }
proc runOver {why} {
    global g run app
    set g(state) runover; set app(music) ""; sfx lose
    set score [runScore]
    set new [expr {$score > $run(best)}]
    if {$new} { set run(best) $score }
    save
    set g(shake) [expr {$why eq "water" ? 8 : 0}]
    if {$run(limit)} {
        say [dict get {night "Night fell" water "The flame went out" lamp "A lamp stayed dark"} $why] "[expr {$app(touch) ? "Tap" : "A"}]: try again"
        set g(msgT) 0
        emit nopause
        return
    }
    say [expr {$why eq "night" ? "Night fell" : "The flame went out"}] \
        "Score $score[expr {$new ? "  new best" : "  best $run(best)"}]   seed $run(seed)   [expr {$app(touch) ? "Tap: again" : "A: again"}]"
    set g(msgT) 0
    emit nopause
}

# The end of a street: the time, and the stars: one for the gate, one
# for 70 percent of the lamps, and one for each lamp.
proc streetDone {} {
    global g run app sbest
    set g(state) streetclear; set app(music) ""; sfx win
    set secs [format %.1f [expr {$g(frames) / 60.0}]]
    set s [expr {1 + ($run(lit) >= 0.7 * $run(lampsAll)) + ($run(lit) == $run(lampsAll))}]
    set i [expr {$g(level) - [handCount]}]
    set new [expr {![info exists sbest($i)] || $s > [lindex $sbest($i) 1] || ($s == [lindex $sbest($i) 1] && $secs < [lindex $sbest($i) 0])}]
    if {$new} { set sbest($i) [list $secs $s] }
    save
    say "[lindex [streetOf $g(level)] 0] is lit" "Stars $s/3  $secs s  lamps $run(lit)/$run(lampsAll)   [expr {$app(touch) ? "Tap: next" : "A: next"}]"
    set g(msgT) 0
    emit nopause
}

# The bot of the tests and of the tools: it taps where the generator
# proved a tap. Call it before each runStep.
proc botTap {} {
    global run h
    if {[llength $run(taps)] && $h(x) >= [lindex $run(taps) 0] - 1} { set run(press) 1; set run(taps) [lrange $run(taps) 1 end] }
}
