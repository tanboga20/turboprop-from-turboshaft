# Known limits

Knowing what a calculation does not see is as important as its result. This chapter gathers all the limits of the design calculation in one place. The limits of the calculators are in the coverage tables of their own chapters.

## The coverage table

The same table is also on the {{tool design.result}} page:

{{coverage design}}

## In the gears

- **The load factors are fixed.** $K_{v}$, $K_{H\beta}$ and $K_{H\alpha}$ are not computed from the speed of the gear and the flexing of the shaft; they are assumed. The values hold for carefully ground gears with corrected tips and tooth alignment. In a coarser gear the stress is larger than computed.
- **There is no profile shift.** In real gearboxes the teeth are often made stronger by shifting them. The {{tool calc.gearpair}} tool computes this.
- **Scuffing, micropitting and flank breakage are not computed.** Scuffing happens when the oil film tears and the flanks weld to each other; it can govern at a high pitch line speed.
- **The root safety of a helical stage comes out about 10 per cent too low.** The helix factor $Y_{\beta}$ is computed in the form of ISO 6336-3:2019, the rest by method C of DIN 3990-3, and the two do not match exactly. The error is on the safe side.
- **Under the short-time torque the overload counts twice.** The static check applies the factors $K_{A}$ and $Z_{LvR}$ on top of the raised torque. The error is on the safe side.
- **The static check of the tooth root is slightly optimistic.** The static life factor used holds for 1,000 cycles at most; in a fast stage an event of 20 seconds makes more cycles than that.
- **The rim of the ring gear is not computed.** The ring gear is taken as a part that is solid under its teeth ($Y_{B}$ = 1). A ring gear with a thin rim flexes more and its stress rises.

## In the shafts

- **The diameters are not chosen by stiffness.** Only the strength is looked for. The deflection is written as a warning.
- **No notch factor is applied to the stress of the axial force.** At a notched section under thrust this moves the result slightly to the unsafe side. In the propeller shaft of the T700 study its effect on the mean stress is about 0.4 per cent.
- **The sections are not checked one by one.** The same notch factor is used for shoulders, keyways and press fits.
- **Torsional vibration is not computed.** There is only the critical speed in bending, and that assumes rigid bearings.

## In the bearings

- **No bearing is chosen.** For the main bearings only the load ratings needed are given. A bearing of that bore with such ratings may not exist; the app compares them with its catalogue and warns.
- **The least load is not checked.** In a fast roller bearing under a very light load the rollers slide instead of rolling and damage the surface. Checking this needs a factor from the maker of each bearing, and the catalogue of the app does not hold it.
- **The life is that of a single bearing.** The time that all the planet bearings of a stage last together is shorter than that of one.
- **Starts and stops of a plain bearing are not computed.**

## In the mass

- **The model has not been adjusted to real gearboxes:** {{ref method_mass}}.

## In the search

- **There are only five architectures.** A star stage (with a fixed carrier), bevel gears or a differential arrangement are not searched.
- **In M3, when the minimum axis offset is given,** only the second stage is made larger. An offset that only a larger first stage could reach is not searched; in that case the app may give no design.
- **There is a single aim:** the lowest mass. Cost, noise and maintenance take no part in the choice.

<!-- Place of: the loads, the mission and the layout taken for the engine (heading: Values taken for the engine). -->

## After the preliminary design

To turn the design the app gives into a gearbox, at least the following is needed:

1. A detailed calculation of the gears with their profile shift and tooth corrections.
2. The stiffness of the housing, the carrier and the shafts; finite element calculations.
3. Lubrication, cooling and running without oil.
4. Torsional vibration and the dynamic behaviour together with the propeller.
5. The choice of the bearings together with their maker.
6. Tests of the parts and of the gearbox, and the certification.
