# The input of Lamplighter: the buttons of the game, the taps on a
# canvas, and the keys.
#
# The game reads its buttons only through `input NAME STATE`: NAME is
# left, right, up, down, a, b, start, or pause, and STATE is press or
# release. The keys: the arrows or W, A, S, and D move, Space or Z is A,
# X is B, Enter is Start, and Escape is Pause. Start and Pause pause a
# level or a run. In the pause, Up and Down choose, A or Start selects,
# and Pause or B resumes.
#
# Touch. When app(touch) is 1, a level starts in the auto mode: the hero
# walks by itself, turns back at the closed gate and at the left edge,
# and waits at a wall. A tap anywhere on the street jumps, always the
# full height. A tap on an entry of the title or of the pause starts it.
# A tap on the left third of an end screen goes back to the title, and a
# tap on its middle or right is A. The mark "II" at the top right pauses
# a level on a touch screen.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

proc input {key state} {
    global g run
    set on [expr {$state eq "press"}]
    if {$g(paused)} {
        if {!$on} return
        switch $key {
            up - left { set g(pausePick) [menuMove [pauseEntries] $g(pausePick) -1]; sfx move; drawPause }
            down - right { set g(pausePick) [menuMove [pauseEntries] $g(pausePick) 1]; sfx move; drawPause }
            a - start { pauseGo $g(pausePick) }
            pause - b { unpause }
        }
        return
    }
    # Escape is the pause in a level and the way back in a list.
    if {$on && $key eq "pause"} { if {$g(state) in {pick times}} { set key b } else { pause; return } }
    switch $g(state) {
        title {
            if {!$on} return
            switch $key {
                left - up { pickAt -1 }
                right - down { pickAt 1 }
                a - start { pickGo $g(pick) }
            }
        }
        play { if {$on && $key eq "start"} { pause } else { playInput $key $on } }
        run {
            if {$on && $key eq "start"} { pause } elseif {$on && $key in {a up b}} { set run(press) 1 }
        }
        times {
            if {!$on} return
            switch $key { left - up { times [expr {$g(timesPage) - 1}] } right - down { times [expr {$g(timesPage) + 1}] } a - b - start { title } }
        }
        pick {
            if {!$on} return
            switch $key { left { pickMove -1 } right { pickMove 1 } up { pickMove -5 } down { pickMove 5 } a - start { pickPlay $g(sel) } b { title } }
        }
        streetclear {
            if {$on && $key in {a start up}} { sfx start; playLevel [expr {[isOpen [expr {$g(level) + 1}]] && $g(level) + 1 < [count] ? $g(level) + 1 : [continueAt]}] } elseif {$on && $key eq "b"} { playLevel $g(level) }
        }
        runover {
            if {$on && $key in {a start up}} { sfx start; if {$run(limit)} { playLevel $g(level) } else { runStart } } elseif {$on && $key eq "b"} { title }
        }
        clear - night - done {
            if {$on && $key in {a start up}} {
                if {$g(state) eq "night"} { sfx start; start $g(level) } \
                elseif {$g(state) eq "done"} { set g(state) title; title } \
                elseif {$g(level) < [handCount] - 1} { sfx start; start [expr {$g(level) + 1}] } \
                else { set g(state) done; ending }
            }
        }
    }
}

# A tap in the picker: a card plays its street on a touch screen; with a
# mouse, the first click selects it.
proc pickTap {x y} {
    global g
    if {$y > 180} {
        if {$x < 60} { pickMove -10 } elseif {$x > 412} { pickMove [expr {min(10, [count] - 1 - $g(sel))}] }
        return
    }
    set col [expr {int(($x - 6) / 92)}]; set row [expr {int(($y - 6) / 86)}]
    if {$col < 0 || $col > 4 || $row < 0 || $row > 1} return
    set n [expr {$g(page) * 10 + $row * 5 + $col}]
    if {$n >= [count]} return
    if {$n == $g(sel) || $::app(touch)} { set g(sel) $n; pickPlay $n } else { set g(sel) $n; sfx move; drawPicker }
}

# A tap on a canvas of the game. The pointer press of a mouse comes here
# too: it plays the menus, and it jumps in the auto mode and in the run.
proc tap {x y} {
    global g W run
    set third [expr {$x < $W / 3.0 ? "left" : $x > $W * 2 / 3.0 ? "right" : "middle"}]
    if {$g(paused)} {
        set e [menuAt pause [pauseEntries] $y]
        if {$e eq ""} { unpause } else { pauseGo $e }
        return
    }
    if {$g(state) in {play run} && $x > $W - 60 && $y < 40 && ($::app(touch) || $g(state) eq "run")} { pause; return }
    switch $g(state) {
        title {
            set g(picked) 1
            set e [menuAt title [titleEntries] $y]
            if {$e ne ""} { set g(pick) $e; pickGo $e } else { switch $third { left { pickAt -1 } right { pickAt 1 } middle { pickGo $g(pick) } } }
        }
        pick { pickTap $x $y }
        times { switch $third { left { times [expr {$g(timesPage) - 1}] } right { times [expr {$g(timesPage) + 1}] } middle { title } } }
        streetclear { input [expr {$third eq "left" ? "b" : "a"}] press }
        play { if {$g(auto)} { input a press } }
        run { set run(press) 1 }
        clear - night - done - runover {
            if {$third eq "left"} { title } else { input a press }
        }
    }
}
for {set i 0} {$i < 3} {incr i} {
    bind .nb.s$i <ButtonPress-1> {tap %x %y}
    bind .nb.s$i <ButtonRelease-1> {if {$g(state) eq "play" && $g(auto)} {input a release}}
}

# A host can set app(touch) after the game starts: the title shows the
# entry of a touch screen then.
trace add variable app(touch) write {apply {{args} { if {$::g(state) eq "title" && !$::g(picked)} title }}}

# The keys. A key that repeats gives one press, and a release of the
# last key of a button gives its release.
namespace eval keys {
    variable map {
        Left left Right right Up up Down down
        a left d right w up s down A left D right W up S down
        space a z a Z a x b X b Return start KP_Enter start Escape pause
    }
    variable down
    array set down {}
    variable held
    array set held {}
}
proc keys::press {sym on} {
    variable map
    variable down
    variable held
    if {![dict exists $map $sym]} return
    if {$on && [info exists down($sym)]} return
    if {!$on && ![info exists down($sym)]} return
    if {$on} { set down($sym) 1 } else { unset down($sym) }
    set name [dict get $map $sym]
    if {![info exists held($name)]} { set held($name) 0 }
    if {$on} {
        if {[incr held($name)] == 1} { input $name press }
    } elseif {$held($name) > 0 && [incr held($name) -1] == 0} {
        input $name release
    }
}
bind all <KeyPress> {+keys::press %K 1}
bind all <KeyRelease> {+keys::press %K 0}
