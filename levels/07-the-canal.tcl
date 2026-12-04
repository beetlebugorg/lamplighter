# The canal: a lock with a boat, a towpath with a spring, and a footbridge of boards.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {The Canal} {
    street Lock {
        blocks {{0 196 120} {360 196 472}}
        lamps {{60 166} {420 166}}
        boats {{140 190 200 70 130}}
        water {{120 360}}
    }
    street Towpath {
        blocks {{0 196 472}}
        ledges {{240 120 320}}
        lamps {{280 90} {420 166}}
        springs {{200 196}}
    }
    street Footbridge {
        blocks {{0 196 100} {380 196 472}}
        lamps {{240 146} {430 166}}
        crumbles {{100 186 180} {200 176 280} {300 186 380}}
        water {{100 380}}
    }
}
