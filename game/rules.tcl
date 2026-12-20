# The rules of Lamplighter for the 6502 ports (c64/ and nes/), in the
# 6502 subset of ztcl. The build of each port reads this file and puts
# it in the script of the port at the line of the mark of the rules.
#
# The rules: the run and the jump of the hero, the blocks, the floors,
# the boats, the boards that break, the springs, the lamps and the
# night, the water, and the edges of a street and of a level.
#
# The rules talk to the machine only through these procs of the port,
# which come before this file in the script:
#
#   input          the keys and the stick as a mask: 1 right, 2 left,
#                  4 jump
#   enter s x d    show street s, the hero at x; d is 1 or -1 for a
#                  slide from the side, 0 for a new start
#   boatOfs k      the swing of boat k now, in units of the street
#   crumbDraw i k on   show board k (offset i in Lcrm) broken (on 0)
#                  or back (on 1)
#   lampShow k     show lamp k lit: the score, the light, the sound
#   hurtShow       show a fall in the water
#   sfxJump sfxHurt    the sounds of a jump and of a fall
#
# The port keeps the screen, the sound, the input, the interrupts, and
# the memory. A position is in 1/32 of a pixel of the C64 screen on
# both ports, and the data of the levels has the same tables (Lblk,
# Lflr, Lcrm, Lboat, Lspr, Llamp).
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The input of a frame: inR, inL, and inJ from the mask of the port.
# The test input runs right and jumps when the hero is slow.
proc readInput {} {
    global inL inR inJ tst vx
    if {$tst} {
        set m [expr {$vx < 32 ? 5 : 1}]
    } else {
        set m [input]
    }
    set inR [expr {$m & 1}]
    set inL [expr {($m >> 1) & 1}]
    set inJ [expr {$m >> 2}]
}

# A fall in the water: the night comes closer, and the hero goes back
# to the start of the street of the last spawn.
proc hurt {} {
    global hx hy vx vy dark spawnS scene tst
    sfxHurt
    set dark [expr {min(6000, $dark + 300)}]
    if {$tst} { puts "water" }
    if {$scene != $spawnS} { enter $spawnS 427 0 }
    set hx 427
    set hy 3200
    set vx 0
    set vy 0
    hurtShow
}

# One frame of play, as step of core/play.tcl. It gives 0, 1 at the end
# of the level, or 2 when the night falls.
proc step {} {
    global hx hy vx vy ground coyote buffer ride rideX spawnS
    global scene first last dark frames inL inR inJ jumpHeld
    global blkS blkE flrS flrE crmS crmE crmK crumb
    global boatS boatE bph bstep boatX nboat
    global sprS sprE lampS lampE lit lampsLit lampsAll tst onF lampI
    global acc c f feet fn i k ofeet t x0 x1 y jobs
    incr frames
    # The night: 6000 steps, as in the main game.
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
    for {set i $boatS} {$i < $boatE} {incr i 10} {
        set bph($k) [expr {($bph($k) + $bstep($k)) & 16383}]
        set boatX($k) [expr {[peekw [expr {@Lboat@ + $i}]] + [boatOfs $k]}]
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
    for {set i $blkS} {$i < $blkE} {incr i 6} {
        if {$feet > [peekw [expr {@Lblk@ + $i + 2}]] + 43} {
            set x0 [peekw [expr {@Lblk@ + $i}]]
            set x1 [peekw [expr {@Lblk@ + $i + 4}]]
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
        # The test starts at the floor of the last frame, so a walk on
        # a floor needs one test.
        set i $onF
        set fn [expr {($flrE - $flrS) / 8}]
        while {$fn > 0} {
            set y [peekw [expr {@Lflr@ + $i + 2}]]
            if {$ofeet <= $y + 21 && $feet >= $y} {
                set c [peekw [expr {@Lflr@ + $i + 6}]]
                if {$hx + 85 > [peekw [expr {@Lflr@ + $i}]] && $hx - 85 < [peekw [expr {@Lflr@ + $i + 4}]] && ($c < 0 || $crumb($c) < 40)} {
                    set hy [expr {$y - 149}]
                    set vy 0
                    set ground 1
                    set ride -1
                    set onF $i
                    if {$c >= 0 && $crumb($c) == 0} { set crumb($c) 1 }
                    break
                }
            }
            incr i 8
            if {$i >= $flrE} { set i $flrS }
            incr fn -1
        }
        set k 0
        for {set i $boatS} {$i < $boatE && !$ground} {incr i 10} {
            set y [peekw [expr {@Lboat@ + $i + 2}]]
            if {$ofeet <= $y + 21 && $feet >= $y} {
                set x0 $boatX($k)
                if {$hx + 85 > $x0 && $hx - 85 < $x0 + [peekw [expr {@Lboat@ + $i + 4}]] - [peekw [expr {@Lboat@ + $i}]]} {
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
    for {set i $crmS} {$i < $crmE} {incr i 6} {
        if {$crumb($k) > 0} {
            set t [expr {$crumb($k) + 1}]
            set crumb($k) $t
            if {$t == 40} { crumbDraw $i $k 0 }
            if {$t > 220} {
                set crumb($k) 0
                crumbDraw $i $k 1
            }
        }
        incr k
    }
    # A spring sends you high.
    if {$ground} {
        for {set i $sprS} {$i < $sprE} {incr i 4} {
            if {abs($hx - [peekw [expr {@Lspr@ + $i}]]) < 213 && abs($hy + 149 - [peekw [expr {@Lspr@ + $i + 2}]]) < 64} {
                set vy -205
                set ground 0
                sfxJump
            }
        }
    }
    # The lamps: one lamp of the street in each frame. The hero is near
    # a lamp for more frames than the street has lamps. A port with work
    # of a lamp still to do sets jobs.
    if {$lampE > $lampS && $jobs == 0} {
        incr lampI 4
        if {$lampI >= $lampE} { set lampI $lampS }
        set i $lampI
        set k [expr {$i / 4}]
        if {!$lit($k) && abs($hx - [peekw [expr {@Llamp@ + $i}]]) < 235 && abs($hy - 85 - [peekw [expr {@Llamp@ + $i + 2}]]) < 469} {
            set lit($k) 1
            incr lampsLit
            set dark [expr {max(0, $dark - 1320)}]
            lampShow $k
            if {$tst} { puts "lamp $lampsLit of $lampsAll" }
        }
    }
    # The edges of a street.
    if {$hx > 9984} {
        if {$scene < $last} {
            set spawnS [expr {$scene + 1}]
            enter $spawnS 171 1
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
            enter [expr {$scene - 1}] 9856 -1
        } else {
            set hx 107
        }
    }
    if {$hy > 5163} { hurt }
    return 0
}
