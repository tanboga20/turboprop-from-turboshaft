# {{tool advanced.carrierfea}}

## What it does

The planet carrier holds the planets around it and gives the torque to the output shaft. Under torque it twists a little. The pins of the planets then tilt, and the teeth press on their partners at a slant.

A tooth that presses at a slant carries the load at one end only and fatigues there. This page calculates the tilt. It says whether the tilt exceeds the allowance kept for it when the teeth were sized.

## When to use it

- If your design has a planetary stage, use it after you have chosen the layout.
- Use it when you want to make the carrier lighter, to see what this does to the teeth.
- Use it before you write the helix correction of the teeth on the drawing.

A layout without a planetary stage does not need this page.

## Inputs

{{inputs advanced.carrierfea}}

### Values from the design

The button {{ui page_from_design}} lists the carrier of each planetary stage. The sizes of the posts arrive empty. The app then uses the largest post that fits between the planets.

### What is a post?

The carrier consists of two plates. The posts are the thick arms between the planets that join the two plates. Without posts, only the pins hold the plates together. A carrier without posts therefore twists much more.

## Step by step

1. Choose a planetary stage with the button {{ui page_from_design}}.
2. Press the button {{ui page_compute}}. The calculation can take about half a minute.
3. Read the sentence of the summary. It says how many times the average the load at one end of the tooth is.
4. If the check is not satisfied, enter the helix correction of the table in the field {{ui carrierfea_in_corr_um}} and calculate again.
5. If the correction comes out very large, take it back. Make the plates or the pin thicker and try again.
6. Carry the final values over to the drawings of the carrier and the planets.

{{shot advanced_carrierfea_page}}

## Reading the result

The table below shows the carrier of the example gearbox:

{{results advanced.carrierfea stage rows}}

Read the checks in this order:

1. {{ui carrierfea_check_post_fit}}: If it is not satisfied, you are looking at the result of a carrier without posts.
2. {{ui carrierfea_check_mesh_convergence}}: If it is not satisfied, the numbers are not final yet.
3. {{ui carrierfea_check_tilt_share}}: This is the real decision.

If the share of the carrier is just below the limit, do not call the design finished. The housing and the shafts tilt the teeth too, and production leaves small deviations. They all use the same allowance. The share of the housing is on the page {{tool advanced.housingfea}}.

### A correction or a thicker part?

| Way | Benefit | Price |
| --- | --- | --- |
| Helix correction | The mass does not grow. | It is exact for one load only. |
| Thicker plates | They help at every load. | The carrier becomes heavier and the box longer. |
| Thicker pin | The tilt falls clearly. | There is less room for the bearing inside the planet. |

If the gearbox works at the same torque most of the time, a correction is a good choice. If the torque changes a lot during the flight, a thicker part is safer.

### Formulas

{{panel advanced.carrierfea formulas}}

## Example

Let us take the planetary stage of the example gearbox. The torque of the carrier is {{value stage.in.T_Nm}}, and the number of planets is {{value stage.in.Np}}.

{{given stage}}

{{results advanced.carrierfea stage headline}}

{{results advanced.carrierfea stage checks}}

To see what the posts do, we enter zero in the field {{ui carrierfea_in_post_w_mm}}. The app now calculates the same carrier without posts:

{{results advanced.carrierfea noposts headline}}

Compare the two tilts. The posts take very little room but stop the plates from turning against each other. This is why you must check the room left for the posts when you add planets.

## Limits and common problems

{{panel advanced.carrierfea scope}}

| What do you see? | Reason | What to do |
| --- | --- | --- |
| It says that the hub runs into the pins | The shaft the carrier drives is wider than the inner edges of the pins. | Enter a value below the limit named in the warning in the field {{ui carrierfea_in_dB_mm}}. Write this in your report. |
| There is only the result of the beam model | The add-on of MATLAB that it needs is not on this computer. | This value is smaller than the real tilt. Look at the ready results on the page {{tool design.fea}} too. |
| It says that there is no room for a post | The planets are very close to each other. | Use fewer planets or make the gap between post and teeth smaller. |
| The calculation takes very long | A very small element size was entered. | Leave the field {{ui carrierfea_in_Hmax_mm}} empty. |
