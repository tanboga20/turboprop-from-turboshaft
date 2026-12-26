# {{tool advanced.housingtherm}}

## What it does

A gearbox gets warm at work. The places of the housing near the bearings are hot, and the faces in the air are cooler. Not every place expands by the same amount, so the housing distorts a little.

In a distorted housing the shafts are no longer parallel. This page calculates the temperature of the housing point by point. Then it says how much the shafts tilt and whether this harms the teeth.

## When to use it

- Use it after you have calculated the lubrication and the heat.
- Use it when one side of the box is near the hot engine and the other side is in the air stream.
- Use it when you want a thinner housing, to see how much worse a thin wall spreads the heat.

For the clearance of bearings and teeth that changes with heat, use the page {{tool calc.thermal}} first. That page is simple and fast and treats the whole housing as one temperature.

## Inputs

{{inputs advanced.housingtherm}}

### Values from the design

The button {{ui page_from_design}} brings the sizes of the housing, its seats, the thickness of every wall and the ribs. The heat of each bearing arrives with them. It is the heat of a gearbox that works for a long time at maximum continuous power.

### The inputs that change the result most

- **{{ui housingtherm_in_Tin_C}}:** It is the temperature of the oil thrown around inside the box. If you enter it by hand, take it from the page {{tool calc.thermal}}.
- **{{ui housingtherm_in_Tair_C}}:** It is the temperature of the air inside the engine nacelle, not of the air outside. It is warmer inside the nacelle.
- **{{ui housingtherm_in_hin}}, {{ui housingtherm_in_hout}}:** They describe how easily heat passes from the oil to the housing and from the housing to the air. Neither is known exactly. Try one low and one high value.

## Step by step

1. Press the button {{ui page_from_design}} and take the housing.
2. Enter the temperatures of the oil and the air for your aircraft.
3. Press the button {{ui page_compute}}.
4. Read the main result. It says how much of the allowance for the tilt is used.
5. Find the hottest and the coldest place in the first drawing.
6. Repeat the calculation for the coldest and the hottest air. Use the worse result.

{{shot advanced_housingtherm_page}}

## Reading the result

The main result is a percentage. Above one hundred, the teeth work at a larger slant than was assumed when they were sized. The load gathers at one end of the tooth.

| Check | What does it ask? | What to do if it is not satisfied |
| --- | --- | --- |
| {{ui housingtherm_check_tilt}} | Do the shafts stay parallel? | Give the hot seat more oil. |
| {{ui housingtherm_check_stress}} | Does the temperature difference strain the housing? | Smooth out sudden changes of thickness, make the wall thicker. |
| {{ui housingtherm_check_heat_balance}} | Is the heat going in equal to the heat going out? | Check the values of the heat transfer. |
| {{ui housingtherm_check_mesh_convergence}} | Is the mesh fine enough? | Reduce the value {{ui housingtherm_in_h_mm}}. |

A hot housing is not bad in itself. If it has the same temperature everywhere, it only grows and the shafts stay parallel. The real problem is that one place is hotter than another. So first reduce the difference, then think about the average.

The second drawing compares the detailed calculation with the simple relation. If the bars are close, the simple calculation is enough for your next tries.

### Formulas

{{panel advanced.housingtherm formulas}}

## Example

Let us take the housing of the example gearbox from the design. The temperature of the oil is {{value warm.in.Tin_C}}, and that of the air is {{value warm.in.Tair_C}}.

{{results advanced.housingtherm warm headline}}

{{results advanced.housingtherm warm checks}}

{{drawing advanced.housingtherm warm 1}}

The same aircraft also flies in very cold air. We set {{ui housingtherm_in_Tair_C}} to {{value cold.in.Tair_C}}:

{{results advanced.housingtherm cold headline}}

Compare the two percentages. When the air gets colder, the outside of the housing cools down, but the oil inside stays hot. The difference grows, so the tilt changes too. Write both cases in your report and decide by the worse one.

## Limits and common problems

{{panel advanced.housingtherm scope}}

| What do you see? | Reason | What to do |
| --- | --- | --- |
| It says that the heat of a seat is missing | The loss of that bearing did not come from the design. | Enter the heat. If the bearing gives no heat to the housing, enter zero. |
| The housing could not be divided into elements | A seat reaches beyond the outline, or two seats overlap. | Take the values again with the button {{ui page_from_design}}. |
| The tilt was not calculated | The box has no gear pair that joins two separate shafts. | Do nothing. Only read the temperatures and the stress. |
