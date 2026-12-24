# {{tool advanced.toothfea}}

## What it does

A tooth breaks at its root. When the app sizes the teeth, it finds the stress there with the formula of a standard. This page calculates the same stress again with a finite element analysis and compares the two results.

This shows how accurate the formula is for your tooth. The formula was made for the usual shapes of teeth. For a tooth of an unusual shape it can be wrong.

## When to use it

- Use it when the safety factor of the tooth root comes out close to its limit.
- Use it when you have chosen a profile shift, a large pressure angle or a special cutter.
- Use it when you want to show in your report that the teeth were tested with a second method.

This page does not give the safety factor of the tooth. You find it on the page {{tool calc.gearpair}} or on the page {{tool design.trace}}.

## Inputs

{{inputs advanced.toothfea}}

### Values from the design

The button {{ui page_from_design}} lists the external gears of the design one by one. The ring gear is not in the list, because the page only calculates external teeth. When you choose one, the numbers of teeth, the sizes and the torque arrive.

### The most important input

{{ui toothfea_in_rhofP}} is the value that changes the result most. Stress concentrates at a sharp corner. Take this value from the drawing of the maker of the cutter. If the cutter is not known yet, keep the standard value and say so in your report.

## Step by step

1. Choose a gear with the button {{ui page_from_design}}. Start with the pinion, because its teeth are thinner.
2. If the sizes of the cutter are known, enter them.
3. Press the button {{ui page_compute}}. The mesh is refined three times, so the calculation takes a few seconds.
4. Read the difference at the top. Then look at the drawing {{ui toothfea_fig_convergence}}.
5. Find the place of the largest stress in the drawing {{ui toothfea_fig_map}}.
6. Do the same for the other gears.

{{shot advanced_toothfea_page}}

## Reading the result

{{results advanced.toothfea}}

Look at the second check first: {{ui toothfea_chk_mesh_convergence}}. Until it passes, the difference means nothing. If the mesh is not fine enough, the number describes the size of the elements and not the tooth.

Then look at the sign of the difference:

| Difference | Meaning | What to do |
| --- | --- | --- |
| Negative and small | The formula gives a slightly larger stress. | Change nothing. The formula is on the safe side. |
| Negative and large | The formula is too careful. | The design is safe. Do not rely on this to make it lighter, look for test data first. |
| Positive and small | The analysis gives a slightly larger stress. | If the safety factor is close to its limit, make the tooth a little larger. |
| Positive and large | The formula is wrong for this tooth. | Calculate the safety factor again with the factor given in the warning. |

The row {{ui toothfea_r_convergence}} must stay small as well. Both methods use the same force. So the comparison does not show that the load is right.

### Formulas

{{panel advanced.toothfea formulas}}

## Example

Let us take the pinion of the first stage from the design. The torque of the gear is {{value pinion.in.T1_Nm}}, and its module is {{value pinion.in.mn_mm}}.

{{given pinion}}

{{results advanced.toothfea pinion}}

Now let us make the tip of the cutter sharper. We enter {{ui toothfea_in_rhofP}} as {{value sharp.in.rhofP}} and keep the other values.

{{results advanced.toothfea sharp headline}}

The stress of the formula was {{value pinion.row.sF0_iso}} and is now {{value sharp.row.sF0_iso}}. Only the tip of the cutter changed, not the load of the tooth. This is why the fillet of the tooth root must be on the drawing. If the workshop uses another cutter, the tooth is not as strong as calculated.

## Limits and common problems

{{panel advanced.toothfea scope}}

| What do you see? | Reason | What to do |
| --- | --- | --- |
| There is only the formula and no result of the analysis | The add-on of MATLAB that it needs is not on this computer. | Look at the ready results on the page {{tool design.fea}} or install the add-on. |
| The tooth could not be modelled | The tip of the tooth is too sharp, or the force acts too close to the root. | Change the value named in the warning. |
| It says that the rim is thin | The body of the gear does not support the teeth enough. | Make the bore smaller or use the factor given in the warning. |
