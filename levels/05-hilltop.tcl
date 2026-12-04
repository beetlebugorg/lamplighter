# Hilltop: each part of the levels before it, on the top of the hill.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level Hilltop {
    street Orchard {
        blocks {{0 196 130} {210 176 300} {380 196 472}}
        lamps {{255 146} {430 166}}
        springs {{100 196}}
        water {{130 210} {300 380}}
        oil {{150 145} {306 165}}
    }
    street Ridge {
        blocks {{0 196 70} {410 196 472}}
        lamps {{240 60}}
        boats {{80 186 160 100 120} {250 160 330 -110 140}}
        crumbles {{190 120 240}}
        water {{70 410}}
        oil {{141 172} {263 59}}
    }
    street Summit {
        blocks {{0 196 472}}
        ledges {{110 166 180} {220 136 290} {330 106 400}}
        lamps {{365 76} {150 136} {40 166}}
        springs {{40 196}}
        oil {{145 130} {307 62}}
    }
    goal oil all
}
