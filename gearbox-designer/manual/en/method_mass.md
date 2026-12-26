# Mass

The app gives two different masses. Do not mix them up:

- The **calculated mass** is the mass of the drawn parts. It holds the gears, the shafts, the bearings, the housing, the bolts and the pins. The app ranks the designs by this mass only.
- The **installed mass** is the mass of a gearbox with all its equipment. The app makes a rough estimate of it and shows it under the heading {{ui mass_heading}}. This estimate does not affect the ranking.

The accessory drives, the oil system, the seals and the sensors are not in the calculated mass.

## Calculated mass

The app finds this mass in two steps.

**1. Search estimate.** The app compares thousands of designs. Drawing them all would take too long. It therefore divides every part into simple volumes with the dimensions of its drawing and adds them up:

{{formula study.mass 1}}

{{formula study.mass 2}}

$\rho_{i}$ is the density of the material and $V_{i}$ the volume of the part. No factor in this calculation was fitted to the results. Small details such as chamfers and fillets are left out.

**2. Weighing.** The app plans the parts of the designs that are lightest by the estimate and calculates the full volume of each one. The design that comes out lightest is chosen. The mass you see on every page is this second number. The search estimate stands beside it with the difference.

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
| {{ui part_m_coupling}} | {{value study.mass.m_coupling}} |
| {{ui part_m_housing}} | {{value study.mass.m_housing}} |
| {{ui part_m_fasteners}} | {{value study.mass.m_fasteners}} |
| Total, search estimate | {{value study.mass.m_total}} |
| Mass of the drawn parts | {{value study.select.m_drawn}} |

The two heaviest rows are not the gears but the housing and the shafts. The propeller shaft and its flange are {{value study.mass.m_shaft,prop}} of the shafts. If you want to reduce the mass, look at these two first. The housing becomes heavier as the centre distance and the ring diameter grow. The propeller shaft becomes heavier as the load of the propeller grows.

The drawn parts are those of a preliminary design. A real gearbox also has parts that are not among them. Trust the difference between two designs more than a single mass.

## Estimate of the installed mass

A gearbox drawn in detail is heavier than the calculated mass. The T700 example shows this. When its gearbox was drawn with all its parts, the mass came to 109.72 kg. The design the app finds for the same engine has 86.87 kg. The gears of both were rated at full torque for the whole life. With the mission profile the app now finds a lighter design, {{value study.select.m_drawn}}. The table compares the two gearboxes rated in the same way:

| Part of the mass | Calculated | Detailed drawing | Difference |
| --- | --: | --: | --: |
| Gears, shafts, bearings and housing | 85.03 kg | 87.97 kg | 2.94 kg |
| Accessory drives | none | 10.09 kg | 10.09 kg |
| Oil system, fasteners and allowances | 1.83 kg | 11.66 kg | 9.83 kg |
| Total | 86.87 kg | 109.72 kg | 22.85 kg |

Most of the difference comes from parts the app does not draw. The rest comes from the same parts, which become heavier when they are drawn in detail. The ratio of the two masses is 1.263. For the T700 engine the app multiplies the calculated mass by this factor. For another engine it does not use the factor, because the factor comes from a single gearbox. The connection from the engine to the input shaft, the oil cooler and the oil tank are in neither of the two masses.

One example is not much, so the app also gives a **range**. The range comes from published mass relations:

| Relation | For which gearboxes? | Is it part of the range? |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | aircraft gearboxes (NASA CR-159481, PDF p. 47, equation 29) | yes, between 1,000 and 2,500 hp |
| {{ui mass_rel_nnep}} | turboprop gearboxes (NASA TM-83458, PDF pp. 7 and 40) | yes, between 1,000 and 2,500 hp |
| {{ui mass_rel_afdd00}} | main rotor drives of helicopters (NASA TP-2015-218751, p. 236) | no, for comparison only |

This range of power was published for the dimensions of the gearbox (NASA TM-83458). That it also holds for the mass is an assumption of the app. If the power of your engine is outside it, the app gives no range for the mass.

The relations come from other gearboxes. This is why the lower end of the range can fall below the calculated mass. The relations use the rated power only. If the torque limit of the engine is above the rated torque, your gearbox will be heavier than these relations say.

## How far can you trust this mass?

Measuring this needs a turboprop gearbox that was weighed. The app has no such data. These numbers were found for the engines of the library:

| Engine | Mass calculated by the app | Real gearbox | Where does this number come from? |
| --- | --: | --: | --- |
| T700 (M1) | {{value study.select.m_drawn}} | 109.7 kg | A design drawn in detail for the same task. It was not weighed. |
| CT7-9 (M3) | {{value ct7.arch.select.m_total,M3}} | at most 170.5 kg | The difference of the dry masses of the CT7-9B and the CT7-2A (EASA TCDS IM.E.010, issue 10, p. 10). |
| T56-A-1 (M1) | {{value t56.arch.select.m_total,M1}} | 254.9 kg | The T56-A-14 of the same family (NASA CR-168115, PDF p. 105). |
| PT6A (M2) | {{value pt6a.arch.select.m_total,M2}} | none | No published mass was found for this model. |

The two columns do not measure the same thing. Real gearboxes have parts that the app does not draw:

| Engine | Parts the app does not draw |
| --- | --- |
| T700 | The accessory drives (10.09 kg) and the oil hardware (4.70 kg). |
| CT7-9 | The drives for the hydraulic pump, the generator and the propeller governor (EASA TCDS IM.E.010, issue 10, p. 15). The number above also holds the drive shaft and the front support structure. |
| T56-A-1 | The propeller brake, two devices that keep the propeller from driving the engine, six accessory drives and three oil pumps (SAE 550075, PDF pp. 2–3). |
| PT6A | The bevel gear of the accessory drive, the sleeve that brings oil to the propeller and the piston that measures the torque (SAE 710433, PDF pp. 2–3). |

The mass of these parts is known only for the T700 example. For the other engines the app therefore gives no number for them.
