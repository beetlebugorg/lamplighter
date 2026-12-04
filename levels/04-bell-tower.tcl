# Bell Tower: boards that break over the water, and a climb to the bells.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {Bell Tower} {
    street Square {
        blocks {{0 196 472}}
        ledges {{90 166 160} {200 140 270}}
        lamps {{235 110}}
        springs {{360 196}}
        oil {{150 115} {309 121}}
    }
    street Stairwell {
        blocks {{0 196 90} {380 196 472}}
        lamps {{430 166}}
        crumbles {{100 176 160} {180 150 240} {260 124 320} {330 150 380}}
        water {{90 380}}
        oil {{145 155} {307 113}}
    }
    street Belfry {
        blocks {{0 196 472}}
        ledges {{60 160 130} {160 124 230} {270 92 340} {370 60 440}}
        lamps {{405 30} {100 130}}
        oil {{145 105} {307 45}}
    }
    goal time 13
}
