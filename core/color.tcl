# Colors and themes. The palette has two sets, dusk and night, and a
# street mixes them by the dark of the level. `hsl` gives a color from a
# hue (0 to 360), a saturation, and a lightness (0 to 1). `contrast`
# gives the contrast ratio of two colors from their relative luminance
# (the formula of WCAG 2): 1 for the same color, 21 for black on white.
#
# Theme 0 is the dusk and the night of the levels made by hand. Each
# other theme turns the hue of each color of the two palettes by an angle
# of its seed and changes their saturation, and has a weather: rain,
# snow, fireflies, or none. `themeInk` checks the rules of contrast: the
# text and the gold of a lamp on the sky of the night, the cloak of the
# hero on the ground, and the edge of the ground on the hills behind it.
# A color that fails gets lighter until it passes.
#
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

array set dusk {sky0 #24204a sky1 #4a3366 sky2 #9a4f6e sky3 #e0885e hill #3a2c52 hill2 #2c2242 ground #241b36 edge #6f5a8f}
array set night {sky0 #080a1c sky1 #10142e sky2 #1a1d3e sky3 #262650 hill #141530 hill2 #0f1026 ground #0c0b1a edge #2e2c52}
set ink(text) #f6ecd6; set ink(dim) #a89cc4; set ink(gold) #ffd27a; set ink(flame) #ff9a3c
set ink(lampoff) #4c4466; set ink(cloak) #4a86a8; set ink(face) #f2d2ac; set ink(water) #2b3f74
array set classicDusk [array get dusk]
array set classicNight [array get night]
set weather none

# The color between a and b at t, from 0 to 1.
proc mix {a b t} {
    scan $a #%2x%2x%2x r1 g1 b1
    scan $b #%2x%2x%2x r2 g2 b2
    set t [expr {max(0.0, min(1.0, $t))}]
    format #%02x%02x%02x [expr {int($r1 + ($r2 - $r1) * $t)}] [expr {int($g1 + ($g2 - $g1) * $t)}] [expr {int($b1 + ($b2 - $b1) * $t)}]
}
proc ease {t} { expr {$t < 0.5 ? 4 * $t * $t * $t : 1 - pow(-2 * $t + 2, 3) / 2} }

proc hsl {h s l} {
    set h [expr {fmod(fmod($h, 360.0) + 360.0, 360.0) / 60.0}]
    set c [expr {(1 - abs(2 * $l - 1)) * $s}]
    set x [expr {$c * (1 - abs(fmod($h, 2.0) - 1))}]
    set m [expr {$l - $c / 2}]
    lassign [lindex {{0 1 2} {1 0 2} {2 0 1} {2 1 0} {1 2 0} {0 2 1}} [expr {int($h) % 6}]] a b d
    set v [list $c $x 0]
    format #%02x%02x%02x {*}[lmap k [list $a $b $d] { expr {int(round(([lindex $v $k] + $m) * 255))} }]
}
proc luminance {c} {
    scan $c #%2x%2x%2x r g b
    set out 0.0
    foreach v [list $r $g $b] w {0.2126 0.7152 0.0722} {
        set v [expr {$v / 255.0}]
        set v [expr {$v <= 0.03928 ? $v / 12.92 : pow(($v + 0.055) / 1.055, 2.4)}]
        set out [expr {$out + $w * $v}]
    }
    return $out
}
proc contrast {a b} {
    set la [luminance $a]; set lb [luminance $b]
    expr {(max($la, $lb) + 0.05) / (min($la, $lb) + 0.05)}
}

proc rgb2hsl {c} {
    scan $c #%2x%2x%2x r g b
    set r [expr {$r / 255.0}]; set g [expr {$g / 255.0}]; set b [expr {$b / 255.0}]
    set mx [expr {max($r, $g, $b)}]; set mn [expr {min($r, $g, $b)}]
    set l [expr {($mx + $mn) / 2}]
    if {$mx == $mn} { return [list 0 0 $l] }
    set d [expr {$mx - $mn}]
    set s [expr {$l > 0.5 ? $d / (2 - $mx - $mn) : $d / ($mx + $mn)}]
    if {$mx == $r} { set h [expr {fmod(($g - $b) / $d + 6, 6)}] } elseif {$mx == $g} { set h [expr {($b - $r) / $d + 2}] } else { set h [expr {($r - $g) / $d + 4}] }
    list [expr {$h * 60}] $s $l
}
proc turn {c dh ds} { lassign [rgb2hsl $c] h s l; hsl [expr {$h + $dh}] [expr {min(1.0, $s * $ds)}] $l }
proc lighter {c} { lassign [rgb2hsl $c] h s l; hsl $h $s [expr {min(0.95, $l + 0.04)}] }

# The theme of a seed: a dict of dusk, night, weather, water, and hue.
proc themeInk {seed} {
    variable ::themeCache
    if {[info exists themeCache($seed)]} { return $themeCache($seed) }
    if {$seed == 0} {
        set t [dict create dusk [array get ::classicDusk] night [array get ::classicNight] weather none water #2b3f74 hue 0]
        return [set themeCache($seed) $t]
    }
    set r [expr {($seed * 48271) % 2147483647}]
    set u {}
    for {set k 0} {$k < 3} {incr k} { set r [expr {($r * 48271) % 2147483647}]; lappend u [expr {$r / 2147483647.0}] }
    lassign $u a b c
    set dh [expr {$a * 360}]; set ds [expr {0.7 + $b * 0.6}]
    set d {}; set n {}
    foreach k [array names ::classicDusk] { dict set d $k [turn $::classicDusk($k) $dh $ds] }
    foreach k [array names ::classicNight] { dict set n $k [turn $::classicNight($k) $dh $ds] }
    foreach {k on want} {edge hill2 1.6 ground sky3 1.3} {
        while {[contrast [dict get $n $k] [dict get $n $on]] < $want && [lindex [rgb2hsl [dict get $n $k]] 2] < 0.9} {
            dict set n $k [lighter [dict get $n $k]]; dict set d $k [lighter [dict get $d $k]]
        }
    }
    set t [dict create dusk $d night $n weather [lindex {none rain snow fireflies} [expr {int($c * 4)}]] \
        water [turn #2b3f74 [expr {$dh / 3}] 1.0] hue [expr {fmod(250 + $dh, 360)}]]
    set themeCache($seed) $t
}
# The rules of contrast of a theme, for the tests: 1 when each passes.
proc themeOk {seed} {
    set t [themeInk $seed]
    set n [dict get $t night]
    expr {[contrast #f6ecd6 [dict get $n sky0]] >= 4.5 && [contrast #ffd27a [dict get $n sky1]] >= 6 &&
          [contrast #4a86a8 [dict get $n ground]] >= 2.5 && [contrast [dict get $n edge] [dict get $n hill2]] >= 1.6}
}
proc themeName {seed} {
    if {$seed == 0} { return "Classic" }
    set t [themeInk $seed]
    set names {Ember Amber Pollen Moss Mint Jade Lagoon Harbor Iris Violet Orchid Rose}
    set w [dict get {none "" rain ", rain" snow ", snow" fireflies ", fireflies"} [dict get $t weather]]
    return "[lindex $names [expr {int([dict get $t hue] / 30) % 12}]]$w"
}
# Makes the theme of a seed the current palette.
proc useTheme {seed} {
    global dusk night ink
    set t [themeInk $seed]
    array set dusk [dict get $t dusk]
    array set night [dict get $t night]
    set ink(water) [dict get $t water]
    set ::weather [dict get $t weather]
}
