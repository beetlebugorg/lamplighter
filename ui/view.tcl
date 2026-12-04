# The view of Lamplighter: the notebook of streets, the canvas paint of
# each street, the sky, the hero, the particles, the title, the picker,
# and the pause. Each street of a level is a tab of the ttk::notebook,
# and the tabs are the street signs. A click on a tab of a street that
# you saw puts you back at its start.
#
# The view reads the state of the core (core/) and the list ::events
# that the core fills (`flush`). The particles and the shake use rand():
# they change no state of the core.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The notebook in the colors of the night.
ztk::style add {
    TNotebook { background-color: #15122a; }
    TNotebook::client { background-color: #15122a; border: 1px solid #3a3358; border-radius: 6px; }
    TNotebook::tab, TNotebook::tab-selected, TNotebook::tab-hover, TNotebook::tab-disabled { color: #8f86b0; padding: 4px 12px; }
    TNotebook::tab-selected, TNotebook::tab-hover { color: #f6ecd6; }
    TNotebook::tab-disabled { opacity: 0.4; }
    TNotebook::indicator { background-color: #ffd27a; }
}
. configure -background #15122a
ttk::notebook .nb
pack .nb -fill both -expand 1 -padx 4 -pady 4
for {set i 0} {$i < 3} {incr i} {
    canvas .nb.s$i -width $W -height $H -highlightthickness 0 -background $dusk(sky0)
}
set parts {}

# Shows the events of the core, in order.
proc flush {} {
    set evs $::events
    set ::events {}
    foreach e $evs { show {*}$e }
}
proc show {kind args} {
    switch $kind {
        paint { paint {*}$args }
        enter {
            lassign $args n dark
            foreach i {0 1 2} { .nb.s$i itemconfigure hero -state hidden }
            .nb.s$n itemconfigure hero -state normal
            paint $n $dark
            if {[.nb index current] != $n} { .nb select $n }
        }
        tabopen { .nb tab [lindex $args 0] -state normal }
        tabtext { tabtext }
        lamp {
            lassign $args s k
            set c .nb.s$s
            $c itemconfigure lamp$k -fill #ffd27a
            $c itemconfigure glow$k -state normal
            $c raise glow$k window
            $c lower glow$k post
        }
        say {
            lassign $args s a b
            .nb.s$s itemconfigure msg -text $a
            .nb.s$s itemconfigure msg2 -text $b
        }
        burst { particles {*}$args }
        crumbshake { lassign $args s n dx; .nb.s$s move cr$n $dx 0 }
        crumbhide { lassign $args s n; .nb.s$s itemconfigure cr$n -state hidden }
        oil { lassign $args s n; .nb.s$s itemconfigure oil$n -state hidden; .nb.s$s itemconfigure oilg$n -state hidden }
        crumbshow { lassign $args s n; .nb.s$s itemconfigure cr$n -state normal }
        piece { drawPiece {*}$args }
        unpiece { .nb.s0 delete pc[lindex $args 0] }
        scroll { .nb.s0 move w [lindex $args 0] 0 }
        runlamp {
            set n [lindex $args 0]
            .nb.s0 itemconfigure lamp$n -fill #ffd27a
            .nb.s0 itemconfigure glow$n -state normal
        }
        nopause { .nb.s0 itemconfigure pausemark -state hidden }
    }
}

# Draws one street on its canvas. The lit lamps keep their glow.
proc street {i} {
    global levels g W H dusk ink
    set c .nb.s$i
    $c delete all
    lassign [lindex $levels $g(level) 1 $i] name blocks ledges lamps springs boats crumbles water winds tiles lifts bridges oil
    backdrop $c $i
    foreach wt $water { lassign $wt x0 x1; $c create rectangle $x0 206 $x1 $H -width 0 -fill $ink(water) -tags water
        for {set x [expr {$x0 + 6}]} {$x < $x1 - 6} {incr x 18} { $c create line $x 210 [expr {$x + 8}] 210 -fill #6a86c8 -width 2 -tags ripple } }
    foreach b $blocks { lassign $b x0 y x1
        $c create rectangle $x0 $y $x1 $H -width 0 -tags ground
        $c create rectangle $x0 $y $x1 [expr {$y + 3}] -width 0 -tags edge
        for {set x [expr {$x0 + 7}]} {$x < $x1 - 4} {incr x 23} { $c create line $x $y [expr {$x - 2}] [expr {$y - 4}] $x $y [expr {$x + 3}] [expr {$y - 5}] -fill #7d6aa0 -tags tuft } }
    foreach l $ledges { lassign $l x0 y x1
        $c create rectangle $x0 $y $x1 [expr {$y + 6}] -width 0 -tags ground
        $c create rectangle $x0 $y $x1 [expr {$y + 2}] -width 0 -tags edge }
    set n 0
    foreach cr $crumbles { lassign $cr x0 y x1
        $c create rectangle $x0 $y $x1 [expr {$y + 5}] -width 0 -fill #8a6a4a -tags "crumble cr$n"
        for {set x [expr {$x0 + 10}]} {$x < $x1} {incr x 12} { $c create line $x $y $x [expr {$y + 5}] -fill #5a4430 -tags "crumble cr$n" }
        incr n }
    set n 0
    foreach bt $boats { lassign $bt x0 y x1
        $c create polygon $x0 $y $x1 $y [expr {$x1 - 6}] [expr {$y + 8}] [expr {$x0 + 6}] [expr {$y + 8}] -fill #a0703c -outline #d09a5a -tags "boat bt$n"
        incr n }
    drawHazards $c $blocks $winds $tiles $lifts $bridges
    # The drops of oil: a small flask with a glow.
    set k 0
    foreach o $oil {
        lassign $o x y
        $c create oval [expr {$x - 7}] [expr {$y - 7}] [expr {$x + 7}] [expr {$y + 7}] -width 0 -fill #3a2a3a -tags "oil oilg$k"
        $c create polygon $x [expr {$y - 6}] [expr {$x + 4}] [expr {$y + 1}] [expr {$x + 3}] [expr {$y + 4}] [expr {$x - 3}] [expr {$y + 4}] [expr {$x - 4}] [expr {$y + 1}] -fill #ffb35c -outline #ffe2a8 -tags "oil oil$k"
        incr k
    }
    foreach s $springs { lassign $s x y
        $c create rectangle [expr {$x - 9}] [expr {$y - 5}] [expr {$x + 9}] $y -width 0 -fill #5fb27a -tags spring
        $c create rectangle [expr {$x - 9}] [expr {$y - 7}] [expr {$x + 9}] [expr {$y - 5}] -width 0 -fill #a6e6b2 -tags spring }
    set n 0
    foreach l $lamps { lassign $l x y
        foreach r {40 33 27 21 15 10} k {6 5 4 3 2 1} { $c create oval [expr {$x - $r}] [expr {$y - $r}] [expr {$x + $r}] [expr {$y + $r}] -width 0 -state hidden -tags "glow glow$n g$k" }
        $c create rectangle [expr {$x - 1}] [expr {$y + 6}] [expr {$x + 1}] [expr {$y + 30}] -width 0 -fill #1a1426 -tags post
        $c create polygon [expr {$x - 6}] [expr {$y - 4}] [expr {$x + 6}] [expr {$y - 4}] [expr {$x + 4}] [expr {$y + 6}] [expr {$x - 4}] [expr {$y + 6}] -fill $ink(lampoff) -outline #1a1426 -tags "lamp lamp$n"
        $c create polygon [expr {$x - 8}] [expr {$y - 4}] $x [expr {$y - 10}] [expr {$x + 8}] [expr {$y - 4}] -fill #1a1426 -width 0 -tags post
        incr n }
    if {$i == [llength [lindex $levels $g(level) 1]] - 1} {
        # The gate of the level: bars that go up when each lamp is lit.
        $c create rectangle 440 120 444 196 -width 0 -fill #1a1426 -tags gatepost
        $c create rectangle 466 120 470 196 -width 0 -fill #1a1426 -tags gatepost
        for {set x 446} {$x < 466} {incr x 5} { $c create rectangle $x 124 [expr {$x + 2}] 196 -width 0 -fill #8f86b0 -tags bars }
    }
    overlay $c
    paint $i
}

# The sky, the stars, the hills, and the roofs of a street.
proc backdrop {c i} {
    global g W H dusk
    # The sky in bands, and stars that come out with the night.
    for {set k 0} {$k < 20} {incr k} { $c create rectangle 0 [expr {$k * 9}] $W [expr {$k == 19 ? $H : ($k + 1) * 9}] -width 0 -tags "sky sky$k" }
    for {set k 0} {$k < 26} {incr k} {
        set x [expr {($k * 131 + $i * 57 + $g(level) * 23) % $W}]; set y [expr {($k * 37 + $i * 11) % 40}]
        $c create rectangle $x $y [expr {$x + 2}] [expr {$y + 2}] -width 0 -fill $dusk(sky0) -tags "star"
    }
    # Two lines of hills, then the roofs of the town.
    set pts {}; for {set x 0} {$x <= $W + 40} {incr x 40} { lappend pts $x [expr {150 + 18 * sin(($x + $i * 90 + $g(level) * 40) / 70.0)}] }
    $c create polygon 0 $H {*}$pts $W $H -width 0 -tags hill
    set pts {}; for {set x 0} {$x <= $W + 30} {incr x 30} { lappend pts $x [expr {170 + 10 * sin(($x * 1.7 + $i * 40) / 50.0)}] }
    $c create polygon 0 $H {*}$pts $W $H -width 0 -tags hill2
    for {set x 10} {$x < $W} {incr x 70} {
        set w [expr {30 + ($x * 7 + $i) % 20}]; set top [expr {150 + ($x * 3 + $g(level) * 5) % 20}]
        $c create polygon $x 190 $x $top [expr {$x + $w / 2}] [expr {$top - 14}] [expr {$x + $w}] $top [expr {$x + $w}] 190 -width 0 -tags "hill2 roof"
        $c create rectangle [expr {$x + 8}] [expr {$top + 8}] [expr {$x + 13}] [expr {$top + 14}] -width 0 -fill #e8b86a -tags "window roof"
    }
}
# The hero, the particles, the HUD, and the message of a street.
proc overlay {c} {
    global W ink g app
    # The hero: a cloak, a face, a hat, and the flame on a pole.
    $c create rectangle 0 0 1 1 -width 0 -fill $ink(cloak) -tags "hero hcloak"
    $c create rectangle 0 0 1 1 -width 0 -fill $ink(face) -tags "hero hface"
    $c create rectangle 0 0 1 1 -width 0 -fill #1a1426 -tags "hero hhat"
    $c create line 0 0 1 1 -fill #c8b088 -width 2 -tags "hero hpole"
    $c create oval 0 0 1 1 -width 0 -fill $ink(flame) -tags "hero hflame"
    $c create oval 0 0 1 1 -width 0 -fill $ink(gold) -tags "hero hcore"
    for {set k 0} {$k < 20} {incr k} { $c create rectangle -9 -9 -8 -8 -width 0 -fill $ink(gold) -tags "part p$k"; set ::pcolor($k) $ink(gold) }
    $c create text 8 6 -anchor nw -fill $ink(text) -font {TkFixedFont 10 bold} -tags hud
    $c create rectangle 360 9 464 15 -outline $ink(dim) -width 1 -tags hudbar
    $c create rectangle 361 10 463 14 -width 0 -fill $ink(gold) -tags hudfill
    $c create text [expr {$W / 2}] 92 -fill $ink(text) -font {TkFixedFont 20 bold} -tags "msg"
    $c create text [expr {$W / 2}] 122 -fill $ink(dim) -font {TkFixedFont 10 bold} -tags "msg2"
    # On a touch screen the bar of the night moves left for the mark of
    # the pause.
    if {$app(touch) || $g(state) eq "run"} {
        $c move hudbar -28 0; $c move hudfill -28 0
        $c create rectangle 448 6 452 20 -width 0 -fill $ink(dim) -tags pausemark
        $c create rectangle 457 6 461 20 -width 0 -fill $ink(dim) -tags pausemark
    }
}

# The colors of a street for the dark of the level, from 0 to 1. With
# no dark given, the dark of the level now.
proc paint {i {dark ""}} {
    global dusk night g
    set c .nb.s$i
    set t [ease [expr {$dark eq "" ? $g(dark) : $dark}]]
    # Twenty bands of the sky, mixed between the four colors of the palette.
    for {set k 0} {$k < 20} {incr k} {
        set u [expr {$k / 19.0 * 3}]; set a [expr {min(2, int($u))}]; set f [expr {$u - $a}]
        set top [mix $dusk(sky$a) $dusk(sky[expr {$a + 1}]) $f]
        set low [mix $night(sky$a) $night(sky[expr {$a + 1}]) $f]
        $c itemconfigure sky$k -fill [mix $top $low $t]
    }
    foreach k {hill hill2 ground edge} { $c itemconfigure $k -fill [mix $dusk($k) $night($k) $t] }
    $c itemconfigure star -fill [mix [mix $dusk(sky0) $night(sky0) $t] #dcd6ff [expr {($t - 0.3) * 1.6}]]
    $c configure -background [mix $dusk(sky0) $night(sky0) $t]
    # Each glow mixes the gold of the lamp into the sky behind it.
    set sky [mix $dusk(sky1) $night(sky1) $t]
    foreach k {6 5 4 3 2 1} f {0.07 0.13 0.2 0.29 0.4 0.56} { $c itemconfigure g$k -fill [mix $sky #ffd27a $f] }
}

# The view of hand level n: the tabs, the streets, and the message.
proc start {n} {
    global levels
    startLevel $n
    set scenes [lvl]
    foreach t [.nb tabs] { .nb forget $t }
    for {set i 0} {$i < [llength $scenes]} {incr i} {
        .nb add .nb.s$i -text [lindex $scenes $i 0] -state [expr {$i ? "disabled" : "normal"}]
        street $i
    }
    tabtext
    .nb select 0
    flush
    set goal [goalText $n]
    say [lindex $levels $n 0] "Level [expr {$n + 1}] of [handCount][expr {$goal eq "" ? "" : "   Goal: $goal"}]"
    flush
}

# The name of each tab, with a dot for each lamp: lit or not.
proc tabtext {} {
    global lit
    set i 0
    foreach s [lvl] {
        set dots ""
        for {set k 0} {$k < [llength [lindex $s 3]]} {incr k} { append dots [expr {[info exists lit($i,$k)] ? "●" : "○"}] }
        .nb tab $i -text "[lindex $s 0] $dots"
        incr i
    }
}

# A click on a tab of a street that you saw puts you at its start.
bind .nb <<NotebookTabChanged>> {
    set n [.nb index current]
    if {$g(state) eq "play" && $n != $g(scene)} { enter $n 24; set h(y) 120; set h(vy) 0; flush }
}

# A puff of n particles at x y.
proc particles {x y n color {up 0}} {
    global parts
    for {set k 0} {$k < $n} {incr k} {
        set a [expr {rand() * 6.283}]; set s [expr {0.6 + rand() * 1.8}]
        lappend parts [list $x $y [expr {cos($a) * $s}] [expr {sin($a) * $s - $up}] [expr {24 + int(rand() * 18)}] $color]
    }
    set parts [lrange $parts end-19 end]
}

proc tick {} {
    global g
    after 16 tick
    if {$g(paused)} return
    if {$g(state) eq "title"} { titleTick; return }
    if {$g(freeze) > 0} { incr g(freeze) -1; return }
    if {$g(state) eq "play"} { step }
    if {$g(state) eq "run"} { runStep }
    flush
    draw
}

proc ending {} {
    say "The town is lit" "Thank you for the light. [expr {$::app(touch) ? "Tap" : "A"}]: title"
    flush
    set ::app(music) title
}

# Moves the items of the street to the state of the frame.
proc draw {} {
    global g h parts ink
    set c .nb.s$g(scene)
    # The squash and the stretch go back to 1.
    set h(sx) [expr {$h(sx) + (1 - $h(sx)) * 0.25}]
    set h(sy) [expr {$h(sy) + (1 - $h(sy)) * 0.25}]
    set ox 0; set oy 0
    if {$g(shake) > 0 && !$::app(calm)} {
        set ox [expr {int((rand() - 0.5) * $g(shake))}]; set oy [expr {int((rand() - 0.5) * $g(shake))}]
    }
    if {$g(shake) > 0} { incr g(shake) -1 }
    # The camera: 0 in a level, the left edge of the view in the endless run.
    set cam $g(cam)
    set x [expr {$h(x) - $cam + $ox}]; set y [expr {$h(y) + 7 + $oy}]
    set w [expr {6.5 * $h(sx)}]; set hh [expr {19 * $h(sy)}]
    set bob [expr {$h(ground) && abs($h(vx)) > 0.5 ? sin($g(frames) * 0.5) : 0}]
    $c coords hcloak [expr {$x - $w}] [expr {$y - $hh * 0.72}] [expr {$x + $w}] $y
    $c coords hface [expr {$x - $w * 0.7}] [expr {$y - $hh}] [expr {$x + $w * 0.7}] [expr {$y - $hh * 0.68 + $bob}]
    $c coords hhat [expr {$x - $w - 1}] [expr {$y - $hh - 2}] [expr {$x + $w + 1}] [expr {$y - $hh}]
    set px [expr {$x + $h(face) * 7}]; set py [expr {$y - $hh - 6}]
    $c coords hpole [expr {$x + $h(face) * 3}] [expr {$y - 4}] $px $py
    set fl [expr {2.4 + sin($g(frames) * 0.4) * 0.8}]
    $c coords hflame [expr {$px - $fl - 1}] [expr {$py - $fl - 3}] [expr {$px + $fl + 1}] [expr {$py + $fl}]
    $c coords hcore [expr {$px - 1.2}] [expr {$py - 2}] [expr {$px + 1.2}] [expr {$py + 1}]
    if {$g(frames) % 5 == 0 && $g(state) in {play run}} { lappend parts [list [expr {$px + $cam}] [expr {$py - 2}] [expr {(rand() - 0.5) * 0.4}] -0.6 30 #ffb35c] }
    # The particles: embers, dust, and sparks.
    set keep {}
    set k 0
    foreach p $parts {
        lassign $p px py vx vy life color
        if {[incr life -1] <= 0 || $k >= 20} continue
        set px [expr {$px + $vx}]; set py [expr {$py + $vy}]; set vy [expr {$vy + 0.05}]
        set s [expr {$life > 12 ? 2 : 1}]
        $c coords p$k [expr {$px - $cam}] $py [expr {$px - $cam + $s}] [expr {$py + $s}]
        if {$::pcolor($k) ne $color} { $c itemconfigure p$k -fill $color; set ::pcolor($k) $color }
        lappend keep [list $px $py $vx $vy $life $color]
        incr k
    }
    for {} {$k < 20} {incr k} { $c coords p$k -9 -9 -8 -8 }
    set parts $keep
    # The boats swing.
    set n 0
    foreach bt [data boats] {
        lassign $bt x0 y x1 dx per
        set off [expr {$dx * sin($g(frames) * 6.283 / $per)}]
        $c coords bt$n [expr {$x0 + $off}] $y [expr {$x1 + $off}] $y [expr {$x1 + $off - 6}] [expr {$y + 8}] [expr {$x0 + $off + 6}] [expr {$y + 8}]
        incr n
    }
    if {$g(state) eq "play"} { moveHazards $c }
    if {$g(state) ni {run runover} && [allLit]} { foreach id [$c find withtag bars] { lassign [$c coords $id] a b cc d; if {$b > 60} { $c coords $id $a [expr {$b - 2}] $cc [expr {$d - 2}] } } }
    if {$g(state) in {run runover streetclear}} { weatherTick $c }
    if {$g(state) eq "title"} return
    if {$g(state) in {run runover streetclear}} {
        $c itemconfigure hud -text "Lamps $::run(lit)   [expr {int($h(x) / 10)}] m"
    } else {
        set n $g(level)
        set b [expr {[info exists ::best($n)] ? "   best [secsText $::best($n)]" : ""}]
        $c itemconfigure hud -text "[lindex $::levels $n 0]   [timeText $g(frames)]$b"
    }
    set left [expr {1 - $g(dark)}]
    set bx [expr {[lindex [$c coords hudbar] 0] + 1}]
    $c coords hudfill $bx 10 [expr {$bx + 102 * $left}] 14
    $c itemconfigure hudfill -fill [expr {$left < 0.25 && $g(frames) % 30 < 15 && !$::app(calm) ? "#ff6a5c" : "#ffd27a"}]
    if {$g(msgT) > 0 && $g(state) in {play run} && [incr g(msgT) -1] == 0} { say "" ""; flush }
}

# Three small stars on the canvas c, the last one ending at x: gold for
# each one of n.
proc miniStars {c x y n} {
    for {set k 0} {$k < 3} {incr k} {
        set cx [expr {$x - 5 - (2 - $k) * 11}]; set pts {}
        for {set i 0} {$i < 10} {incr i} {
            set r [expr {$i % 2 ? 2.2 : 5}]; set a [expr {-1.5708 + $i * 0.6283}]
            lappend pts [expr {$cx + $r * cos($a)}] [expr {$y + $r * sin($a)}]
        }
        $c create polygon {*}$pts -fill [expr {$k < $n ? "#ffc93c" : "#4a5a78"}] -width 0
    }
}

# A move of the selection of the title.
proc pickAt {d} {
    global g
    set n [menuMove [titleEntries] $g(pick) $d]
    if {$n eq $g(pick)} return
    set g(pick) $n; sfx move; title
}
# Starts the entry of the title.
proc pickGo {entry} {
    sfx start
    switch $entry {
        run { runStart }
        levels { picker [continueAt] }
        times { times 0 }
        quit { exit }
        default { playLevel [continueAt] }
    }
}

# The title screen: the first street of the first level, the name, and
# a menu: Continue, all levels and streets, the endless run, and Quit on
# a desktop. A line under the menu gives the facts of the selection.
proc title {} {
    global g levels app ink best run
    set g(state) title
    set app(music) title
    foreach t [.nb tabs] { .nb forget $t }
    if {$g(pick) ni [titleEntries]} { set g(pick) continue }
    set g(level) 0; set g(scene) 0; set g(dark) 0.15; set g(cam) 0
    useTheme 0
    unpause
    loadStreet
    .nb add .nb.s0 -text "Lamplighter"
    street 0
    set c .nb.s0
    $c itemconfigure hero -state normal
    $c itemconfigure hud -text ""
    $c itemconfigure oil -state hidden
    $c itemconfigure hudbar -state hidden; $c itemconfigure hudfill -state hidden; $c itemconfigure pausemark -state hidden
    $c create text 236 44 -text "LAMPLIGHTER" -fill $ink(gold) -font {TkFixedFont 30 bold} -tags title
    set i 0
    foreach e [titleEntries] {
        switch $e {
            continue { set n [continueAt]; set name "Continue: [expr {$n + 1}]. [levelName $n]"; set b "[doneCount] of [count] streets lit" }
            levels { set name "All streets"; set b "[openCount] of [count] open" }
            times { set name "Best times"; set t [handTotal]; set b [expr {$t eq "" ? "[llength [bestRows]] times" : "all [handCount] levels in [secsText $t]"}] }
            run { set name "Endless street"; set b [expr {$run(best) ? "best $run(best)" : "no run yet"}] }
            quit { set name "Quit"; set b "" }
        }
        set on [expr {$e eq $g(pick)}]
        set y [menuY title $i]
        set text [expr {$on ? "▶  $name  ◀" : $name}]
        # A dark copy under the text keeps it readable on the sky.
        $c create text 237 [expr {$y + 1}] -text $text -fill #15122a -font {TkFixedFont 11 bold} -tags title
        $c create text 236 $y -text $text -fill [expr {$on ? $ink(text) : "#d8cff0"}] -font {TkFixedFont 11 bold} -tags "title menu"
        if {$on} { set facts $b }
        incr i
    }
    $c create text 236 207 -text $facts -fill $ink(dim) -font {TkFixedFont 9} -tags title
    set help [expr {$app(touch) ? "Tap an entry to start" : "Up and Down: choose      A or Enter: start"}]
    $c create text 236 222 -text $help -fill $ink(dim) -font {TkFixedFont 9 bold} -tags "title blink"
    array set ::h {x 60 y 189 vx 0.8 vy 0 face 1 sx 1 sy 1 ground 1}
    # The lamp of the title is lit.
    $c itemconfigure lamp0 -fill $ink(gold)
    $c itemconfigure glow0 -state normal
    $c raise glow0 window
    $c lower glow0 post
}

proc titleTick {} {
    global g h
    incr g(frames)
    set h(x) [expr {$h(x) + 0.8}]
    if {$h(x) > 500} { set h(x) -20 }
    set h(vx) 0.8; set h(ground) 1
    if {$g(frames) % 40 == 0} { .nb.s0 itemconfigure blink -state [expr {$g(frames) % 80 ? "hidden" : "normal"}] }
    draw
}

# The picker: ten cards on a page, each with a picture of its theme, its
# number, its stars, and the letters of its modifiers. Under the cards:
# the page before, the selected street, and the next page.
proc picker {{sel ""}} {
    global g
    set g(state) pick
    if {$sel ne ""} { set g(sel) [expr {max(0, min([count] - 1, $sel))}] }
    foreach t [.nb tabs] { .nb forget $t }
    .nb add .nb.s0 -text "Streets"
    useTheme 0
    drawPicker
}
proc drawPicker {} {
    global g
    set c .nb.s0
    set g(page) [expr {$g(sel) / 10}]
    $c delete all
    $c configure -background #15122a
    for {set i 0} {$i < 10} {incr i} {
        set n [expr {$g(page) * 10 + $i}]
        if {$n >= [count]} break
        set x0 [expr {6 + ($i % 5) * 92}]; set y0 [expr {6 + ($i / 5) * 86}]
        set open [isOpen $n]
        $c create rectangle $x0 $y0 [expr {$x0 + 88}] [expr {$y0 + 82}] -fill #221c3c \
            -outline [expr {$n == $g(sel) ? "#ffd27a" : "#3a3358"}] -width [expr {$n == $g(sel) ? 3 : 1}]
        # The picture: three bands of the sky of the theme, roofs, and the
        # ground.
        set t [themeInk [levelTheme $n]]
        set d [dict get $t dusk]; set ni [dict get $t night]
        foreach k {0 1 2} {
            set y [expr {$y0 + 4 + $k * 14}]
            $c create rectangle [expr {$x0 + 4}] $y [expr {$x0 + 84}] [expr {$y + 14}] -width 0 -fill [mix [dict get $d sky$k] [dict get $ni sky$k] 0.35]
        }
        set gy [expr {$y0 + 50}]
        for {set x [expr {$x0 + 6}]} {$x < $x0 + 78} {incr x 18} {
            set h [expr {6 + ($x * 7 + $n * 13) % 9}]
            $c create polygon $x $gy $x [expr {$gy - $h}] [expr {$x + 6}] [expr {$gy - $h - 5}] [expr {$x + 12}] [expr {$gy - $h}] [expr {$x + 12}] $gy -width 0 -fill [dict get $ni hill2]
        }
        $c create rectangle [expr {$x0 + 4}] $gy [expr {$x0 + 84}] [expr {$y0 + 56}] -width 0 -fill [dict get $d ground]
        $c create oval [expr {$x0 + 60}] [expr {$gy - 22}] [expr {$x0 + 66}] [expr {$gy - 16}] -width 0 -fill #ffd27a
        set s [stars $n]
        $c create text [expr {$x0 + 6}] [expr {$y0 + 66}] -anchor w -text [expr {$n + 1}] -fill #f6ecd6 -font {TkFixedFont 10 bold}
        miniStars $c [expr {$x0 + 86}] [expr {$y0 + 66}] $s
        $c create text [expr {$x0 + 6}] [expr {$y0 + 76}] -anchor w -text [join [lmap m [levelMods $n] { string index [dict get $::modName $m] 0 }] " "] -fill #a89cc4 -font {TkFixedFont 8 bold}
        if {!$open} {
            $c create rectangle [expr {$x0 + 4}] [expr {$y0 + 4}] [expr {$x0 + 84}] [expr {$y0 + 18}] -width 0 -fill #221c3c
            $c create text [expr {$x0 + 44}] [expr {$y0 + 11}] -text "closed" -fill #a89cc4 -font {TkFixedFont 8 bold}
        }
    }
    foreach {x0 x1 text} {6 58 "◀" 414 466 "▶"} {
        $c create rectangle $x0 182 $x1 226 -fill #2a2346 -outline #3a3358
        $c create text [expr {($x0 + $x1) / 2}] 204 -text $text -fill #f6ecd6 -font {TkFixedFont 12 bold}
    }
    set n $g(sel)
    set line "[expr {$n + 1}]. [levelName $n]"
    set more [concat [list [levelIdea $n]] [lmap m [levelMods $n] { dict get $::modName $m }]]
    $c create text 236 194 -text $line -fill #f6ecd6 -font {TkFixedFont 10 bold}
    $c create text 236 214 -text "[join $more ", "]   [themeName [levelTheme $n]][expr {[isOpen $n] ? "" : "   closed"}]" -fill #a89cc4 -font {TkFixedFont 8}
}
proc pickMove {d} {
    global g
    set n [expr {$g(sel) + $d}]
    if {$n < 0 || $n >= [count]} { sfx move; return }
    set g(sel) $n; sfx move; drawPicker
}
proc pickPlay {n} {
    if {![isOpen $n]} { sfx hurt; return }
    sfx start; playLevel $n
}

# The pause: a menu over the street with Resume, Restart, and Title.
proc pause {} {
    global g
    if {$g(paused) || $g(state) ni {play run}} return
    set g(paused) 1
    set g(pausePick) resume
    array set ::hold {left 0 right 0 jump 0}
    drawPause
}
proc drawPause {} {
    global g W
    set c .nb.s$g(scene)
    $c delete pausebox
    $c create rectangle 0 0 $W $::H -width 0 -fill #0c0b1a -tags pausebox
    $c create text [expr {$W / 2}] 64 -text "Paused" -fill $::ink(text) -font {TkFixedFont 20 bold} -tags pausebox
    set i 0
    foreach e [pauseEntries] {
        set name [dict get {resume "Resume" restart "Restart" title "Title"} $e]
        set on [expr {$e eq $g(pausePick)}]
        $c create text [expr {$W / 2}] [menuY pause $i] -text [expr {$on ? "▶  $name  ◀" : $name}] -fill [expr {$on ? $::ink(text) : $::ink(dim)}] -font {TkFixedFont 12 bold} -tags pausebox
        incr i
    }
    set help [expr {$::app(touch) ? "Tap an entry" : "Up and Down: choose      A: select      Escape: resume"}]
    $c create text [expr {$W / 2}] 200 -text $help -fill $::ink(dim) -font {TkFixedFont 9 bold} -tags pausebox
}
proc unpause {} {
    global g
    set g(paused) 0
    foreach i {0 1 2} { .nb.s$i delete pausebox }
}
# Runs an entry of the pause.
proc pauseGo {entry} {
    global g run
    switch $entry {
        resume { unpause }
        restart {
            sfx start
            unpause
            if {$g(state) eq "play"} { start $g(level) } elseif {$run(limit)} { playLevel $g(level) } else { runStart }
        }
        title { title }
    }
}
# A window that goes to the background pauses a level or a run.
bind . <Unmap> {if {"%W" eq "."} pause}
catch { bind . <Deactivate> {if {"%W" eq "."} pause} }

# The canvas items of a piece of the run, tagged w (they move with the
# camera) and pc$n (they go with the piece). o is the camera at the time
# of the piece.
proc drawPiece {n segs water lamp gate roofs o} {
    global H ink
    set c .nb.s0
    set t [list w pc$n]
    # The roofs of the town behind the street.
    foreach r $roofs {
        lassign $r x w top
        set x [expr {$x - $o}]
        $c create polygon $x 196 $x $top [expr {$x + $w / 2}] [expr {$top - 14}] [expr {$x + $w}] $top [expr {$x + $w}] 196 -width 0 -tags [concat $t hill2]
        $c create rectangle [expr {$x + 8}] [expr {$top + 8}] [expr {$x + 13}] [expr {$top + 14}] -width 0 -fill #e8b86a -tags [concat $t window]
    }
    if {$water ne ""} {
        lassign $water a b
        set a [expr {$a - $o}]; set b [expr {$b - $o}]
        $c create rectangle $a 206 $b $H -width 0 -fill $ink(water) -tags [concat $t water]
        for {set x [expr {$a + 6}]} {$x < $b - 6} {set x [expr {$x + 18}]} { $c create line $x 210 [expr {$x + 8}] 210 -fill #6a86c8 -width 2 -tags [concat $t ripple] }
    }
    if {$lamp ne ""} {
        lassign $lamp lx ly
        set lx [expr {$lx - $o}]
        foreach r {40 33 27 21 15 10} k {6 5 4 3 2 1} { $c create oval [expr {$lx - $r}] [expr {$ly - $r}] [expr {$lx + $r}] [expr {$ly + $r}] -width 0 -state hidden -tags [concat $t glow glow$n g$k] }
    }
    foreach s $segs {
        lassign $s a top b kind id
        set a [expr {$a - $o}]; set b [expr {$b - $o}]
        if {$kind eq "solid"} {
            $c create rectangle $a $top $b $H -width 0 -tags [concat $t ground]
            $c create rectangle $a $top $b [expr {$top + 3}] -width 0 -tags [concat $t edge]
            for {set x [expr {$a + 7}]} {$x < $b - 4} {set x [expr {$x + 23}]} { $c create line $x $top [expr {$x - 2}] [expr {$top - 4}] $x $top [expr {$x + 3}] [expr {$top - 5}] -fill #7d6aa0 -tags [concat $t tuft] }
        } else {
            $c create rectangle $a $top $b [expr {$top + 5}] -width 0 -fill #8a6a4a -tags [concat $t cr$id]
            for {set x [expr {$a + 10}]} {$x < $b} {set x [expr {$x + 12}]} { $c create line $x $top $x [expr {$top + 5}] -fill #5a4430 -tags [concat $t cr$id] }
        }
    }
    if {$lamp ne ""} {
        lassign $lamp lx ly
        set lx [expr {$lx - $o}]
        $c create rectangle [expr {$lx - 1}] [expr {$ly + 6}] [expr {$lx + 1}] [expr {$ly + 30}] -width 0 -fill #1a1426 -tags [concat $t post]
        $c create polygon [expr {$lx - 6}] [expr {$ly - 4}] [expr {$lx + 6}] [expr {$ly - 4}] [expr {$lx + 4}] [expr {$ly + 6}] [expr {$lx - 4}] [expr {$ly + 6}] -fill $ink(lampoff) -outline #1a1426 -tags [concat $t lamp$n]
        $c create polygon [expr {$lx - 8}] [expr {$ly - 4}] $lx [expr {$ly - 10}] [expr {$lx + 8}] [expr {$ly - 4}] -fill #1a1426 -width 0 -tags [concat $t post]
    }
    if {$gate} {
        # The gate at the end of a street: it is open when the street is lit.
        set gx [expr {$gate - $o}]
        set top [lindex $segs 0 1]
        $c create rectangle [expr {$gx - 14}] [expr {$top - 76}] [expr {$gx - 10}] $top -width 0 -fill #1a1426 -tags [concat $t gatepost]
        $c create rectangle [expr {$gx + 12}] [expr {$top - 76}] [expr {$gx + 16}] $top -width 0 -fill #1a1426 -tags [concat $t gatepost]
        $c create rectangle [expr {$gx - 14}] [expr {$top - 80}] [expr {$gx + 16}] [expr {$top - 76}] -width 0 -fill #1a1426 -tags [concat $t gatepost]
        $c create oval [expr {$gx - 3}] [expr {$top - 90}] [expr {$gx + 5}] [expr {$top - 82}] -width 0 -fill $ink(gold) -tags [concat $t gatestar]
    }
    $c lower pc$n hero
}

# The view of a run: the empty street, then the first pieces.
proc runStart {{street {}}} {
    runBegin $street
    set name [lindex [expr {[llength $street] ? $street : {"Endless street"}}] 0]
    foreach t [.nb tabs] { .nb forget $t }
    .nb add .nb.s0 -text $name
    set c .nb.s0
    $c delete all
    backdrop $c 0
    # The roofs of the run come with each piece.
    $c delete roof
    overlay $c
    $c itemconfigure hero -state normal
    paint 0
    runFill
    flush
}

proc playLevel {n} {
    startedEntry $n
    set ::g(level) $n
    if {$n < [handCount]} { start $n } else { runStart [streetOf $n]; set ::g(level) $n }
}

# The weather: 16 drops, flakes, or fireflies over the street.
proc weatherTick {c} {
    global weather g
    if {$weather eq "none"} { $c delete wx; return }
    if {![llength [$c find withtag wx]]} {
        for {set k 0} {$k < 16} {incr k} {
            set x [expr {($k * 131) % 472}]; set y [expr {($k * 53) % 200}]
            switch $weather {
                rain { $c create line $x $y [expr {$x - 2}] [expr {$y + 7}] -fill #8fa6d8 -tags wx }
                snow { $c create oval $x $y [expr {$x + 3}] [expr {$y + 3}] -width 0 -fill #e8ecff -tags wx }
                fireflies { $c create oval $x [expr {$y / 2 + 100}] [expr {$x + 3}] [expr {$y / 2 + 103}] -width 0 -fill #d8ff7a -tags wx }
            }
        }
    }
    set k 0
    foreach id [$c find withtag wx] {
        lassign [$c coords $id] x y
        switch $weather {
            rain { set dx -1.5; set dy 6 }
            snow { set dx [expr {sin(($g(frames) + $k * 20) / 25.0) * 0.5}]; set dy 0.8 }
            fireflies { set dx [expr {sin(($g(frames) + $k * 37) / 31.0) * 0.6}]; set dy [expr {cos(($g(frames) + $k * 23) / 27.0) * 0.4}] }
        }
        if {$y > 232 || $x < -4} { $c move $id [expr {fmod($k * 131 + $g(frames) * 7, 472) + 30 - $x}] [expr {-$y - ($k * 37) % 60}] } else { $c move $id $dx $dy }
        incr k
    }
    $c raise wx
}

# The items of the hazards of a street (core/hazards.tcl): streaks of
# wind, the shadow and the tile of a falling tile, a lift on its rope,
# and a drawbridge. `moveHazards` moves them at each frame.
proc drawHazards {c blocks winds tiles lifts bridges} {
    global H
    set n 0
    foreach w $winds {
        lassign $w x0 x1 force
        for {set k 0} {$k < 6} {incr k} {
            set y [expr {60 + ($k * 37) % 120}]
            $c create line $x0 $y [expr {$x0 + 18}] $y -fill #c8d4f0 -width 1 -state hidden -tags "wind w$n wk$n.$k"
        }
        incr n
    }
    set n 0
    foreach tl $tiles {
        lassign $tl x
        set top $H
        foreach b $blocks { lassign $b bx0 bt bx1; if {$x >= $bx0 && $x <= $bx1} { set top [expr {min($top, $bt)}] } }
        $c create oval [expr {$x - 8}] [expr {$top - 2}] [expr {$x + 8}] [expr {$top + 2}] -width 0 -fill #0c0b1a -state hidden -tags "tile tsh$n"
        $c create polygon 0 0 1 1 2 0 -fill #b4553c -outline #6e2e22 -state hidden -tags "tile tl$n"
        incr n
    }
    set n 0
    foreach lf $lifts {
        lassign $lf x0 y0 x1
        set mid [expr {($x0 + $x1) / 2}]
        $c create line $mid 0 $mid $y0 -fill #8f86b0 -width 1 -tags "lift rope$n"
        $c create rectangle $x0 $y0 $x1 [expr {$y0 + 6}] -fill #7a5a3a -outline #c09a6a -tags "lift lf$n"
        incr n
    }
    set n 0
    foreach br $bridges {
        lassign $br x0 y x1
        $c create rectangle $x0 $y $x1 [expr {$y + 6}] -fill #8a6a4a -outline #5a4430 -tags "bridge br$n"
        $c create line $x0 [expr {$y - 40}] $x1 $y -fill #8f86b0 -width 1 -tags "bridge chain$n"
        incr n
    }
}
proc moveHazards {c} {
    global g
    set f $g(frames)
    set n 0
    foreach w [data winds] {
        lassign $w x0 x1 force
        set on [gustOn $w $f]
        for {set k 0} {$k < 6} {incr k} {
            set len [expr {$x1 - $x0 - 18}]
            set off [expr {fmod(($force < 0 ? -$f : $f) * 3 + $k * 53, max(1, $len))}]
            if {$off < 0} { set off [expr {$off + $len}] }
            set x [expr {$x0 + $off}]; set y [expr {60 + ($k * 37) % 120}]
            $c coords wk$n.$k $x $y [expr {$x + 18}] $y
            $c itemconfigure wk$n.$k -state [expr {$on && !$::app(calm) ? "normal" : "hidden"}]
        }
        incr n
    }
    set n 0
    foreach tl [data tiles] {
        lassign $tl x
        set st [tileState $tl $f]
        $c itemconfigure tsh$n -state [expr {[llength $st] ? "normal" : "hidden"}]
        if {[lindex $st 0] eq "fall"} {
            set y [lindex $st 1]
            $c coords tl$n [expr {$x - 7}] $y [expr {$x + 7}] $y [expr {$x + 5}] [expr {$y + 6}] [expr {$x - 5}] [expr {$y + 6}]
            $c itemconfigure tl$n -state normal
        } else {
            $c itemconfigure tl$n -state hidden
        }
        incr n
    }
    set n 0
    foreach lf [data lifts] {
        lassign $lf x0 y0 x1
        set y [liftY $lf $f]
        set mid [expr {($x0 + $x1) / 2}]
        $c coords lf$n $x0 $y $x1 [expr {$y + 6}]
        $c coords rope$n $mid 0 $mid $y
        incr n
    }
    set n 0
    foreach br [data bridges] {
        lassign $br x0 y x1
        if {[bridgeDown $br $f]} {
            $c coords br$n $x0 $y $x1 [expr {$y + 6}]
            $c coords chain$n $x0 [expr {$y - 40}] $x1 $y
        } else {
            $c coords br$n $x0 [expr {$y - ($x1 - $x0)}] [expr {$x0 + 6}] $y
            $c coords chain$n $x0 [expr {$y - 40}] [expr {$x0 + 6}] [expr {$y - ($x1 - $x0)}]
        }
        incr n
    }
}

# The list of best times: 10 rows on a page, with the number, the name,
# the time, and the stars of each entry that is done. Under the rows: the
# sum of the hand levels when each one is done.
proc times {page} {
    global g ink
    set g(state) times
    set rows [bestRows]
    set pages [expr {max(1, ([llength $rows] + 9) / 10)}]
    set g(timesPage) [expr {max(0, min($pages - 1, $page))}]
    foreach t [.nb tabs] { .nb forget $t }
    .nb add .nb.s0 -text "Best times"
    useTheme 0
    set c .nb.s0
    $c delete all
    $c configure -background #15122a
    $c create text 236 18 -text "Best times" -fill $ink(gold) -font {TkFixedFont 14 bold}
    if {![llength $rows]} {
        $c create text 236 110 -text "Light a street to get a time." -fill $ink(text) -font {TkFixedFont 11}
    }
    set y 42
    foreach r [lrange $rows [expr {$g(timesPage) * 10}] [expr {$g(timesPage) * 10 + 9}]] {
        lassign $r n name secs st
        $c create text 70 $y -text "[expr {$n + 1}]." -anchor e -fill $ink(dim) -font {TkFixedFont 10}
        $c create text 80 $y -text $name -anchor w -fill $ink(text) -font {TkFixedFont 10}
        $c create text 350 $y -text [secsText $secs] -anchor e -fill $ink(text) -font {TkFixedFont 10 bold}
        miniStars $c 410 $y $st
        incr y 15
    }
    set t [handTotal]
    if {$t ne ""} {
        $c create text 236 200 -text "All [handCount] hand levels: [secsText $t]" -fill $ink(gold) -font {TkFixedFont 10 bold}
    }
    set help [expr {$::app(touch) ? "Tap left or right: page    Tap the middle: back" : "Left and Right: page [expr {$g(timesPage) + 1}] of $pages    B: back"}]
    $c create text 236 222 -text $help -fill $ink(dim) -font {TkFixedFont 9 bold}
}
