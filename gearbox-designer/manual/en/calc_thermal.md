# {{tool calc.thermal}}

## What it does

It answers two questions. How hot does each part of the gearbox get? What does that temperature do to the parts?

A warm part grows. Steel and aluminium grow differently at the same temperature. A clearance that is right in the cold can
therefore be gone in the heat, and a ring that is tight in the cold can come loose.

Heat transfer is not known exactly. The tool therefore does not give one temperature alone, it also shows the lowest and the
highest value of every result.

## When to use it

- After {{tool calc.efficiency}} has given the losses and {{tool calc.lube}} the oil flow.
- When you choose the clearance class of a bearing and the fits of its rings.
- To find out whether an aluminium seat needs a steel liner.
- To look at a take-off after a cold night.

This tool does not calculate the temperature differences inside the housing. Use the page {{tool advanced.housingtherm}} for them.

## Inputs

{{inputs calc.thermal}}

### The six tables

The tables describe the gearbox. The button {{ui page_from_design}} fills all of them from the design.

| Table | What it holds |
| --- | --- |
| {{ui thermal_in_nodes}} | Every place whose temperature is found, the heat made there and where it is in the section |
| {{ui thermal_in_links}} | The paths on which heat passes from one place to another |
| {{ui thermal_in_oilways}} | The places the oil passes one after the other, and its flow |
| {{ui thermal_in_pairs}} | The gears that drive each other, and the tolerances of their backlash |
| {{ui thermal_in_bearings}} | The sizes of the bearings and the fits of their rings |
| {{ui thermal_in_shafts}} | The shafts that grow and the bearings that hold them |

### Clearance class

A bearing has clearance before it is mounted. The standard class is CN. C3 and C4 have more clearance. It shrinks when the inner
ring is pressed on the shaft and when the shaft gets warm.

### Steel liner

A warm aluminium seat grows more than the outer ring of the bearing, and the ring comes loose. A steel liner in the seat grows
as much as the ring. Without a liner enter 0 in the field {{ui thermal_in_liner_mm}}.

## Step by step

1. Press {{ui page_from_design}}. The tables fill with the sizes and heats of the design.
2. Enter the inlet temperature of the oil and the temperature of the night.
3. Press {{ui page_compute}}. The main result shows the clearance nearest to its limit.
4. In the first drawing look at the darkest places. They are the hottest ones.
5. In the second drawing compare the right end of every bar with the line of the limit. Where it passes the limit, the result is not certain.
6. In the last drawing follow the cold start. The clearance is often smallest while the parts warm up, not in steady running.
7. Make the change the warnings suggest and compute again.

## Reading the result

{{results calc.thermal headline}}

{{results calc.thermal checks}}

### What “not certain” means

The tool makes every check twice. The first time it takes the middle coefficients. The second time all uncertain coefficients stand on the side
that is worst for this check.

| With the middle coefficients | With the worst coefficients | Check |
| --- | --- | --- |
| Good | Good | Passes |
| Good | Not good | A finding that names the place to measure |
| Not good | Not good | A finding that says what you have to do |

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui thermal_check_play}} | Choose a bearing with a larger clearance class |
| {{ui thermal_check_inner_fit}} | Choose a tighter tolerance class for the shaft |
| {{ui thermal_check_outer_fit}} | Put a steel liner into the seat, hold the ring with a pin |
| {{ui thermal_check_bearing_temp}} | Cool the oil at the inlet or increase its flow |
| {{ui thermal_check_scuffing}} | Cool the oil at the inlet, polish the tooth surface |

### The planet bearing

This method was compared with temperatures measured in the main gearbox of a helicopter. The planet bearing came out a little colder than
measured. The check adds this difference to the result, and the page says so.

### Formulas

{{panel calc.thermal formulas}}

## Example

The example gearbox has one gear pair and two shafts. The oil enters at {{value default.in.Tin_C}}.

{{drawing calc.thermal default 2}}

All checks pass. The main result is {{value default.headline}}.

### Hot oil

Let us choose a small cooler. The oil now enters at {{value hotoil.in.Tin_C}}.

{{given hotoil}}

{{results calc.thermal hotoil warnings}}

Every place gets warmer with the oil. The warning says how hot the oil may be at the inlet at most.

### A seat without a liner

Let us take out the steel liner and the pin that holds the ring.

{{given noliner}}

{{results calc.thermal noliner warnings}}

The aluminium seat grows more than the outer ring. The ring can turn in the seat and wear it.

## Limits and common problems

{{coverage calc.thermal}}

{{panel calc.thermal scope}}

### Common questions

- **Why does the clearance shrink in the cold too?** A cold aluminium housing shrinks more than steel and squeezes the outer ring.
- **Why is the take-off power so hot?** The tool holds the power until the parts are fully warm. A real take-off is shorter.
- **What if the maker of a bearing gives another clearance?** Enter the values in the clearance columns of the table {{ui thermal_in_bearings}}.
  The class is then no longer used for that row.
