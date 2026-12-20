# The pictures of Lamplighter for the NES: each street, the title, and
# the changes of a street in play, drawn as pixels and cut into the
# tiles of the PPU. nes/build.tcl sources this file.
#
# A picture is the part of the screen under the bar at the top: rows 4
# to 29 of tiles, the lines 32 to 239. It is a list of 208 strings of
# 256 characters. Each character is a pixel: its class (the palette that
# it wants) and its color in that palette, as "a" + 4 * class + color.
# The classes are 0 the sky, 1 the street, 2 the water, and 3 the light
# of a lamp. Color 0 is the sky at the horizon in each class.
#
# The cut makes a tile of each 8 by 8 block of pixels from the colors,
# and gives each area of 16 by 16 pixels the palette of the class with
# the most pixels of a color other than 0 in it. A pixel of another
# class in that area takes the color of the same number in that palette.
# The colors of the palettes (nes/art.tcl) are chosen so that this keeps
# the look: black is color 1 of the street, and the hills are color 2 of
# the street.
#
# A place in the main game (472 by 232) goes to the screen at 13/24 of
# its size in x and 2/3 in y: the x of the street of the C64 version
# (2/3) times 13/16, and the y of the C64 version. The street starts at
# line 69, so the floor of the main game (196) is at line 200.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set top 69
proc sx {x} { expr {int(round($x * 13 / 24.0))} }
proc sy {y} { expr {int(round($y * 2 / 3.0)) + $::top} }
# The edges of the stone on a grid of 4 pixels in x and 2 lines in y,
# so that the streets share their tiles. The hero meets the edges of the
# main game; the drawn edge is at most 2 pixels away.
proc gx {x} { expr {4 * int(round($x * 13 / 96.0))} }
proc gy {y} { expr {2 * int(round($y / 3.0)) + $::top} }

# The pixel character of a class and a color.
proc px {class color} { format %c [expr {97 + 4 * $class + $color}] }

proc blankPicture {} { lrepeat 208 [string repeat a 256] }

# Fills the rectangle from (x0, y0) to (x1, y1), one past, in screen
# lines, with the character ch, or with the rows of a pattern: a list of
# strings of 256 characters, row y uses row (y mod n).
proc rect {picVar x0 y0 x1 y1 ch {pattern {}}} {
    upvar $picVar pic
    set x0 [expr {max(0, $x0)}]
    set x1 [expr {min(256, $x1)}]
    set y0 [expr {max(32, $y0)}]
    set y1 [expr {min(240, $y1)}]
    if {$x1 <= $x0} return
    for {set y $y0} {$y < $y1} {incr y} {
        set r [lindex $pic [expr {$y - 32}]]
        if {$pattern ne ""} {
            set src [string range [lindex $pattern [expr {$y % [llength $pattern]}]] $x0 [expr {$x1 - 1}]]
        } else {
            set src [string repeat $ch [expr {$x1 - $x0}]]
        }
        lset pic [expr {$y - 32}] [string replace $r $x0 [expr {$x1 - 1}] $src]
    }
}

proc dot {picVar x y ch} {
    upvar $picVar pic
    if {$x < 0 || $x > 255 || $y < 32 || $y > 239} return
    set r [lindex $pic [expr {$y - 32}]]
    lset pic [expr {$y - 32}] [string replace $r $x $x $ch]
}

proc pixelAt {pic x y} { string index [lindex $pic [expr {$y - 32}]] $x }

# Draws the rows of a small picture: "." keeps the pixel, and a digit is
# a color of class cl.
proc stamp {picVar x y rows cl} {
    upvar $picVar pic
    set j 0
    foreach r $rows {
        set i 0
        foreach c [split $r ""] {
            if {$c ne "."} { dot pic [expr {$x + $i}] [expr {$y + $j}] [px $cl $c] }
            incr i
        }
        incr j
    }
}

# ---- The textures ----

# The rows of the stone of the blocks, on the grid of the screen, so
# that the same brick makes the same tile in each street: bricks of 16
# by 8 with a row offset of 8, a black joint, a pale face, and a shade
# on the lower edge.
proc stoneRows {} {
    set rows {}
    for {set y 0} {$y < 16} {incr y} {
        set r ""
        set ry [expr {$y % 8}]
        set off [expr {($y / 8) * 8}]
        for {set x 0} {$x < 256} {incr x} {
            set bx [expr {($x + $off) % 16}]
            if {$ry == 7 || $bx == 15} {
                append r [px 1 1]
            } elseif {$ry == 6 || $bx == 14} {
                append r [px 1 2]
            } else {
                append r [px 1 3]
            }
        }
        lappend rows $r
    }
    return $rows
}

# The rows of the water: a dark body with lines of waves.
proc waterRows {} {
    set rows {}
    for {set y 0} {$y < 8} {incr y} {
        set r ""
        for {set x 0} {$x < 256} {incr x} {
            if {$y == 2 && ($x % 16) < 6} {
                append r [px 2 2]
            } elseif {$y == 6 && (($x + 8) % 16) < 6} {
                append r [px 2 2]
            } else {
                append r [px 2 1]
            }
        }
        lappend rows $r
    }
    return $rows
}

# ---- The backdrop ----

# A number from 0 to n - 1 from a seed and an index.
proc hash {seed i n} { expr {(($seed * 7919 + $i * 104729 + 12345) % 65521) % $n} }

# The sky in three bands of color, crisp, and the stars in the top band.
proc sky {picVar} {
    upvar $picVar pic
    rect pic 0 32 256 48 [px 0 1]
    rect pic 0 48 256 62 [px 0 2]
    # A step of 2 lines between the bands: one line of each color.
    rect pic 0 62 256 64 [px 0 2]
    # The stars: 3 shapes in the top band, at the same places in each
    # street, so the sky is a few tiles.
    foreach {tx ty f} {1 0 0  4 1 1  7 0 2  10 1 0  13 0 1  17 1 2  20 0 0  23 1 1  26 0 2  29 1 0} {
        set x [expr {8 * $tx + 2 + 2 * $f}]
        set y [expr {32 + 8 * $ty + 2 + $f}]
        dot pic $x $y [px 0 3]
        if {$f == 1} { dot pic [expr {$x + 1}] $y [px 0 3] }
    }
}

# The far ridge: its height at screen x for a street at place `at` along
# the town (0 for the first street of a level). The ridge moves less
# than the street from one street to the next.
proc ridgeY {x at} {
    set u [expr {($x + $at * 96) / 256.0}]
    expr {int(96 + 10 * sin($u * 4.1) + 6 * sin($u * 9.7 + 1.3) + 3 * sin($u * 23.0))}
}

# The ridge has a height in steps of 4 lines at each 8 pixels, and goes
# from one to the next in a straight line, so its edge is a few tiles.
proc ridge {picVar at} {
    upvar $picVar pic
    for {set c 0} {$c < 32} {incr c} {
        set h0 [expr {4 * int(round([ridgeY [expr {8 * $c}] $at] / 4.0))}]
        set h1 [expr {4 * int(round([ridgeY [expr {8 * $c + 8}] $at] / 4.0))}]
        set d [expr {max(-4, min(4, $h1 - $h0))}]
        for {set i 0} {$i < 8} {incr i} {
            set x [expr {8 * $c + $i}]
            set y [expr {$h0 + ($d * $i) / 8}]
            rect pic $x $y [expr {$x + 1}] 240 [px 1 2]
            # The rim of light of the low sun.
            dot pic $x $y [px 1 3]
        }
    }
}

# The town: black houses with roofs on the foot of the ridge, and lit
# windows. Each street has its own houses, from the seed of its place.
proc town {picVar at} {
    upvar $picVar pic
    # The houses stand on the grid of the tiles, so the town is a few
    # tiles: walls, windows, and the steps of the roofs.
    set x [expr {-8 * [hash $at 0 3]}]
    set k 0
    while {$x < 256} {
        set w [expr {16 + 8 * [hash $at [expr {$k + 1}] 3]}]
        set h [expr {32 + 8 * [hash $at [expr {$k + 7}] 4]}]
        set y0 [expr {200 - $h}]
        rect pic $x $y0 [expr {$x + $w - 1}] 240 [px 1 1]
        # A roof: a gable of 4 steps of 2 lines over 8 lines, or flat.
        if {[hash $at [expr {$k + 3}] 3] != 0} {
            for {set i 0} {$i < 4} {incr i} {
                rect pic [expr {$x + 2 * $i}] [expr {$y0 - 2 * $i - 2}] [expr {$x + $w - 1 - 2 * $i}] $y0 [px 1 1]
            }
        }
        # A window of 2 by 3 pixels in each cell of 8; some are dark.
        for {set wy [expr {$y0 + 8}]} {$wy < 192} {incr wy 8} {
            for {set wx $x} {$wx < $x + $w - 8} {incr wx 8} {
                if {(($wx + $wy) / 8 + $k) % 3 == 0} {
                    rect pic [expr {$wx + 3}] [expr {$wy + 2}] [expr {$wx + 5}] [expr {$wy + 5}] [px 1 3]
                }
            }
        }
        incr x $w
        incr k
    }
}

# ---- The parts of a street ----

# A block from x0 to x1 with its top at y, to the bottom of the screen:
# the stone and a cap of cobbles on the top.
proc block {picVar x0 y x1} {
    upvar $picVar pic
    global stone
    set a [gx $x0]
    set b [gx $x1]
    set t [gy $y]
    rect pic $a $t $b 240 {} $stone
    rect pic $a $t $b [expr {$t + 1}] [px 1 3]
    rect pic $a [expr {$t + 1}] $b [expr {$t + 2}] [px 1 1]
}

# A ledge: a board of 4 lines with its top at y.
proc ledge {picVar x0 y x1 {broken 0}} {
    upvar $picVar pic
    set a [gx $x0]
    set b [gx $x1]
    set t [gy $y]
    rect pic $a $t $b [expr {$t + 1}] [px 1 3]
    rect pic $a [expr {$t + 1}] $b [expr {$t + 3}] [px 1 2]
    rect pic $a [expr {$t + 3}] $b [expr {$t + 4}] [px 1 1]
    # The joints of the planks, and the cracks of a board that breaks.
    for {set x [expr {$a + 7}]} {$x < $b - 1} {incr x 8} {
        dot pic $x [expr {$t + 1}] [px 1 1]
        dot pic $x [expr {$t + 2}] [px 1 1]
        if {$broken} {
            dot pic [expr {$x - 3}] [expr {$t + 1}] [px 1 1]
            dot pic [expr {$x - 2}] [expr {$t + 2}] [px 1 1]
        }
    }
}

# The water from x0 to x1, from the floor down.
proc water {picVar x0 x1} {
    upvar $picVar pic
    global waves
    set a [gx $x0]
    set b [gx $x1]
    set t [expr {[gy 196] + 3}]
    rect pic $a $t $b 240 {} $waves
    rect pic $a $t $b [expr {$t + 1}] [px 2 3]
}

# A spring: a coil on the floor at x, y.
proc spring {picVar x y} {
    upvar $picVar pic
    set c [sx $x]
    set f [sy $y]
    stamp pic [expr {$c - 4}] [expr {$f - 6}] {
        "33333333" ".1....1." "..3333.." ".1....1." "..3333.." "11111111"
    } 1
}

# The lamp at x, y: a lantern on a black post down to the floor under
# it. Unlit, the glass is pale on the black frame; lit, it has a flame in
# the colors of the light.
# The lamps stand in the middle of a column of tiles, with the head in
# 2 rows of tiles, so the lamps of all streets share their tiles.
proc lampX {x} { expr {8 * int([sx $x] / 8) + 4} }
proc lampTop {y} { expr {8 * int(round(([sy $y] - 4) / 8.0))} }

proc lampHead {picVar x y lit} {
    upvar $picVar pic
    set c [lampX $x]
    set t [expr {[lampTop $y] + 4}]
    # The glass is pale on a black frame: unlit in the cold color of
    # the stone, lit in the gold of the light with an orange flame.
    set rows {
        "...11..."
        "..1111.."
        ".111111."
        "13333331"
        "13333331"
        "13333331"
        "13333331"
        "13333331"
        ".133331."
        "..1111.."
        "...11..."
    }
    if {$lit} {
        set rows {
            "...11..."
            "..1111.."
            ".111111."
            "13333331"
            "13322331"
            "13222231"
            "13222231"
            "13322331"
            ".133331."
            "..1111.."
            "...11..."
        }
    }
    set cl [expr {$lit ? 3 : 1}]
    set j 0
    foreach r $rows {
        set i 0
        foreach ch [split $r ""] {
            if {$ch ne "."} {
                # The glass of an unlit lamp is the color of the sky
                # behind it, so the lamp reads as a dark frame.
                dot pic [expr {$c - 4 + $i}] [expr {$t - 4 + $j}] [px $cl $ch]
            }
            incr i
        }
        incr j
    }
}

proc lampPost {picVar x y floorY} {
    upvar $picVar pic
    set c [lampX $x]
    set t [expr {[lampTop $y] + 11}]
    rect pic [expr {$c - 1}] $t [expr {$c + 1}] [gy $floorY] [px 1 1]
    # A line of light on the post, so it shows on the black houses.
    rect pic [expr {$c - 1}] $t $c [gy $floorY] [px 1 3]
    # The foot.
    rect pic [expr {$c - 2}] [expr {[gy $floorY] - 2}] [expr {$c + 2}] [gy $floorY] [px 1 1]
}

# The gate at the right of the last street: two stone posts and a lintel
# from x 436 to 468 of the main game. Closed, it has black bars.
proc gate {picVar open} {
    upvar $picVar pic
    set a [sx 436]
    set b [sx 468]
    set f [sy 196]
    set t [expr {$f - 40}]
    rect pic $a $t [expr {$a + 4}] $f [px 1 3]
    rect pic [expr {$b - 4}] $t $b $f [px 1 3]
    rect pic $a [expr {$t - 4}] $b $t [px 1 3]
    rect pic $a [expr {$t - 1}] $b $t [px 1 1]
    rect pic [expr {$a + 4}] $t [expr {$b - 4}] $f [px 1 0]
    if {!$open} {
        for {set x [expr {$a + 6}]} {$x < $b - 5} {incr x 3} {
            rect pic $x $t [expr {$x + 1}] $f [px 1 1]
        }
        rect pic [expr {$a + 4}] [expr {$t + 10}] [expr {$b - 4}] [expr {$t + 11}] [px 1 1]
    }
}

# The floor under a place: the lowest top of a block or a ledge under x,
# y, or the bottom of the screen.
proc floorUnder {st x y} {
    lassign $st name blocks ledges lamps springs boats crumbles water
    set best 1000
    foreach p [concat $blocks $ledges $crumbles] {
        lassign $p x0 t x1
        if {$x >= $x0 && $x <= $x1 && $t > $y && $t < $best} { set best $t }
    }
    return [expr {$best == 1000 ? 300 : $best}]
}

# The picture of a street: the backdrop at place `at`, then the parts.
# lit is a list of 0 and 1 for the lamps, broken a list for the boards,
# and gate is -1 for no gate, 0 for closed, 1 for open.
proc streetPicture {st at lit broken gateState} {
    global stone waves
    lassign $st name blocks ledges lamps springs boats crumbles water
    set pic [blankPicture]
    sky pic
    ridge pic $at
    town pic $at
    foreach w $water { water pic {*}$w }
    foreach b $blocks { block pic {*}$b }
    foreach l $ledges { ledge pic {*}$l }
    set k 0
    foreach c $crumbles {
        if {![lindex $broken $k]} { ledge pic {*}$c 1 }
        incr k
    }
    foreach s $springs { spring pic {*}$s }
    if {$gateState >= 0} { gate pic $gateState }
    set k 0
    foreach l $lamps {
        lassign $l x y
        lampPost pic $x $y [floorUnder $st $x $y]
        lampHead pic $x $y [lindex $lit $k]
        incr k
    }
    return $pic
}

# ---- The cut into tiles ----

# The tiles of a picture: a list of 26 rows of 32 tiles, each the 16
# bytes of the PPU, and the 64 bytes of the attributes of the nametable
# (the rows of the bar at the top get palette 1).
proc cut {pic} {
    set tiles {}
    for {set r 0} {$r < 26} {incr r} {
        set row {}
        for {set c 0} {$c < 32} {incr c} {
            set lo {}
            set hi {}
            for {set y 0} {$y < 8} {incr y} {
                set s [string range [lindex $pic [expr {8 * $r + $y}]] [expr {8 * $c}] [expr {8 * $c + 7}]]
                set l 0
                set h 0
                foreach ch [split $s ""] {
                    set v [expr {([scan $ch %c] - 97) & 3}]
                    set l [expr {($l << 1) | ($v & 1)}]
                    set h [expr {($h << 1) | ($v >> 1)}]
                }
                lappend lo $l
                lappend hi $h
            }
            lappend row [concat $lo $hi]
        }
        lappend tiles $row
    }
    # The palette of each area of 16 by 16: the class with the most
    # pixels of a color other than 0. Area row 0 is the bar.
    set attr {}
    for {set ay 0} {$ay < 8} {incr ay} {
        for {set ax 0} {$ax < 8} {incr ax} {
            set byte 0
            for {set q 0} {$q < 4} {incr q} {
                set gx [expr {2 * $ax + ($q & 1)}]
                set gy [expr {2 * $ay + ($q >> 1)}]
                set pal 1
                if {$gy >= 2 && $gy < 15} {
                    set pal [areaClass $pic [expr {16 * $gx}] [expr {16 * $gy - 32}]]
                }
                set byte [expr {$byte | ($pal << (2 * $q))}]
            }
            lappend attr $byte
        }
    }
    return [list $tiles $attr]
}

# The class of the area of 16 by 16 at x, y of the picture (y from line
# 32): the class with the most pixels of a color other than 0.
proc areaClass {pic x y} {
    set n {0 0 0 0}
    for {set j 0} {$j < 16} {incr j} {
        if {$y + $j >= 208} break
        foreach ch [split [string range [lindex $pic [expr {$y + $j}]] $x [expr {$x + 15}]] ""] {
            set v [expr {[scan $ch %c] - 97}]
            if {$v & 3} { lset n [expr {$v >> 2}] [expr {[lindex $n [expr {$v >> 2}]] + 1}] }
        }
    }
    set best 0
    for {set k 1} {$k < 4} {incr k} {
        if {[lindex $n $k] > [lindex $n $best]} { set best $k }
    }
    return $best
}

set stone [stoneRows]
set waves [waterRows]
