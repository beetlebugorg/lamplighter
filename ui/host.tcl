# The host of Lamplighter on a desktop, a phone, and the web: the save
# file, the touch screen, and the fit of the game to the screen.
#
# - The save: the dict of app(save) goes into the save "lamplighter" of
#   `ztk::game save` at each change: a file in the data folder of the
#   app. On the web, the page keeps the text of app(save) in the local
#   storage of the browser and gives it back in app(webSave). With no
#   `ztk::game`, it goes into lamplighter.save in `tk appdata` (the
#   current folder when there is none). At the start, the game reads the
#   save of `ztk::game load`, else the file lamplighter.save of version
#   0.1.0.
# - A touch screen (`tk touchscreen`, or app(touch) set to 1 by the
#   page): app(touch) is 1, the screen stays in landscape, and the game
#   fills the screen inside `tk insets` at the largest zoom
#   (`wm attributes . -zoom`) that fits.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

namespace eval host {
    variable zoom 1.0
    variable fitting 0
}

proc host::savefile {} {
    if {[catch {tk appdata} dir] || $dir eq ""} { return lamplighter.save }
    return [file join $dir lamplighter.save]
}
proc host::hasGameSave {} { expr {[info commands ::ztk::game] ne ""} }
proc host::store {args} {
    if {[hasGameSave] && ![catch {ztk::game save lamplighter $::app(save)}]} return
    if {[info commands ::open] eq ""} return
    catch {
        set f [open [savefile] w]
        puts -nonewline $f $::app(save)
        close $f
    }
}
proc host::load {} {
    # The web page gives the save that it keeps in the browser.
    if {[info exists ::app(webSave)] && $::app(webSave) ne "" && [restore $::app(webSave)]} { save; title; return }
    if {[hasGameSave] && ![catch {ztk::game load lamplighter {}} data] && [dict size $data] && [restore $data]} { title; return }
    if {[info commands ::open] eq "" || [catch {open [savefile]} f]} return
    set data [read $f]
    close $f
    if {$data ne "" && [restore $data]} { save; title }
}

# The largest zoom at which the game fits inside the insets, with the
# game in the middle.
proc host::fit {} {
    variable zoom
    variable fitting 0
    set i [tk insets .]
    set w [expr {[winfo width .] * $zoom}]
    set h [expr {[winfo height .] * $zoom}]
    set sx [expr {max([dict get $i left], [dict get $i right]) * $zoom}]
    set sy [expr {max([dict get $i top], [dict get $i bottom]) * $zoom}]
    set rw [expr {[winfo reqwidth .] - 2 * [. cget -padx]}]
    set rh [expr {[winfo reqheight .] - 2 * [. cget -pady]}]
    if {$rw <= 1 || $rh <= 1 || $w <= 1 || $h <= 1} return
    set nz [expr {min(($w - 2 * $sx) / double($rw), ($h - 2 * $sy) / double($rh))}]
    set nz [expr {round(max(0.5, min(4.0, $nz)) * 100) / 100.0}]
    # A change under 0.02 is a rounding of the size, so a resize cannot
    # start a loop of fits.
    if {abs($nz - $zoom) >= 0.02} {
        set zoom $nz
        wm attributes . -zoom $zoom
    }
    set px [expr {max(int(($w / $zoom - $rw) / 2), int(ceil($sx / $zoom)))}]
    set py [expr {max(int(($h / $zoom - $rh) / 2), int(ceil($sy / $zoom)))}]
    if {abs($px - [. cget -padx]) > 1 || abs($py - [. cget -pady]) > 1} {
        . configure -padx $px -pady $py
    }
}
proc host::later {} {
    variable fitting
    if {$fitting} return
    set fitting 1
    # Not `after idle`: the game has a timer at each frame, and idle
    # scripts run only when no other work is due.
    after 0 host::fit
}

proc host::start {} {
    trace add variable ::app(save) write host::store
    load
    if {!$::app(touch) && ![catch {tk touchscreen} t] && $t} { set ::app(touch) 1 }
    # Quit is an entry of the title on a desktop. The web page sets
    # app(quit) to 0 before the game starts.
    if {![info exists ::app(quit)]} { set ::app(quit) [expr {!$::app(touch)}] }
    if {$::g(state) eq "title"} title
    if {!$::app(touch) || [catch {tk insets .}]} return
    catch { wm attributes . -orientation landscape }
    update idletasks
    fit
    bind . <<Insets>> {+host::later}
    bind . <Configure> {+if {"%W" eq "."} host::later}
}
