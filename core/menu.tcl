# The menus of the title and of the pause: the entries, the move of the
# selection, and the entry under a point. The view draws them. No Tk, no
# clock, no file, no random.
#
# The title has Continue, Streets (the picker), Best times, Endless
# street, and Quit
# when the host can quit (app(quit) is 1). The pause has Resume,
# Restart, and Title.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

# The rows of a menu on the canvas: the y of the first row and the step.
set menuRows {title {80 17} pause {104 20}}

proc titleEntries {} {
    set e {continue levels times run}
    if {[info exists ::app(quit)] && $::app(quit)} { lappend e quit }
    return $e
}
proc pauseEntries {} { list resume restart title }

# The entry d places from cur in entries, kept inside the list.
proc menuMove {entries cur d} {
    set i [lsearch -exact $entries $cur]
    if {$i < 0} { return [lindex $entries 0] }
    set i [expr {max(0, min([llength $entries] - 1, $i + $d))}]
    lindex $entries $i
}

# The entry of menu kind (title or pause) at the canvas y, or "".
proc menuAt {kind entries y} {
    lassign [dict get $::menuRows $kind] y0 dy
    set i [expr {int(floor(($y - $y0 + $dy / 2.0) / $dy))}]
    if {$i < 0 || $i >= [llength $entries]} { return "" }
    lindex $entries $i
}

# The y of the row of entry i of menu kind.
proc menuY {kind i} {
    lassign [dict get $::menuRows $kind] y0 dy
    expr {$y0 + $i * $dy}
}
