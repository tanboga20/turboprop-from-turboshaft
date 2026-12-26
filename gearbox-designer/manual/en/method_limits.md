# The limits of the calculation

Knowing what a calculation does not see is as important as its result. This chapter gathers all the limits of the design calculation in one place. The limits of the calculation pages are in their own chapters.

## What is calculated?

The same table is also on the page {{tool design.result}}:

{{coverage design}}

## Gears

- **The load factors are fixed.** While the app searches for a design, $K_{v}$, $K_{H\beta}$ and $K_{H\alpha}$ are not calculated. The app takes assumed values for them. These values are for carefully ground gears with tooth corrections. In a coarser gear the stress is larger than calculated.
- **There is no profile shift.** In real gearboxes the teeth are often made stronger by profile shift. You can calculate this on the page {{tool calc.gearpair}}.
- **Scuffing is not part of the search.** In scuffing the oil film breaks and the tooth flanks weld to each other. At a high pitch line speed this can be the most dangerous damage. Check the chosen design on the page {{tool calc.film}}.
- **Micropitting and a fracture of the tooth flank from the inside are not part of the search either.** A flank fracture starts below the surface. The same page calculates both for the chosen design.
- **In a helical stage the tooth root safety factor comes out about 10 per cent too small.** The factor $Y_{\beta}$ is calculated to ISO 6336-3:2019, the rest by method C of DIN 3990-3. The two methods do not agree exactly. The error is on the safe side.
- **Under the short-time torque the overload is counted twice.** The check uses the raised torque and applies the factors $K_{A}$ and $Z_{LvR}$ on top of it. The error is on the safe side.
- **Under the short-time torque the check of the tooth root is slightly optimistic.** The life factor used holds for at most 1,000 load cycles. A gear that turns at 20,000 rpm reaches this number in about 3 seconds.
- **The load factors are the same in every step of the mission.** In reality $K_{v}$ and $K_{H\beta}$ grow as the torque falls. The damage of the steps with a low torque therefore comes out too small. The step with the highest torque does most of the damage.
- **The rim of the ring is not calculated.** The app takes the ring as solid below its teeth ($Y_{B}$ = 1). A ring with a thin rim bends more, and its stress rises.

## Shafts

- **The diameters are first chosen by strength only.** Only in the selected design does the app make a shaft that bends too much thicker afterwards. If that is not enough, it gives a warning.
- **No notch factor is applied to the stress of the axial force.** This is why the result is slightly optimistic in a notched section that carries the thrust of the propeller. In the propeller shaft of the T700 example its effect on the mean stress is about 0.4 per cent.
- **The same notch factor is used in every section.** Shoulders, keyways and interference fits are not calculated separately. You can try another factor on the page {{tool calc.shaft}}.
- **The critical speed is for bending vibration only.** In this calculation the bearings do not flex at all. Torsional vibration is not part of the search. If the inertia of the turbine is known, the app checks it in the selected design and changes the shaft if needed. The page {{tool advanced.torsion}} shows the details.

## Bearings

- **The search chooses no bearing from a catalogue.** It gives the load ratings the main bearings need. There may be no such bearing with that bore. The app compares these values with its catalogue and warns you if necessary.
- **The minimum load is not checked.** In a fast roller bearing under a very small load the rollers slide instead of rolling and damage the surface. This check needs a factor from the maker of each bearing. The catalogue of the app does not hold this factor.
- **The life is that of a single bearing.** The time that all planet bearings of a stage last together is shorter.
- **Starts and stops of a plain bearing are not calculated.** At these moments the oil film gets thin and the bearing can wear.

## Mass

- **The mass model is not adjusted to real gearboxes.** The details are in this chapter: {{ref method_mass}}.

## The search for a design

- **There are only five gear arrangements.** The app does not search star stages with a fixed carrier, bevel gears or differential arrangements.
- **If you ask for an axis offset in the arrangement M3, only the second stage is made larger.** Some offsets can only be reached if the first stage grows too. The app does not search for these and may give no design.
- **The search aims for the smallest mass.** Efficiency, life, cost and noise do not take part in this choice. To aim for one of them, use the page {{tool design.goals}}.

## Values taken for the engine

Not every value of every engine is published. Where no published value exists, the app uses an estimate or an assumption. The page {{tool design.engine}} shows where each value comes from. If you know a better value for your engine, enter it and calculate again.

## What is needed after the preliminary design?

To get from the design of the app to a real gearbox, at least the following is needed:

1. A detailed calculation of the gears with profile shift and tooth corrections.
2. A calculation of how much the housing, the carrier and the shafts flex together. For a first result use the pages {{tool advanced.housingfea}} and {{tool advanced.carrierfea}}.
3. A detailed design of the lubrication and cooling system. For a first result use the page {{tool calc.lube}}.
4. A study of cases such as the loss of oil or a fault of the propeller control. For a first result use the page {{tool calc.special}}.
5. A calculation of the vibration of the engine, the gearbox and the propeller together.
6. The choice of the bearings together with their maker.
7. Tests of the parts and of the gearbox, and the certification.
