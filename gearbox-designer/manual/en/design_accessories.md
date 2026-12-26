# {{tool design.accessories}}

## What it does

An aircraft engine does not only turn the propeller. It also turns the oil pump, the generator, the hydraulic pump and the propeller governor. These are called accessories. On this page you decide which of them take their power from the gearbox.

This list is the input of the page {{tool design.agb}}. The gears there are found from the speeds and torques here.

## When to use it

- Use it before you calculate the accessory gearbox.
- Use it when the aircraft needs a larger generator or another pump.
- Use it to learn how much power the accessories take from the gearbox.

If the accessories of the engine turn from its own gearbox, you have nothing to do on this page. That box comes with the engine. Such rows are pale in the list and cannot be chosen.

## Inputs

The list opens with the published values of the engine. You can click a cell and change its value.

| Column | What do you enter? | Where do you find it? |
| --- | --- | --- |
| {{ui accessorypage_col_use}} | Tick it if this box is to drive it. | From the arrangement of the aircraft and the engine. |
| {{ui accessorypage_col_name}} | The name of the accessory. | |
| {{ui accessorypage_col_n_lo}}, {{ui accessorypage_col_n_hi}} | The speed range in which the accessory works. | The catalogue of the accessory. |
| {{ui accessorypage_col_T}} | The torque it needs in continuous operation. | The catalogue. If it gives the power, calculate the torque from it. |
| {{ui accessorypage_col_T_static}} | The largest torque its shaft can stand for a moment. | The catalogue or the standard of the pad. |
| {{ui accessorypage_col_pad}} | The standard name of the surface the accessory is bolted to. | The drawing of the connection in the catalogue. |
| {{ui accessorypage_col_side}} | Should the accessory sit at the front of the box or at the back? | The free space inside the nacelle. |
| {{ui accessorypage_col_D}}, {{ui accessorypage_col_L}} | The outer sizes of the accessory. | The drawing in the catalogue. |
| {{ui accessorypage_col_m}}, {{ui accessorypage_col_cg}} | Its mass and the distance of its centre of gravity from the pad. | The catalogue. |

If you do not know a value, leave the cell empty. The app then writes that it could not make that check. An invented value makes a wrong result look right.

**{{ui accessorypage_add_kind}}.** You choose the kind of a new accessory. The kind matters, because it tells the app the direction of rotation and the task.

**{{ui accessorypage_add_pad}}.** The new row is filled with the limit values of the pad you choose. If the accessory itself is not known yet, this is a good start. You then take the largest load the pad can carry.

## Step by step

1. Choose the engine on the page {{tool design.engine}} and calculate the design. Only then can the speed of accessories given by a speed ratio be found.
2. Open this page. The line at the top says how many accessories the box will drive and how many kilowatts they take.
3. Clear the box {{ui accessorypage_col_use}} for the accessories the gearbox is not to drive.
4. If an accessory is missing, choose its kind and its pad and press the button {{ui accessorypage_add}}. To take out a row you added by mistake, click it and press {{ui accessorypage_remove}}.
5. Click a row. Below the table you read which document its values come from.
6. Read every line of the part {{ui accessorypage_warnings}}. What to do stands beside it.
7. Go on to the page {{tool design.agb}} and calculate the box.

{{shot design_accessories_page}}

## Reading the result

The column {{ui accessorypage_col_origin}} says how reliable each row is:

| Entry | Meaning |
| --- | --- |
| {{ui accessorypage_origin_published}} | A document gives it for this engine. |
| {{ui accessorypage_origin_study}} | It was chosen for this example. Compare it with your own document. |
| {{ui accessorypage_origin_standard}} | It is not the value of the accessory but the largest value the pad can carry. |
| {{ui accessorypage_origin_calculated}} | The power of the pump was found in the lubrication calculation. |
| {{ui accessorypage_origin_user}} | You entered it. |
| {{ui accessorypage_origin_none}} | There is no value. The accessory does not join the gears. |

The total power of the accessories is small beside the power of the engine. What matters is not their torque but their speed. An accessory that turns very fast or very slowly needs an extra gear pair and makes the box heavier.

## Example

The engine of the example gearbox gives a take-off power of {{value study.in.P_TO_kW}}. Let us add a new hydraulic pump that the aircraft needs.

If you do not have the catalogue of the pump, choose its kind and a standard pad in the lists. The row is filled with the limit values of the pad, and its source says {{ui accessorypage_origin_standard}}. When the catalogue arrives, replace the torque and the speed range with the real values. Then calculate the box again. The real pump often needs less torque than the limit of the pad, and the box becomes lighter.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| It says that you have to choose an engine first | No engine has been chosen in the inputs yet. | Choose your engine on the page {{tool design.engine}} and come back here. |
| The list is empty | The accessories of this engine have not been published. | Add the rows yourself by choosing the kind and the pad. |
| An accessory did not join the gears | Its speed or its torque is not known. | Enter the values of the catalogue or choose a standard pad. |
| It says that a pad cannot carry the load | The torque, the mass or the overhang exceeds the limit of the pad. | Choose the larger pad named in the warning. |
| There is a warning for the starter | If propeller and compressor turn on separate shafts, the engine cannot be started from here. | Clear the box {{ui accessorypage_col_use}} of that row. |
| It says that values are left from another engine | You changed the engine, and the list stayed. | Press the button {{ui accessorypage_restore}}. |

- The button {{ui accessorypage_restore}} deletes all your changes.
- A pump with its own electric motor stays in the list but does not join the gears.
