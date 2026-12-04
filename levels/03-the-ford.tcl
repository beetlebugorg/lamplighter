# The Ford: boats that swing over the ford.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {The Ford} {
    street Bank {
        blocks {{0 196 110} {390 196 472}}
        lamps {{60 166} {430 166}}
        boats {{140 190 196 120 110}}
        water {{110 390}}
        oil {{162 173} {278 179}}
    }
    street Shallows {
        blocks {{0 196 80} {420 196 472}}
        ledges {{196 150 276}}
        lamps {{236 120}}
        boats {{90 190 146 90 90} {300 190 356 -80 100}}
        water {{80 420}}
        oil {{161 116} {292 92}}
    }
    street {Far Bank} {
        blocks {{0 196 472}}
        ledges {{160 160 230} {270 128 340}}
        lamps {{300 98} {440 166}}
        oil {{145 141} {307 117}}
    }
    goal oil all
}
