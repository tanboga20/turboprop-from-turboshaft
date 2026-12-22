# Choosing the design

The search often leaves thousands of valid designs. This chapter explains how one of them is chosen and, when there are several architectures, how they are ranked.

## A valid design

A design is valid when it meets all of these conditions:

- the tooth-count rules,
- the contact and root safety of the gears, under the short-time torque too,
- the life and the static safety of the planet bearing, or its oil film, pressure and temperature,
- the fatigue and limit-load safety of the shafts,
- the critical speed of the shafts,
- the DN limit of the main bearings,
- the fit of each gear on its shaft.

A design that misses one condition is dropped. Missing it by a little and missing it by a lot make no difference.

## The limits of the choice

Two more limits are applied to the valid designs:

1. **Pitch line speed.** Designs in which the pitch line speed of a stage exceeds its limit are taken out.
2. **Axis offset.** When the input {{param offset_min_mm}} is given, the designs that move the propeller axis by less are taken out.

In the T700 study the pitch line speed takes out no design. In the T56-A-1 example it takes out {{value t56.select.n_plv}} designs: the first stage of this engine has spur teeth, and the limit of spur teeth is lower.

## The rule of the choice

The aim is the lowest mass. But the mass model is rough, and a difference of a few hundred grams is no real advantage. All the designs close enough to the lightest one therefore count as equally light:

{{formula study.select 6}}

{{formula study.select 7}}

$\Delta{m}$ is the width of the band. Among the designs within the band these are looked at in turn:

1. The design with hunting teeth in all the meshes where they are a preference comes first.
2. If that does not decide, the one with the ratio closer to the target comes first.
3. If that does not decide either, the lighter one is chosen.

In the T700 study the lightest design has {{value study.select.m_min}}. The selected design is slightly heavier with {{value study.select.m_total}}, but it lies within the band of {{value study.select.Δm}}. What puts it first is that it has hunting teeth in both planet meshes.

The same rule is applied to each planet count separately. This shows how many kilograms a change of the planet count costs:

| Planet count | Valid designs | Mass of the selected design |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_total,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_total,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_total,N=5}} |

> Note: M2 and M3 have a very large number of pairs of tooth sets. The app first puts a lower bound on the mass of each pair and does not compute the pairs whose bound lies above the band. A pair that is skipped could not have been chosen, so the result does not change. The calculation trace says how many pairs were skipped.

## Ranking the architectures

In an automatic run each architecture competes with the design it selected itself. The rule is the same: those close to the lightest count as equal, and among them hunting teeth decide first, then the ratio error, then the mass. The others follow by their mass:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

In the CT7-9 example two architectures give a design:

| Architecture | Rank | Total mass |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

The real gearbox of the CT7-9, however, is M3. This difference says something important: the rule of the app looks at the mass only. When the architecture of a real gearbox is chosen, manufacture, maintenance, reliability and the layout of the engine and the aircraft play a part as well.

## How to use the result

- Take the design in the first place as a starting point. If the second architecture is close to it in mass, examine that one too.
- If the choice changes when the inputs change a little, the design is sensitive to that input. The {{tool design.sensitivity}} tool shows this.
- Be more careful with the result of an architecture whose validation label is {{ui arch_label_experimental}}: {{ref method_validation}}.
