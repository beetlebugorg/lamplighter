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
# border and the sky. The game runs at the 60 frames a second of the
# NTSC screen, as the main game: the raster table sets the byte at $02
# at line 250, and a frame waits for it. A PAL screen shows 50 frames a
# second, so on PAL each fifth frame has two steps, and the game has
# the same speed. The timer of the CIA is off, so the KERNAL does not read the
# keyboard: the game reads the rows of the keyboard itself.
#
# The input is the joystick in port 2, or the keys A, D, and W or
# Space. With tst set to 1 the input comes from a fixed pattern, the
# frames do not wait for the screen, and the game prints each event, so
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
# The next cell of the gate to draw in a job.
set gateN 0
set opc 0
set ov 0
set oc 0
# The frames to the next step of the music, and the offset of the step.
set mT 1
set mP 0
set n0 0
set msb 0
set face 64
set fifth 0
set extra 0
# The stage that waits for stageApply, or -1, and the range of dark of
# the stage.
set nq -1
set dlo 0
set dhi 1000
# 1 when the second step of a PAL frame waits for the next frame.
set owe 0
set pal 0
set vf 0
set lx 0
set lx1 0
set lo 0
set lp 0
set lt 0
# The lamp whose light spreads, and the row of the light; -1 for none.
set glowK -1
set glowC 0
set glowA 0
set starO 0
set starC 0
set jobs 0
set jobK 0
set msg 0
set ready 0
set busy 0
set dk 0
set cqR 0
set cqC 0
set cqE 0
set cqCh 0
set roofX 0
set gt 0
set gtNext 0
set glowR 0
set glowP 0
set glowH 0
# The characters: the stars on or off, the next character of the pool,
# the offsets of the backdrop, and the temporaries of blitRows and
# skyRow.
set starOn 0
set poolN 0
# The end of the pool of the street: each street takes half of the
# pool, so the street of a slide keeps its characters.
set poolE 20
# The screen and the color RAM of blitCell and over, and the offset of
# the color RAM from the codes for lightRow. A slide draws the new
# street at $F000 and $F400 under the KERNAL.
set sB -15360
set cB -10240
set cO 6144
set farX 0
set bi 0
set be 0
set oi 0
set ou 0
set ob 0
set op 0
set oq 0
set oe 0

# The temporaries of step, show, and readInput: globals are faster than
# locals on the 6502.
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
set m 0
set x 0
set j 0
set n 0
set flick 0
set by0 0
set onF 0
set lampI 0
set by1 0
set glowOn 0
# A moth round the last lit lamp: on or off, its centre, and its phase.
set moth 0
set mx0 0
set my0 0
set mph 0

# The background of the water in the raster table of @gametbl@ and of
# @stagetbl@. Until bandsTo sets them, they point to $02A7, a free byte:
# the arrays are at $0334.
set wG 679
# The frames left of the flash of a new halo, and its sprite.
set flashT 0
set flashJ 0
set wS 679
set glowMsb 0

ztcl::board::array lit 64
# The address in the color RAM of the light of lamp j on the water, or 0.
ztcl::board::array refl 3
ztcl::board::array crumb 32
# The boats of the street: the phase in 1/16384 of a swing, the step of
# the phase in a frame, the x0 of now, and the offset for each of 64
# steps of the swing.
ztcl::board::array bph 2
ztcl::board::array bstep 2
ztcl::board::array boatX 2
ztcl::board::array boff 128

# The colors of the night: the sky and the border for each quarter of
# the dark. A blue sky with an orange edge at dusk, black at night.
# The address of the start of each row of the screen, from 0.
set rowAt {0 40 80 120 160 200 240 280 320 360 400 440 480 520 560 600 640 680 720 760 800 840 880 920 960}

# ---- The screen ----
#
# The VIC-II reads bank 3. The code of each cell is at $C000 (the int
# -16384); the VIC-II does not read it. The screen of the VIC-II is at
# $C400 (-15360): the text of rows 0 to 2, and the characters of rows 3
# to 24. The font of the text is at $E000 (-8192), and the multicolor
# characters of the street at $E800 (-6144). The color RAM at $D800 is
# the int -10240. The sprites are at $C800. The raster table at
# @gametbl@ sets the font and the shared colors of each band of rows. build.tcl puts the code of each
# tile and the address of each table in place of a name between two @
# marks.

# The KERNAL prints at a row and a column: the row, the column, the
# pointer to the line, and the length of the line.
proc at {row col color} {
    global rowAt
    poke 214 $row
    poke 211 $col
    set p [expr {-15360 + [lindex $rowAt $row]}]
    poke 209 [expr {$p & 255}]
    poke 210 [expr {$p >> 8}]
    poke 213 39
    poke 646 $color
}

# Puts the code ch at a row and a column, and draws the cell.
proc cell {row col ch} {
    global rowAt
    set i [expr {[lindex $rowAt $row] + $col}]
    poke [expr {-16384 + $i}] $ch
    blitCell $i
}

# The offset in vmap (build.tcl) of the band of cell i: the street from
# row 22, the town from row 17, else high: the sky and the hills.
proc vband {i} {
    if {$i >= 880} { return @vS@ }
    if {$i >= 600} { return 0 }
    return @vH@
}

# Draws cell i from its code: the character to the screen and its
# color to the color RAM. A tile has the character of its band (vmap
# of build.tcl). A star shows from stage 2 of the night.
proc blitCell {i} {
    global starOn sB cB
    set k [peek [expr {-16384 + $i}]]
    if {$k >= @over@} {
        set k [peek [expr {@vmapB@ + [vband $i] + $k}]]
    } elseif {$k >= @star@ && $k < @sky1@ && !$starOn} {
        incr k [expr {@sky@ - @star@}]
    }
    poke [expr {$sB + $i}] $k
    poke [expr {$cB + $i}] [peek [expr {@ccol@ + $k}]]
}

# Draws the rows r0 to r1 of the bitmap from their codes.
proc blitRows {r0 r1} {
    global rowAt bi be
    set bi [lindex $rowAt $r0]
    set be [expr {[lindex $rowAt $r1] + 40}]
    while {$bi < $be} {
        blitCell $bi
        incr bi
    }
}

# Puts a tile with clear pixels over cell i of row r, in a character
# of the pool: the pixels of the cell under it stay where the tile is
# clear. The CPU cannot read the characters under the KERNAL, so the
# pixels come from the table of the characters. With no character left
# in the pool, the tile shows alone.
proc over {r c ch} {
    overHalf $r $c $ch 0
    overHalf $r $c $ch 1
}

# Half of over: h 0 takes the character of the pool and makes its rows 0
# to 3, h 1 makes rows 4 to 7 and puts it on the screen. A job of the
# gate does one half in a frame.
proc overHalf {r c ch h} {
    global rowAt oi ou ob op oq oe poolN poolE opc ov oc sB cB
    if {$h == 0} {
        set oi [expr {[lindex $rowAt $r] + $c}]
        set ou [peek [expr {-16384 + $oi}]]
        set ov [vband $oi]
        if {$ou >= @over@} { set ou [peek [expr {@vmapB@ + $ov + $ou}]] }
        if {$poolN >= $poolE} {
            poke [expr {-16384 + $oi}] $ch
            blitCell $oi
            set oe 0
            return
        }
        set opc [expr {@pool0@ + $poolN}]
        incr poolN
        set ou [expr {@chars@ + 8 * $ou}]
        set ob [expr {-6144 + 8 * $opc}]
        set op [peek [expr {@vmapB@ + $ov + $ch}]]
        set oc [peek [expr {@ccol@ + $op}]]
        set op [expr {@chars@ + 8 * $op}]
        set oq [expr {@overB@ + 8 * $ch}]
    } elseif {$oe == 0} {
        return
    }
    set oe [expr {$ob + 4}]
    while {$ob < $oe} {
        poke $ob [expr {([peek $ou] & [peek $oq]) | [peek $op]}]
        incr ob
        incr ou
        incr op
        incr oq
    }
    if {$h} {
        poke [expr {$sB + $oi}] $opc
        # A post is the color RAM.
        if {$ch == @post@} { poke [expr {$cB + $oi}] $oc }
        poke [expr {-16384 + $oi}] $ch
    }
}

proc cellAt {row col} {
    global rowAt
    return [peek [expr {-16384 + [lindex $rowAt $row] + $col}]]
}

# Clears the rows from r0 to r1.
proc clearRows {r0 r1} {
    global rowAt
    set o [lindex $rowAt $r0]
    set n [expr {[lindex $rowAt $r1] + 40 - $o}]
    fill [expr {-15360 + $o}] $n 32
    fill [expr {-10240 + $o}] $n 1
}

# A position of the street to a column or a row of the screen. The
# street starts 44 pixels from the top of the screen.
proc colOf {x} { return [expr {min(39, ($x + 128) / 256)}] }
# The column after the right edge x1 of a part.
proc colEnd {x} { return [expr {min(40, ($x + 224) / 256)}] }
proc rowOf {y} { return [expr {min(24, ($y + 1536) / 256)}] }

# The VIC-II: bank 3, multicolor characters, multicolor sprites, the
# BASIC ROM off so the code reads the data under it, and the raster
# table of the bands.
proc video {} {
    poke 1 54
    poke 56576 [expr {[peek 56576] & 252}]
    # The font from $C000 to $E000: rows 0 to 2 of the bitmap.
    copy -8192 -16384 800
    # The sprites from $C400, $C320, and $C800 to the RAM under the
    # I/O at $D000, blocks 64 to 83, with no interrupt and the I/O off:
    # the screen, the codes, and the tables take their place.
    poke 56333 127
    peek 56333
    poke 1 52
    copy -12288 -15360 960
    copy -11328 -15584 192
    copy -11136 -14336 128
    # A moth in blocks 84 and 85: two wings of light grey round a gold
    # body, then the wings closed.
    fill -11008 128 0
    poke -11008 204
    poke -11005 32
    poke -10944 48
    poke -10941 32
    poke 1 54
    poke 53272 24
    poke 648 196
    poke 53270 216
    poke 53280 0
    poke 53283 0
    # The hero is 2 sprites: the pole in sprite 0, hires and mid grey,
    # in front of the multicolor body in sprite 4: light blue, with black
    # and light grey. Sprite 1 is the flame, 2 and 3 the boats, and 5 to
    # 7 the halos, behind the bitmap and expanded.
    poke 53276 254
    poke 53275 224
    poke 53271 224
    poke 53277 236
    poke 53287 12
    poke 53291 14
    for {set j 0} {$j < 3} {incr j} {
        poke [expr {-12244 + $j}] 7
        poke [expr {-14339 + $j}] 83
    }
    poke 53285 0
    poke 53286 15
    poke 53288 8
    poke 53289 8
    poke 53290 8
    fill -7360 128 0
    poke -14344 72
    poke -14340 64
    poke -14343 80
    poke -14342 141
    poke -14341 142
    poke 53269 0
}

# Turns the screen off: a raster table with no write of $D011, and bit 4
# of $D011 at 0. A raster table with the modes turns it on again.
proc blank {} {
    raster on @blanktbl@
    poke 53265 11
}

# ---- The colors of the night ----

# The colors of the sky are in the raster table; the stars show from
# stage 2.
proc skyNow {q} {
    global starOn
    set starOn [expr {$q >= 2}]
}

# Sets the backgrounds of the rows of the raster table at @gametbl@ to
# stage q of the night, dim steps darker.
proc bands {q dim} { bandsTo @gametbl@ $q $dim }

# The raster table of stage q to the table at tb, dim steps darker:
# build.tcl writes the table of each stage, so a change of the stage is
# one copy. A fade makes each color of the table darker in place.
proc bandsTo {tb q dim} {
    copy [expr {$tb + 4}] [expr {@stgtabs@ + (@stgL@ - 4) * $q}] [expr {@stgL@ - 4}]
    set t [expr {$tb + [peek [expr {@wofs@ + $q}]]}]
    if {$tb == @gametbl@} { set ::wG $t } else { set ::wS $t }
    if {$dim} {
        set t [expr {$tb + 3}]
        while {[peek [expr {$t - 3}]] != 250} {
            set c [peek [expr {$t - 2}]]
            if {$c >= 33 && $c < 36} {
                for {set d 0} {$d < $dim} {incr d} { poke $t [peek [expr {@fade@ + [peek $t]}]] }
            }
            incr t 4
        }
    }
}

# The colors of a stage of the night on the cells of the sky of row r:
# the cells with a code of the sky or a star.
proc skyRow {r h} {
    global rowAt bi be
    set bi [expr {[lindex $rowAt $r] + $h}]
    set be [expr {$bi + 10}]
    while {$bi < $be} {
        set k [peek [expr {-16384 + $bi}]]
        if {$k >= @star@ && $k < @sky1@} { blitCell $bi }
        incr bi
    }
}

# A quarter of a row of the sky in each call, for the jobs: 1 after the last
# row with a dither or a star. The rows under it are one color, the
# background of the row, and need no change of a cell.
proc skyStep {} {
    global dk
    skyRow [expr {3 + $dk / 4}] [expr {10 * ($dk & 3)}]
    incr dk
    if {$dk < @skyDk@} { return 0 }
    set dk 0
    return 1
}

# A fade out: 3 steps darker, then the screen goes off.
proc fadeOut {} {
    global stage gt gtNext
    for {set d 1} {$d < 4} {incr d} {
        bands [max0 $stage] $d
        waitFrame
        # The fades change the table at @gametbl@: it starts at the top of
        # a frame, so no frame shows two tables.
        if {$gt != @gametbl@} {
            raster on @gametbl@
            set gt @gametbl@
            set gtNext 0
        }
        waitFrames 2
    }
    blank
    poke 53269 0
}

# A fade in from the dark to stage q: the raster table with the modes
# turns the screen on.
proc fadeIn {q} {
    global gt gtNext
    bands $q 3
    waitFrame
    raster on @gametbl@
    set gt @gametbl@
    set gtNext 0
    for {set d 2} {$d >= 0} {incr d -1} {
        waitFrames 3
        bands $q $d
    }
}

proc max0 {v} { return [expr {$v < 0 ? 0 : $v}] }

# ---- The sprites ----

# The hero is in block 32 to 43, the flame in 44 to 46, and the boats in
# 141 and 142. The pointers of the sprites are at $C7F8, the int -14344.
# Turns on the sprites of the hero, the flame, and the boats.
proc hull {} {
    global nboat glowOn moth
    poke 53269 [expr {($nboat == 0 ? 19 : ($nboat == 1 ? 23 : 31)) | $glowOn | 8 * $moth}]
}

# The light of lit lamp k: sprite 4 to 7, a disc of dots twice as wide
# and twice as high, behind the roofs and the stone. Each lamp of the
# street has its own sprite.
proc halo {k} {
    global lampS glowOn glowMsb refl flashT flashJ moth mx0 my0 nboat
    set j [expr {$k - $lampS / 4}]
    if {$j > 2} { return }
    set x [expr {8 * [colOf [peekw [expr {@Llamp@ + 4 * $k}]]] + 4}]
    set y [expr {8 * [rowOf [peekw [expr {@Llamp@ + 4 * $k + 2}]]] + 33}]
    set bit [expr {32 << $j}]
    poke [expr {-12278 + 2 * $j}] [expr {$x & 255}]
    poke [expr {-12277 + 2 * $j}] $y
    if {$x > 255} { set glowMsb [expr {$glowMsb | $bit}] }
    set glowOn [expr {$glowOn | $bit}]
    set flashT 6
    set flashJ $j
    # A lamp over the water: its light on the water in rows 23 and 24.
    set c [expr {$x / 8}]
    set v [peek [expr {-15464 + $c}]]
    if {$v == @water@ || $v == @water@ + 1} { set refl($j) [expr {-9320 + $c}] }
    # A moth comes to the light, in sprite 3 when no boat needs it: not
    # expanded, gold and light grey.
    if {$nboat < 2} {
        set moth 1
        set mx0 [expr {$x + 21}]
        set my0 [expr {$y + 14}]
        poke 53277 228
        poke 53290 7
    }
    hull
}

# ---- The drawing of a street ----

# The backdrop: the sky, the far hills, and the near roofs, with the
# hills and the roofs at their own offset for each street, so they move
# slower than the street from one street to the next. The codes only:
# blitRows draws them.
proc backdrop {s} {
    global farX roofX
    for {set r 3} {$r < 12} {incr r} { fill [expr {-16384 + 40 * $r}] 40 [expr {@sky@ - 3 + $r}] }
    for {set i 0} {$i < @nstars@} {incr i} {
        set o [expr {@stars@ + 3 * $i}]
        poke [expr {-16384 + [peek $o] + 256 * [peek [expr {$o + 1}]]}] [peek [expr {$o + 2}]]
    }
    for {set r 0} {$r < 5} {incr r} {
        set d [expr {480 + 40 * $r}]
        layerRow [expr {-16384 + $d}] [expr {@far@ + @farW@ * $r}] @farW@ $farX
        layerRow [expr {-16184 + $d}] [expr {@near@ + @nearW@ * $r}] @nearW@ $roofX
    }
    fill -15504 40 [expr {@sky@ + 19}]
    fill -15464 80 @empty@
}

# A row of 40 codes of a layer from a period of w codes at src, from
# column off of the period.
proc layerRow {dst src w off} {
    set e [expr {$dst + 40}]
    while {$dst < $e} {
        set m [expr {min($e - $dst, $w - $off)}]
        copy $dst [expr {$src + $off}] $m
        incr dst $m
        set off 0
    }
}

# The code of the backdrop at a cell.
proc bgCode {r c} {
    global farX roofX
    if {$r >= 12 && $r < 17} { return [peek [expr {@far@ + @farW@ * ($r - 12) + (($farX + $c) & 31)}]] }
    if {$r >= 17 && $r < 22} {
        set c [expr {$roofX + $c}]
        if {$c >= @nearW@} { incr c -@nearW@ }
        return [peek [expr {@near@ + @nearW@ * ($r - 17) + $c}]]
    }
    return [expr {$r < 23 ? @sky@ - 3 + $r : @empty@}]
}

# A block: cobbles on top, then rows of bricks. The cobbles have two
# tiles, on the even and the odd columns.
# Fills n codes from o: code a in the even columns and code a + 1 in
# the odd columns. c0 is the column at o.
proc fill2 {o n c0 a} {
    fill $o $n $a
    incr a
    for {set j [expr {1 - ($c0 & 1)}]} {$j < $n} {incr j 2} { poke [expr {$o + $j}] $a }
}

proc drawBlocks {} {
    global blkS blkE rowAt
    for {set i $blkS} {$i < $blkE} {incr i 6} {
        set c0 [colOf [peekw [expr {@Lblk@ + $i}]]]
        set n [expr {[colEnd [peekw [expr {@Lblk@ + $i + 4}]]] - $c0}]
        set r0 [rowOf [peekw [expr {@Lblk@ + $i + 2}]]]
        for {set r $r0} {$r < 25} {incr r} {
            set o [expr {-16384 + [lindex $rowAt $r] + $c0}]
            if {$r == $r0} {
                fill2 $o $n $c0 @cobble@
            } else {
                fill2 $o $n $c0 @brick@
            }
        }
    }
}

proc drawWater {s} {
    global watAt
    for {set i [lindex $watAt $s]} {$i < [lindex $watAt [expr {$s + 1}]]} {incr i 4} {
        set c0 [colOf [peekw [expr {@Lwat@ + $i}]]]
        set n [expr {[colEnd [peekw [expr {@Lwat@ + $i + 2}]]] - $c0}]
        fill2 [expr {-15464 + $c0}] $n $c0 @water@
        fill2 [expr {-15424 + $c0}] $n $c0 @deep@
    }
}

# A ledge or a board: one row of a tile; ch -1 puts back the backdrop.
proc drawLedge {x0 y x1 ch} {
    set r [rowOf $y]
    set e [colEnd $x1]
    for {set c [colOf $x0]} {$c < $e} {incr c} {
        cell $r $c [expr {$ch < 0 ? [bgCode $r $c] : $ch}]
    }
}

# A board that falls or comes back changes its cells in the frames
# after the step, 2 cells in a frame, in place of the work of the
# schedule: a step of the physics draws no cell. A new change ends the
# change before it at once.
proc crumbQ {x0 y x1 ch} {
    global cqR cqC cqE cqCh
    while {$cqC < $cqE} { crumbCell }
    set cqR [rowOf $y]
    set cqC [colOf $x0]
    set cqE [colEnd $x1]
    set cqCh $ch
}

proc crumbCell {} {
    global cqR cqC cqCh
    cell $cqR $cqC [expr {$cqCh < 0 ? [bgCode $cqR $cqC] : $cqCh}]
    incr cqC
}

proc drawLedges {s} {
    global ledAt crmS crmE crmK crumb
    for {set i [lindex $ledAt $s]} {$i < [lindex $ledAt [expr {$s + 1}]]} {incr i 6} {
        drawLedge [peekw [expr {@Lled@ + $i}]] [peekw [expr {@Lled@ + $i + 2}]] [peekw [expr {@Lled@ + $i + 4}]] @ledge@
    }
    set k $crmK
    for {set i $crmS} {$i < $crmE} {incr i 6} {
        set crumb($k) 0
        drawLedge [peekw [expr {@Lcrm@ + $i}]] [peekw [expr {@Lcrm@ + $i + 2}]] [peekw [expr {@Lcrm@ + $i + 4}]] @board@
        incr k
    }
}

proc drawSprings {} {
    global sprS sprE
    for {set i $sprS} {$i < $sprE} {incr i 4} {
        cell [expr {[rowOf [peekw [expr {@Lspr@ + $i + 2}]]] - 1}] [colOf [peekw [expr {@Lspr@ + $i}]]] @spring@
    }
}

# A lamp: its head, and its post down to the first solid tile, over the
# backdrop. A lit lamp has a light behind it, and its light falls on the
# stone near it.
proc drawLamp {k} {
    global lit
    set c [colOf [peekw [expr {@Llamp@ + 4 * $k}]]]
    set r [rowOf [peekw [expr {@Llamp@ + 4 * $k + 2}]]]
    set on $lit($k)
    cell $r $c [expr {$on ? @lampOn@ : @lamp@}]
    if {$on} { halo $k }
    set y [expr {$r + 1}]
    while {$y < 25 && [cellAt $y $c] < @fg@} {
        over $y $c @post@
        incr y
    }
}

# The light of a lamp on the stone: the cells of the stone, the bricks,
# the ledges, the boards, and the water in 11 columns and 10 rows round
# the lamp get the step of light of the table @pool@ for their distance:
# 3 near the lamp, 1 at the edge. A cell keeps a brighter light of
# another lamp: the step of a cell comes from its color RAM. A tile has
# its own 3 colors for each step. One row of the light in each call,
# from column c + a to c + b: c and r are the cell of the row under the
# lamp, and p the row of @pool@.
proc lightRow {c r p a b} {
    global rowAt lx lx1 lo lp lt cO
    if {$r < 3 || $r > 24} { return }
    set lx1 [expr {min(39, $c + $b)}]
    set lx [expr {max(0, $c + $a)}]
    set lo [expr {-16384 + [lindex $rowAt $r] + $lx}]
    set lp [expr {$p + 5 - $c + $lx}]
    # The code at lo, its colors 1024 bytes after it, and its color RAM
    # 6144 bytes after it.
    while {$lx <= $lx1} {
        set lt [peek $lo]
        if {$lt >= @fg@} {
            set lt [expr {4 * $lt + [peek $lp]}]
            if {($lt & 3) > [peek [expr {@rank@ + ([peek [expr {$lo + $cO}]] & 15)}]]} {
                poke [expr {$lo + $cO}] [peek [expr {@litcB@ + $lt}]]
            }
        }
        incr lo
        incr lp
        incr lx
    }
}

proc lightAll {k} {
    set c [colOf [peekw [expr {@Llamp@ + $k * 4}]]]
    set r [expr {[rowOf [peekw [expr {@Llamp@ + $k * 4 + 2}]]] - 3}]
    for {set p @pool@} {$p < @pool@ + 110} {incr p 11} {
        lightRow $c $r $p -5 5
        incr r
    }
}

# The jobs of the odd frames, one in each call. A lamp that lights
# gives 1, the color of its head and the start of its light, and 2, its
# halo. The last lamp gives 4 and 32, the columns of the gate, and 8
# with msg 1. The water
# gives 8 with msg 2. 16 is the dither of a new stage of the night.
proc job {} {
    global jobs jobK msg rowAt glowK glowC glowR glowP glowA gateN
    if {$jobs & 1} {
        set jobs [expr {$jobs & 62}]
        set o [expr {@Llamp@ + 4 * $jobK}]
        set c [colOf [peekw $o]]
        set r [rowOf [peekw [expr {$o + 2}]]]
        cell $r $c @lampOn@
        set glowC $c
        set glowR [expr {$r - 3}]
        set glowP @pool@
        set glowA -5
        set glowK $jobK
    } elseif {$jobs & 2} {
        set jobs [expr {$jobs & 60}]
        halo $jobK
    } elseif {$jobs & 4} {
        # A third of a cell of the gate in each job: the backdrop, then
        # two halves of the bars. 24 jobs for the two columns: gateN
        # counts the cells in steps of 4, and the step in its low bits.
        gateCell [expr {($gateN >> 2) & 1}] [expr {18 + ($gateN >> 3)}] [expr {$gateN & 3}]
        incr gateN
        if {($gateN & 3) == 3} { incr gateN }
        if {$gateN == 32} {
            set gateN 0
            set jobs [expr {$jobs & 56}]
        }
    } elseif {$jobs & 8} {
        set jobs [expr {$jobs & 16}]
        say $msg
    } elseif {[skyStep]} {
        set jobs 0
    }
}

proc drawLamps {} {
    global lampS lampE lit
    for {set i $lampS} {$i < $lampE} {incr i 4} {
        drawLamp [expr {$i / 4}]
    }
    for {set i $lampS} {$i < $lampE} {incr i 4} {
        if {$lit([expr {$i / 4}])} { lightAll [expr {$i / 4}] }
    }
}

# The gate at the right of the last street: closed until each lamp is
# lit, then its bars go up into the top.
proc drawGate {} {
    gateColumn 0
    gateColumn 1
}

# Column k of the gate, at column 37 + k of rows 18 to 21, over the
# roofs of the backdrop. The top bar stays; the bars of an open gate go.
proc gateColumn {k} {
    for {set r 18} {$r < 22} {incr r} {
        gateCell $k $r 0
        gateCell $k $r 1
        gateCell $k $r 2
    }
}
proc gateCell {k r part} {
    global scene last lampsLit lampsAll oe
    if {$scene != $last} { return }
    set c [expr {37 + $k}]
    if {!$part} {
        cell $r $c [bgCode $r $c]
    } elseif {$r == 18} {
        overHalf $r $c @gatetop@ [expr {$part - 1}]
    } elseif {$lampsLit != $lampsAll} {
        overHalf $r $c @gate@ [expr {$part - 1}]
    } else {
        # No bars: the second half has no character to finish.
        set oe 0
    }
}

proc parts {s} {
    global blkAt flrAt crmAt boatAt lampAt sprAt
    global blkS blkE flrS flrE crmS crmE crmK boatS boatE lampS lampE sprS sprE nboat
    global bph bstep boff by0 by1 onF lampI
    set n [expr {$s + 1}]
    set blkS [lindex $blkAt $s]
    set blkE [lindex $blkAt $n]
    set flrS [lindex $flrAt $s]
    set flrE [lindex $flrAt $n]
    set crmS [lindex $crmAt $s]
    set crmE [lindex $crmAt $n]
    set crmK [expr {$crmS / 6}]
    set boatS [lindex $boatAt $s]
    set boatE [lindex $boatAt $n]
    set lampS [lindex $lampAt $s]
    set lampE [lindex $lampAt $n]
    set sprS [lindex $sprAt $s]
    set sprE [lindex $sprAt $n]
    set onF $flrS
    set lampI $lampS
    set k 0
    for {set i $boatS} {$i < $boatE} {incr i 10} {
        set bph($k) 0
        set bstep($k) [expr {16384 / [peekw [expr {@Lboat@ + $i + 8}]]}]
        set dx [expr {[peekw [expr {@Lboat@ + $i + 6}]] / 8}]
        for {set j 0} {$j < 64} {incr j} {
            set boff([expr {64 * $k + $j}]) [expr {$dx * ([peek [expr {@sin@ + $j}]] - 64) / 8}]
        }
        # The hull of the boat goes to block 141 + k, at $E340 in the
        # RAM under the KERNAL, after the font.
        copy [expr {-7360 + 64 * $k}] [expr {@hulls@ + 12 * ($i / 10)}] 12
        incr k
    }
    set nboat $k
    if {$k > 0} { set by0 [expr {[peekw [expr {@Lboat@ + $boatS + 2}]] / 32 + 94}] }
    if {$k > 1} { set by1 [expr {[peekw [expr {@Lboat@ + $boatS + 12}]] / 32 + 94}] }
}

# The codes of the street, then the bitmap of rows 3 to 24, then the
# tiles over the backdrop.
proc drawStreet {d} {
    global scene nboat stage glowOn glowMsb roofX farX dark refl moth poolN poolE sB cB cO
    if {$d} {
        slideStart $d
        set sB -4096
        set cB -3072
        set cO 13312
    } else {
        fadeOut
    }
    set poolN [expr {20 * ($scene & 1)}]
    set poolE [expr {$poolN + 20}]
    set roofX [expr {(20 * $scene) % 48}]
    set farX [expr {(8 * $scene) & 31}]
    skyNow [expr {min(5, $dark / 1000)}]
    set glowOn 0
    set moth 0
    poke 53277 236
    poke 53290 8
    poke -14341 142
    for {set j 0} {$j < 3} {incr j} { set refl($j) 0 }
    set glowMsb 0
    parts $scene
    backdrop $scene
    drawWater $scene
    drawBlocks
    drawLedges $scene
    blitRows 3 24
    drawSprings
    drawLamps
    drawGate
    hud
    if {$d} {
        set sB -15360
        set cB -10240
        set cO 6144
        slideRun $d
    } else {
        hull
        fadeIn [max0 $stage]
    }
}

# ---- The slide from street to street ----
#
# The new street comes in from the side, one column of rows 17 to 24 in
# each step, in 40 steps of 2 frames. The hills of rows 12 to 16 go 8
# columns, one row of the hills in each step: the hills of the next
# street are the same hills 8 columns on. The sky stays, and a tile in
# rows 3 to 16 goes at the start and comes back at the end. The buffers
# are in the RAM under the KERNAL: the new street at $F000 (codes) and
# $F400 (colors) from drawStreet, 9 rows of 40 bytes for the street
# rows at $F800 and $FA80, and the 48 columns of each row of the hills
# at $FD00 and $FDF0. d is 1 for the next street, -1 for the street
# before.

# The tiles of rows 3 to 16 go, and the hills with 8 columns more on
# the side of the new street go to their buffer.
proc slideStart {d} {
    global farX
    poke 53269 19
    for {set i 120} {$i < 680} {incr i} {
        if {[peek [expr {-16384 + $i}]] >= @over@} {
            set r [expr {$i / 40}]
            set k [bgCode $r [expr {$i - 40 * $r}]]
            poke [expr {-15360 + $i}] $k
            poke [expr {-10240 + $i}] [peek [expr {@ccol@ + $k}]]
        }
    }
    # Rows 12 to 16 at 48 bytes in each row of the buffer: the old
    # hills at b + e, and 8 columns of the hills on the side of the new
    # street at b + q.
    set e [expr {$d > 0 ? 0 : 8}]
    set q [expr {40 - 5 * $e}]
    set x [expr {$farX + $q - $e}]
    set b -768
    set s -14880
    set f @far@
    while {$s < -14680} {
        copy [expr {$b + $e}] $s 40
        copy [expr {$b + $e + 240}] [expr {$s + 5120}] 40
        for {set j 0} {$j < 8} {incr j} {
            set k [peek [expr {$f + (($x + $j) & 31)}]]
            poke [expr {$b + $q + $j}] $k
            poke [expr {$b + $q + $j + 240}] [peek [expr {@ccol@ + $k}]]
        }
        incr b 48
        incr s 40
        incr f @farW@
    }
}

# Writes column f of the new street to the end or the start of each row
# of the buffers of slideRun.
proc slideCol {d e f} {
    set o [expr {$d > 0 ? $f : 40 - $f}]
    set w [expr {-2048 + $o + 39 * ($d > 0)}]
    set n [expr {-3416 + $o - 1 + $e - 39 * ($d < 0)}]
    for {set r 0} {$r < 8} {incr r} {
        poke $w [peek $n]
        poke [expr {$w + 640}] [peek [expr {$n + 1024}]]
        incr w 40
        incr n 40
    }
}

proc slideRun {d} {
    global hx
    # The halos of the new street wait for the end.
    poke 53269 19
    # The street rows go to a buffer of 9 rows of 40 bytes: from the
    # first row when the new street comes from the right, else from the
    # second. Before each step, each row gets one column of the new
    # street at its end or its start. The 40 bytes from row r at offset
    # o are then row r of the screen, and one copy moves all 8 rows.
    set e [expr {$d > 0 ? 0 : 40}]
    copy [expr {-2048 + $e}] -14680 320
    copy [expr {-1408 + $e}] -9560 320
    slideCol $d $e 1
    set x1 [expr {$d > 0 ? 171 : 9856}]
    set hx [expr {$d > 0 ? 9984 : 107}]
    set dx [expr {($x1 - $hx) / 40}]
    # Each step takes 2 frames: the work of one step does not fit in one
    # frame. In the first frame, the hero and the street rows move before
    # the beam gets to them. In the second frame, one row of the hills
    # moves, and the buffers get the next column.
    for {set f 1} {$f <= 40} {incr f} {
        waitFrame
        incr hx $dx
        show
        music
        set o [expr {$d > 0 ? $f : 40 - $f}]
        copy -14680 [expr {-2048 + $o}] 320
        copy -9560 [expr {-1408 + $o}] 320
        waitFrame
        music
        # One row of the hills in each step, a column on in each 5.
        set r [expr {$f % 5}]
        set j [expr {($f - $r) / 5 + ($r != 0)}]
        set b [expr {-768 + 48 * $r + ($d > 0 ? $j : 8 - $j)}]
        set s [expr {-14880 + 40 * $r}]
        copy $s $b 40
        copy [expr {$s + 5120}] [expr {$b + 240}] 40
        if {$f < 40} { slideCol $d $e [expr {$f + 1}] }
    }
    set hx $x1
    # The tiles and the stars of rows 3 to 16 of the new street.
    copy -15240 -3976 560
    copy -10120 -2952 560
    hull
}

# ---- The bar at the top ----

# Name k, of a level or a street, at a row and a column in a color.
proc showName {r c col k} {
    global rowAt
    set d [expr {-15360 + [lindex $rowAt $r] + $c}]
    set p [expr {@names@ + [peekw [expr {@nameoff@ + 2 * $k}]]}]
    while {[peek $p]} {
        poke $d [peek $p]
        poke [expr {$d + 5120}] $col
        incr d
        incr p
    }
}

proc hud {} {
    global level scene bar stage
    clearRows 0 1
    at 0 0 1
    puts -nonewline "LEVEL [expr {$level + 1}]"
    showName 0 9 7 $level
    showName 1 0 3 [expr {@nlevels@ + $scene}]
    at 0 28 1
    puts -nonewline "SCORE 00000"
    showScore
    showLamps
    set bar -1
    set stage -1
    night
}

# The score in 5 digits from column 34 of row 0: screen codes 48 to
# 57 are the digits.
proc showScore {} {
    global score
    set v $score
    for {set i -15322} {$i >= -15326} {incr i -1} {
        poke $i [expr {48 + $v % 10}]
        set v [expr {$v / 10}]
    }
}

# 10 more points: a carry along the digits, with no divide.
proc scoreTen {} {
    global score
    incr score 10
    for {set i -15323} {$i >= -15326} {incr i -1} {
        set d [expr {[peek $i] + 1}]
        if {$d < 58} {
            poke $i $d
            return
        }
        poke $i 48
    }
}

proc showLamps {} {
    global lampsLit lampsAll
    at 1 16 7
    puts -nonewline "LAMPS $lampsLit/$lampsAll "
}

# The light that is left as a bar of 120 pixels in 15 cells, and the
# colors of the sky in 6 stages.
proc night {} {
    global jobs dk dhi
    nightBar
    set dhi 0
    nightStage
    stageApply
    set dk 0
    set jobs [expr {$jobs & 47}]
}

proc nightBar {} {
    global dark bar
    set n [expr {(6000 - $dark) / 50}]
    if {$n == $bar} { return }
    # The cells from the old end of the bar to the new: a poke of the
    # character, at row 1 from column 25. A new color is a fill of the
    # color RAM of the 15 cells: red under 40 steps, else yellow.
    if {$bar < 0} {
        fill -10175 15 [expr {$n < 40 ? 2 : 7}]
        set c0 0
        set c1 14
    } else {
        if {$n < 40} {
            if {$bar >= 40} { fill -10175 15 2 }
        } elseif {$bar < 40} {
            fill -10175 15 7
        }
        set c0 [expr {min($n, $bar) >> 3}]
        set c1 [expr {min(14, max($n, $bar) >> 3)}]
    }
    set bar $n
    set p [expr {$n - 8 * $c0}]
    set o [expr {-15295 + $c0}]
    set e [expr {-15295 + $c1}]
    while {$o <= $e} {
        if {$p >= 8} {
            poke $o [expr {@bar0@ + 8}]
        } elseif {$p > 0} {
            poke $o [expr {@bar0@ + $p}]
        } else {
            poke $o @bar0@
        }
        incr p -8
        incr o
    }
}

# A new stage of the night: the raster table of the stage, from the
# top of the next frame, with no copy. The colors of the cells of the
# sky change one row in each job, from the top down.
proc nightStage {} {
    global dark stage nq dlo dhi
    # The stage is min(5, dark / 1000). The division comes only when
    # dark leaves the range of the stage.
    if {$dark >= $dhi || $dark < $dlo} {
        set nq [expr {min(5, $dark / 1000)}]
        setRange $nq
    }
}

# The range of dark of stage q.
proc setRange {q} {
    global dlo dhi
    set dlo [expr {1000 * $q}]
    set dhi [expr {$q < 5 ? $dlo + 1000 : 32767}]
}

# The new stage, in its own frame after nightStage.
proc stageApply {} {
    global stage jobs gtNext gt starOn nq
    if {$nq != $stage} {
        set stage $nq
        # The table that is not on the screen gets the new colors.
        set gtNext [expr {$gt == @stagetbl@ ? @gametbl@ : @stagetbl@}]
        bandsTo $gtNext $nq 0
        # The raster table has the colors of the stage. The cells change
        # only when the stars come out.
        if {$starOn != ($nq >= 2)} {
            set starOn [expr {$nq >= 2}]
            set jobs [expr {$jobs | 16}]
        }
    }
    set nq -1
}

# The message of row 2: 0 clears it, 1 the gate, 2 the water.
proc say {m} {
    global msgT
    set msgT 150
    # A message is a row of 40 screen codes, with the spaces: a copy of
    # the row, with no clear and no print of the KERNAL.
    if {$m == 1} {
        copy -15280 @msg1@ 40
        fill -10160 40 7
    } elseif {$m == 2} {
        copy -15280 @msg2@ 40
        fill -10160 40 1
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

# The music: a step each 12 frames. The chime of a lamp takes voice 2
# from the melody while it rings.
proc musicOn {} {
    global mT mP
    poke 54296 15
    poke 54284 40
    poke 54285 105
    poke 54291 9
    poke 54292 106
    poke 54281 0
    poke 54282 8
    set mT 1
    set mP 0
}
# A step goes in an odd frame: the light of a lamp and the effects go
# in the even frames. The melody plays in the step, the bass in the
# next frame.
proc music {} {
    global mT mP chimeT vf n0
    incr mT -1
    if {$mT == 11} {
        if {($mP & 7) == 1} {
            set n0 [peek [expr {@music@ + 64 + ($mP >> 3)}]]
            poke 54290 16
            poke 54286 [peek [expr {@mflo@ + $n0}]]
            poke 54287 [peek [expr {@mfhi@ + $n0}]]
            poke 54290 17
        }
        return
    }
    if {$mT > 0} { return }
    if {!($vf & 1)} {
        set mT 1
        return
    }
    set mT 12
    set n0 [peek [expr {@music@ + $mP}]]
    set mP [expr {($mP + 1) & 63}]
    if {$n0 && !$chimeT} {
        poke 54283 64
        if {$n0 > 1} {
            poke 54279 [peek [expr {@mflo@ + $n0}]]
            poke 54280 [peek [expr {@mfhi@ + $n0}]]
            poke 54283 65
        }
    }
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
        if {$chimeT == 0} {
            sid gate 2 0
            # The melody takes voice 2 back.
            poke 54284 40
            poke 54285 105
        }
    }
    music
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
    # The bass takes voice 3 back.
    poke 54291 9
    poke 54292 106
}

# ---- The input ----

# The joystick in port 2 (active low: 1 up, 4 left, 8 right, 16 fire),
# or the key in $C5: A is 10, D is 18, W is 9, Space is 60. The test
# input runs to the right and jumps when the hero is slow, as at a wall.
proc readInput {} {
    global inL inR inJ tst demo vx
    global j k c n
    if {$tst || $demo} {
        # A demo of 2 stands still, for a picture.
        set inL 0
        set inR [expr {$demo < 2}]
        set inJ [expr {$demo < 2 && $vx < 32}]
        return
    }
    # The joystick in port 2, then the rows of the keyboard: A and W in
    # row 1, D in row 2, and the space bar in row 7. The cursor keys are
    # in row 0: CRSR RIGHT alone goes right, and with a SHIFT (row 1 or
    # row 6) goes left; CRSR DOWN with a SHIFT is up, a jump. A joystick
    # in port 1 pulls the lines of $DC01 low with no row on, and then the
    # keyboard does not count.
    poke 56320 255
    set j [peek 56320]
    set inL [expr {!($j & 4)}]
    set inR [expr {!($j & 8)}]
    set inJ [expr {($j & 17) != 17}]
    if {[peek 56321] != 255} { return }
    poke 56320 253
    set k [peek 56321]
    if {!($k & 4)} { set inL 1 }
    if {!($k & 2)} { set inJ 1 }
    # n is 0 when a SHIFT is down: bit 7 of row 1, or bit 4 of row 6.
    poke 56320 191
    set n [expr {$k & ([peek 56321] << 3) & 128}]
    poke 56320 254
    set c [peek 56321]
    if {!($c & 4)} {
        if {$n} { set inR 1 } else { set inL 1 }
    }
    if {!($c & 128) && !$n} { set inJ 1 }
    poke 56320 251
    if {!([peek 56321] & 4)} { set inR 1 }
    poke 56320 127
    if {!([peek 56321] & 16)} { set inJ 1 }
    poke 56320 255
}

# 1 while the fire button or the space bar is down.
proc fire {} {
    poke 56320 127
    set f [expr {([peek 56321] & 16) == 0}]
    poke 56320 255
    return [expr {$f || ([peek 56320] & 16) == 0}]
}

# Waits for a press and a release of fire or Space.
proc waitFire {} {
    global tst demo
    if {$tst} { return }
    if {$demo} {
        waitFrames 120
        return
    }
    while {![fire]} {}
    while {[fire]} {}
}

# Waits for the next frame: line 250 of the raster sets the byte at $02.
# On PAL, extra is 1 in each fifth frame: that frame has two steps.
proc waitFrame {} {
    global tst pal fifth extra
    if {$tst} { return }
    while {[peek 2] == 0} {}
    poke 2 0
    if {$pal} {
        incr fifth
        set extra [expr {$fifth == 5}]
        if {$extra} { set fifth 0 }
    }
}

# 1 on a PAL machine: its raster has 312 lines, so the low byte of the
# last line is 55. On NTSC the last line is 262, and its low byte is 6.
proc palCheck {} {
    global pal tst
    if {$tst} { return }
    set m 0
    while {([peek 53265] & 128) == 0} {}
    while {([peek 53265] & 128) != 0} { set m [peek 53266] }
    set pal [expr {$m > 20}]
}

# ---- The physics: one frame, as step of core/play.tcl ----

proc enter {s x d} {
    global scene hx ride cqC cqE
    set cqC 0
    set cqE 0
    set scene $s
    set hx $x
    set ride -1
    drawStreet $d
}

proc hurt {} {
    global hx hy vx vy dark spawnS scene tst jobs msg busy
    set busy 1
    sfxHurt
    set dark [expr {min(6000, $dark + 300)}]
    if {$tst} { puts "water" }
    if {$scene != $spawnS} { enter $spawnS 427 0 }
    set hx 427
    set hy 3200
    set vx 0
    set vy 0
    set msg 2
    set jobs [expr {$jobs | 8}]
}

# One frame: 0 goes on, 1 is the gate, 2 is the night.
proc step {} {
    global hx hy vx vy ground coyote buffer ride rideX spawnS
    global scene first last dark frames inL inR inJ jumpHeld
    global blkS blkE flrS flrE crmS crmE crmK crumb
    global boatS boatE bph bstep boatX boff nboat
    global sprS sprE lampS lampE lit lampsLit lampsAll score tst onF lampI
    global acc c f feet fn i k ofeet t x0 x1 y jobs jobK busy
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
        set boatX($k) [expr {[peekw [expr {@Lboat@ + $i}]] + $boff([expr {64 * $k + $bph($k) / 256}])}]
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
            if {$t == 40} { crumbQ [peekw [expr {@Lcrm@ + $i}]] [peekw [expr {@Lcrm@ + $i + 2}]] [peekw [expr {@Lcrm@ + $i + 4}]] -1 }
            if {$t > 220} {
                set crumb($k) 0
                crumbQ [peekw [expr {@Lcrm@ + $i}]] [peekw [expr {@Lcrm@ + $i + 2}]] [peekw [expr {@Lcrm@ + $i + 4}]] @board@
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
    # a lamp for more frames than the street has lamps.
    if {$lampE > $lampS && $jobs == 0} {
        incr lampI 4
        if {$lampI >= $lampE} { set lampI $lampS }
        set i $lampI
        set k [expr {$i / 4}]
        if {!$lit($k) && abs($hx - [peekw [expr {@Llamp@ + $i}]]) < 235 && abs($hy - 85 - [peekw [expr {@Llamp@ + $i + 2}]]) < 469} {
            set lit($k) 1
            incr lampsLit
            scoreTen
            set dark [expr {max(0, $dark - 1320)}]
            poke -15298 [expr {48 + $lampsLit}]
            set busy 1
            # The rest of the light goes in the jobs of the next odd
            # frames, one job in each frame.
            set jobK $k
            set jobs [expr {$jobs | ($lampsLit == $lampsAll ? 15 : 3)}]
            set msg 1
            sfxLight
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

# Moves the sprites to the hero, the flame, and the boats, and picks
# the frames. The x of a sprite has 9 bits: the high bits go to $D010.
# The hero has 6 frames for each side, from block 16 to the right and
# from block 22 to the left: idle, 4 of a walk, and a jump. The flame
# goes to the next of its 3 frames every 4 frames.
proc show {} {
    global hx hy vx boatX nboat frames face ground glowMsb by0 by1 flick
    global flashT flashJ
    global f m x y
    set x [expr {$hx / 32 + 12}]
    set y [expr {($hy + 149) / 32 + 74}]
    # The fill: 0 to stand, 1 and 2 for the bob of the face in a walk,
    # 3 to jump. The outline: 0 to stand or walk, 1 to jump.
    set f 0
    if {$vx > 8} { set face 64 } elseif {$vx < -8} { set face 68 }
    if {($vx > 8 || $vx < -8) && $ground} {
        set f [expr {$frames & 4 ? 0 : 1 + (($frames >> 3) & 1)}]
    }
    if {!$ground} { set f 3 }
    # A new halo flashes white for 6 frames, then goes to gold.
    if {$flashT > 0} {
        incr flashT -1
        poke [expr {-12244 + $flashJ}] [expr {$flashT & 1 ? 1 : 7}]
    }
    poke -14340 [expr {$face + $f}]
    poke -14344 [expr {$face + 8 + $f}]
    if {($frames & 3) == 0} {
        incr flick
        if {$flick > 2} { set flick 0 }
        poke -14343 [expr {80 + $flick}]
        # The flame goes from orange to gold and light red.
        poke 53288 [expr {$flick == 1 ? 7 : ($flick == 2 ? 10 : 8)}]
    }
    poke 53248 $x
    poke 53249 $y
    poke 53256 $x
    poke 53257 $y
    poke 53251 [expr {$f == 3 ? $y - 20 : $y - 18}]
    set m [expr {$glowMsb | ($x >> 8) | (($x >> 4) & 16)}]
    if {$face == 64} { incr x 8 } else { incr x -4 }
    poke 53250 $x
    set m [expr {$m | (($x >> 7) & 2)}]
    if {$nboat > 0} {
        set x [expr {$boatX(0) / 32 + 24}]
        poke 53252 $x
        poke 53253 $by0
        set m [expr {$m | (($x >> 6) & 4)}]
        if {$nboat > 1} {
            set x [expr {$boatX(1) / 32 + 24}]
            poke 53254 $x
            poke 53255 $by1
            set m [expr {$m | (($x >> 5) & 8)}]
        }
    }
    poke 53264 [expr {$m | ([peek 53264] & 8)}]
}

# The effects that wait for spare time, at the end of a frame, in each
# fourth frame. The governor: only when the raster is above line 180 or
# below line 250, so that the frame ends in time. The glints of the
# water: the background of the water rows goes from blue to light blue
# and cyan. Under a lit lamp, the light on the water flickers with the
# flame.
# The moth goes round the lamp in a figure of 8, and its wings beat each
# 2 frames. It moves only when the frame has time left: before line 150.
proc mothStep {} {
    global moth mx0 my0 mph frames x
    if {!$moth} { return }
    set x [expr {[peek 53266] | (([peek 53265] & 128) << 1)}]
    if {$x > 150 && $x < 250} { return }
    set mph [expr {($mph + 1) & 63}]
    set x [expr {$mx0 - 16 + ([peek [expr {@sin@ + $mph}]] >> 2)}]
    poke 53254 [expr {$x & 255}]
    poke 53255 [expr {$my0 - 8 + ([peek [expr {@sin@ + ((2 * $mph + 16) & 63)}]] >> 3)}]
    poke -14341 [expr {84 + (($frames >> 1) & 1)}]
    poke 53264 [expr {([peek 53264] & 247) | (($x >> 5) & 8)}]
}

proc fx {} {
    global frames flick gt wG wS refl
    if {$frames & 3} { return }
    set e [expr {[peek 53266] | (([peek 53265] & 128) << 1)}]
    if {$e > 180 && $e < 250} { return }
    poke [expr {$gt == @gametbl@ ? $wG : $wS}] [expr {$flick == 0 ? 6 : ($flick == 1 ? 14 : 3)}]
    for {set j 0} {$j < 3} {incr j} {
        set a $refl($j)
        if {$a} {
            fill $a 2 [expr {$flick == 1 ? 9 : 15}]
            fill [expr {$a + 40}] 2 [expr {$flick == 2 ? 9 : 15}]
        }
    }
}

# The hat of the hero on its background.
proc rim {} {
    global hx hy rowAt
    # The black hat goes dark grey where the cell behind it has black: a
    # black wall or roof. Else it stays black, as the hat of the main
    # game.
    set r [rowOf [expr {$hy - 256}]]
    set k 0
    if {$r > 2} {
        # The town of rows 17 to 21 is black behind the hero.
        if {$r >= 17 && $r < 22 && [peek [expr {-16384 + [lindex $rowAt $r] + [colOf $hx]}]] > @sky1@} { set k 11 }
    }
    poke 53285 $k
}

# ---- A level ----

# Plays level n: 1 when its gate is reached, 0 when the night falls.
proc play {n} {
    global cqC cqE
    global glowK glowC glowR glowP glowA starO jobs extra vf ready gt gtNext busy owe nq
    global level first last scene spawnS hx hy vx vy ground dark frames
    global lampsLit lampsAll lit msgT lvlAt lampAt tst tframe stage startDark shotLit shotStreet
    set level $n
    set first [lindex $lvlAt $n]
    set last [expr {[lindex $lvlAt [expr {$n + 1}]] - 1}]
    for {set i 0} {$i < 64} {incr i} { set lit($i) 0 }
    set lampsLit 0
    set lampsAll [expr {([lindex $lampAt [expr {$last + 1}]] - [lindex $lampAt $first]) / 4}]
    set dark $startDark
    set startDark 0
    set stage [expr {min(5, $dark / 1000)}]
    setRange $stage
    # The characters of the street: the title draws its logo on them.
    copy -6144 @chars@ @nchars@
    set nq -1
    set frames 0
    set spawnS $first
    set hy 3200
    set vx 0
    set vy 0
    set ground 0
    raster on @gametbl@
    set gt @gametbl@
    set gtNext 0
    if {$shotLit} { for {set i 0} {$i < 64} {incr i} { set lit($i) 1 } }
    enter [expr {$first + $shotStreet}] 512 0
    while {1} {
        waitFrame
        if {$gtNext != 0} {
            raster on $gtNext
            set gt $gtNext
            set gtNext 0
        }
        readInput
        # A job waits for the frame after the one that gives it.
        set ready $jobs
        set r [step]
        set two 0
        if {($extra || $owe) && $r == 0} {
            # PAL: the second step of the fifth frame, with its sound. It
            # goes only in the first 100 lines after line 250, so that
            # the frame ends in time. Else it goes in the next frame.
            set e [expr {[peek 53266] | (([peek 53265] & 128) << 1)}]
            set e [expr {$e >= 250 ? $e - 250 : $e + 62}]
            if {$e < 100} {
                set r [step]
                soundTick
                set owe 0
                set two 1
            } else {
                set owe 1
            }
        }
        show
        # The work that is not in each frame goes in its own frame: the
        # light of a lamp in the even frames, 3 cells in each; the
        # stage of the night, the bar, the waves, and the light on the
        # hero in the odd frames, one in each.
        incr vf
        set t [expr {$vf & 15}]
        if {$busy || $two} {
            # The step had an event, or the frame had two steps on PAL:
            # the work of the schedule waits.
            set busy 0
        } elseif {$cqC < $cqE} {
            crumbCell
            if {$cqC < $cqE} { crumbCell }
        } elseif {($t & 1) == 0} {
            if {$glowK >= 0} {
                # 3 cells in each even frame: 4 frames for a row.
                lightRow $glowC $glowR $glowP $glowA [expr {min(5, $glowA + 2)}]
                incr glowA 3
                if {$glowA > 5} {
                    incr glowR
                    incr glowP 11
                    set glowA -5
                }
                if {$glowP >= @pool@ + 110} { set glowK -1 }
            }
        } elseif {$t == 3 && $nq >= 0} {
            stageApply
        } elseif {$ready != 0} {
            job
        } elseif {$t == 1} {
            nightStage
        } elseif {$t == 9} {
            nightBar
        } elseif {($t & 7) == 5} {
            rim
        }
        soundTick
        fx
        mothStep
        if {$msgT > 0} {
            incr msgT -1
            if {$msgT == 0} { clearRows 2 2 }
        }
        if {$r == 1} { return 1 }
        if {$r == 2} { return 0 }
        if {$tst && $frames > $tframe} { return 0 }
    }
}

proc waitFrames {n} {
    for {set i 0} {$i < $n} {incr i} { waitFrame }
}

# ---- The title and the end ----

# The logo of the title in rows 3 to 6 of the bitmap, with the codes
# and the tables of the logo.
proc logoRows {} {
    set i 0
    set b -7232
    while {$i < 160} {
        set k [peek [expr {@logo@ + $i}]]
        copy $b [expr {@lpat@ + 8 * $k}] 8
        poke [expr {-15240 + $i}] [peek [expr {@lscr@ + $k}]]
        poke [expr {-10120 + $i}] [peek [expr {@lcol@ + $k}]]
        incr i
        incr b 8
    }
}

# The title: the logo in rows 3 to 6, the text on the bands of the dusk,
# the roofs of the town, the hero on the cobbles, and a line of text that
# moves to the left, one pixel each frame, with the fine scroll of $D016
# in row 23.
proc title {} {
    global tst demo frames vf
    blank
    clearRows 0 24
    # A copy of the characters of the street at $F000 for rows 12 to
    # 22: the logo takes the place of the first 24 at $E800.
    copy -4096 @chars@ @nchars@
    logoRows
    at 7 2 1
    puts -nonewline "Night falls on a hill town, and you"
    at 8 2 1
    puts -nonewline "carry the last flame. Light each lamp"
    at 9 2 1
    puts -nonewline "of a street before the night comes."
    at 11 10 7
    puts -nonewline "Press fire to start"
    # The hills in rows 12 to 16, and the town in rows 17 to 21.
    for {set r 0} {$r < 5} {incr r} {
        layerRow [expr {-15904 + 40 * $r}] [expr {@far@ + @farW@ * $r}] @farW@ 0
        layerRow [expr {-15704 + 40 * $r}] [expr {@near@ + @nearW@ * $r}] @nearW@ 0
    }
    fill -15504 40 @cobble@
    for {set i 1} {$i < 40} {incr i 2} { poke [expr {-15504 + $i}] @cobble2@ }
    blitRows 12 22
    fill -9320 40 7
    at 24 2 3
    puts -nonewline "Lamplighter (C) 2026 Jeremy Collins"
    poke -14344 72
    poke -14343 80
    poke -14340 64
    poke 53248 172
    poke 53249 206
    poke 53256 172
    poke 53257 206
    poke 53250 180
    poke 53251 188
    poke 53264 0
    poke 53269 19
    raster on @titletbl@
    if {$tst} { return }
    set p 0
    set fine 7
    set t 0
    while {1} {
        waitFrame
        incr vf
        music
        incr frames
        incr t
        set g [expr {($frames >> 2) & 3}]
        poke -14343 [expr {80 + ($g == 3 ? 1 : $g)}]
        incr fine -1
        if {$fine < 0} {
            set fine 7
            copy -14440 -14439 39
            set ch [peek [expr {@scroll@ + $p}]]
            if {$ch == 0} {
                set p 0
                set ch 32
            } else {
                incr p
            }
            poke -14401 $ch
        }
        poke @scrollv@ [expr {16 | $fine}]
        if {$demo} {
            if {$t > 120} { break }
        } elseif {[fire]} {
            break
        }
    }
    while {[fire]} {}
    poke @scrollv@ 16
    blank
}

proc message {col color} {
    clearRows 2 2
    at 2 $col $color
}

# ---- The start ----

video
palCheck
musicOn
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
            message 2 1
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
