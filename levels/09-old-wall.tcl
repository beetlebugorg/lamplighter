# Old wall: an arch with a board, the rampart over a moat in the wind,
# and the watchtower.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {Old Wall} {
    street {Gate Arch} {
        blocks {{0 196 140} {140 150 200} {200 196 472}}
        lamps {{170 120} {280 110}}
        crumbles {{240 140 320}}
        oil {{150 139} {309 90}}
    }
    street Rampart {
        blocks {{0 196 60} {60 146 200} {260 146 400} {400 196 472}}
        lamps {{130 116} {330 116}}
        water {{200 260}}
        winds {{150 300 1.0 160}}
        oil {{140 100} {313 135}}
    }
    street Watchtower {
        blocks {{0 196 472}}
        ledges {{60 100 140} {180 130 250} {290 100 360}}
        lamps {{100 70} {325 70}}
        springs {{80 196}}
        oil {{145 64} {307 70}}
    }
    goal oil all
}
