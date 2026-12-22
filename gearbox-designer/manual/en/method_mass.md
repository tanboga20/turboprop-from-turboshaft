# Mass

The designs are compared by their mass. The app gives two different masses, and they must not be mixed up:

- The **total mass** is computed from the main dimensions of the parts. The choice and the ranking use only this one.
- {{ui mass_heading}} says about how many kilograms a real gearbox would weigh. It takes no part in the ranking.

## The total mass

Each part is represented by a simple shape. A gear is a certain share of a solid cylinder, because its body is thinned and drilled. The ring gear is a ring, the carrier is two plates and the pins, the shafts are tubes. The mass of the bearings follows from their bores, that of the housing from a thin-walled shell around the two axes. Last, a share is added to the total for the seals, tubes and bolts:

{{formula study.mass 1}}

The relation for the housing is the following. $a_{1}$ is the centre distance, $D_{z}$ the diameter that encloses the housing, $L_{g}$ its length, $t_{w}$ its wall thickness and $f_{h}$ the share of the ribs and flanges:

{{formula study.mass 2}}

In the selected design of the T700 study the mass is divided as follows:

| Part | Mass |
| --- | --: |
| {{ui part_m_pinion}} | {{value study.mass.m_pinion}} |
| {{ui part_m_gear}} | {{value study.mass.m_gear}} |
| {{ui part_m_sun}} | {{value study.mass.m_sun}} |
| {{ui part_m_planets}} | {{value study.mass.m_planets}} |
| {{ui part_m_ring}} | {{value study.mass.m_ring}} |
| {{ui part_m_carrier}} | {{value study.mass.m_carrier}} |
| {{ui part_m_shafts}} | {{value study.mass.m_shafts}} |
| {{ui part_m_bearings}} | {{value study.mass.m_bearings}} |
| {{ui part_m_housing}} | {{value study.mass.m_housing}} |
| {{ui part_m_accessory}} | {{value study.mass.m_accessory}} |
| {{ui part_m_misc}} | {{value study.mass.m_misc}} |
| Total | {{value study.mass.m_total}} |

The two heaviest items are not the gears but the housing and the shafts. Of the shafts, {{value study.mass.m_shaft,prop}} are the propeller shaft and its flange. To lower the mass, look at these first: the housing grows with the centre distance and the diameter of the ring gear, the propeller shaft with the load of the propeller.

This model is rough and has not been adjusted to real gearboxes. It serves to compare two designs computed by the same rules. It should not be used on its own as an estimate of the mass.

## The estimated installed mass

In the detail design the gearbox becomes heavier: the accessory drives, the oil hardware, the fasteners and the allowances weigh more than the rough model takes for them. The app accounts for this with a single factor. The factor is the mass of the detailed design of the earlier T700 study divided by the mass of the design the app finds for the same duty. The input drive, the oil cooler and the oil tank are not in this mass.

As the factor comes from a single design, a **band** is given beside the estimate. The band compares the estimate with published mass relations:

| Relation | What it was derived for | In the band |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | aircraft gearboxes (NASA CR-159481, PDF p. 47, equation 29) | between 1,000 and 2,500 hp |
| {{ui mass_rel_nnep}} | turboprop gearboxes (NASA TM-83458, PDF p. 7 and 40) | between 1,000 and 2,500 hp |
| {{ui mass_rel_afdd00}} | the main rotor drives of helicopters (NASA TP-2015-218751, p. 236) | no, for comparison only |

The power range is the one NASA TM-83458 gives for the dimensions of the gearbox; using it for the mass as well is an assumption of the app. If your power is outside this range, no band is given.

The relations were derived from other gearboxes, so the lower end of the band can fall below the total mass. If the torque limit of the engine is above its rated torque, your gearbox is heavier than these relations say, because they know the rated power only.

## How reliable it is

The app has no turboprop gearbox that has been weighed and can be compared with this calculation. The nearest published figure is an upper bound: the gearbox of the CT7-9B turboprop weighs at most 170.5 kg together with its accessory pads, its drive shaft and the front structure (the difference of the dry masses of the CT7-9B and the CT7-2A engines: EASA TCDS IM.E.010, Issue 10, p. 10). The M3 design the app finds for the same engine has a total mass of {{value ct7.arch.select.m_total,M3}}, so it is heavier than the real gearbox.

The mass of the app can therefore come out too high. Use the difference between the options, not the absolute value.
