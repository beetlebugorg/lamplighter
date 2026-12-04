# Sources the core of Lamplighter in its order. The view, the tests, and
# the tools source this file. No Tk, no clock, no file, no random.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

foreach f {levels color progress hazards play run route menu} {
    source [file join [file dirname [info script]] $f.tcl]
}
unset f
