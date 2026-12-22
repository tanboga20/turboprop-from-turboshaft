# The architectures and their screening

An architecture says through which gear stages the power goes from the engine to the propeller. The app knows five of them. This chapter explains the kinds of stages first, then the five architectures, and then how those that do not fit are screened out.

## The kinds of stages

**The parallel stage.** Two parallel shafts carry one gear each. The smaller one is called the pinion, the larger one the gear. The pinion drives the gear: the speed falls and the torque grows. The ratio of the stage is the tooth count of the gear divided by that of the pinion. The two turn in opposite directions. As the shafts lie side by side, the output axis is offset from the input axis.

The teeth of a parallel stage can be spur or helical. Spur teeth are parallel to the shaft. Helical teeth are inclined to it: the load passes from tooth to tooth more smoothly, but a force arises that pushes the shaft along its axis.

**The planetary stage.** The sun gear is in the middle, the planet gears are around it, and the ring gear, with its teeth on the inside, is outermost. The pins on which the planets turn are fixed to the planet carrier. In every planetary stage of the app the ring is fixed to the housing, the power enters at the sun and leaves at the carrier. The load is shared by the planets, so the stage is smaller than a parallel stage that carries the same torque. The input and the output are on the same axis and turn in the same direction. The ratio of the stage follows from the tooth counts of the sun and the ring:

$i = 1 + z_{r}/z_{s}$

> Note: The Turkish interface uses two words for the ring gear, one in the design and one in the calculators. They are the same part.

{{shot method_screening_view}}

## The five architectures

| Architecture | Stages | Propeller axis | Rotation of the propeller | Ratio window |
| --- | --- | --- | --- | --: |
| M0 | one parallel stage (helical) | offset | opposite to the engine output shaft | {{value study.arch.screen.i_lo,M0}} – {{value study.arch.screen.i_hi,M0}} |
| M1 | one parallel stage (helical or spur) and one planetary stage | offset | opposite to the engine output shaft | {{value study.arch.screen.i_lo,M1}} – {{value study.arch.screen.i_hi,M1}} |
| M2 | two planetary stages | coaxial | the same as the engine output shaft | {{value study.arch.screen.i_lo,M2}} – {{value study.arch.screen.i_hi,M2}} |
| M3 | two parallel stages (spur) with two power paths | offset | the same as the engine output shaft | {{value study.arch.screen.i_lo,M3}} – {{value study.arch.screen.i_hi,M3}} |
| M4 | one planetary stage | coaxial | the same as the engine output shaft | {{value study.arch.screen.i_lo,M4}} – {{value study.arch.screen.i_hi,M4}} |

### M0: single offset helical stage

The engine output shaft drives the pinion, and the pinion drives the gear on the propeller shaft. This is the gearbox with the fewest parts. With a single stage its ratio is small; it suits engines whose output shaft already turns slowly, that is, engines with a reduction of their own. Its ratio window is an assumption of the app.

### M1: offset first stage and planetary stage

The first stage lowers the speed and moves the propeller axis away from the engine axis. The second stage carries the grown torque by sharing it among several planets. This is the architecture of the T700 study. The gearbox of the T56-A-1 engine is built the same way: a spur first stage and a planetary stage (SAE 550075, PDF p. 2).

### M2: two coaxial planetary stages

Two planetary stages stand one behind the other: the carrier of the first drives the sun of the second. The engine, the gearbox and the propeller are on one axis. The two ratios are multiplied, so the overall ratio can be very large. The gearbox of the PT6A engine is of this kind (SAE 710433). The difficult place of this architecture is the planet bearings of the first stage, because that stage runs at the speed of the engine: {{ref method_bearings}}.

### M3: offset compound gearbox with two power paths

The input pinion drives two idler shafts, one on each side of it. The pinions of the two idler shafts drive the same large gear on the propeller shaft. The torque is split into two paths, and each path carries half of it. The gearbox of the CT7 turboprop has two paths (the gearbox of the CT7-5A/7/7E: ASME 84-GT-257, PDF p. 6).

The app assumes that the torque is shared equally by the two paths. For this the input pinion must not be held by a bearing but has to find its place freely between the two idler shafts (US 4,312,244). As each idler shaft meshes with two gears at once, the axis offset cannot be chosen freely either: the app searches the smallest offset at which the four meshes fit together.

### M4: coaxial single planetary stage

The engine output shaft drives the sun, and the carrier drives the propeller shaft. It is a short and light gearbox, but it is limited to the ratio a single planetary stage can give.

## The rules of the screening

An architecture is searched only when it meets all three conditions:

1. **Axis.** The input {{param axis_layout}} must be that of the architecture or {{ui choice_axis_layout_any}}.
2. **Direction of rotation.** The input {{param prop_rotation}} must be that of the architecture or {{ui choice_prop_rotation_any}}. Every external mesh reverses the direction, a planetary stage with a fixed ring does not (Lynwander, Gear Drive Systems, chapter 9).
3. **Ratio.** The target ratio must lie in the ratio window of the architecture.

The ratio window has two sources. One is the search ranges: tooth counts are searched within certain limits, so a stage cannot give every ratio. The other is the ratio limit published for that kind of stage. The ratio of a stage stays within both, and the window of an architecture is the product of the ends of its stages:

{{formula study.arch.screen 2}}

{{formula study.arch.screen 3}}

| Kind of stage | Published ratio limits | Source |
| --- | --: | --- |
| Parallel, helical | 1 – 10 | NASA RP-1152, Table 1, PDF p. 9 |
| Parallel, spur | 1 – 5 | NASA RP-1152, Table 1, PDF p. 9 |
| Planetary (ring fixed, carrier as output) | 2 – 10 | Lynwander, Gear Drive Systems, chapter 9 |

The sources do not agree on the planetary stage: Dudley gives 3 – 9 (4th edition, Figure 9.33), NASA RP-1152 gives 4 – 10 (Table 20, PDF p. 59). The app takes the wide range, because a gearbox that flies has a smaller ratio: the ratio of the second stage of the PT6A is 2.83 (SAE 710433, Table 2, PDF p. 5).

## Automatic and forced runs

While the input {{param architecture}} is {{ui choice_architecture_auto}}, every architecture that passes the screening is searched and their results are compared. If one architecture is chosen, only that one is searched; this is called a forced run. A forced architecture has to meet the three conditions too.

The {{tool design.arch}} tool gives the state of every architecture:

| State | Meaning |
| --- | --- |
| {{ui arch_status_ranked}} | Its search gave a valid design, which took its place in the order by mass. |
| {{ui arch_status_failed}} | It passed the screening, but no set of tooth counts gave a valid design. The reason says at which condition the sets failed, with their numbers. |
| {{ui arch_status_screened}} | It did not meet at least one of the three conditions, or it was not asked for in a forced run. |
| {{ui arch_status_not_run}} | The run stopped on an unexpected error before it reached this architecture. |

{{shot method_screening_arch}}

If no architecture passes the screening, first loosen the inputs of the axis and the direction of rotation. If the ratio lies outside every window, the propeller speed or the speed of the engine output shaft has to change.
