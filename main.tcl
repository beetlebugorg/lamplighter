# Lamplighter: light the lamps of a hill town before the night comes.
# Sources the core, the view, the input, and the host, then shows the
# title and starts the frames.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

set here [file dirname [info script]]
source [file join $here levels load.tcl]
foreach f {view input host} { source [file join $here ui $f.tcl] }
unset f
wm title . Lamplighter
title
host::start
tick
