# Shafts and critical speed

The shafts carry the torque of the gears, are bent by the gear forces, and turn. For each shaft the app finds three things: the moment that bends it, the smallest diameter that carries this load, and the speed at which the shaft would start to vibrate.

## The loads on the shafts

The force in a gear pair has three components. The tangential force transmits the torque. The radial force pushes the two gears apart. With helical teeth there is also an axial force along the shaft. These forces bend the shaft between its two bearings. The gear is taken to sit midway between the bearings; the bending moment of the input shaft is then:

{{formula study.layout.shafts 1}}

The sun of a planetary stage does not see such a moment. The forces of the planets around it balance each other, and the sun carries torque only.

The load on the propeller shaft is different. The propeller sits at the end of an overhang in front of the outer bearing and bends the shaft in three ways:

- Its **weight** pulls the shaft down. When the aircraft manoeuvres, this load is multiplied.
- The **1P moment** arises when the propeller disc is not quite square to the airflow: the blade going down and the blade going up do not give the same thrust, and the propeller tries to bend the shaft.
- The **gyroscopic moment** arises when the aircraft pitches or yaws: a propeller spinning fast resists a change in the direction of its axis.

The steady loads enter the fatigue calculation, the largest loads the limit-load calculation:

{{formula study.layout.shafts 4}}

{{formula study.layout.shafts 5}}

## The shaft diameter

A shaft is a hollow tube. The app starts from a small outer diameter and enlarges it step by step, up to the first diameter that meets three conditions:

| Condition | What it tests | Why it is needed |
| --- | --- | --- |
| Fatigue, $n_{f}$ | An infinite life of the shaft under the steady load | In every turn the rotating shaft is pulled once and pressed once. A shaft that carries a load at rest with ease can break under this repetition. |
| Yield, $n_{y}$ | Permanent deformation at limit load | After the largest load it can see in flight, the shaft must still be straight. |
| Ultimate, $n_{u}$ | Breakage at a certain multiple of the limit load | Even when the limit load is exceeded, the shaft must not break. |

In fatigue two stresses count together. The bending reverses in every turn ($\sigma_{a}$), while the torque and the axial force stay constant ($\sigma_{m}$). The Goodman line joins them in a single safety factor (Budynas and Nisbett, Shigley's Mechanical Engineering Design, 11th edition, chapter 6):

{{formula study.layout.shafts 6}}

$S_{ut}$ is the tensile strength of the steel and $S_{e}$ its endurance limit. The endurance limit is lowered for the state of the shaft itself: how smooth its surface is, how large its diameter is, and how much reliability is wanted. At shoulders and seats the stress concentrates; the app takes this into account with the same notch factor for every section.

At limit load there are two conditions:

{{formula study.layout.shafts 7}}

{{formula study.layout.shafts 8}}

In the T700 study the input shaft comes out with an outer diameter of {{value study.layout.shafts.d_o,in}}, the intermediate shaft with {{value study.layout.shafts.d_o,mid}} and the propeller shaft with {{value study.layout.shafts.d_o,prop}}. Fatigue governs all three. The fatigue safety of the propeller shaft is {{value study.layout.shafts.n_f,prop}}; the least value asked for is {{value study.layout.shafts.n_f,min}}.

## Does the gear fit on its shaft

The root circle of a small pinion can come close to the diameter of its shaft. The app checks this in every architecture:

- If the root circle is smaller than the shaft, the gear can be neither fitted on the shaft nor cut on it. The design is not valid.
- If the material under the teeth is thin, the gear cannot be a part of its own; it is cut on the shaft. This is called an integral pinion. The design is valid, and the calculation trace names the gear.

The measure for thick enough comes from ISO 6336-3:2019: the thickness under the root circle has to be at least 1.2 tooth depths (equation 68).

## The critical speed

Every shaft has a natural frequency of vibration, which depends on its mass and its stiffness. When the speed of the shaft equals this frequency, even the smallest imbalance turns into a large vibration. This speed is called the critical speed.

A shaft that carries a gear is computed like a beam between two bearings with a disc in the middle. The frequencies of the disc and of the shaft's own mass are found separately and then joined (Dunkerley):

{{formula study.layout.critical 1}}

{{formula study.layout.critical 2}}

{{formula study.layout.critical 3}}

The propeller shaft is an overhang with the mass of the propeller at its end:

{{formula study.layout.critical 4}}

The critical speed must lie above the running speed by a margin:

{{formula study.layout.critical 5}}

In the T700 study the critical speed of the propeller shaft is {{value study.layout.critical.n_crit,prop}}; the least value needed is {{value study.layout.critical.n_lim,prop}}.

> Caution: This calculation takes the bearings and the housing as infinitely stiff and leaves out the gyroscopic effect of the propeller. The real critical speed is lower. If the margin of the propeller shaft is small, do not take the result as sufficient.

## What is not checked on the shafts

The diameters are chosen by strength only. A shaft can be strong enough and still be too flexible; the gears on it then do not mesh fully. The warnings on the {{tool design.result}} page say so. When you see such a warning, take the shaft into the {{tool calc.shaft}} tool: there the deflection, the slope and the critical speed are computed with your own dimensions. The connection of a shaft to its hub is in the {{tool calc.shafthub}} tool.
