# Gear arrangements

A gear arrangement describes which gear stages the power passes on its way from the engine to the propeller. The app knows five arrangements. This chapter first explains the types of stages, then the five arrangements. At the end you see how the app sets aside those that do not suit.

## Types of stages

**Parallel stage.** There is one gear on each of two parallel shafts. The small one is called the pinion, the large one the gear. The pinion turns the gear. The speed falls and the torque grows. The ratio of the stage is the tooth number of the gear divided by that of the pinion. The two gears turn each other in opposite directions. The shafts lie side by side. This is why the output axis is offset from the input axis.

The teeth of a parallel stage can be spur or helical. Spur teeth are parallel to the shaft. Helical teeth are at an angle to the shaft and pass the load on more smoothly. But they also give a force that pushes the shaft along its axis.

**Planetary stage.** The sun gear is in the middle, the planet gears are around it and the ring is on the outside. The ring is a gear with its teeth on the inside. The planets turn on pins that are fixed to the planet carrier. In all planetary stages of the app the ring is fixed to the housing. The power enters at the sun and leaves at the carrier. The load is shared among the planets. This is why the stage is smaller than a parallel stage that carries the same torque. The input and the output are on the same axis and turn in the same direction. The ratio of the stage follows from the tooth numbers of the sun and the ring:

$i = 1 + z_{r}/z_{s}$

{{shot method_screening_view}}

## The five arrangements

| Arrangement | Stages | Propeller axis | Propeller rotation | Range of ratios |
| --- | --- | --- | --- | --: |
| M0 | one parallel stage (helical) | offset | opposite to the engine | {{value study.arch.screen.i_lo,M0}} – {{value study.arch.screen.i_hi,M0}} |
| M1 | one parallel stage (helical or spur) and one planetary stage | offset | opposite to the engine | {{value study.arch.screen.i_lo,M1}} – {{value study.arch.screen.i_hi,M1}} |
| M2 | two planetary stages | same as the engine | same as the engine | {{value study.arch.screen.i_lo,M2}} – {{value study.arch.screen.i_hi,M2}} |
| M3 | two parallel stages with two paths (spur) | offset | same as the engine | {{value study.arch.screen.i_lo,M3}} – {{value study.arch.screen.i_hi,M3}} |
| M4 | one planetary stage | same as the engine | same as the engine | {{value study.arch.screen.i_lo,M4}} – {{value study.arch.screen.i_hi,M4}} |

### M0: one offset helical stage

The output shaft of the engine turns the pinion. The pinion turns the gear on the propeller shaft. This arrangement has the fewest parts. Its ratio is small, because it has only one stage. It suits engines whose output shaft already turns slowly. These engines have a reduction of their own inside. The range of ratios of this arrangement is an assumption of the app.

### M1: offset first stage and planetary stage

The first stage lowers the speed and moves the propeller axis away from the engine axis. The torque grows here. The second stage carries this larger torque by sharing it among several planets. The T700 example has this arrangement. The gearbox of the T56-A-1 engine is built in the same way. Its first stage has spur teeth (SAE 550075, PDF p. 2).

### M2: two coaxial planetary stages

Two planetary stages stand one behind the other. The carrier of the first stage turns the sun of the second one. The engine, the gearbox and the propeller are on the same axis. The ratios of the two stages are multiplied, so the total ratio can be very large. The gearbox of the PT6A engine is built in this way (SAE 710433). The hardest place in this arrangement is the planet bearings of the first stage, because that stage runs at the engine speed: {{ref method_bearings}}.

### M3: offset compound gearbox with two paths

The input pinion turns two intermediate shafts at once, one on each side of it. The pinions of these two shafts turn the same large gear on the propeller shaft. The torque is split into two paths, and each path carries half of it. The gearbox of the CT7 turboprop engine has two paths (CT7-5A/7/7E: ASME 84-GT-257, PDF p. 6).

The app assumes that the torque is split equally. For this, the input pinion must not be fixed by a bearing. It has to be free to find its own place between the two intermediate shafts (US 4,312,244). Each intermediate shaft meshes with two gears at once. This is why the axis offset cannot be chosen freely. The app looks for the smallest offset at which all four meshes fit together.

### M4: one coaxial planetary stage

The output shaft of the engine turns the sun, and the carrier turns the propeller shaft. This arrangement is short and light. But its ratio is only as large as a single planetary stage can give.

## How are unsuitable arrangements set aside?

The app calculates an arrangement only if it meets all three conditions:

1. **Axis.** The input {{param axis_layout}} has to be the same as that of the arrangement, or {{ui choice_axis_layout_any}}.
2. **Direction of rotation.** The input {{param prop_rotation}} has to be the same as that of the arrangement, or {{ui choice_prop_rotation_any}}. Every external mesh reverses the direction. A planetary stage with a fixed ring does not (Lynwander, Gear Drive Systems, chapter 9).
3. **Ratio.** The target ratio has to lie in the range of the arrangement.

The range of ratios of a stage comes from two limits. The first is the tooth numbers the app looks at. These numbers are limited, so a stage cannot give every ratio. The second is the published ratio limit for that type of stage. The ratio of the stage has to stay inside both. The range of the arrangement is the product of the limits of its stages:

{{formula study.arch.screen 2}}

{{formula study.arch.screen 3}}

| Type of stage | Published ratio limit | Source |
| --- | --: | --- |
| Parallel, helical | 1 – 10 | NASA RP-1152, Table 1, PDF p. 9 |
| Parallel, spur | 1 – 5 | NASA RP-1152, Table 1, PDF p. 9 |
| Planetary (ring fixed, carrier as output) | 2 – 10 | Lynwander, Gear Drive Systems, chapter 9 |

The sources do not give the same limit for the planetary stage. Dudley gives 3 – 9 (4th edition, Figure 9.33). NASA RP-1152 gives 4 – 10 (Table 20, PDF p. 59). The app uses the widest range, because a gearbox that flies has a smaller ratio. The second stage of the PT6A has a ratio of 2.83 (SAE 710433, Table 2, PDF p. 5).

## All arrangements or a single one

If {{ui choice_architecture_auto}} is chosen for the input {{param architecture}}, the app calculates and compares all arrangements that suit. If you choose a single arrangement, it calculates only that one. That arrangement also has to meet the three conditions.

The page {{tool design.arch}} gives the state of every arrangement:

| State | Meaning |
| --- | --- |
| {{ui arch_status_ranked}} | This arrangement has a design that meets the conditions of the search. It is ranked by its mass. |
| {{ui arch_status_failed}} | The arrangement suits the engine, but no choice of tooth numbers met all conditions. The reason next to it tells you which condition dropped how many choices. |
| {{ui arch_status_screened}} | At least one of the three conditions is not met. Or you chose another arrangement. |
| {{ui arch_status_not_run}} | The calculation stopped with an unexpected error before it reached this arrangement. |

{{shot method_screening_arch}}

If no arrangement suits, first choose {{ui choice_axis_layout_any}} for the axis and the direction of rotation. If the ratio is outside every range, change the speed of the propeller or of the engine output.
