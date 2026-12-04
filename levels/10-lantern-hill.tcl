# Lantern hill: a path of steps, terraces over the water under a
# falling tile, and the crown of the hill.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {Lantern Hill} {
    street Path {
        blocks {{0 196 100} {100 176 200} {200 156 300} {300 176 472}}
        lamps {{150 146} {250 126} {420 146}}
        oil {{150 147} {309 110}}
    }
    street Terraces {
        blocks {{0 196 80} {380 196 472}}
        ledges {{280 140 360}}
        lamps {{230 136} {320 110}}
        boats {{90 186 150 60 100}}
        crumbles {{200 166 260}}
        water {{80 380}}
        tiles {{320 0 160}}
        oil {{195 163} {330 106}}
    }
    street Crown {
        blocks {{0 196 472}}
        ledges {{70 160 140} {170 124 240} {270 88 340} {150 60 230}}
        lamps {{190 30} {305 58} {420 166}}
        springs {{380 196}}
        oil {{151 98} {301 64}}
    }
    goal time 13
}
