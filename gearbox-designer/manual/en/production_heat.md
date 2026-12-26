# {{tool production.heat}}

## What it does

The surface of a tooth has to be hard and its inside tough. A hard surface does not wear, a tough inside does not break. Heating the part in a furnace with a special gas does this, and it is called heat treatment.

This page calculates how deep the hard layer has to be. This thickness is called the case depth. The app compares two methods:

- **Carburizing:** Carbon is put into the surface and the part is cooled fast. The layer is thick, but the tooth distorts a little and is ground afterwards.
- **Nitriding:** Nitrogen is put into the surface at a lower temperature. The layer stays thin, but the tooth keeps its shape.

## When to use it

Use it when the module and the contact pressure of the gear are settled. Do this calculation also before you write a depth on a drawing. It is also right for checking a depth the workshop proposes.

## Inputs

{{inputs production.heat}}

### Values from the design

The button {{ui page_from_design}} lists both gears of every pair in the design. As the contact pressure, the larger one of continuous torque and limit torque comes. If you have no design, take these values from the page {{tool calc.gearpair}} and type them yourself.

### Leaving the depth fields empty

If you leave the fields {{ui heat_in_dlo_mm}} and {{ui heat_in_dhi_mm}} empty, the app chooses suitable values. If you have a drawing, type its two limits. The app then checks the drawing.

## Step by step

1. Press the button {{ui page_from_design}} and choose a gear. Or type the values yourself.
2. Choose the method from the list {{ui heat_in_process}} (1).
3. Press the button {{ui page_compute}} (2).
4. Read the main result (3) and the summary sentence below it.
5. Write the depth after grinding on the drawing.
6. Give the workshop the depth out of the furnace. This value is larger, because grinding makes the layer thinner.

{{shot production_heat_page}}

## Reading the result

{{results production.heat}}

### What decides the depth?

The steel is stressed most a little below the surface and not at the surface. The hard layer has to go deeper than this place. {{ui heat_in_k_need}} is used for this.

The layer cannot be very thick either. The tip of the tooth is thin and gets hard from both sides. If the two layers meet in the middle, the tip gets as brittle as glass.

### If a check is not OK

| Check | What to do? |
| --- | --- |
| {{ui heat_check_depth_low}} | Make the lower limit of the depth larger or leave the field empty. |
| {{ui heat_check_depth_high}} | Make the upper limit of the depth smaller or leave the field empty. |
| {{ui heat_check_depth_load}} | Choose carburizing or lower the contact pressure with a larger gear. |
| {{ui heat_check_tip_through}} | Make the tip of the tooth thicker. For this, lower the tip diameter or the profile shift. |
| {{ui heat_check_surface_hardness}} | Choose a lower tempering temperature. Tempering means heating the hardened steel again a little to make it tough. |
| {{ui heat_check_core_hardness}} | Look for a steel with more alloy on the page {{tool production.materials}}. |

### Formulas

{{panel production.heat formulas}}

## Example

The drawing of a gear gives a case depth. Is this depth enough for the load of the tooth?

{{given drawing}}

{{results production.heat drawing headline}}

{{results production.heat drawing checks}}

The load needs a depth of at least {{value drawing.row.need}}. If the lower limit on the drawing is smaller, the soft steel under the hard layer is crushed. Pieces start to break out of the surface.

Now let us leave the two depth fields empty and give the choice to the app.

{{given open}}

{{results production.heat open headline}}

{{results production.heat open rows}}

For the drawing, the app proposes a range from {{value open.row.depth_lo}} to {{value open.row.depth_hi}}. The layer out of the furnace has to be between {{value open.row.before_lo}} and {{value open.row.before_hi}}. The difference goes in grinding.

## Limits and common problems

{{coverage production.heat}}

{{panel production.heat scope}}

### Common questions

- **Which method should I choose?** If the load is large, choose carburizing. If the part has thin walls or cannot be ground, try nitriding, because the part distorts less.
- **The furnace time is not the same as the workshop’s, why?** The calculation gives only the time in which the carbon spreads into the steel. The workshop finds the final value with a test piece.
- **Down to where is the depth of the layer measured?** In carburizing, to where the hardness has fallen to 550 HV. In nitriding, to where it is 50 HV above that of the core.
- **Does the depth on this page go into the production plan?** It does not. The plan finds its own depth from the material and the dimensions of the part. Compare the two values and look for the reason of the difference.
