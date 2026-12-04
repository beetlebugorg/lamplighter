# The hazards and the moving things of the hand levels. Each one is a
# function of the frame count, so a level plays the same each time.
#
# - Wind {x0 x1 force period}: a gust for the first half of each period
#   pushes the hero by force pixels each frame while it is between x0
#   and x1. A negative force pushes to the left.
# - Tile {x y0 period}: a roof tile falls at x once in each period. For
#   the first 40 frames of the period its shadow shows on the floor. Then
#   it falls from y0 at 4 pixels a frame to the floor under x. A tile
#   that touches the hero puts out the flame, as the water does.
# - Lift {x0 y0 x1 y1 period}: a floor from x0 to x1 that goes from y0
#   to y1 and back in each period, on a cosine. The hero on it moves
#   with it.
# - Drawbridge {x0 y x1 period}: a floor that is down for the first half
#   of each period and up for the second half.
#
# No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

proc gustOn {wind frames} {
    lassign $wind x0 x1 force per
    expr {$frames % int($per) < $per / 2.0}
}

# The push of the winds of the street on the hero at x y.
proc windPush {x y frames} {
    set push 0
    foreach w [data winds] {
        lassign $w x0 x1 force
        if {$x >= $x0 && $x <= $x1 && [gustOn $w $frames]} { set push [expr {$push + $force}] }
    }
    return $push
}

# The top of the floor under x: the top of a block, or the bottom of the
# street.
proc floorUnder {x} {
    set top $::H
    foreach b [data blocks] { lassign $b x0 t x1; if {$x >= $x0 && $x <= $x1} { set top [expr {min($top, $t)}] } }
    return $top
}

# The state of a tile at a frame: {shadow}, {fall Y}, or {} when it is
# on the floor.
proc tileState {tile frames} {
    lassign $tile x y0 per
    set t [expr {$frames % int($per)}]
    if {$t < 40} { return shadow }
    set y [expr {$y0 + ($t - 40) * 4}]
    if {$y >= [floorUnder $x]} { return {} }
    list fall $y
}

# 1 when a falling tile touches the hero at x y (y is the middle of its
# body, its feet at y + 7 and its hat at y - 12).
proc tileHit {x y frames} {
    foreach tl [data tiles] {
        set st [tileState $tl $frames]
        if {[lindex $st 0] ne "fall"} continue
        set ty [lindex $st 1]
        if {abs($x - [lindex $tl 0]) < 9 && $ty + 6 >= $y - 12 && $ty <= $y + 7} { return 1 }
    }
    return 0
}

# The top of a lift at a frame.
proc liftY {lift frames} {
    lassign $lift x0 y0 x1 y1 per
    expr {$y0 + ($y1 - $y0) * (1 - cos($frames * 6.283185307179586 / $per)) / 2.0}
}

# 1 when a drawbridge is down at a frame.
proc bridgeDown {bridge frames} {
    lassign $bridge x0 y x1 per
    expr {$frames % int($per) < $per / 2.0}
}
