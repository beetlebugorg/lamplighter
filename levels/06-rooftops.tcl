# Rooftops: chimneys, gutters over the water with a falling tile, and a
# weathervane in the wind.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level Rooftops {
    street Chimneys {
        blocks {{0 196 120} {120 170 220} {220 146 300} {300 170 472}}
        ledges {{340 120 420}}
        lamps {{180 140} {380 90}}
        oil {{136 132} {322 136}}
    }
    street Gutters {
        blocks {{0 196 90} {150 180 250} {310 160 472}}
        lamps {{200 150} {430 130}}
        water {{90 150} {250 310}}
        tiles {{380 0 150}}
        oil {{126 130} {263 114}}
    }
    street Weathervane {
        blocks {{0 196 472}}
        ledges {{80 166 150} {170 136 240} {260 106 330}}
        lamps {{295 76} {60 166}}
        winds {{140 340 -0.9 200}}
        oil {{64 88} {253 83}}
    }
    goal time 14
}
