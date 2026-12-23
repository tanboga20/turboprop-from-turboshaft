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
| {{ui thermal_in_nodes}} | It has the places whose temperature is found, the heat made there and their position in the section. |
| {{ui thermal_in_links}} | It has the ways the heat takes from one place to another. |
| {{ui thermal_in_oilways}} | It has the places the oil passes in turn, and its flow. |
| {{ui thermal_in_pairs}} | It has the gears that turn each other and the tolerances of the backlash. |
| {{ui thermal_in_bearings}} | It has the sizes of the bearings and the fits of their rings. |
| {{ui thermal_in_shafts}} | It has the shafts that grow longer and the bearings that hold them. |

### Clearance class

A rolling bearing has some clearance inside before it is mounted. The standard class is CN. The classes C3 and C4 have a larger clearance. When the inner ring is fitted tightly on the shaft, this clearance becomes smaller. When the shaft gets hot, it becomes a little smaller still.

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

The app does every check twice. The first time it uses the middle coefficients. The second time it sets all uncertain coefficients to the worst side for that check.

| With middle coefficients | With the worst coefficients | Result of the check |
| --- | --- | --- |
| Passed | Passed | The check passes. |
| Passed | Failed | The warning says “not certain” and names the place to measure in a test. |
| Failed | Failed | The warning tells you what to do. |

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui thermal_check_play}} | Choose a bearing with a larger clearance class. |
| {{ui thermal_check_inner_fit}} | Choose a tighter tolerance class for the shaft. |
| {{ui thermal_check_outer_fit}} | Put a steel liner in the seat. Hold the ring with a pin. |
| {{ui thermal_check_bearing_temp}} | Cool the oil that comes in or increase the flow. |
| {{ui thermal_check_scuffing}} | Cool the oil that comes in. If that is not enough, relieve the tooth tips or polish the tooth flank. |

### Planet bearing

This method was compared with temperatures measured in the main gearbox of a helicopter. The calculation found the planet bearing a little colder than it was measured. This is why the check adds the difference to the result. The page says this too.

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

Every place gets hotter together with the oil. The warning tells you how hot the oil may be at most when it comes in.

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
