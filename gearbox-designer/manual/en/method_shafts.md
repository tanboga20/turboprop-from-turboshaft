# Shafts and critical speed

The shafts carry the torque, are bent by the gear forces and rotate. The app calculates three things for every shaft:

- the moment that bends the shaft
- the smallest diameter that carries this load
- the speed at which the shaft would start to vibrate

## Loads on the shafts

The force in a gear pair has three components. The tangential force transmits the torque. The radial force pushes the two gears apart. With helical teeth there is also an axial force along the shaft. These forces bend the shaft between its two bearings. The app takes the gear exactly in the middle between the two bearings. The bending moment of the input shaft is:

{{formula study.layout.shafts 1}}

The sun of a planetary stage does not bend. The forces of the planets around it balance each other, and the sun carries torque only.

The propeller shaft is different. The propeller sits at the end of the shaft, in front of the outer bearing. It bends the shaft in three ways:

- **Its weight** pulls the shaft down. When the aircraft manoeuvres, this load becomes several times as large.
- **The 1P moment** arises when the air meets the propeller at an angle. The blade going down pulls more than the blade going up. This difference bends the shaft.
- **The gyroscopic moment** arises when the aircraft turns its nose up, down or to the side. The rotating propeller resists a change in the direction of its axis.

The fatigue calculation uses the steady loads, and the limit load calculation uses the largest loads:

{{formula study.layout.shafts 4}}

{{formula study.layout.shafts 5}}

## Shaft diameter

The shaft is hollow. The app starts with a small outer diameter and makes it larger step by step. It takes the first diameter that meets all three conditions:

| Condition | What does it check? | Why is it needed? |
| --- | --- | --- |
| Fatigue, $n_{f}$ | Does the shaft last without limit under the steady load? | The surface of a rotating shaft is pulled and pressed once in every turn. A shaft that easily carries a static load can break from this repetition. |
| Yield, $n_{y}$ | Does the shaft bend permanently under the limit load? | The shaft has to stay straight after the largest load it sees in flight. |
| Fracture, $n_{u}$ | Does the shaft break at a certain multiple of the limit load? | The shaft must not break even if the limit load is exceeded. |

Two stresses act together in fatigue. The bending stress changes its direction in every turn ($\sigma_{a}$). The stress from the torque and the axial force is constant ($\sigma_{m}$). The Goodman line joins the two in one safety factor (Budynas and Nisbett, Shigley's Mechanical Engineering Design, 11th edition, chapter 6):

{{formula study.layout.shafts 6}}

$S_{ut}$ is the tensile strength of the steel. $S_{e}$ is its fatigue limit. The app lowers the fatigue limit for the surface and the diameter of the shaft and for the reliability asked for. The stress is higher at a shaft shoulder and at a keyway. The app uses the same notch factor for this in every section.

There are two conditions under the limit load:

{{formula study.layout.shafts 7}}

{{formula study.layout.shafts 8}}

These are the outer diameters of the shafts in the T700 example:

| Shaft | Outer diameter |
| --- | --: |
| Input shaft | {{value study.layout.shafts.d_o,in}} |
| Intermediate shaft | {{value study.layout.shafts.d_o,mid}} |
| Propeller shaft | {{value study.layout.shafts.d_o,prop}} |

Fatigue sets the diameter of all three shafts. The fatigue safety factor of the propeller shaft is {{value study.layout.shafts.n_f,prop}}. The smallest value asked for is {{value study.layout.shafts.n_f,min}}.

## Does the gear fit on its shaft?

The root diameter of a small pinion can come close to the diameter of its shaft. The app checks this in every arrangement:

- **The root diameter is smaller than the shaft.** The gear can neither be fitted on the shaft nor be cut into it. This design fails.
- **The material below the teeth is thin.** The gear cannot be a separate part, so it is cut into the shaft. The shaft and the pinion are then one part. The design passes. The page {{tool design.trace}} tells you which gear it is.

The measure for "thin" comes from ISO 6336-3:2019. The material below the tooth root has to be at least 1.2 tooth heights thick (equation 68).

## Critical speed

Every shaft has a natural frequency. It depends on the mass of the shaft and on how hard it is to bend. If the speed of the shaft equals this frequency, even a small unbalance gives a large vibration. This speed is called the critical speed.

The app treats a shaft with a gear as a beam on two bearings. A disc sits in the middle of the beam. The app finds the frequencies of the disc and of the shaft's own mass separately and then joins them (Dunkerley):

{{formula study.layout.critical 1}}

{{formula study.layout.critical 2}}

{{formula study.layout.critical 3}}

The propeller shaft carries the mass of the propeller at its end:

{{formula study.layout.critical 4}}

The critical speed has to be sufficiently higher than the running speed:

{{formula study.layout.critical 5}}

In the T700 example the critical speed of the propeller shaft is {{value study.layout.critical.n_crit,prop}}. The smallest value needed is {{value study.layout.critical.n_lim,prop}}.

> Caution: In this calculation the bearings and the housing do not give at all. This is why the real critical speed is lower. If the difference is small for the propeller shaft, do not rely on this result.

A propeller does not only move sideways, it also tilts. The shaft then travels round a small circle while it turns. This is called whirl. It can go with the turning of the shaft or against it. The page {{tool design.audit}} calculates both critical speeds from the mass and the moment of inertia of the propeller:

- **Whirl in the direction of the shaft (forward whirl).** An unbalance always excites it. Its critical speed has to keep the same distance from the running speed.
- **Whirl against the shaft (backward whirl).** Its critical speed is much lower and can lie among the running speeds. An unbalance excites it only if the bearing seats are stiffer in one direction than in the other. The page therefore shows this value and does not judge it.

The calculation of these two speeds includes the give of the roller bearings (ISO 16281:2025). It does not include the give of the housing. Five engines were solved in ANSYS. Once the housing gave, 29 % of the forward critical speed remained for the PT6A of 1971 and 63 % for the M601E. The other three lie between these two. So the full check repeats the calculation with a soft housing. It has a stiffness of 20 kN/mm at each bearing. This value is an assumption of the app and comes from the softest of the five engines. If the margin is not kept in the soft housing, the page does not take the result as certain. Then run the file `4_PERVANE.bat`, which the page {{tool cad.ansys}} writes.

## What does this step not look at?

This step finds the diameters by strength only. A strong shaft can still bend too much. The gears on it then do not mesh fully. In the selected design the app therefore makes a shaft that bends too much thicker afterwards. If that is not enough, the page {{tool design.result}} gives a warning. If you see this warning, open the page {{tool calc.shaft}} and take the shaft from the design. There you calculate the deflection, the slope and the critical speed with your own dimensions.

You calculate how the shaft is joined to the hub on the page {{tool calc.shafthub}}. The torsional vibration of the whole drive train is on the page {{tool advanced.torsion}}.
