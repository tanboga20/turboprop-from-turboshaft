# Sizing the gears

The tooth numbers give the ratio, but not the size of a gear. The **module** sets the size. The module is the pitch diameter divided by the tooth number, and its unit is the millimetre. If the tooth number stays the same and the module doubles, the gear and its teeth also double in size.

## How are the module and the face width found?

For every choice of tooth numbers the app tries the modules and the face widths. It takes the lightest combination that meets all strength conditions. The modules it tries are the standard values of ISO 54. The first value of the list is the input {{param m_min_mm}}.

A ratio gives the face width. In a parallel stage this ratio is multiplied by the pinion diameter. In a planetary stage the diameter of the smaller one of sun and planet is used. The app tries the ratios from 0.4 to 1.0 in steps of 0.1. If you enter a value for {{param face_width_ratio}}, it uses only that ratio:

{{formula study.stage1 2}}

{{formula study.stage2 3}}

## What is a safety factor?

A safety factor is the stress the material can withstand divided by the calculated stress. If this number is 1, the part is exactly at its limit. If it is below 1, the condition is not met. The app asks for a value above 1, because the real load, material and manufacture are never exactly as in the calculation.

Teeth fail in two different ways. The app checks each of them separately:

| Damage | What happens? | Safety factor | Input |
| --- | --- | --- | --- |
| Pitting | Two tooth flanks press against each other. After millions of load cycles small pieces break out of the surface. | $S_{H}$ | {{param SH_min}} |
| Tooth root breakage | The load bends the tooth at its root. A crack starts at the root and grows until the tooth breaks off. | $S_{F}$ | {{param SF_min}} |

The two factors do not depend on the load in the same way. The contact stress grows with the square root of the load. A gear with $S_{H}$ = 1.2 reaches its limit when the load is 1.2 × 1.2 = 1.44 times as large. The tooth root stress is proportional to the load. A gear with $S_{F}$ = 1.5 reaches its limit when the load is 1.5 times as large.

A safety factor is not a life or a probability. It holds only for the loads and the types of damage in the calculation.

## Pitting

The tangential force on a tooth is the torque divided by the pitch radius:

{{formula study.stage1 1}}

The contact stress follows from this force, the dimensions of the gear and several factors (ISO 6336-2:2019):

{{formula study.stage1 3}}

The first four factors describe the shape and the material of the teeth. The others describe how much larger the real load can be than the calculated one:

| Symbol | What does it describe? |
| --- | --- |
| $Z_{H}$ | The curvature of the tooth flank at the point of contact |
| $Z_{E}$ | The elasticity of the two materials |
| $Z_{\varepsilon}$ | The number of tooth pairs that carry the load at the same time |
| $Z_{\beta}$ | The angle of the teeth (helix angle) |
| $K_{A}$ | The changes of the load that come from the engine and the propeller |
| $K_{\gamma}$ | The load that is not shared equally among the planets or the power paths |
| $K_{v}$ | The load added by vibration when the gears turn |
| $K_{H\beta}$ | The load that is not spread evenly over the face width |
| $K_{H\alpha}$ | The load that is not shared equally among the teeth in mesh |

The safety factor is the contact stress the material withstands divided by this stress:

{{formula study.stage1 4}}

| Symbol | What does it describe? |
| --- | --- |
| $\sigma_{Hlim}$ | The contact fatigue limit of the chosen gear steel |
| $Z_{NT}$ | How many times the load is repeated during the life |
| $Z_{LvR}$ | The joint effect of the oil, the pitch line speed and the surface roughness |
| $Z_{B}$, $Z_{D}$ | The moment when a single tooth pair carries the load (for the pinion and the gear) |

## Tooth root breakage

The app calculates the tooth root for the worst moment. At that moment the load is at the tip of the tooth:

{{formula study.stage1 5}}

{{formula study.stage1 6}}

$Y_{FS}$ puts the shape of the tooth and the effect of the root fillet into one number. It grows as the tooth number falls. $Y_{\varepsilon}$ and $Y_{\beta}$ do the same for the tooth root as the similar factors do for the contact. $\sigma_{Flim}$ is the bending fatigue limit of the steel. This method is of the type of method C in DIN 3990-3. Some of the factors come from ISO 6336-3:2019.

## The mission and the life of the gears

An aircraft needs its take-off power only for a short time. If there is a mission profile, the app takes this into account for the gears too:

1. It counts how many times a tooth of each gear is loaded in the whole life.
2. It adds up the fatigue from every step of the mission (ISO 6336-6:2019).
3. From this sum it finds the life factors $Z_{NT}$ and $Y_{NT}$ of each gear.

A smaller torque tires the teeth far less. So these factors are larger than for a whole life at full torque. In the T700 example $Z_{NT}$ of the pinion is {{value study.stage1.Z_NT,1}}. With the whole life at full torque it would be {{value study.stage1.Z_NT,full}}.

The calculation steps show two safety factors: one with the mission and one with the whole life at full torque. **The one with the mission decides.** In the first stage of the T700 example the pitting safety factor is {{value study.stage1.S_H}} with the mission and {{value study.stage1.S_H,full}} at full torque. If your aircraft flies at full power for longer than the mission says, correct the mission first.

If there is no mission profile, the app rates the gears at full torque for the whole life.

## What is different in a planetary stage?

**The planets do not share the load exactly equally.** The share of the planet with the largest load enters the calculation through $K_{\gamma}$ (AGMA 6123-C16, Table 7). For three planets the app takes 1.05, an assumption that covers a measurement on a helicopter gearbox (NASA TM-105651).

**The tooth of a planet bends both ways.** A planet tooth meshes with the sun on one side and with the ring on the other side. This is why the tooth bends both ways in every turn. This tires it more. The factor $Y_{M}$ lowers the bending limit of the planet for this reason (ISO 6336-3:2019, Annex B).

**The carrier reaches between the planets.** There must be room for the posts that join the two plates of the carrier. If the module is very small, the clearance between neighbouring planets is small too. The app then skips this module and tries the next larger one:

{{formula study.stage2 8}}

The planet bearing also has to fit inside the planet. The app takes a module only if the planet bearing meets its conditions too: {{ref method_bearings}}.

## Short-time torque

The app does the same calculation once more for the short-time torque. This torque is repeated only a few times, so the material withstands a larger stress. The factors $Z_{NT}$ and $Y_{NT}$ take their static values here. The smallest safety factors asked for do not change.

## Pitch line speed

The pitch line speed of the teeth is compared with a published limit for aircraft gears. The limit is 200 m/s for a helical stage and 100 m/s for a spur stage (NASA RP-1152, Table 1, PDF p. 9, footnote a). A choice above this limit does not enter the ranking. This check does not calculate the lubrication or scuffing.

## Does the gear body vibrate?

The teeth push the gear each time they come into mesh. If the frequency of this push meets a natural frequency of the gear, the gear comes into resonance. The vibration then grows and can start a fatigue crack. The page {{tool design.audit}} calculates this for every gear in its detailed check.

- **Shape of the vibration.** A gear with a thin web ripples like a disc. The number of diameters that stay still is the number of nodal diameters. In the umbrella mode no diameter stays still, and the whole edge moves to the front and back together.
- **Frequency of the push.** The app looks at the mesh frequency and at twice this frequency. While the gear turns, the wave travels around it. The push is therefore shifted by the speed of the shaft times the number of nodal diameters. In a planetary stage the pushes of all planets add up.
- **Range of speed.** The calculation goes from the lowest continuous speed to 103 % of the highest speed (CS-E 650(b)).
- **Judgement.** A fast gear passes many resonances in this range. Most of them do no harm, because the teeth hardly push that shape. The app therefore finds the stress and the safety against fatigue in each resonance.
- **Two estimates.** The size of the vibration depends on the damping. We found no published measurement of the damping of a running gear body. The worst case takes the ratio of 0.0011. This is the lowest value that we found for a gear at rest (El-Bayoumy, Gear Technology, August/September 1984, Figure 9). On another gear NASA measured 0.0023 (NASA/TM-2012-217630, Table 3). In a running gearbox the teeth, the oil and the seat on the shaft add damping. The most likely case takes 0.02. With this value a calculation of NASA matched the stress measured in a running planetary stage of a helicopter (NASA TP-2789).
- **Result.** If even the worst case is enough, the condition is met. If only the most likely case is enough, the result is undecided and the row says {{ui auditpage_word_not_evaluated}}. If that is not enough either, the condition is not met.
- **Margin.** If a harmful resonance lies outside the range but nearer than 10 %, the result counts as undecided (MIL-HDBK-1783B, A.4.13.3).

If the result is undecided or the condition is not met, the page calculates a safe size for this gear. It tries a thicker rim or web, a damping ring and another number of teeth. Each advice shows the mass it adds. The row names the weakest gear and the lightest advice. Open the row to see the list of all gears. The app does not make the gear thicker by itself, the decision is yours. You enter a thickness and press the button {{ui audit_gear_try}}. The app first tries this thickness with the same teeth. If that fails, it searches for another gearbox and says why. For example, a thicker rim makes the bore of a planet smaller, and the life of its bearing may be too short. At the end you see both designs side by side.

> Caution: The app estimates the push of the teeth from the dynamic factor. It also takes planets and the ring gear as free bodies. Only a measurement with strain gauges on the running gear gives a sure result.

## Reading the result

These are the results of the chosen design in the T700 example:

| Stage | Module | Pitting safety factor | Smallest value asked for |
| --- | --: | --: | --: |
| First stage | {{value study.stage1.m_n}} | {{value study.stage1.S_H}} | {{value study.stage1.S_H,min}} |
| Planetary stage (sun and planet) | {{value study.stage2.m}} | {{value study.stage2.S_H,sp}} | {{value study.stage1.S_H,min}} |

In both stages the check nearest to its limit is pitting. The tooth root has a larger strength margin.

- If **pitting** is nearest to its limit, choose a stronger gear steel. You do not have to raise the module, because the app itself looks for one that is large enough.
- If the **tooth root** is nearest to its limit, also choose a stronger steel. Choices with few teeth and a large module are stronger at the tooth root too.

The assumptions of the gear calculation: {{ref app_assumptions}}. The types of damage that are not calculated: {{ref method_limits}}. If you want to calculate a single gear pair in more detail, open the page {{tool calc.gearpair}}.
