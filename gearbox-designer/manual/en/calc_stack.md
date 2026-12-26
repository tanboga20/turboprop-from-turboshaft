# {{tool calc.stack}}

## What it does

No part can be made at exactly its size. When parts are placed side by side, their tolerances add up. This page calculates how much the clearance that is left in the end can change. If the clearance closes, the teeth jam. If it opens too much, the shaft moves along its axis.

The page has four chains of dimensions:

- **Backlash:** It follows from the tooth thickness, the centre distance, the run-out and the temperature.
- **Axial clearance:** It follows from the widths of the housing, the spacers and the bearings.
- **Shim:** It tells you which shim thicknesses are needed for the clearance you want.
- **Your own chain:** You write your own parts into a table.

## When to use it

- Use it before you write the tolerances of the gears and the housing. You see whether the parts still work with these tolerances.
- Use it when you want to loosen a tolerance and save cost. The share drawing shows which tolerance changes the result only a little.
- Use it to see whether the gearbox jams in the cold.

## Inputs

{{inputs calc.stack}}

The app uses only the section of the chain you chose. The tolerance values on the page are assumptions. Enter the values of your own gear accuracy grade and your own way of machining.

### Setting up your own chain

1. First draw the result. The result is the clearance or the distance between two surfaces.
2. Start at one surface and go from part to part until you reach the other one. Each dimension you pass is a row.
3. If the result grows when a dimension grows, write 1 as its factor. If the result gets smaller, write −1. A dimension that lies at an angle to the chain has a factor smaller than 1.
4. Write the upper and lower deviations with their signs.

### Which decision method?

| Method | What does it assume? | When to choose it? |
| --- | --- | --- |
| {{ui choice_stack_criterion_worst}} | All dimensions are at their worst limit at the same time. | Choose it if the result affects safety or if the chain has few parts. |
| {{ui choice_stack_criterion_rss}} | The dimensions are independent, and their deviations partly balance each other. | Choose it if the chain has many parts and they are made in series. |

The app also makes random trials. This method is called Monte Carlo. The app picks the dimensions at random thousands of times. Then it counts how many trials fall outside the range you want.

### Values from the design

The button {{ui page_from_design}} brings the backlash chain of every mesh. The tooth numbers, the module and the angles come from the design. The tolerances of the tooth thickness, the centre distance and the run-out are assumptions of the app. The text in the list says this too. In a planetary stage the carrier decides the centre distance, not the housing. This is why the thermal expansion is that of steel.

## Step by step

1. Choose the chain in the list {{ui stack_in_stack_template}}.
2. Enter the smallest and the largest result you want. For the backlash, the smallest value is the room left for the oil film and the heat.
3. Enter the dimensions and tolerances of the chain. The button {{ui page_from_design}} brings a mesh of the design.
4. Enter the temperature of the housing and of the gears. Try the working temperature and the coldest start separately.
5. Press {{ui page_compute}}.
6. In the first drawing, see where the results lie relative to the range you want. In the second drawing, find the dimension with the largest share.

{{shot calc_stack_page}}

## Reading the result

{{results calc.stack}}

### If the result is outside the range

There can be two different reasons:

- **The results lie close together, but in the wrong place.** Change the nominal dimension. If the backlash is too small, make the tooth a little thinner. If the axial clearance is too small, make the spacer shorter. A tighter tolerance does not help here.
- **The results spread wider than the range you want.** Tighten a tolerance or adjust with a shim during assembly. Start with the dimension that has the largest share. Tightening a tolerance with a small share only raises the cost.

The warning tells you which case it is and names the input to change.

### How large should the backlash be?

The backlash must not fall below zero at any temperature. Otherwise the teeth touch on both flanks at once, no oil film is left and the load grows fast. A very large backlash makes the teeth hit each other when the torque changes direction. This is why you enter both limits.

### Formulas

{{panel calc.stack formulas}}

## Example

Let us look at the backlash of the pair in the chapter {{tool calc.gearpair}}. At least {{value bench.in.lo_mm}} of clearance has to be left for the oil film. The housing is aluminium, the gears are steel. The tolerances of the tooth thickness and the run-out are the default values of the page.

### In the measuring room

{{given bench}}

{{results calc.stack bench headline}}

{{results calc.stack bench checks}}

At {{value bench.in.TH_C}} the clearance you want is there even in the worst case. The tooth thickness of the gear changes the result most, its share is {{value bench.row.share_Esn2}}. The share of the centre distance is {{value bench.row.share_a}}. If you want the clearance to change less, have the gear made more accurately, not the housing.

### In operation

Let the housing be at {{value warm.in.TH_C}} and the gears at {{value warm.in.TG_C}}.

{{results calc.stack warm headline}}

The gears are hotter than the housing, but the clearance still grows by {{value warm.row.thermal}}. Aluminium expands more than steel and moves the axes apart.

### A cold morning

Let the aircraft have spent the night outside, and let the gearbox have cooled down to {{value cold.in.TH_C}}.

{{results calc.stack cold headline}}

{{results calc.stack cold warnings}}

The aluminium housing shrinks much more than the steel gears, and the axes come closer. The clearance changes by {{value cold.row.thermal}}. In the worst case the clearance you want is no longer there. This is why the warning recommends a thinner tooth for the gear. Let us round the recommended value. Let the upper deviation be {{value thinner.in.Esns2_um}} instead of {{value bench.in.Esns2_um}}.

{{results calc.stack thinner checks}}

The checks now pass. The tooth becomes a little thinner, and this has a small effect on its strength. In a gearbox with a light alloy housing, the smallest clearance mostly appears at a cold start, not in the heat.

{{drawing calc.stack cold 1}}

### Shim

Let us set the axial clearance between the two bearings of the intermediate shaft with a shim. This shaft comes from the chapter {{tool calc.shaft}}. The lengths suit the distance between its bearings and the width of the bearing.

{{given shim}}

{{results calc.stack shim headline}}

The thinnest shim has to be {{value shim.row.shim_min}}, the thickest one {{value shim.row.shim_max}}. The person who assembles the gearbox measures the clearance and chooses the right shim. Without a shim we would have to make all length tolerances much tighter.

## Limits and common problems

{{coverage calc.stack}}

{{panel calc.stack scope}}

### Questions often asked

- **Can I trust the RSS result?** You can if the dimensions are independent of each other. When two parts are made on the same machine with the same setting, their deviations go the same way. The result is then closer to the worst case.
- **Why do the random trials give the same result in every calculation?** The random numbers always start from the same point. This lets you find the number in your report again.
- **How do I add tolerances of position and perpendicularity?** Give them a row of their own in your own chain. Describe their effect with the factor.
