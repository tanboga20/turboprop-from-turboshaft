# The choice of the design

The search often finds thousands of suitable designs. This chapter explains how the app chooses one of them. If several gear arrangements suit, you also find here how it ranks them.

The rule described here looks for the lightest design. If you have another goal, use the page {{tool design.goals}}.

## Which design is suitable?

A suitable design meets all of these conditions:

- The tooth numbers follow the rules.
- The pitting and tooth root safety factors of the gears are large enough, also under the short-time torque.
- The life and the static safety factor of a planet bearing with rollers are large enough. In a plain bearing the film thickness, the pressure and the temperature are within their limits.
- The shafts withstand fatigue and the limit load.
- The critical speeds of the shafts are sufficiently higher than the running speeds.
- The DN values of the main bearings are below the limit.
- Every gear fits on its shaft.

If a design misses a single condition, it is dropped. It does not matter how small the difference to the limit is.

## Two limits before the choice

The suitable designs pass through two more limits:

1. **Pitch line speed.** A design is dropped if the pitch line speed of the teeth is above the limit in any stage.
2. **Axis offset.** If you entered a value in {{param offset_min_mm}}, a design that moves the propeller axis less than this is dropped.

In the T700 example the limit of the pitch line speed drops no design. In the T56-A-1 example it drops {{value t56.select.n_plv}} designs. The first stage of this engine has spur teeth, and the limit for spur teeth is lower.

## The rule of the choice

The goal is the smallest mass. But the mass model is rough. This is why a difference of a few hundred grams is not a real advantage. The app counts all designs that are close enough to the lightest one as equally light:

{{formula study.select 6}}

{{formula study.select 7}}

$\Delta{m}$ is the largest difference in mass that counts as equal. The app looks at the equally light designs in this order:

1. The design with hunting tooth numbers in all planet meshes goes ahead.
2. If two designs are equal here, the one whose ratio is closer to the target goes ahead.
3. If they are still equal, the lighter one is chosen.

In the T700 example the lightest design has {{value study.select.m_min}}. The chosen design has {{value study.select.m_total}}, so it is a little heavier. But the difference is within the {{value study.select.Δm}} that count as equal. This design goes ahead because its tooth numbers are hunting in both planet meshes.

The app also applies the same rule to every number of planets. This shows you how the mass changes with one planet more or less:

| Number of planets | Number of suitable designs | Mass of the chosen design |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_total,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_total,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_total,N=5}} |

> Note: In the arrangements M2 and M3 the choices of the two stages give a very large number of pairs. The app first finds the least mass every pair can have. If even this value is too heavy, it does not calculate the pair. Such a pair cannot be chosen anyway, so the result does not change. The page {{tool design.trace}} tells you how many pairs were not calculated.

## How are the arrangements ranked?

When all arrangements are calculated, each one enters the ranking with its own chosen design. The rule is the same. Those close to the lightest one count as equal. Hunting tooth numbers decide their order first, then the ratio error, then the mass. The others are listed from light to heavy:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

In the CT7-9 example two arrangements give a design:

| Arrangement | Rank | Calculated mass |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

But the real CT7-9 gearbox has arrangement M3. The reason is that the app looks only at the mass here. Other things are important too when the arrangement of a real gearbox is chosen. Manufacture, maintenance, reliability and the place of the engine in the aircraft are among them.

## How should you use the result?

- Take the first design as a starting point. If the mass of the second arrangement is close, look at that one too.
- Change the inputs a little and see whether the choice changes. If it does, it is important to know the value of that input well. The page {{tool design.sensitivity}} tries this for you.
- Rely less on the result of an arrangement marked {{ui arch_label_experimental}}, because no real example validates it: {{ref method_validation}}.
