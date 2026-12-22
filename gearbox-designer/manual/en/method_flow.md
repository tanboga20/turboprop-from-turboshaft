# How the calculation runs

When {{ui ui_compute}} is pressed, the app runs a chain of calculations that starts from the inputs and ends with a single gearbox design. This chapter shows the whole chain. The next chapters explain its links one by one.

## What a preliminary design is

A gearbox is designed in several stages. The preliminary design is the first of them, and it answers three questions:

- Which architecture fits?
- About how large are the gears, the shafts and the bearings?
- About how many kilograms does the gearbox weigh?

Thousands of options are compared at this stage. The calculations therefore have to be fast and simple, and some values that are not known yet are assumed. The app writes every assumption with its source.

The result of a preliminary design is not a gearbox ready to be made. The detail design, the finite element calculations, the lubrication and heat calculations, the tests and the certification come after it. What is not computed is gathered in one place: {{ref method_limits}}.

## The steps

Every run follows the same order. All its steps can be seen in the {{tool design.trace}} tool with their formulas, inputs and results.

1. **The check of the inputs.** If an input is missing or conflicts with another one, the run does not start. The app says which input has to change, and in which direction: {{ref app_messages}}.
2. **Torque, ratio and propeller tip.** The power and the speed of the engine give the torque the gearbox has to carry; the two speeds give the target ratio. The speed of the propeller tip is compared with its limit.
3. **The screening of the architectures.** Of the five architectures, those whose axis, direction of rotation or ratio does not fit are screened out: {{ref method_screening}}.
4. **The tooth-count search.** For each architecture left, every set of tooth counts that meets the rules is found: {{ref method_teeth}}.
5. **The gears.** For each set, the smallest module that meets the strength conditions is searched: {{ref method_gears}}.
6. **Shafts and bearings.** The gear forces give the shaft diameters, the critical speeds and the bearing loads: {{ref method_shafts}}, {{ref method_bearings}}.
7. **The mass.** The masses of the parts are added up: {{ref method_mass}}.
8. **The choice.** One of the designs that meet every condition is chosen. If several architectures gave a design, they are ranked as well: {{ref method_selection}}.

Steps 4 to 8 are done separately for each architecture.

The chain is like a funnel. In the T700 study the search starts with {{value study.teeth.rules.n_space}} sets of tooth counts. Of these, {{value study.teeth.rules.n_gap}} pass the tooth-count rules, and {{value study.designs}} of those give a design that meets every strength condition. One design is selected, and its mass is {{value study.mass}}.

## The design torque

What loads a gearbox is the torque rather than the power. At a low speed the same power means a larger torque:

{{formula study.derived.torque 1}}

{{formula study.derived.torque 3}}

{{formula study.derived.torque 4}}

Here $\omega_{out}$ is the angular speed of the engine output shaft and $T_{TO}$ the take-off torque. If a certified torque limit of the engine ($T_{lim}$) is given and it is larger than the take-off torque, the gearbox is sized for that limit. The gearbox then also carries the torque that the certificate of the engine allows.

The propeller shaft turns more slowly, so its torque is larger. In the T700 study {{value study.derived.torque.T_design}} on the engine shaft becomes {{value study.derived.torque.T_prop,design}} on the propeller shaft. The calculation leaves the losses on the way out, which makes the torque of the propeller shaft slightly too large. The real losses are computed in the {{tool calc.efficiency}} tool.

For a short time the engine can also go above its rated torque. This short-time torque is found as follows:

{{formula study.derived.torque 7}}

$K_{tr}$ is an input ({{param K_transient}}). The short-time torque enters the static checks only; the fatigue and life calculations use the design torque.

## The target ratio

The ratio is the speed of the engine output shaft divided by the speed of the propeller:

{{formula study.derived.ratio 1}}

Tooth counts are whole numbers, so the target ratio is seldom met exactly. The app accepts the sets whose relative difference from the target is at most {{value study.derived.ratio.i_tol}}:

{{formula study.derived.ratio 2}}

{{formula study.derived.ratio 3}}

In the T700 study the target ratio is {{value study.derived.ratio.i_target}}; ratios between {{value study.derived.ratio.i_low}} and {{value study.derived.ratio.i_high}} are searched.

## The speed of the propeller tip

The tip of the propeller turns and flies forward at the same time. When the two speeds together come close to the speed of sound, the propeller loses efficiency and grows louder. The tip speed divided by the speed of sound is called the tip Mach number:

{{formula study.derived.tip 1}}

This condition sets an upper limit on the propeller speed and with it a lower limit on the ratio:

{{formula study.derived.tip 4}}

{{formula study.derived.tip 5}}

On the ground only the speed of rotation is left. There the tip must always stay below the speed of sound:

{{formula study.derived.tip 2}}

This is all the app computes of the propeller. Its thrust and efficiency are not computed; the thrust is an input.

## Flat rating

The take-off power of an engine can be fixed below what the engine could give. This is called flat rating. The engine can then hold the fixed power on hotter days too, and the gearbox is sized for a smaller torque:

$P_{rated} = P_{TO}\,(1 - r_{flat}/100)$

The calculation answers two questions. What is the smallest reduction that holds the power on the hottest day? What is the largest reduction that does not fall below the power the aircraft needs? The reduction chosen has to lie between the two.

How the power falls on a hot day is found from an assumption. Up to a certain temperature (the corner) the power is constant, and above the corner it falls linearly with the temperature. The slope comes from the take-off power and the corner temperature of eleven models of the PT6A-66 and -67 series (EASA TCDS IM.E.008, PDF p. 8, 10, 15). At an airfield above sea level the power falls in proportion to the air pressure (W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF p. 32–34).

> Caution: The slope comes from a single family of engines. If you have hot-day data of your own engine, compare the result with them.
