# The plugin of the docs site for Flight Manual (site.fm). The comment
# <!-- streets --> of a page becomes the table of the streets of the
# generator, from the data of core/levels.tcl and core/color.tcl. The
# plugin runs the two files in its safe interpreter: they only define
# data and procs, and no proc of the name of a hook.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

foreach f {core/levels.tcl core/color.tcl} {
    namespace eval :: [fm::read $f]
}

proc source {page text} {
    if {[string first "<!-- streets -->" $text] < 0} { return $text }
    return [string map [list "<!-- streets -->" [streets]] $text]
}

# One row for each street of the generator, as a Markdown table.
proc streets {} {
    set rows "| # | Street | Kind | Pieces | Modifiers | Theme |\n|---|---|---|---|---|---|\n"
    for {set n 5} {$n < [count]} {incr n} {
        lassign [streetOf $n] name seed len style mods theme
        set m [join [lmap x $mods { dict get $::modName $x }] ", "]
        set r [list [expr {$n + 1}] $name [levelIdea $n] $len $m [themeName $theme]]
        append rows "| [join [lmap c $r { string map {| \\|} $c }] { | }] |\n"
    }
    return $rows
}

# The play page comes from the workflow (the web build of the game), so
# the build does not know it as a page: a link to play/ stays as it is.
proc link {page href} {
    if {$href eq "play/"} { return play/ }
    return ""
}

# The anchors of the old site. The old builder made the id of a heading
# from its text: lower case, with each run of other characters as "-".
# Flight Manual follows the rule of GitHub, so "v0.4.0" is v040 and was
# v0-4-0. A heading with another old id gets an empty element with the
# old id before it, so a link to the old anchor keeps its place.
proc html {page body} { oldAnchors $body }

proc oldAnchors {body} {
    set out ""
    set at 0
    while {[regexp -start $at -indices {<h[1-6] id="([^"]*?)"[^>]*?>(.*?)(?:<a class="anchor"|</h[1-6]>)} $body all id text]} {
        set new [string range $body {*}$id]
        set t [regsub -all {<[^>]*>} [string range $body {*}$text] ""]
        set t [string map {&amp; & &lt; < &gt; > &quot; \" &#39; '} $t]
        set old [string trim [regsub -all {[^a-z0-9]+} [string tolower $t] -] -]
        append out [string range $body $at [expr {[lindex $all 0] - 1}]]
        if {$old ne "" && $old ne $new} { append out "<span id=\"$old\"></span>" }
        append out [string range $body {*}$all]
        set at [expr {[lindex $all 1] + 1}]
    }
    append out [string range $body $at end]
    return $out
}
