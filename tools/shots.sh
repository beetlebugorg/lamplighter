#!/bin/sh
# Makes the captures of the docs and the README with ztk, headless:
# one PNG for each scene of tools/shot.tcl.
#
#     tools/shots.sh OUT [ZTK]
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later
set -eu
out=${1:?usage: tools/shots.sh OUT [ZTK]}
ztk=${2:-ztk}
here=$(dirname "$0")
mkdir -p "$out"
for name in title lamp tabs night run street picker; do
    "$ztk" --headless --exit-after-frames 3 --screenshot "$out/$name.png" "$here/shot.tcl" "$name" > /dev/null
    echo "shot: $out/$name.png"
done
