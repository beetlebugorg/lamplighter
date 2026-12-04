# Mill Steps: water, ledges, and a spring by the mill.
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later

level {Mill Steps} {
    street Millrace {
        blocks {{0 196 150} {250 196 472}}
        ledges {{150 170 250}}
        lamps {{200 140} {400 166}}
        water {{150 250}}
        oil {{150 154} {309 185}}
    }
    street Mill {
        blocks {{0 196 472}}
        ledges {{120 160 200} {230 124 310} {340 88 420}}
        lamps {{380 58}}
        springs {{60 196}}
        oil {{145 71} {307 56}}
    }
    street Granary {
        blocks {{0 196 120} {120 150 240} {240 196 472}}
        lamps {{180 120} {360 166}}
        oil {{145 103} {307 156}}
    }
    goal time 13
}
