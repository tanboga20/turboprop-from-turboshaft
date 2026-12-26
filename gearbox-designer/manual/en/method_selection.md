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

The speed limit for spur teeth is lower than the one for helical teeth. The first stage of the T56-A-1 example has spur teeth. So the speed of its teeth is closer to the limit than in the T700 example.

## The rule of the choice

The goal is the smallest mass. The app chooses the lightest design found whose shafts and bearings meet their conditions. The checks look at the other conditions afterwards. There is no other preference. A number of planets or hunting tooth numbers have no priority either.

The app finds the lightest design with the search estimate like this:

1. It calculates the least mass every choice of tooth numbers can have.
2. It starts with the choice whose least mass is the smallest. It tries the modules and face widths of this choice: {{ref method_gears}}.
3. It stops when the least mass of the choices left is above the mass of the design found.

By the estimate all the choices left are heavier. This is why the app does not miss a lighter design.

It weighs the drawn parts of the few designs that are lightest by the estimate. These designs are the set $W$. The one among them with the lightest parts is chosen:

{{formula study.select 3}}

In the T700 example the app weighs {{value study.select.n_w}} designs. The drawn parts of the chosen design weigh {{value study.select.m_drawn}}. The search estimate was {{value study.select.m_total}}. How the estimate is found: see {{ref method_mass}}.

The app also applies the same rule to every number of planets. This shows you how the mass changes with one planet more or less:

| Number of planets | Number of suitable designs | Mass of the chosen design |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_drawn,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_drawn,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_drawn,N=5}} |

## If you enter the width ratio yourself

A value in the input {{param face_width_ratio}} makes the search shorter. In every stage the app takes the smallest module that meets the conditions. The rule of the choice stays the same. With a ratio of {{value fixed.in.face_width_ratio}} the chosen design of the T700 example has {{value fixed.select.m_drawn}}.

> Note: In the arrangements M2 and M3 the choices of the two stages give a very large number of pairs. Here too the app first finds the least mass every pair can have. If even this value is too heavy, it does not calculate the pair. Such a pair cannot be chosen anyway, so the result does not change. The page {{tool design.trace}} tells you how many pairs were not calculated.

## How are the arrangements ranked?

When all arrangements are calculated, each one enters the ranking with its own chosen design. The masses are those of the drawn parts here too. The arrangements are listed from light to heavy:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

In the CT7-9 example two arrangements give a design:

| Arrangement | Rank | Calculated mass |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

The real CT7-9 gearbox has arrangement M3. The difference in mass is no reason by itself to choose an arrangement. In a real gearbox manufacture, maintenance, reliability and the place of the engine in the aircraft are important too. The app does not take them into account.

## How should you use the result?

- Take the first design as a starting point. If the mass of the second arrangement is close, look at that one too.
- Change the inputs a little and see whether the choice changes. If it does, it is important to know the value of that input well. The page {{tool design.sensitivity}} tries this for you.
- Rely less on the result of an arrangement marked {{ui arch_label_experimental}}, because no real example validates it: {{ref method_validation}}.
