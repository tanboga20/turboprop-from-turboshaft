# Sizing the gears

The tooth counts give the ratio, not the size of a gear. The size is set by the **module**: the diameter of the pitch circle divided by the tooth count, in millimetres. With the same tooth count, twice the module makes both the gear and its teeth twice as large.

## The search for the smallest module

For each set the app tries the modules from the smallest to the largest. The first module that meets every strength condition is taken, because a larger module means a heavier gearbox. The modules tried are the standard values of ISO 54. The first one of the list is the input {{param m_min_mm}}.

The face width is found together with the module: it is a certain multiple of the pinion diameter, and in a planetary stage of the smaller one of the sun and the planet:

{{formula study.stage1 2}}

{{formula study.stage2 3}}

## What a safety factor is

A safety factor is the stress the material can carry divided by the stress computed. At 1 the part is exactly at its limit, and below 1 the condition is not met. The app asks for a value above 1, because the load, the material and the manufacture are never quite as in the calculation.

Teeth fail in two different ways, and the two are checked separately:

| Failure | What happens | Safety factor | Input |
| --- | --- | --- | --- |
| Pitting | The tooth flank is squeezed like two cylinders pressed together. After millions of repetitions small pieces break out of the surface. | $S_{H}$ | {{param SH_min}} |
| Tooth root breakage | The tooth works like a cantilever bent at its root. A crack at the root grows and the tooth breaks off. | $S_{F}$ | {{param SF_min}} |

The two factors do not depend on the load in the same way. The contact stress grows with the square root of the load: a gear with $S_{H}$ = 1.2 reaches its limit when the load becomes 1.2 × 1.2 = 1.44 times as large. The root stress is proportional to the load: $S_{F}$ = 1.5 means a margin of 1.5 times in the load.

A safety factor is neither a life nor a probability. It holds only for the loads and the kinds of failure in the calculation.

## Contact stress and pitting

The tangential force on a tooth is the torque divided by the radius of the pitch circle:

{{formula study.stage1 1}}

The contact stress follows from this force, the dimensions of the gears and a number of factors (ISO 6336-2:2019):

{{formula study.stage1 3}}

The first group of factors describes the geometry and the material of the teeth, the second group how much larger the load can be than in the calculation:

| Symbol | What it describes |
| --- | --- |
| $Z_{H}$ | The curvature of the flank at the point of contact |
| $Z_{E}$ | The elasticity of the two materials |
| $Z_{\varepsilon}$ | How many pairs of teeth carry the load at once |
| $Z_{\beta}$ | The inclination of the teeth (helix angle) |
| $K_{A}$ | The load fluctuation that comes from the engine and the propeller |
| $K_{\gamma}$ | The unequal sharing of the load by the planets or the power paths |
| $K_{v}$ | The load added by the vibration of the running gears |
| $K_{H\beta}$ | The uneven spread of the load over the face width |
| $K_{H\alpha}$ | The unequal sharing of the load by the teeth in mesh |

The safety factor is the fatigue limit of the material divided by this stress:

{{formula study.stage1 4}}

$\sigma_{Hlim}$ is the contact fatigue limit of the gear steel chosen, $Z_{NT}$ the life factor, $Z_{LvR}$ the joint effect of the oil, the speed and the surface roughness; $Z_{B}$ and $Z_{D}$ are the factors for the moment when a single pair of teeth carries the load.

## Root stress and breakage

The root is computed for the worst moment, when the load is at the tip of the tooth:

{{formula study.stage1 5}}

{{formula study.stage1 6}}

$Y_{FS}$ gathers in one number the shape of the tooth and how much the fillet at its root raises the stress; it grows as the tooth count falls. $Y_{\varepsilon}$ and $Y_{\beta}$ are the counterparts for bending of the factors of the contact calculation. $\sigma_{Flim}$ is the bending fatigue limit of the steel. This way of calculating is of the kind of method C of DIN 3990-3; some of the factors are taken from ISO 6336-3:2019.

## Three things that differ in a planetary stage

**Load sharing.** The torque is shared by the planets, but not quite equally. The share of the most heavily loaded planet enters the calculation with $K_{\gamma}$ (AGMA 6123-C16, Table 7).

**A planet bends both ways.** One flank of a planet works with the sun, the other with the ring. In every turn its teeth are bent once to one side and once to the other, which is harder on them. The bending limit of the planet is therefore lowered by the factor $Y_{M}$ (ISO 6336-3:2019, Annex B).

**The carrier passes between the planets.** Between neighbouring planets there must be room for the posts that join the two plates of the carrier. If the module is too small, this gap is too small as well and the module is skipped:

{{formula study.stage2 8}}

The planet bearing has to fit inside the planet, too. A module passes only when the planet bearing also meets its conditions: {{ref method_bearings}}.

## The short-time torque

The same calculation is done once more for the short-time torque. This torque is repeated only a few times, so the limit of the material is higher: the life factors $Z_{NT}$ and $Y_{NT}$ take their static values. The minimum safety factors asked for stay the same.

## The pitch line speed

The pitch line speed of the teeth is compared with a limit published for aircraft gears: 200 m/s for a helical stage and 100 m/s for a spur stage (NASA RP-1152, Table 1, PDF p. 9, footnote a). The limit is applied before the choice of the design. It is not a check of the lubrication or of scuffing.

## Interpreting the result

In the selected design of the T700 study the module of the first stage is {{value study.stage1.m_n}} and its contact safety {{value study.stage1.S_H}}; the value asked for is {{value study.stage1.S_H,min}}. In the planetary stage the module is {{value study.stage2.m}} and the contact safety between the sun and the planets {{value study.stage2.S_H,sp}}. In both stages pitting is the check nearest to its limit, and the tooth roots have more margin.

To raise the factor that governs:

- If **pitting** governs, choose a stronger gear steel or reconsider the safety factor asked for. The app raises the module by itself.
- If the **tooth root** governs, the same remedy applies; sets with fewer teeth and a larger module are stronger at the root.

The values assumed in the calculation of the gears: {{ref app_assumptions}}. The kinds of failure not computed: {{ref method_limits}}. To examine a single gear pair with detailed factors, use the {{tool calc.gearpair}} tool.
