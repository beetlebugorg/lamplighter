# The level data of Lamplighter: the five levels made by hand, the
# streets of the generator, and the facts of each entry of the picker.
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The canvas size of one street.
set W 472; set H 232

# The hand levels: {name streets}, one for each file of levels/, in the
# order of levels/load.tcl. Each street is {name blocks ledges lamps
# springs boats crumbles water}: blocks {x0 top x1} that go to the
# floor, ledges {x0 y x1} that you can jump up through, lamps {x y},
# springs {x y}, boats {x0 y x1 dx frames} that swing, crumbling boards
# {x0 y x1}, water {x0 x1}, and the hazards (core/hazards.tcl): winds
# {x0 x1 force period}, tiles {x y0 period}, lifts {x0 y0 x1 y1 period},
# and drawbridges {x0 y x1 period}, and drops of oil {x y}. The gate is
# at the right of the last street. A level has a goal: `oil all` (each
# drop of oil) or `time SECONDS` (the gate before the time).
set levels {}

# The parts of a street and the count of numbers of each part.
set partSize {blocks 3 ledges 3 lamps 2 springs 2 boats 5 crumbles 3 water 2 winds 4 tiles 3 lifts 5 bridges 4 oil 2}

# Reads the text of one level: a list of `street NAME {PART LIST ...}`
# and at most one `goal KIND VALUE`. file and line give the place of the
# text for an error. Gives the level {name streets goal}, or an error
# "FILE:LINE: TEXT" with the line of the street that has the fault.
proc parseLevel {name body {file level} {line 1}} {
    global W H partSize
    set fail {{what {street ""}} {
        upvar 1 body body file file line line
        set at [expr {$street eq "" ? -1 : [string first "street $street" $body]}]
        if {$at < 0} { set at [string first $street $body] }
        set n [expr {$line + ($at < 0 ? 0 : [regexp -all \n [string range $body 0 $at]])}]
        return -code error -errorcode {LAMPLIGHTER LEVEL} "$file:$n: $what"
    }}
    if {[catch {llength $body} len]} { apply $fail "the level is not a list" }
    if {$len % 3 || $len == 0} { apply $fail "a level is a list of street NAME PARTS" }
    set streets {}
    set goal {}
    foreach {word sname parts} $body {
        if {$word eq "goal"} {
            if {$goal ne ""} { apply $fail "a level has one goal" goal }
            switch -- $sname {
                oil { if {$parts ne "all"} { apply $fail "the goal oil has the value all" goal } }
                time { if {![string is double -strict $parts] || $parts <= 0} { apply $fail "the goal time has a count of seconds" goal } }
                default { apply $fail "unknown goal \"$sname\"" goal }
            }
            set goal [list $sname $parts]
            continue
        }
        if {$word ne "street"} { apply $fail "\"$word\" is not \"street\"" $sname }
        if {[llength $streets] == 3} { apply $fail "a level has at most 3 streets" $sname }
        if {[catch {dict size $parts}]} { apply $fail "the parts of $sname are not a dict" $sname }
        set out [list $sname]
        dict for {k v} $parts { if {![dict exists $partSize $k]} { apply $fail "unknown part \"$k\" in $sname" $sname } }
        foreach {k size} $partSize {
            set list [expr {[dict exists $parts $k] ? [dict get $parts $k] : {}}]
            foreach p $list {
                if {[llength $p] != $size} { apply $fail "a part of $k in $sname has [llength $p] numbers, not $size" $sname }
                foreach v $p { if {![string is double -strict $v]} { apply $fail "\"$v\" in $k of $sname is not a number" $sname } }
                switch $k {
                    lamps - springs { lassign $p x y; set ok [expr {$x >= 0 && $x <= $W && $y >= 0 && $y <= $H}] }
                    water { lassign $p x0 x1; set ok [expr {$x0 >= 0 && $x1 <= $W && $x0 < $x1}] }
                    boats { lassign $p x0 y x1; set ok [expr {$x0 < $x1 && $y >= 0 && $y <= $H}] }
                    winds { lassign $p x0 x1 force per; set ok [expr {$x0 >= 0 && $x1 <= $W && $x0 < $x1 && abs($force) <= 3 && $per >= 2}] }
                    tiles { lassign $p x y0 per; set ok [expr {$x >= 0 && $x <= $W && $y0 >= 0 && $y0 <= $H && $per >= 60}] }
                    lifts { lassign $p x0 y0 x1 y1 per; set ok [expr {$x0 >= 0 && $x1 <= $W && $x0 < $x1 && $y0 >= 0 && $y0 <= $H && $y1 >= 0 && $y1 <= $H && $per >= 2 * abs($y1 - $y0)}] }
                    oil { lassign $p x y; set ok [expr {$x >= 0 && $x <= $W && $y >= 0 && $y <= $H}] }
                    bridges { lassign $p x0 y x1 per; set ok [expr {$x0 >= 0 && $x1 <= $W && $x0 < $x1 && $y >= 0 && $y <= $H && $per >= 2}] }
                    default { lassign $p x0 y x1; set ok [expr {$x0 >= 0 && $x1 <= $W && $x0 < $x1 && $y >= 0 && $y <= $H}] }
                }
                if {!$ok} { apply $fail "a part of $k in $sname is outside the street: $p" $sname }
            }
            lappend out $list
        }
        lappend streets $out
    }
    if {![llength $streets]} { apply $fail "a level has at least one street" }
    list $name $streets $goal
}

# The goal of hand level n as text.
proc goalText {n} {
    lassign [lindex $::levels $n 2] kind v
    switch -- $kind {
        oil { return "each drop of oil" }
        time { return "the gate in $v s" }
        default { return "" }
    }
}

# The count of hand levels: the first entries of the picker.
proc handCount {} { llength $::levels }

# The streets of the generator that ship with the game, from easy to
# hard: {name seed length style mods theme diff}. Length is the count of
# pieces before the gate, diff the difficulty at the start (0 to 1).
# A bot walked each street with the taps of the generator, and the list
# keeps the streets where the night stays under 80 percent at the gate.
# tests/streets.test walks them again.
set modName {every "Every lamp" short "Short night" fast "Fast walk"}
set styleName {mixed "The town" roofs "Roofs" canal "The canal" orchard "The orchard"}
set streets {
    {{Harbor Lanes 1} 1537 10 mixed {} 250010 0.0}
    {{Harbor Lanes 2} 2514 10 mixed {} 250010 0.0}
    {{Ember Roofs 1} 1431 14 roofs {} 20008 0.05}
    {{Ember Roofs 2} 2408 14 roofs {} 20008 0.05}
    {{Lagoon Canal 1} 1663 16 canal {} 190008 0.05}
    {{Lagoon Canal 2} 2640 16 canal {} 190008 0.05}
    {{Lagoon Canal 3} 3617 16 canal {} 190008 0.05}
    {{Moss Orchard 1} 1635 18 orchard {} 100004 0.1}
    {{Moss Orchard 2} 2612 18 orchard {} 100004 0.1}
    {{Moss Orchard 3} 3589 18 orchard {} 100004 0.1}
    {{Violet Lanes 1} 1815 18 mixed every 280012 0.1}
    {{Violet Lanes 2} 2792 18 mixed every 280012 0.1}
    {{Violet Lanes 3} 3769 18 mixed every 280012 0.1}
    {{Ember Roofs 3} 2614 20 roofs short 40001 0.15}
    {{Ember Roofs 4} 3591 20 roofs short 40001 0.15}
    {{Ember Roofs 5} 4568 20 roofs short 40001 0.15}
    {{Harbor Canal 1} 1869 22 canal every 210001 0.2}
    {{Harbor Canal 2} 2846 22 canal every 210001 0.2}
    {{Harbor Canal 3} 3823 22 canal every 210001 0.2}
    {{Mint Orchard 1} 1841 24 orchard fast 120009 0.2}
    {{Mint Orchard 2} 2818 24 orchard fast 120009 0.2}
    {{Mint Orchard 3} 3795 24 orchard fast 120009 0.2}
    {{Orchid Lanes 1} 2083 26 mixed {every short} 300005 0.25}
    {{Orchid Lanes 2} 5014 26 mixed {every short} 300005 0.25}
    {{Orchid Lanes 3} 8922 26 mixed {every short} 300005 0.25}
    {{Ember Roofs 6} 1845 28 roofs fast 4 0.3}
    {{Ember Roofs 7} 2822 28 roofs fast 4 0.3}
    {{Ember Roofs 8} 3799 28 roofs fast 4 0.3}
    {{Jade Canal 1} 5008 30 canal {short fast} 170003 0.35}
    {{Jade Canal 2} 19663 30 canal {short fast} 170003 0.35}
    {{Jade Canal 3} 38226 30 canal {short fast} 170003 0.35}
    {{Pollen Orchard 1} 2049 32 orchard {every fast} 80011 0.4}
    {{Pollen Orchard 2} 3026 32 orchard {every fast} 80011 0.4}
    {{Pollen Orchard 3} 4003 32 orchard {every fast} 80011 0.4}
    {{Orchid Roofs 1} 7246 34 roofs {every short} 330006 0.45}
    {{Orchid Roofs 2} 8223 34 roofs {every short} 330006 0.45}
    {{Iris Lanes 1} 7208 36 mixed {every short fast} 230006 0.5}
    {{Iris Lanes 2} 9162 36 mixed {every short fast} 230006 0.5}
}

# The entries of the picker: the hand levels first, then the streets.
proc count {} { expr {[handCount] + [llength $::streets]} }
proc streetOf {n} { lindex $::streets [expr {$n - [handCount]}] }
proc levelName {n} { expr {$n < [handCount] ? [lindex $::levels $n 0] : [lindex [streetOf $n] 0]} }
proc levelMods {n} { expr {$n < [handCount] ? {} : [lindex [streetOf $n] 4]} }
proc levelTheme {n} { expr {$n < [handCount] ? 0 : [lindex [streetOf $n] 5]} }
proc levelIdea {n} {
    if {$n < [handCount]} { return "Made by hand" }
    dict get $::styleName [lindex [streetOf $n] 3]
}
