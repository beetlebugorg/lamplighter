# Market square: the awnings of the stalls, a fountain with a spring,
# and the clock with a lift.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {Market Square} {
    street Stalls {
        blocks {{0 196 472}}
        ledges {{60 160 130} {170 160 240} {280 160 350}}
        lamps {{95 130} {315 130}}
        oil {{150 130} {309 131}}
    }
    street Fountain {
        blocks {{0 196 160} {160 166 312} {312 196 472}}
        ledges {{200 70 272}}
        lamps {{236 40} {400 166}}
        springs {{236 166}}
        oil {{153 149} {296 46}}
    }
    street Clock {
        blocks {{0 196 472}}
        ledges {{100 150 170} {200 110 270} {300 70 370}}
        lamps {{335 40} {135 120} {405 60}}
        lifts {{380 190 430 100 240}}
        oil {{145 136} {307 44}}
    }
    goal time 13
}
