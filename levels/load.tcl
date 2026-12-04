# Sources the core, then the level files of this folder in the order of
# `files`. Each level file calls `level NAME BODY`, and `level` checks the
# body with `parseLevel` of the core and adds the level to ::levels. A
# fault in a file gives an error with the file and the line. The web
# build reads app files only with `source`, so the files are Tcl.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

namespace eval levelfiles {
    variable dir [file dirname [info script]]
    variable files {
        01-lantern-lane 02-mill-steps 03-the-ford 04-bell-tower 05-hilltop
        06-rooftops 07-the-canal 08-market-square 09-old-wall 10-lantern-hill
    }
}
source [file join $levelfiles::dir .. core load.tcl]

proc level {name body} {
    set f [info frame -1]
    set file [expr {[dict exists $f file] ? [file tail [dict get $f file]] : "level"}]
    set line [expr {[dict exists $f line] ? [dict get $f line] : 1}]
    lappend ::levels [parseLevel $name $body $file $line]
}

set levels {}
foreach f $levelfiles::files { source [file join $levelfiles::dir $f.tcl] }
unset f
