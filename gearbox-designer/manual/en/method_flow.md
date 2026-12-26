# How the calculation runs

When you press {{ui ui_compute}}, the app starts from the inputs and arrives at a single gearbox design. This chapter shows the whole way. The next chapters explain the steps one by one.

## What is a preliminary design?

A gearbox is designed in several stages. The preliminary design is the first stage, and it answers three questions:

- Which gear arrangement is suitable?
- About how large are the gears, the shafts and the bearings?
- About how many kilograms does the gearbox weigh?

Thousands of options are compared at this stage. This is why the calculations have to be fast and simple. Assumptions are made for some values that are not known yet. The app gives every assumption with its source.

A preliminary design does not give a gearbox that is ready to be made. The detail design, the finite element analysis, the tests and the certification come after it. The chapter {{ref method_limits}} tells you what the app does not calculate.

## The steps

Every calculation goes in the same order. The page {{tool design.trace}} shows the formula, the inputs and the result of every step.

1. **Check of the inputs.** If an input is missing or conflicts with another one, the calculation does not start. The app tells you which input to change and in which direction: {{ref app_messages}}.
2. **Torque, ratio and propeller tip.** The power and the speed of the engine give the torque the gearbox has to carry. The speeds of the engine and the propeller give the target ratio. The app compares the speed of the propeller tip with its limit.
3. **Choice of the arrangements.** The app knows five gear arrangements. It sets aside those whose axis, direction of rotation or ratio does not suit: {{ref method_screening}}.
4. **Tooth numbers.** For each arrangement left, it looks for all tooth numbers that follow the rules: {{ref method_teeth}}.
5. **Gears.** For each choice of tooth numbers, it finds the smallest module that meets the strength conditions: {{ref method_gears}}.
6. **Shafts and bearings.** From the gear forces it finds the shaft diameters, the critical speeds and the bearing loads: {{ref method_shafts}}, {{ref method_bearings}}.
7. **Mass.** It adds up the masses of the parts: {{ref method_mass}}.
8. **Selection.** It selects one of the designs that meet all conditions. If it finds a design in more than one arrangement, it ranks them as well: {{ref method_selection}}.

From step 4 to step 8 the app calculates every arrangement separately.

The options become fewer at every step. In the T700 example the search starts with {{value study.teeth.rules.n_space}} choices of tooth numbers. Of these, {{value study.teeth.rules.n_gap}} follow the rules for tooth numbers. The app calculates only those that can be the lightest, because it knows beforehand that the others are heavier. It finds {{value study.designs}} designs that meet all strength conditions, and it selects the lightest one. The mass of the selected design is {{value study.mass}}.

## The design torque

The torque loads a gearbox more than the power does. At a low speed the same power means a larger torque:

{{formula study.derived.torque 1}}

{{formula study.derived.torque 3}}

{{formula study.derived.torque 4}}

Here $\omega_{out}$ is the angular speed of the engine output shaft, and $T_{TO}$ is the take-off torque. The certificate of the engine can have a torque limit ($T_{lim}$). If you enter this limit and it is larger than the take-off torque, the app takes it as the design torque. The gearbox then also carries the torque the certificate allows.

The propeller shaft turns more slowly, so its torque is larger. In the T700 example the engine shaft has {{value study.derived.torque.T_design}}. The propeller shaft has {{value study.derived.torque.T_prop,design}}. This calculation does not subtract the losses, so the torque of the propeller shaft comes out a little large. The page {{tool calc.efficiency}} calculates the real losses.

The engine can go above its rated torque for a short time. This is called the short-time torque:

{{formula study.derived.torque 7}}

$K_{tr}$ is an input: {{param K_transient}}. The short-time torque is used only in the static checks. The fatigue and life calculations use the design torque.

## The target ratio

The ratio is the speed of the engine output shaft divided by the speed of the propeller:

{{formula study.derived.ratio 1}}

Tooth numbers are whole numbers, so the target ratio is seldom met exactly. The app accepts ratios that differ from the target by at most {{value study.derived.ratio.i_tol}}:

{{formula study.derived.ratio 2}}

{{formula study.derived.ratio 3}}

In the T700 example the target ratio is {{value study.derived.ratio.i_target}}. The app looks for ratios between {{value study.derived.ratio.i_low}} and {{value study.derived.ratio.i_high}}.

## The speed of the propeller tip

The tip of the propeller turns and also moves forward with the aircraft. If the two speeds together get close to the speed of sound, the propeller becomes less efficient and louder. The tip speed divided by the speed of sound is called the tip Mach number:

{{formula study.derived.tip 1}}

This condition sets an upper limit on the propeller speed. This is why the ratio cannot go below a certain value:

{{formula study.derived.tip 4}}

{{formula study.derived.tip 5}}

When the aircraft is on the ground, there is only the speed of rotation. The propeller tip has to stay below the speed of sound there too:

{{formula study.derived.tip 2}}

This is all the app calculates about the propeller. It does not calculate the thrust and the efficiency of the propeller. You enter the thrust.

## Flat rating

The take-off power of an engine can be reduced on purpose. This is called flat rating. The engine can also give this lower power on hot days. The gearbox is then sized for a smaller torque:

$P_{rated} = P_{TO}\,(1 - r_{flat}/100)$

Here $r_{flat}$ is the reduction of the power. The calculation answers two questions. By how much must the power be reduced at least, so that the engine still gives it on the hottest day? By how much can it be reduced at most without falling below the power the aircraft needs? The reduction you choose has to lie between these two values.

How the power falls on a hot day is an assumption. The power stays constant up to a temperature called the corner temperature. In hotter air it falls in proportion to the temperature. The slope of this fall was found from eleven models of the PT6A-66 and -67 family. Their take-off powers and corner temperatures were used for it (EASA TCDS IM.E.008, PDF p. 8, 10, 15). At a high airfield the power falls in proportion to the air pressure (W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF p. 32–34).

> Caution: This slope comes from a single family of engines. If you have hot-day data of your engine, compare the result with them.
