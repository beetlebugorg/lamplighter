# Lamplighter for the NES: the rules of the hand levels in the 6502
# subset of ztcl, for the NES board of ztcl::c64. nes/build.tcl puts the
# tables of the levels, the streets, the text, and the tune in front of
# this file, and compiles the two to a .nes file. The code runs on the
# 2A03 of the NES with no interpreter.
#
# The physics are the physics of the C64 version, in the same units: a
# position is in 1/32 of a pixel of the C64 screen, 64/3 units for a
# pixel of the main game. The NES screen shows a street at 13/16 of the
# C64 width, so a street fills the 256 pixels, and at the C64 height,
# from line 69. A street is one screen: at its edge the screen slides to
# the next street with the hardware scroll, one column of tiles in each
# frame, and the bar at the top stays still with a split at the hit of
# sprite 0.
#
# The PPU takes writes only in the vblank. The game puts its writes in
# the update list at $0300; the handler of the NMI (ztcl, nes.zig)
# copies the list to the PPU at the start of the next vblank, then the
# shadow OAM at $0200, the scroll, and the pads. The zero page bytes of
# the handler: $00 the frame count, $01 the flag of a ready list, $02
# the pad, $04 the shadow of $2000, $05 the shadow of $2001, $06 the
# scroll x, $08 the split.
#
# The game runs at the 60 frames a second of NTSC. Each frame waits for
# the NMI, writes 1 to $401D, does its work, and writes 0 to $401D: the
# simulator of ztcl counts the cycles from the vblank to that write, and
# the hardware ignores it. With tst set to 1 the input comes from a
# fixed pattern and the game prints each event (nes/build.tcl -check).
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
set face 0

# The level, the street, and the parts of the street: the start and the
# end of each in its table, in bytes.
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
set crmK 0
set boatS 0
set boatE 0
set lampS 0
set lampE 0
set sprS 0
set sprE 0
set nboat 0
set onF 0
set lampI 0

# The night, the lamps, and the score.
set dark 0
set frames 0
set lampsLit 0
set lampsAll 0
set score 0
set stage 0
set bar -1

# The input.
set jumpHeld 0
set inL 0
set inR 0
set inJ 0
set pad 0

# The screen: the nametable of the street (0 or 1), the end of the
# update list, the slide, the queue of patches, and the light that
# spreads.
set nt 0
set bl 0
set slide 0
set sdir 0
set scol 0
set pqN 0
set glowA 0
set glowN 0
set flick 0
set msgT 0
set sparkT 0
set sparkX 0
set sparkY 0

# Sound: the effects on pulse 1, the chime, and the tune.
set sfxT 0
set chimeT 0
set mT 0
set mI 0
set mV 0
set bT 0
set bI 0
set tuneOn 0

# Scratch.
set acc 0
set c 0
set f 0
set feet 0
set fn 0
set i 0
set k 0
set ofeet 0
set t 0
set x0 0
set x1 0
set y 0
set x 0
set a 0
set n 0

ztcl::board::array lit 32
ztcl::board::array crumb 8
ztcl::board::array bph 2
ztcl::board::array bstep 2
ztcl::board::array bdx 2
ztcl::board::array boatX 2
ztcl::board::array bw 2
ztcl::board::array by 2
ztcl::board::array attr 64
ztcl::board::array pq 8
ztcl::board::array dg 5
set msgP -1

# ---- The update list ----

# Starts an entry of n bytes at the PPU address a.
proc lput {a n} {
    global bl
    poke [expr {768 + $bl}] [expr {$a >> 8}]
    poke [expr {769 + $bl}] $a
    poke [expr {770 + $bl}] $n
    incr bl 3
}

proc lbyte {v} {
    global bl
    poke [expr {768 + $bl}] $v
    incr bl
}

# Waits for the next frame. The list goes to the PPU in the vblank.
proc waitFrame {} {
    global bl
    if {$bl > 0} {
        poke [expr {768 + $bl}] 255
        poke 1 1
    }
    poke 0x401d 0
    set f [peek 0]
    while {[peek 0] == $f} {}
    poke 0x401d 1
    set bl 0
}

proc waitFrames {n} {
    for {set j 0} {$j < $n} {incr j} { waitFrame }
}

# The base of the nametable of the street on the screen.
proc ntBase {} {
    global nt
    return [expr {8192 + 1024 * $nt}]
}

# ---- The palettes and the fades ----

# The palette of a stage, darker by d steps of 16 (0 to 4).
proc palette {q d} {
    global bl
    lput 16128 32
    copy [expr {768 + $bl}] [expr {@pal@ + 32 * $q}] 32
    if {$d > 0} {
        for {set j 0} {$j < 32} {incr j} {
            set v [expr {[peek [expr {768 + $bl + $j}]] - 16 * $d}]
            poke [expr {768 + $bl + $j}] [expr {$v < 0 ? 15 : $v}]
        }
    }
    incr bl 32
}

proc fadeOut {} {
    global stage
    for {set d 1} {$d <= 4} {incr d} {
        palette $stage $d
        waitFrames 3
    }
}

proc fadeIn {} {
    global stage
    for {set d 3} {$d >= 0} {incr d -1} {
        palette $stage $d
        waitFrames 3
    }
}

# Turns the picture off, or on with the sprites of 8 by 16.
proc screen {on} {
    poke 5 [expr {$on ? 30 : 0}]
    waitFrame
}

# ---- The bar at the top ----

# The text of entry n of a table of texts, at row r, column col, on
# both nametables: a length and the tiles.
# Text tbl in row r from column col, then blanks to column 22: one write
# of each nametable clears the old text too. The score starts at column
# 25.
proc textPad {tbl r col} {
    global bl
    set a [peekw $tbl]
    set n [peek $a]
    set w [expr {23 - $col}]
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8192 + 1024 * $j + 32 * $r + $col}] $w
        copy [expr {768 + $bl}] [expr {$a + 1}] $n
        fill [expr {768 + $bl + $n}] [expr {$w - $n}] 1
        incr bl $w
    }
}

proc text {tbl r col} {
    global bl
    set a [peekw $tbl]
    set n [peek $a]
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8192 + 1024 * $j + 32 * $r + $col}] $n
        copy [expr {768 + $bl}] [expr {$a + 1}] $n
        incr bl $n
    }
}

# Blanks n cells of row r from col on both nametables.
proc blankRow {r col n} {
    global bl
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8192 + 1024 * $j + 32 * $r + $col}] $n
        fill [expr {768 + $bl}] $n 1
        incr bl $n
    }
}

# The score in 5 digits at row 2, column 25.
# The digits of the score, from the score: 10 divides, so only at the
# start and at the end of a level.
proc digits {} {
    global score dg
    set v $score
    for {set j 4} {$j >= 0} {incr j -1} {
        set dg($j) [expr {@dig0@ + $v % 10}]
        set v [expr {$v / 10}]
    }
}

# 10 more points: the digit of the tens goes up, with the carry.
proc addTen {} {
    global score dg
    incr score 10
    set j 3
    incr dg(3)
    while {$j > 0 && $dg($j) > @dig0@ + 9} {
        set dg($j) @dig0@
        incr j -1
        incr dg($j)
    }
}

proc showScore {} {
    global dg
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8281 + 1024 * $j}] 5
        for {set q 0} {$q < 5} {incr q} { lbyte $dg($q) }
    }
}

# The lamps: "LAMPS N/M" at row 3, column 2.
proc showLamps {} {
    global lampsLit lampsAll
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8296 + 1024 * $j}] 3
        lbyte [expr {@dig0@ + $lampsLit}]
        lbyte @slash@
        lbyte [expr {@dig0@ + $lampsAll}]
    }
}

# The bar of the light: 16 cells from row 3, column 14, 128 pixels.
proc nightBar {} {
    global dark bar
    set p [expr {(6000 - $dark) / 47}]
    if {$p == $bar} { return }
    set bar $p
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {8302 + 1024 * $j}] 16
        for {set q 0} {$q < 16} {incr q} {
            set v [expr {$p - 8 * $q}]
            lbyte [expr {@bar0@ + ($v < 0 ? 0 : ($v > 8 ? 8 : $v))}]
        }
    }
}

# The whole bar: the name of the level, the score, the lamps, and the
# light.
proc hud {} {
    global level bl
    # The attributes of the bar: palette 1, gold on black.
    for {set j 0} {$j < 2} {incr j} {
        lput [expr {9152 + 1024 * $j}] 8
        fill [expr {768 + $bl}] 8 85
        incr bl 8
    }
    blankRow 0 0 32
    waitFrame
    blankRow 1 0 32
    waitFrame
    blankRow 2 0 32
    waitFrame
    blankRow 3 0 32
    waitFrame
    text [expr {@names@ + 2 * $level}] 2 2
    showScore
    waitFrame
    text @lampsText@ 3 2
    showLamps
    waitFrame
    nightBar
    waitFrame
}

# A message in row 2 for 3 seconds, then the name of the level again.
# It waits for a frame with room in the list.
proc say {m} {
    global msgP
    set msgP $m
}

proc sayNow {m} {
    global msgT
    waitFrame
    textPad [expr {@msgs@ + 2 * $m}] 2 2
    set msgT 180
    waitFrame
}

# ---- The streets ----

# The parts of street s: the range of each in its table.
proc parts {s} {
    global blkS blkE flrS flrE crmS crmE crmK boatS boatE lampS lampE sprS sprE nboat
    global bph bstep bdx bw by onF lampI
    set blkS [peekw [expr {@blkAt@ + 2 * $s}]]
    set blkE [peekw [expr {@blkAt@ + 2 * $s + 2}]]
    set flrS [peekw [expr {@flrAt@ + 2 * $s}]]
    set flrE [peekw [expr {@flrAt@ + 2 * $s + 2}]]
    set crmS [peekw [expr {@crmAt@ + 2 * $s}]]
    set crmE [peekw [expr {@crmAt@ + 2 * $s + 2}]]
    set crmK [expr {$crmS / 6}]
    set boatS [peekw [expr {@boatAt@ + 2 * $s}]]
    set boatE [peekw [expr {@boatAt@ + 2 * $s + 2}]]
    set lampS [peekw [expr {@lampAt@ + 2 * $s}]]
    set lampE [peekw [expr {@lampAt@ + 2 * $s + 2}]]
    set sprS [peekw [expr {@sprAt@ + 2 * $s}]]
    set sprE [peekw [expr {@sprAt@ + 2 * $s + 2}]]
    set onF $flrS
    set lampI $lampS
    set k 0
    for {set i $boatS} {$i < $boatE} {incr i 10} {
        set bph($k) 0
        set bstep($k) [expr {16384 / [peekw [expr {@Lboat@ + $i + 8}]]}]
        set bdx($k) [expr {[peekw [expr {@Lboat@ + $i + 6}]] / 8}]
        set bw($k) [peek [expr {@hullW@ + $i / 10}]]
        set by($k) [expr {[peekw [expr {@Lboat@ + $i + 2}]] / 32 + 68}]
        incr k
    }
    set nboat $k
}

# Column c of street s into nametable m, through the update list, and
# 2 rows of the attributes of its area of 32 pixels: the 4 columns of
# an area write rows 1 and 2, 3 and 4, 5 and 6, and 7. A street is 16
# columns of 13 metatiles of 2 by 2 tiles, then its attributes, in bank
# 1 of the PRG ROM.
proc column {s c m} {
    global bl attr
    set r [peekw [expr {@stRec@ + 2 * $s}]]
    set a [expr {$r + 2 + 13 * ($c >> 1)}]
    set d [farpeekw 1 $r]
    set n [farpeek 1 $d]
    set t [expr {$d + 1 + ($c & 1) * $n}]
    set u [expr {$t + 2 * $n}]
    lput [expr {8320 + 1024 * $m + $c}] 154
    set p [expr {768 + $bl}]
    for {set j 0} {$j < 13} {incr j} {
        set k [farpeek 1 [expr {$a + $j}]]
        poke $p [farpeek 1 [expr {$t + $k}]]
        poke [expr {$p + 1}] [farpeek 1 [expr {$u + $k}]]
        incr p 2
    }
    incr bl 26
    set q [expr {$c >> 2}]
    set j [expr {2 * ($c & 3) + 1}]
    set e [expr {$j == 7 ? 8 : $j + 2}]
    while {$j < $e} {
        set i [expr {8 * $j + $q}]
        set v [farpeek 1 [expr {$r + 210 + $i}]]
        set attr($i) $v
        lput [expr {9152 + 1024 * $m + $i}] 1
        lbyte $v
        incr j
    }
}

# A patch: n changes of tiles of the street on the screen, each an
# offset in the nametable and a tile.
proc patch {p} {
    set n [peek $p]
    set b [ntBase]
    for {set j 0} {$j < $n} {incr j} {
        set a [expr {$p + 1 + 3 * $j}]
        lput [expr {$b + [peekw $a]}] 1
        lbyte [peek [expr {$a + 2}]]
    }
}

proc queue {p} {
    global pq pqN
    if {$pqN < 8} {
        set pq($pqN) $p
        incr pqN
    }
}

# The light of lamp k on the attributes: entry j of its list.
proc lightArea {k j} {
    global attr
    set e [peek [expr {[peekw [expr {@lampLight@ + 2 * $k}]] + 1 + $j}]]
    set at [expr {$e >> 2}]
    set attr($at) [expr {$attr($at) | (3 << (2 * ($e & 3)))}]
    lput [expr {[ntBase] + 960 + $at}] 1
    lbyte $attr($at)
}

# The light of a lamp of a street that was lit before: all at once.
proc lightAll {k} {
    set n [peek [peekw [expr {@lampLight@ + 2 * $k}]]]
    for {set j 0} {$j < $n} {incr j} { lightArea $k $j }
}

# The patches of the lamps, the boards, and the gate of the street on
# the screen, after a slide or a draw.
proc restore {} {
    global lampS lampE lit crmS crmE crmK crumb scene last lampsLit lampsAll level
    for {set i $lampS} {$i < $lampE} {incr i 4} {
        set k [expr {$i / 4}]
        if {$lit($k)} {
            patch [peekw [expr {@lampPatch@ + 2 * $k}]]
            lightAll $k
            waitFrame
        }
    }
    set k $crmK
    for {set i $crmS} {$i < $crmE} {incr i 6} {
        if {$crumb($k) >= 40} {
            patch [peekw [expr {@crmBreak@ + 2 * $k}]]
            waitFrame
        }
        incr k
    }
    if {$scene == $last && $lampsLit == $lampsAll} { queue [peekw [expr {@gateOpen@ + 2 * $level}]] }
}

# Draws street s on the nametable of the screen, with the picture off.
proc drawStreet {s} {
    global nt
    for {set c 0} {$c < 32} {incr c} {
        column $s $c $nt
        waitFrame
    }
}

# Enters street s at x: the street slides in from the side of dir (1:
# from the right, -1: from the left).
proc enter {s x dir} {
    global scene hx ride slide sdir scol nt
    set scene $s
    set hx $x
    set ride -1
    parts $s
    fill 528 32 255
    set slide 32
    set sdir $dir
    set scol 0
    poke 8 1
}

# One frame of a slide: a column of the next street into the other
# nametable, and the scroll 8 pixels on. At the end the other nametable
# is the screen, and the split ends.
proc slideStep {} {
    global slide sdir scol nt scene
    set m [expr {1 - $nt}]
    if {$sdir > 0} {
        column $scene $scol $m
        poke 6 [expr {8 * $scol}]
    } else {
        column $scene [expr {31 - $scol}] $m
        # The view starts 8 * scol pixels left of the old street.
        if {$scol == 0} {
            poke 6 0
        } else {
            poke 6 [expr {256 - 8 * $scol}]
            poke 4 [expr {160 + $m}]
        }
    }
    incr scol
    incr slide -1
    if {$slide == 0} {
        set nt $m
        poke 4 [expr {160 + $nt}]
        poke 6 0
        poke 8 0
        restore
    }
}

# ---- The sprites ----
#
# Slot 0 is the dot of the split, slots 1 and 2 the hero, 3 the flame on
# the pole, 4 to 11 the boats, and 12 to 15 the sparks of a new lamp.

proc hideSprites {} {
    fill 516 252 255
}

proc show {} {
    global hx hy vx ground frames face nboat boatX bw by flick sparkT sparkX sparkY
    set x [expr {($hx / 32) * 13 / 16}]
    set y [expr {($hy + 149) / 32 + 52}]
    set f 0
    if {$vx > 8} { set face 0 } elseif {$vx < -8} { set face 1 }
    if {($vx > 8 || $vx < -8) && $ground} {
        set f [expr {$frames & 4 ? 0 : 1 + (($frames >> 3) & 1)}]
    }
    if {!$ground} { set f 3 }
    set t [expr {1 + 4 * $f}]
    set x0 [expr {$x < 8 ? 0 : $x - 8}]
    poke 516 $y
    poke 520 $y
    poke 519 $x0
    poke 523 [expr {$x0 + 8}]
    if {$face == 0} {
        poke 517 $t
        poke 521 [expr {$t + 2}]
        poke 518 0
        poke 522 0
        poke 527 [expr {$x0 + 11}]
    } else {
        poke 517 [expr {$t + 2}]
        poke 521 $t
        poke 518 64
        poke 522 64
        poke 527 [expr {$x0 < 2 ? 0 : $x0 - 2}]
    }
    if {($frames & 3) == 0} {
        incr flick
        if {$flick > 2} { set flick 0 }
        poke 525 [expr {@flameTile@ + 2 * $flick}]
    }
    poke 524 [expr {$y - ($f == 3 ? 17 : 15)}]
    poke 526 1
    # The boats: a hull of bw sprites.
    set a 528
    for {set k 0} {$k < $nboat} {incr k} {
        set x [expr {($boatX($k) / 32) * 13 / 16}]
        set n $bw($k)
        for {set j 0} {$j < $n} {incr j} {
            poke $a $by($k)
            poke [expr {$a + 1}] [expr {@hullTile@ + ($j == 0 ? 0 : ($j == $n - 1 ? 4 : 2))}]
            poke [expr {$a + 2}] 2
            poke [expr {$a + 3}] [expr {$x + 8 * $j}]
            incr a 4
        }
    }
    # The sparks of a new lamp fly out for 16 frames.
    if {$sparkT > 0} {
        incr sparkT -1
        if {$sparkT == 0} {
            fill 560 16 255
        } else {
            set d [expr {16 - $sparkT}]
            set y [expr {$sparkY - 12 - $d}]
            set x [expr {$sparkX - 4 - $d}]
            for {set a 560} {$a < 576} {incr a 4} {
                poke $a $y
                poke [expr {$a + 1}] @sparkTile@
                poke [expr {$a + 2}] 1
                poke [expr {$a + 3}] $x
                if {$a == 564} {
                    set y [expr {$y + $d + $d / 2}]
                    set x [expr {$x - 4 * $d}]
                }
                set x [expr {$x + 2 * $d}]
            }
        }
    }
}

# ---- Sound ----

proc sfxJump {} {
    global sfxT
    poke 0x4000 0x86
    poke 0x4001 0xb9
    poke 0x4002 0x16
    poke 0x4003 0x09
    set sfxT 8
}

proc sfxLight {} {
    global chimeT
    poke 0x4000 0x47
    poke 0x4001 0x08
    poke 0x4002 70
    poke 0x4003 0x08
    set chimeT 10
}

proc sfxHurt {} {
    poke 0x400c 0x06
    poke 0x400e 0x0a
    poke 0x400f 0x08
}

proc soundTick {} {
    global chimeT
    if {$chimeT > 0} {
        incr chimeT -1
        if {$chimeT == 5} {
            poke 0x4002 52
            poke 0x4003 0x08
        }
    }
}

# The tune: a note of the melody is 3 bytes, the low and the high byte
# of its period (a high byte of 255 is a rest) and its frames. The
# melody fades a step every 8 frames.
proc tune {} {
    global mT mI mV bT bI tuneOn
    if {!$tuneOn} { return }
    incr mT -1
    if {$mT <= 0} {
        set a [expr {@melody@ + 3 * $mI}]
        set h [peek [expr {$a + 1}]]
        if {$h == 255} {
            set mV 0
        } else {
            set mV 7
            poke 0x4006 [peek $a]
            poke 0x4007 [expr {$h | 8}]
        }
        set mT [peek [expr {$a + 2}]]
        incr mI
        if {$mI >= @melodyN@} { set mI 0 }
    } elseif {($mT & 7) == 0 && $mV > 2} {
        incr mV -1
    }
    poke 0x4004 [expr {176 | $mV}]
    incr bT -1
    if {$bT <= 0} {
        set a [expr {@bass@ + 3 * $bI}]
        poke 0x4008 255
        poke 0x400a [peek $a]
        poke 0x400b [expr {[peek [expr {$a + 1}]] | 8}]
        set bT [peek [expr {$a + 2}]]
        incr bI
        if {$bI >= @bassN@} { set bI 0 }
    }
}

proc tuneStart {} {
    global mT mI bT bI tuneOn
    set mT 0
    set mI 0
    set bT 0
    set bI 0
    set tuneOn 1
}

proc tuneStop {} {
    global tuneOn
    set tuneOn 0
    poke 0x4004 176
    poke 0x4008 128
    poke 0x400b 8
}

# ---- The input ----

# The pad: A, B, or Up jumps.
proc readInput {} {
    global inL inR inJ tst vx
    if {$tst} {
        set inL 0
        set inR 1
        set inJ [expr {$vx < 32}]
        return
    }
    set p [peek 2]
    set inL [expr {($p & 2) != 0}]
    set inR [expr {($p & 1) != 0}]
    set inJ [expr {($p & 200) != 0}]
}

# Waits for a press and a release of Start or A.
proc waitStart {} {
    global tst
    if {$tst} { return }
    while {([peek 2] & 144) == 0} {
        tune
        waitFrame
    }
    while {([peek 2] & 144) != 0} {
        tune
        waitFrame
    }
}

# ---- The physics: one frame, as step of core/play.tcl ----

proc hurt {} {
    global hx hy vx vy dark spawnS scene tst
    sfxHurt
    set dark [expr {min(6000, $dark + 300)}]
    if {$tst} { puts "water" }
    if {$scene != $spawnS} { enter $spawnS 427 1 }
    set hx 427
    set hy 3200
    set vx 0
    set vy 0
    say 1
}

# A new lit lamp: its head, its light, a spark, the chime.
proc lightLamp {k} {
    global lampsLit lampsAll score dark glowA glowN sparkT sparkX sparkY tst lit
    set lit($k) 1
    incr lampsLit
    addTen
    set dark [expr {max(0, $dark - 1320)}]
    queue [peekw [expr {@lampPatch@ + 2 * $k}]]
    set glowA $k
    set glowN 0
    set sparkT 16
    set x [peekw [expr {@Llamp@ + 4 * $k}]]
    set sparkX [expr {($x / 32) * 13 / 16}]
    set sparkY [expr {[peekw [expr {@Llamp@ + 4 * $k + 2}]] / 32 + 69}]
    sfxLight
    showScore
    showLamps
    if {$lampsLit == $lampsAll} { say 0 }
    if {$tst} { puts "lamp $lampsLit of $lampsAll" }
}

# One frame: 0 goes on, 1 is the gate, 2 is the night.
proc step {} {
    global hx hy vx vy ground coyote buffer ride rideX spawnS
    global scene first last dark frames inL inR inJ jumpHeld
    global blkS blkE flrS flrE crmS crmE crmK crumb
    global boatS boatE bph bstep boatX bdx nboat
    global sprS sprE lampS lampE lit lampsLit lampsAll score tst onF lampI level
    global acc c f feet fn i k ofeet t x0 x1 y pqN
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
        set boatX($k) [expr {[peekw [expr {@Lboat@ + $i}]] + $bdx($k) * [peekw [expr {@sin64@ + 2 * ($bph($k) / 256)}]] / 8}]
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
            if {$t == 40} { queue [peekw [expr {@crmBreak@ + 2 * $k}]] }
            if {$t > 220} {
                set crumb($k) 0
                queue [peekw [expr {@crmFix@ + 2 * $k}]]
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
    # The lamps: one lamp of the street in each frame.
    if {$lampE > $lampS} {
        incr lampI 4
        if {$lampI >= $lampE} { set lampI $lampS }
        set i $lampI
        set k [expr {$i / 4}]
        if {!$lit($k) && abs($hx - [peekw [expr {@Llamp@ + $i}]]) < 235 && abs($hy - 85 - [peekw [expr {@Llamp@ + $i + 2}]]) < 469} {
            lightLamp $k
            if {$lampsLit == $lampsAll && $scene == $last} { queue [peekw [expr {@gateOpen@ + 2 * $level}]] }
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

# ---- The jobs of a frame ----
#
# The work of the screen that is not each frame: one patch, two areas of
# the light of a new lamp, the stage of the night, the bar, and the
# colors of the flame and the water.
proc jobs {} {
    global pq pqN glowA glowN frames stage dark msgT msgP level bl
    if {$msgP >= 0 && $bl == 0} {
        textPad [expr {@msgs@ + 2 * $msgP}] 2 2
        set msgT 180
        set msgP -1
        return
    }
    if {$pqN > 0} {
        incr pqN -1
        patch $pq($pqN)
        return
    }
    set n [peek [peekw [expr {@lampLight@ + 2 * $glowA}]]]
    if {$glowN < $n} {
        lightArea $glowA $glowN
        incr glowN
        if {$glowN < $n} {
            lightArea $glowA $glowN
            incr glowN
        }
        return
    }
    set q [expr {min(5, $dark / 1000)}]
    if {$q != $stage} {
        set stage $q
        palette $stage 0
        return
    }
    if {$msgT > 0} {
        incr msgT -1
        if {$msgT == 0} {
            textPad [expr {@names@ + 2 * $level}] 2 2
        }
        if {$msgT > 0 || $bl > 0} { return }
    }
    if {($frames & 15) == 5} {
        nightBar
        return
    }
    # The flame of the lamps and of the hero: gold, white, and orange.
    if {($frames & 3) == 1} {
        set f [expr {($frames >> 2) % 3}]
        lput 16143 1
        lbyte [expr {$f == 0 ? 56 : ($f == 1 ? 48 : 40)}]
        lput 16150 1
        lbyte [expr {$f == 1 ? 56 : 39}]
        return
    }
    # The glints of the water.
    if {($frames & 15) == 3} {
        set f [expr {($frames >> 4) & 1}]
        lput 16138 2
        lbyte [expr {$f ? 33 : 17}]
        lbyte [expr {$f ? 17 : 48}]
    }
}

# ---- A level ----

# Plays level n: 1 when its gate is reached, 0 when the night falls.
proc play {n} {
    global level first last scene spawnS hx hy vx vy ground dark frames
    global lampsLit lampsAll lit crumb tst tframe stage startDark nt slide bar pqN glowA glowN msgP msgT
    set level $n
    set first [peekw [expr {@lvlAt@ + 2 * $n}]]
    set last [expr {[peekw [expr {@lvlAt@ + 2 * $n + 2}]] - 1}]
    for {set i 0} {$i < 32} {incr i} { set lit($i) 0 }
    for {set i 0} {$i < 8} {incr i} { set crumb($i) 0 }
    set lampsLit 0
    set lampsAll [expr {([peekw [expr {@lampAt@ + 2 * $last + 2}]] - [peekw [expr {@lampAt@ + 2 * $first}]]) / 4}]
    set dark $startDark
    set startDark 0
    waitFrame
    set stage [expr {min(5, $dark / 1000)}]
    set frames 0
    set spawnS $first
    set hy 3200
    set vx 0
    set vy 0
    set ground 0
    set bar -1
    set pqN 0
    set glowA 0
    set glowN 255
    set msgP -1
    set msgT 0
    # Draw the street with the picture off.
    fadeOut
    screen 0
    hideSprites
    set scene $first
    set hx 512
    parts $first
    waitFrame
    set nt 0
    poke 4 160
    poke 6 0
    poke 8 0
    hud
    drawStreet $first
    screen 1
    fadeIn
    tuneStart
    while {1} {
        waitFrame
        readInput
        if {$slide > 0} {
            slideStep
            set r 0
        } else {
            set r [step]
            jobs
        }
        show
        soundTick
        tune
        if {$r == 1} { return 1 }
        if {$r == 2} { return 0 }
        if {$tst && $frames > $tframe} { return 0 }
    }
}

# ---- The title ----

proc title {} {
    global tst stage bl
    if {$tst} { return }
    set stage 0
    screen 0
    hideSprites
    # The title shows the tiles of the table at $1000.
    poke 4 176
    poke 6 0
    poke 8 0
    for {set c 0} {$c < 32} {incr c} {
        column @titleS@ $c 0
        waitFrame
    }
    for {set j 0} {$j < 4} {incr j} {
        lput [expr {8192 + 32 * $j}] 32
        fill [expr {768 + $bl}] 32 @blackB@
        incr bl 32
        waitFrame
    }
    screen 1
    fadeIn
    tuneStart
    waitStart
    fadeOut
}

# ---- The start ----

# Sprite 0: the dot of the split, behind the bar.
poke 512 15
poke 513 @dotTile@
poke 514 35
poke 515 248
poke 4 160
poke 0x2000 160
waitFrame
set going 1
while {$going} {
    title
    set score 0
    digits
    set n $start
    while {$n < @levels@} {
        if {[play $n]} {
            tuneStop
            set bonus [expr {(6000 - $dark) / 60}]
            incr score $bonus
            digits
            showScore
            sayNow 2
            if {$tst} { puts "level [expr {$n + 1}] lit, score $score" }
            incr n
        } else {
            tuneStop
            sayNow 3
            if {$tst} {
                puts "night fell at level [expr {$n + 1}], score $score"
                break
            }
        }
        waitFrames 60
        waitStart
        if {$tst && $one} { break }
    }
    if {$n == @levels@} {
        sayNow 4
        if {$tst} { puts "the town is lit, score $score" }
    }
    if {$tst} { set going 0 } else { waitStart }
}
