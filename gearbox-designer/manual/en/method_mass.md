# Mass

The app gives two different masses. Do not mix them up:

- The **calculated mass** is found from the main dimensions of the parts. The app ranks the designs by this mass only.
- The **installed mass** is the mass of a gearbox with all its parts. The app makes a rough estimate of it and shows it under the heading {{ui mass_heading}}. This estimate does not affect the ranking.

## Calculated mass

The app treats every part as a simple shape:

- A gear is a certain share of a solid cylinder, because its body is made thinner and has holes.
- The ring is a hollow cylinder.
- The carrier consists of two plates and the pins.
- The shafts are tubes.
- The mass of the bearings follows from their bores.
- The housing is a thin shell around all gears.

A share for the seals, the pipes and the bolts is added to the total:

{{formula study.mass 1}}

The mass of the housing follows from this formula:

{{formula study.mass 2}}

| Symbol | What does it describe? |
| --- | --- |
| $a_{1}$ | The centre distance of the first stage |
| $D_{z}$ | The diameter of the housing |
| $L_{g}$ | The length of the housing |
| $t_{w}$ | The wall thickness |
| $f_{h}$ | The share added for ribs and flanges |

In the chosen design of the T700 example the mass divides among the parts like this:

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

The two heaviest rows are not the gears but the housing and the shafts. The propeller shaft and its flange are {{value study.mass.m_shaft,prop}} of the shafts. If you want to reduce the mass, look at these two first. The housing becomes heavier as the centre distance and the ring diameter grow. The propeller shaft becomes heavier as the load of the propeller grows.

This model is rough and has not been adjusted to the mass of real gearboxes. It is useful for comparing two designs calculated in the same way. Do not use it on its own as an estimate of the mass.

## Estimate of the installed mass

A gearbox drawn in detail is heavier than the calculated mass. The T700 example shows this. When its gearbox was drawn with all its parts, the mass came to 109.72 kg. The design the app had found for the same engine had 78.71 kg. The gears of both were rated at full torque for the whole life. With the mission profile the app now finds a lighter design, {{value study.select.m_total}}. The table compares the two gearboxes rated in the same way:

| Part of the mass | Calculated | Detailed drawing | Difference |
| --- | --: | --: | --: |
| Gears, shafts, bearings and housing | 65.56 kg | 87.97 kg | 22.41 kg |
| Accessory drives | 6.00 kg | 10.09 kg | 4.09 kg |
| Oil system, fasteners and allowances | 7.16 kg | 11.66 kg | 4.50 kg |
| Total | 78.71 kg | 109.72 kg | 31.01 kg |

Most of the difference does not come from new parts. The same parts become heavier when they are drawn in detail. The ratio of the two masses is 1.394. For the T700 engine the app multiplies the calculated mass by this factor. For another engine it does not use the factor, because the factor comes from a single gearbox. The connection from the engine to the input shaft, the oil cooler and the oil tank are in neither of the two masses.

One example is not much, so the app also gives a **range**. The range comes from published mass relations:

| Relation | For which gearboxes? | Is it part of the range? |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | aircraft gearboxes (NASA CR-159481, PDF p. 47, equation 29) | yes, between 1,000 and 2,500 hp |
| {{ui mass_rel_nnep}} | turboprop gearboxes (NASA TM-83458, PDF pp. 7 and 40) | yes, between 1,000 and 2,500 hp |
| {{ui mass_rel_afdd00}} | main rotor drives of helicopters (NASA TP-2015-218751, p. 236) | no, for comparison only |

This range of power was published for the dimensions of the gearbox (NASA TM-83458). That it also holds for the mass is an assumption of the app. If the power of your engine is outside it, the app gives no range for the mass.

The relations come from other gearboxes. This is why the lower end of the range can fall below the calculated mass. The relations use the rated power only. If the torque limit of the engine is above the rated torque, your gearbox will be heavier than these relations say.

## How far can you trust this mass?

A comparison needs a turboprop gearbox that has been weighed. The app has no such data. The nearest data is an upper limit. The gearbox of the CT7-9B turboprop, with its attachments and its front support structure, weighs at most 170.5 kg. This number is the difference between the dry masses of the CT7-9B and CT7-2A engines (EASA TCDS IM.E.010, issue 10, p. 10).

| Engine | Mass calculated by the app | Published mass |
| --- | --: | --- |
| CT7-9 (M3) | {{value ct7.arch.select.m_total,M3}} | at most 170.5 kg |
| T56-A-1 (M1) | {{value t56.arch.select.m_total,M1}} | 254.9 kg (T56-A-14 of the same family: NASA CR-168115, PDF p. 105) |

The mass of the app can come out too high. So do not rely on the mass itself but on the difference between designs.
