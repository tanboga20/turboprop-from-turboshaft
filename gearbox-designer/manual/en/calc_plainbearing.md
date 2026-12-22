# {{tool calc.plainbearing}}

## What it does

It calculates whether a shaft can turn inside a bush full of oil without metal touching metal. In a plain bearing no rolling
element carries the load, but the oil film that the rotation drags along. If the film is thick enough the bearing hardly
wears; if it gets thin the surfaces rub.

From the load, the speeds, the clearance and the oil the tool finds the minimum film thickness, the temperature of the
bearing, the friction power and the oil flow needed.

## When to use it

- When the planet bearing cannot be solved with rollers, or when you want a smaller planet.
- To look at the plain planet bearing of the design on its own: {{ui page_from_design}} brings its dimensions, its load and
  its oil. If the design has roller bearings, the same button sets up a trial.
- Before you fix the flow of the oil system: a plain bearing asks for much more oil than a rolling bearing.

This tool calculates continuous running. At start and stop the film is not there yet; for the wear in those moments the
material of the bush and the experience of the manufacturer decide.

## Inputs

{{inputs calc.plainbearing}}

### Relative clearance

The relative clearance $\psi$ is the difference of the bush and shaft diameters divided by the diameter, written per
thousand. It is the most important choice:

- A small clearance makes the film thicker, but lets little oil through and the bearing heats up. Hot oil gets thinner.
- A large clearance keeps the bearing cool, but the loaded shaft moves closer to the bottom and the film gets thinner.

The value you enter holds at 20 °C. A bronze bush expands much more than a steel shaft, so the clearance grows in running;
the effective relative clearance in the results shows this.

### Three speeds

What carries the film is the rotation of the shaft and the bush relative to the direction of the load. The tool therefore
asks for three speeds:

| Bearing | {{ui plainbearing_in_nJ_rpm}} | {{ui plainbearing_in_nB_rpm}} | {{ui plainbearing_in_nF_rpm}} |
| --- | --- | --- | --- |
| Bush fixed in the housing, turning shaft, fixed load | speed of the shaft | 0 | 0 |
| Planet turning on a fixed planet pin | 0 | speed of the planet relative to the carrier | 0 |

In the row of the planet the observer sits on the carrier: the pin stands still, the direction of the load is fixed, the
planet turns.

### How the heat leaves

In a gearbox oil supplied under pressure carries the heat away: use the option {{ui choice_pb_feed_force_feed}} and enter the
inlet temperature, the supply pressure and the hole diameter. The option {{ui choice_pb_feed_convection}} is for slow
bearings that keep their own oil inside, and asks for the surface of the housing.

### Values from the design

Every planetary stage of the design gives one bearing. If the planet bearing of the design is plain, its dimensions, clearance,
oil and load come. If it has rollers, a trial comes: the pin diameter stands for the diameter and the roller length for the
width, while the clearance and the oil stay as they are on the page.

## Step by step

1. Enter the diameter, the width and the relative clearance. In a planet bearing the width does not exceed the face width
   of the tooth.
2. Enter the load and the three speeds.
3. Enter the inlet temperature of the oil. The viscosity table has to cover the temperature inside the bearing, somewhat
   above the inlet.
4. Press {{ui page_compute}}.
5. Look at the pressure peak and at the thinnest place of the film in the drawing: the thinnest place is not right under the
   load but a little further in the direction of rotation.
6. Judge the checks of film thickness, mean pressure and temperature together; curing one can spoil another.

{{shot calc_plainbearing_page}}

## Reading the result

{{results calc.plainbearing}}

### Film thickness and eccentricity

The limit is a few micrometres. This is the reserve needed to keep surface roughness, a small misalignment and the particles
in the oil inside the film. At a relative eccentricity of 0 the shaft is in the middle of the bush, at 1 it touches the
bottom. Close to 1 the film has very little reserve, and a small increase of the load uses it up.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui plainbearing_check_hmin}} | Increase the width or the diameter; the warning says which way to change the clearance; supply cooler oil |
| {{ui plainbearing_check_pbar}} | Increase the width or the diameter; choose a material with a higher pressure limit |
| {{ui plainbearing_check_temperature}} | Increase the supply pressure, lower the inlet temperature, increase the clearance |
| {{ui plainbearing_check_laminar}} | Decrease the clearance or the speed; with turbulent flow this method does not hold |

> Caution: A width that is large compared with the diameter does not always pay. In a long bearing the bending of the shaft
> moves the load to one end, and the tool does not see this. In planet bearings the width usually stays below the diameter.

### Formulas

{{panel calc.plainbearing formulas}}

## Example

In the second stage of the example gearbox the planets turn on roller bearings. Let us try the same planet on a plain
bearing. The load and the speed are the results of the chapter {{tool calc.planetary}}; in the first trial the diameter and
the width are close to the pin diameter and the roller length of the roller bearing.

{{given trial}}

{{results calc.plainbearing trial headline}}

The film is {{value trial.check.hmin}} thick, the limit is {{value trial.limit.hmin}}. The relative eccentricity is
{{value trial.row.eps}}: the pin is very close to the bottom of the bush. Pressure and temperature stay below their limits.

{{results calc.plainbearing trial warnings}}

The warning shows two ways. Let us take both: make the clearance smaller and the bearing as wide as the tooth. Let us also
increase the diameter a little.

{{given wider}}

{{results calc.plainbearing wider headline}}

{{results calc.plainbearing wider checks}}

The bearing passes all checks. The price is in the losses: one bearing uses a friction power of {{value wider.row.Pf}} and
asks for {{value wider.row.Q}} of oil. Three planets take three times as much. The total loss of the three roller bearings
of the same stage is in the example of the chapter {{tool calc.efficiency}}, and it is clearly smaller. A plain bearing can
be cheap and long-lived, but the oil system grows with it.

{{drawing calc.plainbearing wider 1}}

## Limits and common problems

{{coverage calc.plainbearing}}

{{panel calc.plainbearing scope}}

### Common questions

- **I increased the clearance, why did the film not get thicker?** It depends on the load. Under a heavy load a small
  clearance is good, under a light load a somewhat larger one. The warning gives the right direction for your case.
- **I entered all the speeds and the tool says there is no film.** The three speeds have cancelled each other. If the load
  turns at half the speed of the shaft, the film cannot build pressure either.
- **What takes the place of the life of a roller bearing?** A hydrodynamic bearing has no calculated life. As long as the
  film holds there is no wear; the number of starts and the cleanliness of the oil decide its life.
