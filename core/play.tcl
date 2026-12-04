# The rules of a hand level: the state of the hero, one frame of the
# physics (`step`), the collisions with blocks, ledges, boats, boards,
# and springs, the lamps, the night, and the end of a level.
#
# A level is a walk through 1 to 3 streets. Walk off the right edge to
# go to the next street. Touch a lamp to light it: each lamp pushes the
# night back. Light all the lamps of a level to open its gate.
#
# The core has no canvas. A change that the view must show goes into the
# list ::events (`emit`), and the view reads the list after each call.
# The kinds of event:
#
#   paint SCENE DARK         the colors of a street for the dark DARK
#   enter SCENE DARK         the hero goes to the street SCENE
#   tabopen SCENE            the tab of a street opens
#   tabtext                  the dots of the lamps on the tabs change
#   lamp SCENE K             lamp K of a street is lit
#   say SCENE TEXT TEXT      the message of a street
#   burst X Y N COLOR UP     a puff of N particles
#   crumbshake SCENE N DX    a board shakes
#   crumbhide SCENE N        a board breaks
#   crumbshow SCENE N        a board comes back
#   tilehit SCENE            a falling tile hit the hero
#   oil SCENE K              drop K of oil is taken
#
# app(sfx) gets the name of each sound, and app(music) the name of the
# music. The core has no random: the same inputs give the same frames.
#
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The settings of the host. touch is 1 on a touch screen, calm is 1 for
# no shake and no flash, and seed is a seed of the endless run for a test.
# A host can set app(touch) before it sources the game.
array set app {sfx {} music title save {} calm 0}
if {![info exists app(touch)]} { set app(touch) 0 }

# The state of the game.
array set g {state title level 0 scene 0 dark 0 frames 0 shake 0 freeze 0 pick 0 clear 0 msgT 0 unlocked 1 auto 0 cam 0 paused 0 picked 0}
array set h {x 30 y 150 vx 0 vy 0 ground 1 coyote 0 buffer 0 face 1 sx 1 sy 1 step 0 spawnS 0 spawnX 30 spawnY 150 ride -1 crumble -1 lift -1 liftY 0}
array set hold {left 0 right 0 jump 0}
set events {}

proc emit {args} { lappend ::events $args }
proc sfx {name} { lappend ::app(sfx) $name }

# The message of the current street. It stays for 150 frames.
proc say {a b} {
    emit say $::g(scene) $a $b
    set ::g(msgT) 150
}

proc lvl {} { lindex $::levels $::g(level) 1 }
# The parts of the current street, read once when you enter it.
proc loadStreet {} {
    foreach what {name blocks ledges lamps springs boats crumbles water winds tiles lifts bridges oil} v [lindex [lvl] $::g(scene)] { set ::cur($what) $v }
}
proc data {what} { return $::cur($what) }

# The start of hand level n: the state only. The view builds the tabs.
proc startLevel {n} {
    global g h app lit crumb
    array set g [list state play level $n scene 0 dark 0 frames 0 shake 0 freeze 0 clear 0 msgT 120 auto $app(touch) cam 0 paused 0]
    array unset lit; array unset crumb; array unset ::got
    set app(music) play
    array set h {x 24 y 150 vx 0 vy 0 ground 0 coyote 0 buffer 0 face 1 sx 1 sy 1 ride -1 crumble -1 lift -1 liftY 0}
    array set h {spawnS 0 spawnX 24 spawnY 150}
    enter 0 24
}

# The hero goes to street n at x.
proc enter {n x} {
    global g h
    set g(scene) $n; set h(x) $x
    loadStreet
    emit enter $n $g(dark)
}

proc burst {x y n color {up 0}} { emit burst $x $y $n $color $up }

proc hurt {} {
    global h g
    sfx hurt
    set g(shake) 10
    set g(dark) [expr {min(1.0, $g(dark) + 0.05)}]
    burst $h(x) $h(y) 12 #ff9a3c 1
    if {$h(spawnS) != $g(scene)} { enter $h(spawnS) $h(spawnX) }
    set h(x) $h(spawnX); set h(y) $h(spawnY); set h(vx) 0; set h(vy) 0; set h(face) 1
}

# The solid tops under the feet: blocks, ledges, boats, and boards.
proc floors {} {
    global g h crumb
    set out {}
    foreach b [data blocks] { lappend out [concat $b solid -1] }
    foreach l [data ledges] { lappend out [concat $l ledge -1] }
    set n 0
    foreach bt [data boats] {
        lassign $bt x0 y x1 dx per
        set off [expr {$dx * sin($g(frames) * 6.283 / $per)}]
        lappend out [list [expr {$x0 + $off}] $y [expr {$x1 + $off}] boat $n]
        incr n
    }
    set n 0
    foreach cr [data crumbles] {
        if {![info exists crumb($g(scene),$n)] || [lindex $crumb($g(scene),$n) 0] < 40} { lappend out [concat $cr crumble $n] }
        incr n
    }
    set n 0
    foreach lf [data lifts] {
        lassign $lf x0 y0 x1
        lappend out [list $x0 [liftY $lf $g(frames)] $x1 lift $n]
        incr n
    }
    set n 0
    foreach br [data bridges] {
        lassign $br x0 y x1 per
        if {[bridgeDown $br $g(frames)]} { lappend out [list $x0 $y $x1 bridge $n] }
        incr n
    }
    return $out
}

# One frame of a hand level.
proc step {} {
    global g h hold lit crumb app
    incr g(frames)
    # The auto mode: the hero walks the way it faces, and a jump is
    # always full.
    if {$g(auto)} { set hold(left) [expr {$h(face) < 0}]; set hold(right) [expr {$h(face) > 0}]; if {$h(ground) && $h(buffer) == 0} { set hold(jump) 0 } }
    # The night comes in about 100 seconds; each lamp holds it back.
    set g(dark) [expr {min(1.0, $g(dark) + 1.0 / 6000)}]
    if {$g(frames) % 20 == 0} { emit paint $g(scene) $g(dark) }
    if {$g(dark) >= 1.0} {
        set g(state) night; set app(music) ""; sfx lose
        say "Night fell" [expr {$app(touch) ? "Tap to try again" : "Press A to try again"}]; return
    }
    # Run: speed up on a press, slow down on a release, less in the air.
    set dir [expr {$hold(right) - $hold(left)}]
    set acc [expr {$h(ground) ? 0.45 : 0.28}]
    if {$dir != 0} {
        set h(face) $dir
        set h(vx) [expr {max(-2.7, min(2.7, $h(vx) + $dir * $acc))}]
    } else {
        set f [expr {$h(ground) ? 0.42 : 0.12}]
        set h(vx) [expr {abs($h(vx)) <= $f ? 0 : $h(vx) - ($h(vx) > 0 ? $f : -$f)}]
    }
    # A jump: the press waits 7 frames (the buffer), and the ground
    # stays for 6 frames after the edge (coyote time).
    if {$h(buffer) > 0} { incr h(buffer) -1 }
    if {$h(ground)} { set h(coyote) 6 } elseif {$h(coyote) > 0} { incr h(coyote) -1 }
    if {$h(buffer) > 0 && $h(coyote) > 0} {
        set h(vy) -6.3; set h(buffer) 0; set h(coyote) 0; set h(ground) 0; set h(ride) -1; set h(lift) -1
        set h(sx) 0.7; set h(sy) 1.35; sfx jump
        burst $h(x) [expr {$h(y) + 7}] 4 #c8b8e0
    }
    set h(vy) [expr {min(6.0, $h(vy) + ($h(vy) < 0 && ($hold(jump) || $g(auto)) ? 0.30 : 0.42))}]
    # Ride a boat: move with it.
    if {$h(ride) >= 0} {
        foreach f [floors] { lassign $f x0 y x1 kind n; if {$kind eq "boat" && $n == $h(ride)} { set h(x) [expr {$h(x) + ($x0 - $h(rideX))}]; set h(rideX) $x0 } }
    }
    # Ride a lift: move up and down with it.
    if {$h(lift) >= 0} {
        set y [liftY [lindex [data lifts] $h(lift)] $g(frames)]
        set h(y) [expr {$h(y) + ($y - $h(liftY))}]
        set h(liftY) $y
    }
    set h(x) [expr {$h(x) + $h(vx) + [windPush $h(x) $h(y) $g(frames)]}]
    # The sides of the blocks.
    foreach b [data blocks] {
        lassign $b x0 top x1
        if {$h(y) + 7 > $top + 2 && $h(x) + 5 > $x0 && $h(x) - 5 < $x1} {
            set h(x) [expr {$h(vx) > 0 ? $x0 - 5 : $x1 + 5}]; set h(vx) 0
        }
    }
    set oy $h(y)
    set h(y) [expr {$h(y) + $h(vy)}]
    set was $h(ground)
    set h(ground) 0
    if {$h(vy) >= 0} {
        foreach f [floors] {
            lassign $f x0 y x1 kind n
            if {$oy + 7 <= $y + 1 && $h(y) + 7 >= $y && $h(x) + 4 > $x0 && $h(x) - 4 < $x1} {
                set h(y) [expr {$y - 7}]
                if {!$was && $h(vy) > 2.5} {
                    set h(sx) 1.35; set h(sy) 0.7; sfx land
                    burst $h(x) $y [expr {$h(vy) > 5 ? 8 : 4}] #c8b8e0
                    if {$h(vy) > 5.5} { set g(shake) 4 }
                }
                set h(vy) 0; set h(ground) 1
                set h(ride) [expr {$kind eq "boat" ? $n : -1}]
                if {$kind eq "boat"} { set h(rideX) $x0 }
                set h(lift) [expr {$kind eq "lift" ? $n : -1}]
                if {$kind eq "lift"} { set h(liftY) $y }
                if {$kind eq "crumble" && ![info exists crumb($g(scene),$n)]} { set crumb($g(scene),$n) {0} }
                break
            }
        }
    }
    if {!$h(ground)} { set h(ride) -1; set h(lift) -1 }
    # The boards break 40 frames after a step, and come back after 3 s.
    foreach k [array names crumb $g(scene),*] {
        set n [lindex [split $k ,] 1]
        set t [expr {[lindex $crumb($k) 0] + 1}]
        set crumb($k) $t
        if {$t == 40} { sfx crash; emit crumbhide $g(scene) $n; lassign [lindex [data crumbles] $n] x0 y x1; burst [expr {($x0 + $x1) / 2}] $y 10 #8a6a4a }
        if {$t > 220} { unset crumb($k); emit crumbshow $g(scene) $n }
        if {$t < 40 && $t % 6 < 3} { emit crumbshake $g(scene) $n [expr {$t % 2 ? 1 : -1}] }
    }
    # A spring sends you high.
    foreach s [data springs] {
        lassign $s sx sy
        if {$h(ground) && abs($h(x) - $sx) < 10 && abs($h(y) + 7 - $sy) < 3} {
            set h(vy) -9.6; set h(ground) 0; set h(sx) 0.6; set h(sy) 1.5; sfx pop; burst $sx $sy 6 #a6e6b2 1
        }
    }
    # A falling tile puts out the flame.
    if {[tileHit $h(x) $h(y) $g(frames)]} { emit tilehit $g(scene); hurt; return }
    # The lamps.
    set k 0
    foreach l [data lamps] {
        lassign $l lx ly
        if {![info exists lit($g(scene),$k)] && abs($h(x) - $lx) < 11 && abs($h(y) - 4 - $ly) < 22} {
            set lit($g(scene),$k) 1
            emit lamp $g(scene) $k
            set g(dark) [expr {max(0.0, $g(dark) - 0.22)}]
            emit paint $g(scene) $g(dark)
            burst $lx $ly 16 #ffd27a 0.5
            set g(freeze) 4; set g(shake) 3; sfx light
            emit tabtext
            if {[allLit]} { sfx win; say "The gate is open" "Walk on to the right" }
        }
        incr k
    }
    # The drops of oil: each one pushes the night back a little.
    set k 0
    foreach o [data oil] {
        lassign $o ox oy
        if {![info exists ::got($g(scene),$k)] && abs($h(x) - $ox) < 9 && abs($h(y) - 4 - $oy) < 16} {
            set ::got($g(scene),$k) 1
            set g(dark) [expr {max(0.0, $g(dark) - 0.05)}]
            emit oil $g(scene) $k
            burst $ox $oy 6 #ffb35c 0.3
            sfx oil
        }
        incr k
    }
    # The edges of a street.
    set last [expr {[llength [lvl]] - 1}]
    if {$h(x) > $::W - 4} {
        if {$g(scene) < $last} {
            set n [expr {$g(scene) + 1}]
            emit tabopen $n
            set h(spawnS) $n; set h(spawnX) 20; set h(spawnY) 150
            enter $n 8; sfx select
        } elseif {[allLit]} { finish; return } else {
            set h(x) [expr {$::W - 4}]
        }
    }
    # In the auto mode the closed gate and the left edge turn the hero, so
    # it walks back to a lamp that it missed.
    if {$g(scene) == $last && ![allLit] && $h(x) > 436} { set h(x) 436; set h(vx) 0; if {$g(auto)} { set h(face) -1 } }
    if {$h(x) < 5} {
        if {$g(scene) > 0} { enter [expr {$g(scene) - 1}] [expr {$::W - 10}] } else { set h(x) 5; if {$g(auto)} { set h(face) 1 } }
    }
    if {$h(y) > $::H + 10} { hurt }
    # Steps on the ground.
    if {$h(ground) && abs($h(vx)) > 1 && [incr h(step)] % 14 == 0} { sfx step }
}

# The drops of oil of the level: {taken all}.
proc oilCount {} {
    set all 0
    foreach s [lvl] { incr all [llength [lindex $s 12]] }
    list [array size ::got] $all
}

# 1 when the run of hand level n that ended at secs met its goal.
proc goalMet {n secs} {
    lassign [lindex $::levels $n 2] kind v
    switch -- $kind {
        oil { lassign [oilCount] took all; expr {$took == $all} }
        time { expr {$secs <= $v} }
        default { return 0 }
    }
}

proc allLit {} {
    global lit g
    set i 0
    foreach s [lvl] { for {set k 0} {$k < [llength [lindex $s 3]]} {incr k} { if {![info exists lit($i,$k)]} { return 0 } }; incr i }
    return 1
}

# The end of a hand level: the time, the best time, and the next level.
proc finish {} {
    global g best app
    set secs [expr {$g(frames) / 60.0}]
    set n $g(level)
    set new [expr {![info exists best($n)] || $secs < $best($n)}]
    if {$new} { set best($n) [format %.1f $secs] }
    set g(unlocked) [expr {max($g(unlocked), min([handCount], $n + 2))}]
    lassign [oilCount] took all
    if {![info exists ::oilBest($n)] || $took > $::oilBest($n)} { set ::oilBest($n) $took }
    set met [goalMet $n $secs]
    if {$met} { set ::goalDone($n) 1 }
    save
    set g(state) clear; set app(music) ""; sfx win
    set g(shake) 0
    set goal [expr {[goalText $n] eq "" ? "" : "   goal [expr {$met ? "done" : "missed"}]"}]
    say "[lindex $::levels $n 0] is lit" "[format %.1f $secs] s[expr {$new ? "  new best" : "  best $best($n) s"}]   oil $took/$all$goal   [expr {$app(touch) ? "Tap: next" : "A: next"}]"
}

# The input of a hand level. key is left, right, a, up, or b, and on is
# 1 for a press and 0 for a release.
proc playInput {key on} {
    global g hold h
    switch $key {
        left - right { set hold($key) $on; if {$on} { set g(auto) 0 } }
        a - up - b {
            set hold(jump) $on
            if {$on} { set h(buffer) 7 } elseif {$h(vy) < -2 && !$g(auto)} { set h(vy) [expr {$h(vy) * 0.45}] }
        }
    }
}
