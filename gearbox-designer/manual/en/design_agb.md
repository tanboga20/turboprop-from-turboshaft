# {{tool design.agb}}

## What it does

The generator, the hydraulic pump and the propeller governor turn at different speeds. A small box of its own is needed to drive them. This page designs that box from the start: its gears, its shafts, its bearings and its housing.

The box takes its power from a shaft of the reducer and is bolted to it. The mass of the box is added to that of the reducer. The reducer does not change unless you press the button {{ui agbpage_again}}.

## When to use it

- Use it after you have calculated the reducer and completed the list on the page {{tool design.accessories}}.
- Use it to see how much heavier the box becomes when the aircraft gets another accessory.
- Use it to keep the box inside a limit when there is little room under the engine nacelle.

If the accessories of the engine turn from its own gearbox, you do not need this page.

## Inputs

This page takes the result of the reducer and the list of accessories by itself. The choices at the top are optional.

**{{ui agbpage_takeoff}}.** Which shaft of the reducer drives the box. With {{ui agbpage_takeoff_auto}} the app tries every suitable shaft. If the aircraft has kept room at a certain shaft, choose that one.

**{{ui agbpage_rotation}}.** The direction in which the output shaft of the engine turns, seen from behind the engine. The type certificate of the engine gives it. Some accessories work in one direction only. The options:

- {{ui agbpage_rotation_cw}}
- {{ui agbpage_rotation_ccw}}
- {{ui agbpage_rotation_none}}

**{{ui agbpage_tunnel}}.** The radius of the front face of the engine. No part of the box enters this circle. You read it from the installation drawing of the engine.

**{{ui agbpage_radius}}.** How far the accessories may reach from the axis of the propeller. It comes from the inner size of the nacelle. A tight limit makes the box heavier.

**{{ui agbpage_longer}}.** The app tries more arrangements. Leave it empty for the first tries and tick it for the final design.

## Step by step

1. Calculate the design on the page {{tool design.engine}}.
2. Check the list and the warnings on the page {{tool design.accessories}}.
3. Make the choices you know on this page. Leave a field empty if you do not know its value.
4. Press the button {{ui agbpage_run}}. If the calculation takes too long, you can stop it with the button {{ui agbpage_cancel}}.
5. Read the line of the result at the top. If the box is not sufficient, the reason and what to do stand right below it.
6. Look at the pictures. One shows the box from the front, the other shows it cut open.
7. Look in the table {{ui agbpage_head_checks}} for a row that is not satisfied. Then read the part {{ui agbpage_head_warnings}} at the bottom.
8. If you wonder where a number comes from, click its step in the part {{ui agbpage_head_steps}}.
9. If the box takes up room beside the reducer, press {{ui agbpage_again}}. The app then searches for the reducer again and leaves room for the box. This search resets the walls of a housing you have already sized. The button {{ui ladder_compute}} then appears and opens the page that sizes the housing.
10. If you no longer want the box, press {{ui agbpage_remove}}.

{{shot design_agb_page}}

## Reading the result

The line of the result gives the mass of the box and the number of its gears and shafts. The sentences below it say how much room the box takes and whether it reaches beyond the reducer. The lightest box is not always chosen. A very tall box makes the nacelle larger. So the app may choose a box that is a little heavier but flatter, and it writes the difference.

Each of the tables below answers one question:

| Table | The question it answers |
| --- | --- |
| {{ui agbpage_head_checks}} | Does the box carry its load, a jammed accessory and the shocks of flight? |
| {{ui agbpage_head_accessories}} | At which speed does each accessory turn, and on which pad does it sit? |
| {{ui agbpage_head_gears}} | What size are the gears, and how large are their safety factors? |
| {{ui agbpage_head_shafts}} | What are the diameter, the fatigue safety and the bearing life of the shafts? |
| {{ui agbpage_head_tried}} | Why were the other shafts of the reducer not chosen? |
| {{ui agbpage_head_reducer}} | How much extra load does this box put on the reducer? |

Compare the columns {{ui agbpage_col_n_asked}} and {{ui agbpage_col_n}}. The second must stay inside the range of the first.

The column {{ui agbpage_col_neck}} shows the thin place that works like a fuse. If an accessory jams, the shaft breaks here and the gears are saved. So the neck must be neither too thick nor too thin.

## Example

The picture above shows the accessory gearbox of the example reducer. The engine gives {{value study.in.P_TO_kW}} at take-off. All the choices have their first values, so the app has chosen the shaft.

Look at the table {{ui agbpage_head_tried}}. It gives the mass of the box for each shaft. Choose the second lightest in the list {{ui agbpage_takeoff}} and calculate again.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The button {{ui agbpage_run}} is grey | The reducer has not been calculated, or its inputs have changed. | Calculate it again on the page {{tool design.engine}}. |
| It says that the result is outdated | You changed the reducer, the list or one of the choices. | Press the button {{ui agbpage_run}}. |
| No box was found | The limit of the radius is tight, or the speed of an accessory is extreme. | Raise the limit or tick the box {{ui agbpage_longer}}. |
| An accessory is in the list but not in the gears | Its speed or its torque is not known. | Enter its value on the page {{tool design.accessories}}. |
| There is a warning about the direction of rotation | The direction of the engine has not been chosen. | Look at the type certificate and choose it in the list {{ui agbpage_rotation}}. |

- The oil of this box is calculated separately. On the page {{tool calc.lube}}, press the button {{ui page_from_design}} and choose the accessory gearbox in the list.
- The app does not calculate the temperature of the parts of this box.
- The connection sizes of the accessories come from standard pads. Compare them with the drawing of the accessory you choose.
