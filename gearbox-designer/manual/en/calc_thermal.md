# {{tool calc.thermal}}

## What it does

This page answers two questions. Which part of the gearbox gets how hot? What does this temperature do to the parts?

A part grows when it gets hot. Steel and aluminium grow by different amounts at the same temperature. This is why a clearance that is enough in the cold can disappear in the heat. A bearing ring that is tight in the cold can also become loose in the heat.

It is not known exactly how much heat passes from one part to another. This is why the app does not give a single temperature. It also shows the smallest and the largest value of every result.

## When to use it

- Use it after the page {{tool calc.efficiency}} has given the losses and the page {{tool calc.lube}} the oil flow.
- Use it when you choose the clearance class of a bearing and the fits of its rings.
- Use it to find out whether an aluminium seat needs a steel liner.
- Use it to look at a start after a cold night.

This page does not calculate the temperature differences inside the housing. For them, use the page {{tool advanced.housingtherm}}.

## Inputs

{{inputs calc.thermal}}

### Six tables

The tables describe the gearbox. The button {{ui page_from_design}} fills all of them from the design.

| Table | What is in it? |
| --- | --- |
| {{ui thermal_in_nodes}} | Every place whose temperature is found, the heat made there and where it is in the section |
| {{ui thermal_in_links}} | The paths on which heat passes from one place to another |
| {{ui thermal_in_oilways}} | The places the oil passes one after the other, and its flow |
| {{ui thermal_in_pairs}} | The gears that drive each other, and the tolerances of their backlash |
| {{ui thermal_in_bearings}} | The sizes of the bearings, the speeds of the inner rings and the fits of the rings |
| {{ui thermal_in_shafts}} | The shafts that grow and the bearings that hold them |

### Clearance class

A rolling bearing has some clearance inside before it is mounted. The standard class is CN. The classes C3 and C4 have a larger clearance. When the inner ring is fitted tightly on the shaft, this clearance becomes smaller. When the shaft gets hot, it becomes a little smaller still.

In a design the app chooses the class. For roller bearings it goes up to C5. Where C5 is not enough either, it asks for a bearing with a special clearance on order. The parts list says so beside the bearing, for example "internal clearance 105–130 µm (special clearance on order)". Such a bearing is not in stock. Ask the maker early for its price and its delivery time.

### Steel liner

When an aluminium seat gets hot, it grows much more than the outer ring of the bearing. The ring then becomes loose. A steel liner in the seat grows as much as the ring. If you do not use a liner, write 0 in the field {{ui thermal_in_liner_mm}}.

## Step by step

1. Press {{ui page_from_design}}. The tables are filled with the sizes and the heat of the design.
2. Enter the temperature of the oil that comes in and the temperature of the night.
3. Press {{ui page_compute}}. The main result shows the clearance that is closest to its limit.
4. In the first drawing, look at the darkest places. They are the hottest ones.
5. In the second drawing, compare the right end of each bar with the limit line. If the end goes past the limit, the result is not certain.
6. In the last drawing, follow the cold start. The clearance is mostly smallest while the parts warm up, not in continuous running.
7. Make the change the warnings advise and calculate again.

## Reading the result

{{results calc.thermal headline}}

{{results calc.thermal checks}}

### What does “not certain” mean?

The tool makes every check twice. The first time it takes the middle coefficients. The second time all uncertain coefficients stand on the side
that is worst for this check. It is very unlikely that all of them are that bad at once. So the second result is a bound and not the
value to expect.

For temperatures the page writes one more value beside this bound: 95 of 100 calculations stay below it. The tool repeats the
calculation 1,000 times for it and each time picks the coefficients at random from their own ranges. This value says better what you can
expect in reality. The result of the check still follows the worst coefficients. The same inputs always give the same value.

| With middle coefficients | With the worst coefficients | Result of the check |
| --- | --- | --- |
| Passed | Passed | The check passes. |
| Passed | Failed | The warning says “not certain” and names the place to measure in a test. |
| Failed | Failed | The warning tells you what to do. |

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui thermal_check_play}} | Choose a bearing with a larger clearance class |
| {{ui thermal_check_inner_fit}} | Choose a tighter tolerance class for the shaft |
| {{ui thermal_check_outer_fit}} | Put a steel liner into the seat, hold the ring with a pin |
| {{ui thermal_check_bearing_temp}} | Cool the oil at the inlet or increase its flow |
| {{ui thermal_check_scuffing}} | Cool the oil at the inlet, polish the tooth surface. If that is not enough: a smaller module with a wider gear |

### Comparison with a measurement

This method was compared with temperatures measured in the main gearbox of the UH-60A helicopter (NASA TP-2911). The app allows
15 K of difference at most. The result at full torque:

| Part | Difference between calculation and measurement | Limit of 15 K |
| --- | --: | --- |
| Sun gear | 16 K too hot | outside |
| Ring gear | 24 K too hot | outside |
| Planet bearing | 6 K too cold | inside |

So **the gear temperatures of this method are not validated**. One reason is that the real ring gives part of its heat to the
case. The report does not print the sizes of this path, so the comparison leaves it out. The other is that nobody has measured
how strongly the oil thrown around cools the teeth.

A gear that is too hot makes some verdicts stricter: scuffing, the steel temperature, the looseness of the outer rings, the
backlash between sun and planet. It makes others milder. The backlash between planet and ring gear and the clearance of the
planet bearing look larger than they are. The worst case therefore takes the ring gear and the planet 9 K colder at full torque.
The clearance of the shaft bearings and the interference of the inner rings look a little better too, by a few micrometres. There
the verdict uses the worst coefficients. The page {{tool design.validation}} says for each result how it is affected.

The planet bearing came out colder than measured, so the check adds this difference to the result. Beside every temperature,
clearance and fit the page also writes its lowest and highest value.

### Formulas

{{panel calc.thermal formulas}}

## Example

The example gearbox has one gear pair and two shafts. The oil enters it at {{value default.in.Tin_C}}.

{{drawing calc.thermal default 2}}

All checks pass. The main result is {{value default.headline}}.

### Hot oil

Now let us choose a small cooler. Let the oil come in at {{value hotoil.in.Tin_C}}.

{{given hotoil}}

{{results calc.thermal hotoil warnings}}

Every place gets hotter together with the oil. The warning tells you by how many degrees the oil must come in cooler.

### A seat without a liner

Let us take out the steel liner and the pin that holds the ring.

{{given noliner}}

{{results calc.thermal noliner warnings}}

The aluminium seat grows much more than the outer ring. The ring can turn in the seat and wear it down.

## Limits and common problems

{{coverage calc.thermal}}

{{panel calc.thermal scope}}

### Questions often asked

- **Why does the clearance become smaller in the cold too?** An aluminium housing shrinks much more than steel when it cools down. It then squeezes the outer ring.
- **Why are the parts so hot at take-off power?** The app keeps the take-off power until the parts are fully warm. A real take-off is shorter.
- **What should I do if the maker of the bearing gives another clearance?** Write the values into the clearance columns of the table {{ui thermal_in_bearings}}. The app then no longer uses the clearance class in that row.
