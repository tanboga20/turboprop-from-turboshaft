# Rolling and plain bearings

The gearbox has two kinds of bearings. The **main bearings** hold the shafts in the housing. The **planet bearings** let each planet turn on its pin in the carrier. The second kind is often the most difficult place of the whole design, because it has to fit into the small space inside the planet.

## What bearing life is

The balls or rollers of a bearing press on the rings anew in every turn. After enough turns the surface fatigues and pieces break off. Equal bearings under the same load do not fail at the same time, so the life is given statistically. The **L10 life** is the running time that 90 per cent of the bearings reach without damage (ISO 281:2007).

The life depends strongly on the load. In a roller bearing it falls with the load to the power of 10/3:

{{formula study.layout.bearings 2}}

$C$ is the dynamic load rating of the bearing and $P_{100}$ the load at full torque. When the load doubles, the life falls to about one tenth.

An aircraft does not always fly at full power. The app computes the life over a mission: each part of the flight has a share of the time and a share of the torque, and the fatigue of all the parts is added up:

{{formula study.layout.bearings 3}}

{{formula study.layout.bearings 4}}

The life asked for is an input: {{param L10_req_h}}.

## The roller planet bearing

While the input {{param planet_bearing}} is {{ui choice_planet_bearing_roller}}, the bore of the planet is the outer ring of the bearing and the pin of the carrier its inner ring. The diameter, the length and the number of the rollers follow from what fits inside the planet. The load ratings are found from these dimensions (ISO 281:2007 and ISO 76:2006):

{{formula study.layout.bearings 5}}

{{formula study.layout.bearings 6}}

Two loads act on the pin. The tooth forces of the sun and the ring add up in the same direction. The planet also travels around with the carrier and is thrown outwards by the centrifugal force. The two loads are perpendicular to each other:

{{formula study.layout.bearings 1}}

Two conditions are checked: the life over the mission and the static safety under the short-time load. The static safety tests whether a heavy load would leave a permanent dent in the rings:

{{formula study.layout.bearings 7}}

In the T700 study the life of the planet bearing is {{value study.layout.bearings.L_10,mis}}, and the life asked for is {{value study.layout.bearings.L_10,req}}. If the aircraft always flew at full torque, the life would be {{value study.layout.bearings.L_10,100}}. So the bearing passes thanks to the mission; if the shares of your own mission differ, the result changes too.

## The plain planet bearing

While the input {{param planet_bearing}} is {{ui choice_planet_bearing_plain}}, there are no rollers. The planet turns on its pin like a bush, carried by a film of oil under pressure. As long as metal does not touch metal there is no wear, so no life is computed either. What is shown instead is that the film really forms (ISO 7902-1:2026).

The bearing is tested first by the mean pressure, the load spread over the projected area:

{{formula pt6a.layout.bearings 2}}

The film thickness is a balance of three things: the load thins the film; the speed and the thickness of the oil itself (its viscosity) feed it. This balance is gathered in the Sommerfeld number. How far off centre the pin sits in the bearing ($\varepsilon$) is read from a table of solutions of the Reynolds equation computed beforehand, and the thinnest film follows from it:

{{formula pt6a.layout.bearings 3}}

{{formula pt6a.layout.bearings 4}}

The friction in the film heats the oil, hot oil becomes thinner, and thinner oil weakens the film. The app therefore finds the outlet temperature of the oil by repeating the calculation:

{{formula pt6a.layout.bearings 5}}

{{formula pt6a.layout.bearings 6}}

The conditions checked:

| Condition | What it tests | If it is not met |
| --- | --- | --- |
| Film thickness $h_{min}$ | Is the film thicker than the roughness of the surfaces (limit: ISO 7902-3:1998, Table 1) | Metal touches metal and the bearing wears. |
| Mean pressure $p_{m}$ | Does the bearing alloy carry the load | The alloy is crushed or fatigues. The limit is the input {{param p_plain_MPa}}. |
| Oil outlet temperature $T_{ex}$ | Does the oil get too hot (limit: ISO 7902-3:2026, Table 4) | The oil breaks down and the film becomes thinner. |
| Reynolds number $Re$ | Is the flow smooth (laminar) | The relations do not hold. |

The film and the pressure are checked under the short-time torque as well.

> Caution: While the engine starts and stops there is no film. The bearing wears in those moments. The app does not compute this.

## Which one to choose

The roller bearing is the default; it needs little oil and gives no trouble at the start. Its life falls with the speed and the centrifugal force, and it may not be enough in a planetary stage that runs at the high speed of the engine, that is, in the first stage of M2. With the inputs of the T700 study M2 gives no design for this reason. In such a case change the bearing to plain and compute again. The planets of the PT6A run on plain bearings too (SAE 710433, PDF p. 2–3).

To examine a single plain bearing with your own oil and clearance, use the {{tool calc.plainbearing}} tool.

## The main bearings

There are three bearings on a shaft. Two cylindrical roller bearings carry the shaft across its axis. The axial force is taken by a four-point contact ball bearing (QJ) that is left free in the radial direction in its seat. In M2 and M4 the shaft that drives the sun floats: it finds its own place between the planets and has no bearing in the gearbox.

This step does not choose a bearing; it says how strong the bearing to be chosen must be. The varying load of the mission is turned into one equivalent load that gives the same life, and the dynamic load rating needed for the life asked for is found:

{{formula study.layout.bearings 8}}

{{formula study.layout.bearings 9}}

The dynamic load rating $C$ and the static load rating $C_{0}$ of the bearing you choose from a catalogue must not be smaller than these values.

There is also a limit for the speed. The speed of a bearing is measured by its bore times its speed (DN):

{{formula study.layout.bearings 10}}

The DN limit is for aircraft bearings with jet lubrication. A catalogue bearing of the same size can reach its limit at a much lower speed. The {{tool design.result}} page lists such bearings as warnings. The warning names the aircraft bearing to order and its cage; where there is no ready replacement, it gives the size to ask a maker for.

To look for bearings in the catalogue and to find the life again with effects such as contamination and the thickness of the oil, use the {{tool calc.bearing}} tool.
