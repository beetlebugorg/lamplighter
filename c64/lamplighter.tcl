# Lamplighter for the Commodore 64: the rules of the hand levels in the
# 6502 subset of ztcl (ztcl::c64). c64/build.tcl puts the data of the
# levels and the sprites in front of this file and compiles the two to
# a .prg file. The code runs on the 6502 with no interpreter.
#
# The screen shows the street of the main game (472 by 232 pixels) at
# 2/3 of its size. A position is in 1/32 of a pixel of the screen, so
# the physics of core/play.tcl works in ints: a pixel of the main game
# is 64/3 units, and a pixel of the screen is 32. A divide by a power of
# two is a shift on the 6502, so the code of a frame divides only by
# powers of two. A block, a ledge, a lamp, and the water are characters.
# The hero, the flame, and the boats are sprites. The night darkens the
# border and the sky. The KERNAL clock at $A2 (60 ticks a second) gives
# the frames, so the night comes in 100 seconds as in the main game.
#
# The input is the joystick in port 2, or the keys A, D, and W or
# Space. With tst set to 1 the input comes from a fixed pattern, the
# frames do not wait for the clock, and the game prints each event, so
# the simulator of ztcl::c64 runs it (c64/build.tcl -check). With demo
# set to 1 the input comes from the same pattern, and a wait for fire is
# a wait of 2 seconds (c64/build.tcl -demo).
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

namespace import ztcl::board::*

# The hero: the place, the speed, and the state of the jump.
set hx 0
set hy 0
set vx 0
set vy 0
set ground 0
set coyote 0
set buffer 0
set ride -1
set rideX 0
set spawnS 0
# The level: the first and the last street, the street of now, and the
# first and the end index of each kind of part of that street.
set level 0
set scene 0
set first 0
set last 0
set blkS 0
set blkE 0
set flrS 0
set flrE 0
set crmS 0
set crmE 0
set boatS 0
set boatE 0
set crmK 0
set lampS 0
set lampE 0
set sprS 0
set sprE 0
set nboat 0
# The night, the lamps, and the score.
set dark 0
set frames 0
set lampsLit 0
set lampsAll 0
set score 0
set msgT 0
# The input.
set jumpHeld 0
set inL 0
set inR 0
set inJ 0
# The view and the sound.
set stage -1
set bar -1
set sfxT 0
set chimeT 0
set clock 0
set msb 0

ztcl::board::array lit 64
ztcl::board::array crumb 32
# The boats of the street: the phase in 1/16384 of a swing, the step of
# the phase in a frame, the x0 of now, and the offset for each of 64
# steps of the swing.
ztcl::board::array bph 2
ztcl::board::array bstep 2
ztcl::board::array boatX 2
ztcl::board::array boff 128
ztcl::board::array sin64 64

# The colors of the night: the sky and the border for each quarter of
# the dark. A blue sky with an orange edge at dusk, black at night.
set skyCol {6 6 11 0}
set edgeCol {8 2 11 0}
# The address of the start of each row of the screen, from 0.
set rowAt {0 40 80 120 160 200 240 280 320 360 400 440 480 520 560 600 640 680 720 760 800 840 880 920 960}

# ---- The screen ----

# The KERNAL prints at a row and a column: the row, the column, the
# pointer to the line, and the length of the line.
proc at {row col color} {
    global rowAt
    poke 214 $row
    poke 211 $col
    set p [expr {1024 + [lindex $rowAt $row]}]
    poke 209 [expr {$p & 255}]
    poke 210 [expr {$p / 256}]
    poke 213 39
    poke 646 $color
}

# Puts the character ch with a color at a row and a column. The color
# RAM at $D800 is the int -10240.
proc cell {row col ch color} {
    global rowAt
    set i [expr {[lindex $rowAt $row] + $col}]
    poke [expr {1024 + $i}] $ch
    poke [expr {-10240 + $i}] $color
}

proc cellAt {row col} {
    global rowAt
    return [peek [expr {1024 + [lindex $rowAt $row] + $col}]]
}

# Clears the rows from r0 to r1.
proc clearRows {r0 r1} {
    global rowAt
    set e [expr {[lindex $rowAt $r1] + 1064}]
    for {set i [expr {[lindex $rowAt $r0] + 1024}]} {$i < $e} {incr i} {
        poke $i 32
        poke [expr {$i - 11264}] 1
    }
}

# A position of the street to a column or a row of the screen. The
# street starts 44 pixels from the top of the screen.
proc colOf {x} { return [expr {min(39, ($x / 32 + 4) / 8)}] }
# The column after the right edge x1 of a part.
proc colEnd {x} { return [expr {min(40, ($x / 32 + 7) / 8)}] }
proc rowOf {y} { return [expr {min(24, ($y / 32 + 48) / 8)}] }

# The sprites: the hero in block 13 ($0340) and the flame in block 14
# ($0380), in the buffer of the tape. The boats use block 15 ($03C0) and
# block 11 ($02C0), a free part of page 2.
proc spritesOn {} {
    global sprHero sprFlame
    set i 832
    foreach b $sprHero {
        poke $i $b
        incr i
    }
    set i 896
    foreach b $sprFlame {
        poke $i $b
        incr i
    }
    poke 2040 13
    poke 2041 14
    poke 2042 15
    poke 2043 11
    poke 53287 14
    poke 53288 7
    poke 53289 9
    poke 53290 9
    # The boats are twice as wide.
    poke 53277 12
    poke 53269 3
}

# The hull of boat k in block 15 or 11: w pixels wide on the screen.
proc hull {k w} {
    set a [expr {$k == 0 ? 960 : 704}]
    for {set i 0} {$i < 63} {incr i} { poke [expr {$a + $i}] 0 }
    set n [expr {min(24, $w / 2)}]
    for {set row 0} {$row < 3} {incr row} {
        for {set c 0} {$c < $n} {incr c} {
            set p [expr {$a + 3 * $row + $c / 8}]
            poke $p [expr {[peek $p] | (128 >> ($c % 8))}]
        }
    }
}

# ---- The drawing of a street ----

proc drawBlocks {} {
    global blk blkS blkE
    for {set i $blkS} {$i < $blkE} {incr i 3} {
        set c0 [colOf [lindex $blk $i]]
        set c1 [colEnd [lindex $blk [expr {$i + 2}]]]
        set r0 [rowOf [lindex $blk [expr {$i + 1}]]]
        for {set r $r0} {$r < 25} {incr r} {
            for {set c $c0} {$c < $c1} {incr c} {
                cell $r $c 160 [expr {$r == $r0 ? 15 : 9}]
            }
        }
    }
}

proc drawWater {s} {
    global wat watAt
    for {set i [lindex $watAt $s]} {$i < [lindex $watAt [expr {$s + 1}]]} {incr i 2} {
        set c0 [colOf [lindex $wat $i]]
        set c1 [colEnd [lindex $wat [expr {$i + 1}]]]
        for {set r 23} {$r < 25} {incr r} {
            for {set c $c0} {$c < $c1} {incr c} { cell $r $c 102 14 }
        }
    }
}

# A ledge, or a board when color is 8: a line at the top of a row.
proc drawLedge {x0 y x1 ch color} {
    set r [rowOf $y]
    set e [colEnd $x1]
    for {set c [colOf $x0]} {$c < $e} {incr c} { cell $r $c $ch $color }
}

proc drawLedges {s} {
    global led ledAt crm crmS crmE crmK crumb
    for {set i [lindex $ledAt $s]} {$i < [lindex $ledAt [expr {$s + 1}]]} {incr i 3} {
        drawLedge [lindex $led $i] [lindex $led [expr {$i + 1}]] [lindex $led [expr {$i + 2}]] 99 15
    }
    set k $crmK
    for {set i $crmS} {$i < $crmE} {incr i 3} {
        set crumb($k) 0
        drawLedge [lindex $crm $i] [lindex $crm [expr {$i + 1}]] [lindex $crm [expr {$i + 2}]] 99 8
        incr k
    }
}

proc drawSprings {} {
    global spr sprS sprE
    for {set i $sprS} {$i < $sprE} {incr i 2} {
        cell [expr {[rowOf [lindex $spr [expr {$i + 1}]]] - 1}] [colOf [lindex $spr $i]] 98 5
    }
}

# A lamp: its head, and its post down to the first part under it.
proc drawLamp {k} {
    global lamp lit
    set c [colOf [lindex $lamp [expr {2 * $k}]]]
    set r [rowOf [lindex $lamp [expr {2 * $k + 1}]]]
    cell $r $c 160 [expr {$lit($k) ? 7 : 12}]
    for {set y [expr {$r + 1}]} {$y < 25} {incr y} {
        set ch [cellAt $y $c]
        if {$ch != 32 && $ch != 93} { break }
        cell $y $c 93 12
    }
}

proc drawLamps {} {
    global lampS lampE
    for {set i $lampS} {$i < $lampE} {incr i 2} {
        drawLamp [expr {$i / 2}]
    }
}

# The gate at the right of the last street, closed until each lamp is lit.
proc drawGate {} {
    global scene last lampsLit lampsAll
    if {$scene != $last} { return }
    for {set y 18} {$y < 22} {incr y} {
        cell $y 37 [expr {$lampsLit == $lampsAll ? 32 : 102}] 8
    }
}

# The first and the end index of each kind of part of street s, and the
# swing of its boats.
proc parts {s} {
    global blkAt flrAt crmAt boatAt lampAt sprAt boat
    global blkS blkE flrS flrE crmS crmE crmK boatS boatE lampS lampE sprS sprE nboat
    global bph bstep boff sin64
    set n [expr {$s + 1}]
    set blkS [lindex $blkAt $s]
    set blkE [lindex $blkAt $n]
    set flrS [lindex $flrAt $s]
    set flrE [lindex $flrAt $n]
    set crmS [lindex $crmAt $s]
    set crmE [lindex $crmAt $n]
    set crmK [expr {$crmS / 3}]
    set boatS [lindex $boatAt $s]
    set boatE [lindex $boatAt $n]
    set lampS [lindex $lampAt $s]
    set lampE [lindex $lampAt $n]
    set sprS [lindex $sprAt $s]
    set sprE [lindex $sprAt $n]
    set k 0
    for {set i $boatS} {$i < $boatE} {incr i 5} {
        set bph($k) 0
        set bstep($k) [expr {16384 / [lindex $boat [expr {$i + 4}]]}]
        set dx [expr {[lindex $boat [expr {$i + 3}]] / 8}]
        for {set j 0} {$j < 64} {incr j} {
            set boff([expr {64 * $k + $j}]) [expr {$dx * $sin64($j) / 8}]
        }
        hull $k [expr {([lindex $boat [expr {$i + 2}]] - [lindex $boat $i]) / 32}]
        incr k
    }
    set nboat $k
}

proc drawStreet {} {
    global scene nboat
    parts $scene
    clearRows 3 24
    drawWater $scene
    drawBlocks
    drawLedges $scene
    drawSprings
    drawLamps
    drawGate
    poke 53269 [expr {$nboat == 0 ? 3 : ($nboat == 1 ? 7 : 15)}]
    hud
}

# ---- The bar at the top ----

proc hud {} {
    global level scene bar stage
    clearRows 0 2
    at 0 0 1
    puts -nonewline "Level [expr {$level + 1}] "
    at 0 8 7
    levelName $level
    at 1 0 15
    streetName $scene
    showScore
    showLamps
    set bar -1
    set stage -1
    night
}

proc showScore {} {
    global score
    at 0 29 1
    puts -nonewline "Score $score"
}

proc showLamps {} {
    global lampsLit lampsAll
    at 1 14 7
    puts -nonewline "Lamps $lampsLit/$lampsAll "
}

# The light that is left as a bar of 15 cells, and the colors of the sky.
proc night {} {
    global dark bar stage skyCol edgeCol
    set n [expr {(6000 - $dark) / 400}]
    if {$n != $bar} {
        set bar $n
        for {set c 0} {$c < 15} {incr c} {
            cell 1 [expr {25 + $c}] [expr {$c < $n ? 160 : 46}] [expr {$c < $n ? 7 : 11}]
        }
    }
    set q [expr {min(3, $dark / 1500)}]
    if {$q != $stage} {
        set stage $q
        poke 53281 [lindex $skyCol $q]
        poke 53280 [lindex $edgeCol $q]
    }
}

# The message of row 2: 0 clears it, 1 the gate, 2 the water.
proc say {m} {
    global msgT
    clearRows 2 2
    set msgT 150
    if {$m == 1} {
        at 2 2 7
        puts -nonewline "The gate is open. Walk to the right."
    } elseif {$m == 2} {
        at 2 6 1
        puts -nonewline "The water put out the flame."
    }
}

# ---- Sound ----

proc sfxJump {} {
    global sfxT
    sid wave 1 triangle
    sid adsr 1 0 6 0 4
    sid freq 1 400
    sid gate 1 1
    set sfxT 6
}

proc sfxLight {} {
    global chimeT
    sid wave 2 pulse
    sid pulse 2 2048
    sid adsr 2 0 9 0 9
    sid freq 2 1568
    sid gate 2 1
    set chimeT 10
}

proc sfxHurt {} {
    global sfxT
    sid wave 1 noise
    sid adsr 1 0 9 0 9
    sid freq 1 1000
    sid gate 1 1
    set sfxT 12
}

proc soundTick {} {
    global sfxT chimeT
    if {$sfxT > 0} {
        incr sfxT -1
        if {$sfxT == 0} { sid gate 1 0 }
    }
    if {$chimeT > 0} {
        incr chimeT -1
        if {$chimeT == 5} { sid freq 2 2093 }
        if {$chimeT == 0} { sid gate 2 0 }
    }
}

proc tune {up} {
    sid wave 3 pulse
    sid pulse 3 1024
    sid adsr 3 0 8 4 6
    if {$up} {
        sid note 3 c5 120
        sid note 3 e5 120
        sid note 3 g5 120
        sid note 3 c6 300
    } else {
        sid note 3 g4 200
        sid note 3 e4 200
        sid note 3 c4 400
    }
}

# ---- The input ----

# The joystick in port 2 (active low: 1 up, 4 left, 8 right, 16 fire),
# or the key in $C5: A is 10, D is 18, W is 9, Space is 60. The test
# input runs to the right and jumps when the hero is slow, as at a wall.
proc readInput {} {
    global inL inR inJ tst demo vx
    if {$tst || $demo} {
        set inL 0
        set inR 1
        set inJ [expr {$vx < 32}]
        return
    }
    set j [peek 56320]
    set k [peek 197]
    set inL [expr {($j & 4) == 0 || $k == 10}]
    set inR [expr {($j & 8) == 0 || $k == 18}]
    set inJ [expr {($j & 17) != 17 || $k == 9 || $k == 60}]
}

# Waits for a press and a release of fire or Space.
proc waitFire {} {
    global tst demo
    if {$tst} { return }
    if {$demo} {
        set t [expr {[peek 162] + 120}]
        while {[peek 162] != ($t & 255)} {}
        return
    }
    while {([peek 56320] & 16) != 0 && [peek 197] != 60} {}
    while {([peek 56320] & 16) == 0 || [peek 197] == 60} {}
}

# Waits for the next tick of the clock of the KERNAL.
proc waitFrame {} {
    global tst clock
    if {$tst} { return }
    while {[peek 162] == $clock} {}
    set clock [peek 162]
}

# ---- The physics: one frame, as step of core/play.tcl ----

proc enter {s x} {
    global scene hx ride
    set scene $s
    set hx $x
    set ride -1
    drawStreet
}

proc hurt {} {
    global hx hy vx vy dark spawnS scene tst
    sfxHurt
    set dark [expr {min(6000, $dark + 300)}]
    if {$tst} { puts "water" }
    if {$scene != $spawnS} { enter $spawnS 427 }
    set hx 427
    set hy 3200
    set vx 0
    set vy 0
    say 2
}

# One frame: 0 goes on, 1 is the gate, 2 is the night.
proc step {} {
    global hx hy vx vy ground coyote buffer ride rideX spawnS
    global scene first last dark frames inL inR inJ jumpHeld
    global blk blkS blkE flr flrS flrE crm crmS crmE crmK crumb
    global boat boatS boatE bph bstep boatX boff nboat
    global spr sprS sprE lamp lampS lampE lit lampsLit lampsAll score tst
    incr frames
    incr dark
    if {$dark >= 6000} { return 2 }
    # The jump key: a press fills the buffer, a release cuts the jump.
    if {$inJ && !$jumpHeld} { set buffer 7 }
    if {!$inJ && $jumpHeld && $vy < -43} { set vy [expr {$vy * 9 / 20}] }
    set jumpHeld $inJ
    # Run: speed up on a press, slow down on a release, less in the air.
    if {$inR != $inL} {
        set acc [expr {$ground ? 10 : 6}]
        if {$inR} {
            set vx [expr {min(58, $vx + $acc)}]
        } else {
            set vx [expr {max(-58, $vx - $acc)}]
        }
    } else {
        set f [expr {$ground ? 9 : 3}]
        if {$vx > $f} {
            set vx [expr {$vx - $f}]
        } elseif {$vx < -$f} {
            set vx [expr {$vx + $f}]
        } else {
            set vx 0
        }
    }
    if {$buffer > 0} { incr buffer -1 }
    if {$ground} { set coyote 6 } elseif {$coyote > 0} { incr coyote -1 }
    if {$buffer > 0 && $coyote > 0} {
        set vy -134
        set buffer 0
        set coyote 0
        set ground 0
        set ride -1
        sfxJump
    }
    set vy [expr {min(128, $vy + ($vy < 0 && $jumpHeld ? 6 : 9))}]
    # The boats swing; a hero on a boat moves with it.
    set k 0
    for {set i $boatS} {$i < $boatE} {incr i 5} {
        set bph($k) [expr {($bph($k) + $bstep($k)) & 16383}]
        set boatX($k) [expr {[lindex $boat $i] + $boff([expr {64 * $k + $bph($k) / 256}])}]
        incr k
    }
    if {$ride >= 0} {
        set x0 $boatX($ride)
        set hx [expr {$hx + $x0 - $rideX}]
        set rideX $x0
    }
    set hx [expr {$hx + $vx}]
    # The sides of the blocks.
    set feet [expr {$hy + 149}]
    for {set i $blkS} {$i < $blkE} {incr i 3} {
        if {$feet > [lindex $blk [expr {$i + 1}]] + 43} {
            set x0 [lindex $blk $i]
            set x1 [lindex $blk [expr {$i + 2}]]
            if {$hx + 107 > $x0 && $hx - 107 < $x1} {
                set hx [expr {$vx > 0 ? $x0 - 107 : $x1 + 107}]
                set vx 0
            }
        }
    }
    # The floors: the tops of the blocks, the ledges, the boards, and
    # the boats. A floor stops a fall when the feet cross its top.
    set ofeet $feet
    set hy [expr {$hy + $vy}]
    set feet [expr {$hy + 149}]
    set ground 0
    if {$vy >= 0} {
        for {set i $flrS} {$i < $flrE} {incr i 4} {
            set y [lindex $flr [expr {$i + 1}]]
            if {$ofeet <= $y + 21 && $feet >= $y} {
                set c [lindex $flr [expr {$i + 3}]]
                if {$hx + 85 > [lindex $flr $i] && $hx - 85 < [lindex $flr [expr {$i + 2}]] && ($c < 0 || $crumb($c) < 40)} {
                    set hy [expr {$y - 149}]
                    set vy 0
                    set ground 1
                    set ride -1
                    if {$c >= 0 && $crumb($c) == 0} { set crumb($c) 1 }
                    break
                }
            }
        }
        set k 0
        for {set i $boatS} {$i < $boatE && !$ground} {incr i 5} {
            set y [lindex $boat [expr {$i + 1}]]
            if {$ofeet <= $y + 21 && $feet >= $y} {
                set x0 $boatX($k)
                if {$hx + 85 > $x0 && $hx - 85 < $x0 + [lindex $boat [expr {$i + 2}]] - [lindex $boat $i]} {
                    set hy [expr {$y - 149}]
                    set vy 0
                    set ground 1
                    set ride $k
                    set rideX $x0
                }
            }
            incr k
        }
    }
    # The boards break 40 frames after a step, and come back after 220.
    set k $crmK
    for {set i $crmS} {$i < $crmE} {incr i 3} {
        if {$crumb($k) > 0} {
            set t [expr {$crumb($k) + 1}]
            set crumb($k) $t
            if {$t == 40} { drawLedge [lindex $crm $i] [lindex $crm [expr {$i + 1}]] [lindex $crm [expr {$i + 2}]] 32 1 }
            if {$t > 220} {
                set crumb($k) 0
                drawLedge [lindex $crm $i] [lindex $crm [expr {$i + 1}]] [lindex $crm [expr {$i + 2}]] 99 8
            }
        }
        incr k
    }
    # A spring sends you high.
    if {$ground} {
        for {set i $sprS} {$i < $sprE} {incr i 2} {
            if {abs($hx - [lindex $spr $i]) < 213 && abs($hy + 149 - [lindex $spr [expr {$i + 1}]]) < 64} {
                set vy -205
                set ground 0
                sfxJump
            }
        }
    }
    # The lamps.
    for {set i $lampS} {$i < $lampE} {incr i 2} {
        set k [expr {$i / 2}]
        if {!$lit($k) && abs($hx - [lindex $lamp $i]) < 235 && abs($hy - 85 - [lindex $lamp [expr {$i + 1}]]) < 469} {
            set lit($k) 1
            incr lampsLit
            incr score 10
            set dark [expr {max(0, $dark - 1320)}]
            drawLamp $k
            showLamps
            showScore
            sfxLight
            if {$tst} { puts "lamp $lampsLit of $lampsAll" }
            if {$lampsLit == $lampsAll} {
                drawGate
                say 1
            }
        }
    }
    # The edges of a street.
    if {$hx > 9984} {
        if {$scene < $last} {
            set spawnS [expr {$scene + 1}]
            enter $spawnS 171
            if {$tst} { puts "street $scene" }
        } elseif {$lampsLit == $lampsAll} {
            return 1
        } else {
            set hx 9984
        }
    }
    if {$scene == $last && $lampsLit < $lampsAll && $hx > 9301} {
        set hx 9301
        set vx 0
    }
    if {$hx < 107} {
        if {$scene > $first} {
            enter [expr {$scene - 1}] 9856
        } else {
            set hx 107
        }
    }
    if {$hy > 5163} { hurt }
    return 0
}

# Moves the sprites to the hero and the boats. The x of a sprite has 9
# bits: the high bits go to $D010.
proc show {} {
    global hx hy boatX boat boatS nboat frames
    set x [expr {$hx / 32 + 12}]
    set y [expr {($hy + 149) / 32 + 74}]
    poke 53248 [expr {$x & 255}]
    poke 53249 $y
    poke 53250 [expr {$x & 255}]
    poke 53251 $y
    set m [expr {$x > 255 ? 3 : 0}]
    if {$nboat > 0} {
        set x [expr {$boatX(0) / 32 + 24}]
        poke 53252 [expr {$x & 255}]
        poke 53253 [expr {[lindex $boat [expr {$boatS + 1}]] / 32 + 94}]
        if {$x > 255} { set m [expr {$m | 4}] }
    }
    if {$nboat > 1} {
        set x [expr {$boatX(1) / 32 + 24}]
        poke 53254 [expr {$x & 255}]
        poke 53255 [expr {[lindex $boat [expr {$boatS + 6}]] / 32 + 94}]
        if {$x > 255} { set m [expr {$m | 8}] }
    }
    poke 53264 $m
    poke 53288 [expr {$frames & 4 ? 8 : 7}]
}

# ---- A level ----

# Plays level n: 1 when its gate is reached, 0 when the night falls.
proc play {n} {
    global level first last scene spawnS hx hy vx vy ground dark frames
    global lampsLit lampsAll lit msgT lvlAt lampAt tst tframe
    set level $n
    set first [lindex $lvlAt $n]
    set last [expr {[lindex $lvlAt [expr {$n + 1}]] - 1}]
    for {set i 0} {$i < 64} {incr i} { set lit($i) 0 }
    set lampsLit 0
    set lampsAll [expr {([lindex $lampAt [expr {$last + 1}]] - [lindex $lampAt $first]) / 2}]
    set dark 0
    set frames 0
    set spawnS $first
    set hy 3200
    set vx 0
    set vy 0
    set ground 0
    enter $first 512
    while {1} {
        waitFrame
        readInput
        set r [step]
        show
        if {($frames & 15) == 0} { night }
        soundTick
        if {$msgT > 0} {
            incr msgT -1
            if {$msgT == 0} { clearRows 2 2 }
        }
        if {$r == 1} { return 1 }
        if {$r == 2} { return 0 }
        if {$tst && $frames > $tframe} { return 0 }
    }
}

# ---- The title and the end ----

proc title {} {
    poke 53281 0
    poke 53280 0
    clearRows 0 24
    at 6 14 7
    puts -nonewline "LAMPLIGHTER"
    at 9 2 15
    puts -nonewline "Night falls on a hill town, and you"
    at 10 2 15
    puts -nonewline "carry the last flame. Light each lamp"
    at 11 2 15
    puts -nonewline "of a street before the night comes."
    at 14 2 14
    puts -nonewline "Joystick in port 2: walk and jump."
    at 15 2 14
    puts -nonewline "Keys: A and D walk, W or Space jump."
    at 18 10 1
    puts -nonewline "Press fire to start"
    at 24 2 11
    puts -nonewline "Lamplighter (C) 2026 Jeremy Collins"
    for {set c 8} {$c < 32} {incr c} { cell 21 $c 160 9 }
    poke 53248 172
    poke 53249 198
    poke 53250 172
    poke 53251 198
    poke 53264 0
    poke 53269 3
    waitFire
}

proc message {col color} {
    clearRows 2 2
    at 2 $col $color
}

# ---- The start ----

for {set i 0} {$i < 64} {incr i} { set sin64($i) [lindex $sinTable $i] }
spritesOn
set going 1
while {$going} {
    title
    set score 0
    set n $start
    while {$n < [llength $lvlAt] - 1} {
        if {[play $n]} {
            set bonus [expr {(6000 - $dark) / 60}]
            incr score $bonus
            showScore
            message 4 7
            puts -nonewline "The street is lit. Bonus $bonus"
            if {$tst} { puts "\nlevel [expr {$n + 1}] lit, score $score" }
            tune 1
            incr n
        } else {
            message 2 12
            puts -nonewline "Night fell. Press fire to try again."
            if {$tst} {
                puts "\nnight fell at level [expr {$n + 1}], score $score"
                break
            }
            tune 0
        }
        waitFire
    }
    if {$n == [llength $lvlAt] - 1} {
        message 6 7
        puts -nonewline "The town is lit. Score $score"
        if {$tst} { puts "\nthe town is lit, score $score" }
        tune 1
    }
    if {$tst} { set going 0 } else { waitFire }
}
