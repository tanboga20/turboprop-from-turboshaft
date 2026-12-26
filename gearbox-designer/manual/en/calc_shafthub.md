# {{tool calc.shafthub}}

## What it does

A gear, a coupling or a flange passes its torque to the shaft through a connection. This page calculates whether that connection carries the torque. There are three types:

- **Spline:** The shaft and the hub have many teeth around them. These teeth share the load.
- **Key:** A steel bar sits in a groove between the shaft and the hub. This one part carries the load.
- **Interference fit:** The shaft is a little thicker than the bore of the hub. Friction at the surface carries the torque.

## When to use it

- Use it once the page {{tool calc.shaft}} has given the diameter of the shaft. If the connection does not fit on the shaft, choose the diameter again.
- Use it to compare the three types for the same torque and to see which one fits.
- Do not use it for an interference fit that carries no torque. Calculate the fit of a rolling bearing on the page {{tool calc.fits}}.

## Inputs

{{inputs calc.shafthub}}

Fill in only the part of the type you chose. The other parts are not used in the calculation.

### Values from the design

The list shows the places where the shafts of the design pass on torque. These are the engine coupling, the sun, the hub of the carrier and the gear on the shaft. The torque is the torque of the shaft at the limit load. The length is the length over which the two parts touch. The diameter, the bore and the yield strength of the shaft also come from the design.

The design does not choose the module of the spline. The app assumes the module that gives at least 25 teeth and is at most 2 mm. It takes the largest number of teeth that fits on the shaft. The gear sits on a plain seat of the shaft, and this fit carries no torque. The gear is therefore in the list twice: with a key and with a spline. Compare the two.

### Which torque should you enter?

The connection must not slip at the largest torque, not even once. Write the largest short-time torque into the field {{ui shafthub_in_T_Nm}}, not the continuous one.

### Which type should you choose?

| Type | Its strong side | Its weak side |
| --- | --- | --- |
| Spline | It carries the largest torque over the shortest length. It can be taken apart and can slide along the axis. | It is expensive. Without oil its tooth flanks wear. |
| Key | It is simple and cheap. | Its groove weakens the shaft. It sits on one side, so it disturbs the balance of a fast shaft. |
| Interference fit | It has no groove that weakens the shaft. It centres the gear well on the shaft. | It is hard to take apart. The torque it carries changes a lot with the tolerances. |

This is why the sun and the propeller of aircraft gearboxes are mostly connected with a spline. A spline also lets the sun find its own place between the planets.

### Allowed surface pressure

The default value of the input {{ui shafthub_in_pall_MPa}} is for a steel hub. The torque has one direction and light shocks. If the shocks are hard or the torque changes direction, enter a smaller value. The “?” button of the input gives the values for four cases. This choice changes the result most.

## Step by step

1. Choose the type in the list {{ui shafthub_in_joint}} and enter the torque.
2. For a spline, choose the module and the tooth count to suit the diameter of the shaft. The tip diameter of the teeth on the shaft is $D_{ee} = m (z_{s} + 1)$. If the shaft is hollow, fill in the field {{ui shafthub_in_dis_mm}} too.
3. For a key, enter only the diameter of the shaft and the length of the key. The section of the key comes from the table of the standard.
4. For an interference fit, enter the diameter of the fit, the outer diameter of the hub, the length and the two tolerance classes.
5. Press {{ui page_compute}}.
6. Look at the main result. The strength margin is the smallest ratio, and the check that sets the limit is written beside it.

{{shot calc_shafthub_page}}

## Reading the result

{{results calc.shafthub}}

### Spline

The pressure on the tooth flanks sets the limit most of the time. If the length doubles, the pressure halves. But a length much larger than the shaft diameter does not really help. The load then gathers at the end where the torque enters. If the pressure is still high, increase the diameter and the tooth count. This helps more, because the lever of the force gets longer too.

### Key

The ends of a key of form A are round and carry no load. The loaded length is therefore shorter than the key. The groove in the hub is shallower than the one in the shaft. The pressure is therefore larger in the hub. If the strength margin is far below 1, do not make the key longer, choose another type.

### Interference fit

Parts made with the same two tolerance classes can fit tightly or loosely. The app looks at the two ends separately:

- The loosest pair must carry the torque without slipping. The slip check uses this pair.
- The tightest pair must not make the hub yield. The stress checks use this pair.

You have to heat the hub to put it on the shaft easily. The results table gives the temperature needed. Do not bring a case-hardened gear close to its tempering temperature, because it loses hardness. If the temperature is high, think about cooling the shaft.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui shafthub_check_spline_pressure}} | Increase the length up to the value of the warning. If this is not enough, increase the tooth count. |
| {{ui shafthub_check_spline_shaft_shear}} | Increase the tooth count or make the bore of the shaft smaller. |
| {{ui shafthub_check_key_hub}} | Choose a spline or add a second key. |
| {{ui shafthub_check_press_slip}} | Choose a tighter tolerance class for the shaft or increase the length. |
| {{ui shafthub_check_press_hub_stress}} | Increase the outer diameter of the hub or choose a less tight fit. |

### Formulas

{{panel calc.shafthub formulas}}

## Example

The intermediate shaft of the example gearbox must transmit up to {{value spline.in.T_Nm}} of torque. The chapter {{tool calc.shaft}} gave the diameter of the shaft. Let us try the same torque with three connections.

### Key

{{given key}}

{{results calc.shafthub key headline}}

{{results calc.shafthub key warnings}}

The pressure in the hub is {{value key.check.key_hub}}, but the allowed value is {{value key.limit.key_hub}}. A key that is enough would be longer than three times the shaft diameter. A key does not suit this job.

### Interference fit

{{given press}}

{{results calc.shafthub press headline}}

{{results calc.shafthub press warnings}}

The loosest pair carries only {{value press.check.press_slip}}, while the tightest pair carries {{value press.row.T_max}}. Two gears made from the same drawing can differ this much. To put the hub on, it must be heated to {{value press.row.T_joint}}. A common case-hardening steel loses its hardness at this temperature.

### Spline

{{given spline}}

{{results calc.shafthub spline headline}}

{{results calc.shafthub spline checks}}

The tip diameter of the teeth is {{value spline.row.D_ee}}, the same as the shaft diameter. The pressure on the tooth flanks is {{value spline.check.spline_pressure}} and stays below its limit. The spline gives the largest strength margin over the shortest length. We choose it for this shaft.

## Limits and common problems

{{coverage calc.shafthub}}

{{panel calc.shafthub scope}}

### Questions often asked

- **The strength margin is 0, what does this mean?** In the loosest interference fit a gap is left between the shaft and the bore. The surfaces do not press on each other and there is no friction. Choose a tighter tolerance class for the shaft.
- **Does a hardened spline not stand a higher pressure?** It can. Enter a value whose source you know, and write the source into your report.
- **What happens if an interference fit turns fast?** The centrifugal force widens the hub, and the pressure falls. The app calculates only a fit at rest. For a fast shaft leave an extra margin for this.
