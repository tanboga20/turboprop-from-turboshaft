# Rolling bearings and plain bearing

There are two kinds of bearings in the gearbox. **Main bearings** carry the shafts in the housing. **Planet bearings** let every planet turn on its pin in the carrier. The planet bearing is often the hardest place in the design, because there is little room inside a planet.

## What is the bearing life?

The balls or rollers of a bearing press on the rings in every turn. After many turns the surface tires and small pieces break out. The same bearings under the same load do not all fail at the same time. This is why the life is given by statistics. The **L10 life** is the running time that 90 per cent of the bearings reach without damage (ISO 281:2007).

The life falls quickly as the load grows. In a roller bearing it falls with the power 10/3 of the load:

{{formula study.layout.bearings 2}}

$C$ is the dynamic load rating of the bearing, and $P_{100}$ is the load at full torque. If the load doubles, the life falls to about one tenth.

An aircraft does not always fly at full power. The app therefore calculates the life with a mission profile. Every part of the flight has a share of the time and a share of the torque. Every part tires the bearing a little, and these amounts are added up:

{{formula study.layout.bearings 3}}

{{formula study.layout.bearings 4}}

You enter the life the bearing has to reach: {{param L10_req_h}}.

## Planet bearing with rollers

If {{ui choice_planet_bearing_roller}} is chosen for the input {{param planet_bearing}}, the planet turns on rollers. The bore of the planet becomes the outer ring, and the pin of the carrier becomes the inner ring. The app finds the diameter, the length and the number of the rollers that fit inside the planet. The load ratings follow from these dimensions (ISO 281:2007 and ISO 76:2006):

{{formula study.layout.bearings 5}}

{{formula study.layout.bearings 6}}

Two loads act on the pin. The first is the tooth forces of the sun and the ring, which have the same direction and add up. The second is the centrifugal force. The planet moves round with the carrier and is pulled outwards. These two loads are at a right angle to each other:

{{formula study.layout.bearings 1}}

The app looks at three conditions. The first is the life with the mission profile. The second is the life that is left once tilt, clearance and oil are included. The third is the static safety factor under the short-time load. This factor shows whether a large load leaves a permanent mark on the rings:

{{formula study.layout.bearings 7}}

This is the life of the planet bearing in the T700 example:

| Life | Value |
| --- | --: |
| With the mission profile | {{value study.layout.bearings.L_10,mis}} |
| If the aircraft always flew at full torque | {{value study.layout.bearings.L_10,100}} |
| Life asked for | {{value study.layout.bearings.L_10,req}} |

This bearing lasts long enough because the aircraft flies below full torque most of the time. If the shares of your mission are different, the result changes too.

### Tilt, clearance and oil

This life takes the load to be spread evenly along the roller. In reality the carrier winds up under torque and the pin tilts a little. One end of the roller then carries more. With clearance, fewer rollers carry the load. Hot oil gets thin, and the dirt in it leaves dents in the rings.

The app finds these effects by ISO 16281:2025. It spreads the load over each roller and over 40 slices of the roller, and then puts the lives of the slices together. In the T700 example {{value study.layout.bearings.L_nm}} are left. This life, too, has to reach the life asked for.

The tilt that comes from the housing is an assumption: the input {{param case_tilt_mrad}}. This bearing stands at most {{value study.layout.bearings.ψ_h,max}}. Once the housing is designed, calculate the real tilt and compare it with this limit.

## Plain planet bearing

If {{ui choice_planet_bearing_plain}} is chosen for the input {{param planet_bearing}}, there are no rollers. A thin oil film carries the planet on its pin. As long as metal does not touch metal, there is no wear. This is why no life is calculated for this bearing. The app checks instead whether the film really forms (ISO 7902-1:2026).

The mean pressure comes first. It is the load divided by the product of the diameter and the width of the bearing:

{{formula pt6a.layout.bearings 2}}

The load makes the film thinner. The speed and the viscosity of the oil make it thicker. The Sommerfeld number joins these three effects. A table tells how far the pin moves away from the centre of the bearing ($\varepsilon$). The table is a solution of the Reynolds equation made in advance. The thinnest film follows from it:

{{formula pt6a.layout.bearings 3}}

{{formula pt6a.layout.bearings 4}}

The friction in the film heats the oil. Warm oil is thinner, and the film becomes weaker. The app therefore calculates the outlet temperature of the oil again and again until the result no longer changes:

{{formula pt6a.layout.bearings 5}}

{{formula pt6a.layout.bearings 6}}

The app looks at these conditions:

| Condition | What does it check? | What happens if it is not met? |
| --- | --- | --- |
| Film thickness $h_{min}$ | Is the film thicker than the roughness of the surfaces (limit: ISO 7902-3:2026, Table 2)? | Metal touches metal and the bearing wears. |
| Mean pressure $p_{m}$ | Does the bearing alloy carry the load? The limit is the input {{param p_plain_MPa}}. | The alloy is crushed or tires. |
| Outlet temperature of the oil $T_{ex}$ | Does the oil become too hot? The limit is the input {{param T_oil_out_C}} (default value: ISO 7902-3:2026, Table 4). | The oil breaks down and the film becomes thinner. |
| Reynolds number $Re$ | Does the oil flow in smooth layers (laminar flow)? | These formulas do not hold. |

The app also checks the film and the pressure for the short-time torque.

> Caution: There is no film while the engine starts and stops. The bearing wears at these moments. The app does not calculate this wear.

## Which one should you choose?

Try the roller bearing first. It needs little oil and causes no trouble at the start. It is also the default choice. But its life falls quickly as the speed and the centrifugal force grow. The hardest case is the first stage of M2, because that stage runs at the engine speed. At the power and the speeds of the PT6A no planet bearing with rollers reaches the life asked for.

In such a case choose the plain bearing and calculate again. The planets of the PT6A also turn on plain bearings (SAE 710433, PDF pp. 2–3). To calculate a single plain bearing with your own oil and clearance, use the page {{tool calc.plainbearing}}.

## Main bearings

A shaft has three bearings. Two cylindrical roller bearings carry the radial load. One four-point ball bearing carries the axial force. Its seat has a clearance in the radial direction, so it takes no radial load. In the arrangements M2 and M4 the shaft that drives the sun has no bearings. This shaft floats and finds its own place between the planets.

The design calculation does not choose a bearing. It finds how much load the bearing has to carry. It first turns the changing load of the mission profile into one equivalent load. The equivalent load gives the same life as the changing load. Then it calculates the dynamic load rating needed for the life asked for:

{{formula study.layout.bearings 8}}

{{formula study.layout.bearings 9}}

The dynamic load rating $C$ and the static load rating $C_{0}$ of the bearing you choose must not be smaller than these values.

The speed has a limit too. Its measure is the DN value, which is the bore times the speed:

{{formula study.layout.bearings 10}}

The DN limit of the design is for aircraft bearings whose oil is sprayed from a jet. A standard bearing of the same size can reach its limit at a much lower speed. The page {{tool design.result}} gives a warning for such a bearing. The warning names the aircraft bearing to order and its cage. If there is no ready one, it tells you which size to ask a maker for.

To choose a bearing from the catalogue, use the page {{tool calc.bearing}}. That page also includes the thickness of the oil film and the contamination of the oil in the life.
