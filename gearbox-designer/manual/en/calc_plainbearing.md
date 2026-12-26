# {{tool calc.plainbearing}}

## What it does

This page calculates whether a shaft can turn in an oil-filled bearing without touching the metal. In a plain bearing a thin film of oil carries the load, not balls. The turning surface drags the oil into the narrow gap, and this builds the film. If the film is thick enough, the bearing hardly wears at all. If it gets thin, the surfaces rub against each other.

The app finds four results from the load, the speed, the clearance and the oil:

- the thickness of the film at its thinnest place,
- the temperature of the bearing,
- the power lost by friction,
- the oil flow needed.

## When to use it

- Use it when a roller bearing is not enough for the planet, or when you want a smaller planet.
- Use it to look at the plain planet bearing of the design on its own. The button {{ui page_from_design}} brings the size, the load and the oil of the bearing. If the design has a roller bearing, the same button prepares a trial.
- Use it before you decide on the flow of the oil system. A plain bearing needs much more oil than a rolling bearing.

This page calculates steady running. At start and stop the film is not there yet, and the surfaces wear. The bearing material decides how much they wear, so judge this with the experience of the maker.

## Inputs

{{inputs calc.plainbearing}}

### Relative clearance

The bore of the bearing is a little larger than the shaft. The relative clearance $\psi$ is this difference of the diameters divided by the diameter of the shaft, in parts per thousand. It is the most important choice:

- A small clearance makes the film thicker, but little oil passes and the bearing gets hot. Hot oil becomes thinner.
- A large clearance keeps the bearing cool. But the loaded shaft comes closer to the bearing, and the film gets thinner.

The value you enter is for 20 °C. A bronze bearing expands more than a steel shaft, so the clearance grows in service. The results table shows the relative clearance at the operating temperature.

### Three speeds

The film is built because the shaft and the bearing turn relative to the direction of the load. The app therefore asks for three speeds:

| Bearing | {{ui plainbearing_in_nJ_rpm}} | {{ui plainbearing_in_nB_rpm}} | {{ui plainbearing_in_nF_rpm}} |
| --- | --- | --- | --- |
| The shaft turns, the bearing stands in the housing, the load keeps its direction. | speed of the shaft | 0 | 0 |
| The planet turns on a pin that stands still. | 0 | speed of the planet relative to the carrier | 0 |

In the planet row you look from the carrier. Seen from there, the pin stands still, the load keeps its direction and the planet turns.

### What carries the heat?

In a gearbox the oil fed under pressure carries the heat. Use the option {{ui choice_pb_feed_force_feed}}. Enter the inlet temperature of the oil, the feed pressure and the diameter of the oil hole. The option {{ui choice_pb_feed_convection}} is for slow bearings that keep their oil inside. It asks for the surface of the housing.

### Values from the design

Every planetary stage of the design is one bearing of the list. If the planet bearing of the design is a plain bearing, the size, the clearance, the oil and the load come from the design. If it is a roller bearing, the values are only a trial. The diameter is then the pin diameter and the width is the roller length. The clearance and the oil stay as they are on the page.

## Step by step

1. Enter the diameter, the width and the relative clearance. In a planet bearing the width cannot be larger than the face width of the teeth.
2. Enter the load and the three speeds.
3. Enter the inlet temperature of the oil. The viscosity table must also cover the temperature inside the bearing. This temperature is a little above the inlet temperature.
4. Press {{ui page_compute}}.
5. In the drawing, look at the place of the highest pressure and at the thinnest place of the film. The thinnest place is not exactly under the load. It lies a little further in the direction of rotation.
6. Judge the film thickness, the mean pressure and the temperature together. A change that helps one of them can harm another.

{{shot calc_plainbearing_page}}

## Reading the result

{{results calc.plainbearing}}

### How thick must the film be?

The limit is only a few micrometres. This thickness covers the roughness of the surface, small misalignments and the particles in the oil. The offset of the shaft from the middle is written as $\varepsilon$. At 0 the shaft is in the middle of the bearing, at 1 it touches the bearing. Close to 1 even a small rise of the load can end the film.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui plainbearing_check_hmin}} | Increase the width or the diameter. Or feed cooler oil. The warning also tells you in which direction to change the clearance. |
| {{ui plainbearing_check_pbar}} | Increase the width or the diameter. Or choose a material with a higher pressure limit. |
| {{ui plainbearing_check_temperature}} | Increase the feed pressure or the clearance. Or lower the inlet temperature of the oil. |
| {{ui plainbearing_check_laminar}} | Reduce the clearance or the speed. This method is not valid for turbulent flow. |

> Caution: A width much larger than the diameter does not always help. In a long bearing the shaft bends and the load gathers at the end of the bearing. The app does not calculate this. In planet bearings the width is mostly smaller than the diameter.

### Formulas

{{panel calc.plainbearing formulas}}

## Example

In the second stage of the example gearbox the planets turn on roller bearings. Let us try the same planet with a plain bearing. The load and the speed are the results of the chapter {{tool calc.planetary}}. In the first trial the diameter is close to the pin diameter of the roller bearing. The width is close to the length of the rollers.

{{given trial}}

{{results calc.plainbearing trial headline}}

The film is {{value trial.check.hmin}} thick at its thinnest place, but the limit is {{value trial.limit.hmin}}. The offset of the shaft from the middle is {{value trial.row.eps}}, so the pin is very close to the bearing. The pressure and the temperature stay below their limits.

{{results calc.plainbearing trial warnings}}

The warning shows two ways. Let us try both together: we make the clearance smaller and the bearing as long as the teeth are wide. We also make the diameter a little larger.

{{given wider}}

{{results calc.plainbearing wider headline}}

{{results calc.plainbearing wider checks}}

Now all checks pass. But the loss is large. One bearing loses {{value wider.row.Pf}} to friction and needs {{value wider.row.Q}} of oil. Three planets lose and need three times as much. The three roller bearings of the same stage lose clearly less. Their loss is in the example of the chapter {{tool calc.efficiency}}. A plain bearing can be cheap and last long, but it asks for a larger oil system.

{{drawing calc.plainbearing wider 1}}

## Limits and common problems

{{coverage calc.plainbearing}}

{{panel calc.plainbearing scope}}

### Questions often asked

- **I increased the clearance, why did the film not get thicker?** This depends on the load. Under a heavy load a small clearance is good. Under a light load a slightly larger clearance can be good. The warning tells you the right direction for your values.
- **I entered all the speeds, why does the app say that no film forms?** The effects of the three speeds cancel each other. If the direction of the load turns at half the speed of the shaft, the film cannot build pressure either.
- **Is there a life here, as for a rolling bearing?** No, a bearing that runs on an oil film has no calculated life. As long as the film stays, the surfaces do not wear. The number of starts and the cleanliness of the oil set the life.
