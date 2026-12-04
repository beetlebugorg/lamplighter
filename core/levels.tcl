# The level data of Lamplighter: the five levels made by hand, the
# streets of the generator, and the facts of each entry of the picker.
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The canvas size of one street.
set W 472; set H 232

# The levels. Each street has blocks {x0 top x1} that go to the floor,
# ledges {x0 y x1} that you can jump up through, lamps {x y}, springs
# {x y}, boats {x0 y x1 dx frames} that swing, crumbling boards {x0 y x1},
# and water {x0 x1}. The gate is at the right of the last street.
set levels {
    {"Lantern Lane" {
        {Gatehouse {{0 196 472}} {} {{236 166}} {} {} {} {}}
        {Bakery {{0 196 180} {180 176 300} {300 196 472}} {} {{240 146} {420 166}} {} {} {} {}}
    }}
    {"Mill Steps" {
        {Millrace {{0 196 150} {250 196 472}} {{150 170 250}} {{200 140} {400 166}} {} {} {} {{150 250}}}
        {Mill {{0 196 472}} {{120 160 200} {230 124 310} {340 88 420}} {{380 58}} {{60 196}} {} {} {}}
        {Granary {{0 196 120} {120 150 240} {240 196 472}} {} {{180 120} {360 166}} {} {} {} {}}
    }}
    {"The Ford" {
        {Bank {{0 196 110} {390 196 472}} {} {{60 166} {430 166}} {} {{140 190 196 120 110}} {} {{110 390}}}
        {Shallows {{0 196 80} {420 196 472}} {{196 150 276}} {{236 120}} {} {{90 190 146 90 90} {300 190 356 -80 100}} {} {{80 420}}}
        {"Far Bank" {{0 196 472}} {{160 160 230} {270 128 340}} {{300 98} {440 166}} {} {} {} {}}
    }}
    {"Bell Tower" {
        {Square {{0 196 472}} {{90 166 160} {200 140 270}} {{235 110}} {{360 196}} {} {} {}}
        {Stairwell {{0 196 90} {380 196 472}} {} {{430 166}} {} {} {{100 176 160} {180 150 240} {260 124 320} {330 150 380}} {{90 380}}}
        {Belfry {{0 196 472}} {{60 160 130} {160 124 230} {270 92 340} {370 60 440}} {{405 30} {100 130}} {} {} {} {}}
    }}
    {"Hilltop" {
        {Orchard {{0 196 130} {210 176 300} {380 196 472}} {} {{255 146} {430 166}} {{100 196}} {} {} {{130 210} {300 380}}}
        {Ridge {{0 196 70} {410 196 472}} {} {{240 60}} {} {{80 186 160 100 120} {250 160 330 -110 140}} {{190 120 240}} {{70 410}}}
        {Summit {{0 196 472}} {{110 166 180} {220 136 290} {330 106 400}} {{365 76} {150 136} {40 166}} {{40 196}} {} {} {}}
    }}
}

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
proc count {} { expr {5 + [llength $::streets]} }
proc streetOf {n} { lindex $::streets [expr {$n - 5}] }
proc levelName {n} { expr {$n < 5 ? [lindex $::levels $n 0] : [lindex [streetOf $n] 0]} }
proc levelMods {n} { expr {$n < 5 ? {} : [lindex [streetOf $n] 4]} }
proc levelTheme {n} { expr {$n < 5 ? 0 : [lindex [streetOf $n] 5]} }
proc levelIdea {n} {
    if {$n < 5} { return "Made by hand" }
    dict get $::styleName [lindex [streetOf $n] 3]
}
