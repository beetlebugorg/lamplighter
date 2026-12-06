# Builds the docs site from docs/*.md into a folder: one HTML page for
# each Markdown file, with the menu of the site, and the copy of the
# static files of docs/site/. The Markdown is a small subset: headings,
# paragraphs, lists, fenced code, tables, pictures, links, `code`, and
# **strong**. A link to NAME.md becomes NAME.html. The comment
# <!-- streets --> becomes the table of the streets of core/levels.tcl.
#
#     ztcl --allow file,channels --tclsh tools/site.tcl OUT
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set root [file normalize [file join [file dirname [info script]] ..]]
source [file join $root core load.tcl]
set out [file normalize [lindex $argv 0]]
file mkdir $out

# The pages: {file title link}, in the order of the links of the header.
# The home page has no link: the logo of the header goes there.
set pages {
    README.md "Lamplighter" ""
    how-to-play.md "How to play" "How to play"
    tutorial.md "Tutorial" "Tutorial"
    levels.md "Levels" "Levels"
    build.md "Build from source" "Build"
}

proc esc {s} { string map {& &amp; < &lt; > &gt; \" &quot;} $s }

# The inline forms of one line of text.
proc inline {s} {
    set s [esc $s]
    # Code first, so its text gets no other form.
    set parts [split $s `]
    set r ""
    set i 0
    foreach p $parts {
        if {$i % 2} { append r "<code>$p</code>" } else { append r [span $p] }
        incr i
    }
    return $r
}
proc span {s} {
    regsub -all {!\[([^\]]*)\]\(([^)]+)\)} $s {<img src="\2" alt="\1">} s
    regsub -all {\[([^\]]+)\]\(([^)#]+)\.md(#[^)]*)?\)} $s {[\1](\2.html\3)} s
    regsub -all {\(README\.html} $s {(index.html} s
    regsub -all {\[([^\]]+)\]\(([^)]+)\)} $s {<a href="\2">\1</a>} s
    regsub -all {\*\*([^*]+)\*\*} $s {<strong>\1</strong>} s
    return $s
}

# The table of the streets, from the data of the game.
proc streetsTable {} {
    set r "<table><thead><tr><th>#</th><th>Street</th><th>Kind</th><th>Pieces</th><th>Modifiers</th><th>Theme</th></tr></thead><tbody>\n"
    for {set n 5} {$n < [count]} {incr n} {
        lassign [streetOf $n] name seed len style mods theme
        set m [join [lmap x $mods { dict get $::modName $x }] ", "]
        append r "<tr><td>[expr {$n + 1}]</td><td>[esc $name]</td><td>[esc [levelIdea $n]]</td><td>$len</td><td>[esc $m]</td><td>[esc [themeName $theme]]</td></tr>\n"
    }
    append r "</tbody></table>\n"
}

proc row {line} {
    set cells [split [string trim [string trim $line] |] |]
    lmap c $cells { inline [string trim $c] }
}

proc convert {text} {
    set html ""
    set lines [split $text \n]
    set n [llength $lines]
    set para {}
    set i 0
    proc flushPara {} {
        upvar 1 para para html html
        if {[llength $para]} { append html "<p>[inline [join $para " "]]</p>\n"; set para {} }
    }
    while {$i < $n} {
        set line [lindex $lines $i]
        if {[string trim $line] eq "<!-- streets -->"} { flushPara; append html [streetsTable]; incr i; continue }
        if {[string match "<!--*" [string trim $line]]} { incr i; continue }
        if {[string match "```*" $line]} {
            flushPara
            set code {}
            incr i
            while {$i < $n && ![string match "```*" [lindex $lines $i]]} { lappend code [esc [lindex $lines $i]]; incr i }
            append html "<pre><code>[join $code \n]</code></pre>\n"
            incr i; continue
        }
        if {[regexp {^(#{1,4}) (.*)$} $line -> hashes title]} {
            flushPara
            set l [string length $hashes]
            set id [string trim [regsub -all {[^a-z0-9]+} [string tolower $title] -] -]
            append html "<h$l id=\"$id\">[inline $title]</h$l>\n"
            incr i; continue
        }
        if {[regexp {^\s*\|} $line]} {
            flushPara
            set head [row $line]
            incr i 2
            append html "<table><thead><tr>[join [lmap c $head { set _ "<th>$c</th>" }] ""]</tr></thead><tbody>\n"
            while {$i < $n && [regexp {^\s*\|} [lindex $lines $i]]} {
                append html "<tr>[join [lmap c [row [lindex $lines $i]] { set _ "<td>$c</td>" }] ""]</tr>\n"
                incr i
            }
            append html "</tbody></table>\n"
            continue
        }
        if {[regexp {^(\s*)([-*]|\d+\.) (.*)$} $line -> ind mark item]} {
            flushPara
            set tag [expr {[string is integer [string trimright $mark .]] ? "ol" : "ul"}]
            append html "<$tag>\n"
            while {$i < $n && [regexp {^\s*([-*]|\d+\.) (.*)$} [lindex $lines $i] -> mark item]} {
                set item [list $item]
                incr i
                while {$i < $n && [regexp {^\s{2,}(\S.*)$} [lindex $lines $i] -> more]} { lappend item $more; incr i }
                append html "<li>[inline [join $item " "]]</li>\n"
            }
            append html "</$tag>\n"
            continue
        }
        if {[string trim $line] eq ""} { flushPara; incr i; continue }
        lappend para [string trim $line]
        incr i
    }
    flushPara
    return $html
}

set f [open [file join $root docs site page.html]]
set template [read $f]
close $f
foreach {md title -} $pages {
    set f [open [file join $root docs $md]]
    set body [convert [read $f]]
    close $f
    set name [expr {$md eq "README.md" ? "index.html" : "[file rootname $md].html"}]
    set menu ""
    foreach {m - link} $pages {
        if {$link eq ""} continue
        set href "[file rootname $m].html"
        append menu "<a href=\"$href\"[expr {$m eq $md ? { aria-current="page"} : {}}]>[esc $link]</a>"
    }
    append menu "<a class=\"bb-keep\" href=\"play/\">Play</a>"
    set page [string map [list @TITLE@ [esc $title] @MENU@ $menu @BODY@ $body] $template]
    set f [open [file join $out $name] w]
    puts -nonewline $f $page
    close $f
    puts "site: $name"
}
file copy -force [file join $root docs site style.css] [file join $out style.css]
file delete -force [file join $out kit]
file copy -force [file join $root docs site kit] [file join $out kit]
file mkdir [file join $out play]
file copy -force [file join $root docs site play index.html] [file join $out play index.html]
