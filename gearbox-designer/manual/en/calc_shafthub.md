# {{tool calc.shafthub}}

## What it does

It calculates whether the part that connects a gear, a coupling or a flange to the shaft carries the torque. You choose one of
three kinds of connection:

- **spline:** many teeth around the shaft and the hub share the load,
- **key:** a single piece of steel in a slot between shaft and hub carries the load,
- **press fit:** the hub sits tight on the shaft and friction at the surface carries the torque.

## When to use it

- After {{tool calc.shaft}} has given the diameter of the shaft. If the connection comes out longer or thicker than the
  shaft, go back to the shaft.
- To compare the three kinds for the same torque and see which one fits.
- Not for an interference fit that carries no torque, such as a bearing seat; use {{tool calc.fits}} for that.

## Inputs

{{inputs calc.shafthub}}

Fill in the section of the kind you chose only; the others do not enter the calculation.

### Values from the design

The list holds the places where the shafts of the design pass on their torque: the engine coupling, the sun gear, the hub of the
carrier and the gear on a shaft. The torque is that of the shaft at the limit load. The length is the length the two parts share.
The diameter and the bore of the shaft and the yield strength of its steel come from the design too.

The design does not choose the module of a spline. The app assumes the module, at most 2 mm, that gives at least 25 teeth, and
takes the most teeth that fit on the shaft. A gear sits on its shaft with a plain seat, and this fit carries no torque. The gear therefore comes with two choices: a key and a
spline. Compare the two.

### Which torque to enter

The connection must not slip at the largest torque even once. Write the largest short torque into the field
{{ui shafthub_in_T_Nm}}, not the continuous one.

### Choosing the kind

| Kind | Its good side | What to watch |
| --- | --- | --- |
| Spline | Carries the most torque in the shortest length, can be taken apart, allows axial movement | Expensive; its flanks wear if they run dry |
| Key | Simple and cheap | Its slot weakens the shaft; it sits on one side and unbalances a fast shaft |
| Press fit | Has no slot that weakens the shaft, centres the gear well | Hard to take apart; the torque it carries changes a lot with the tolerances |

This is why the sun and propeller connections of aircraft gearboxes are mostly splines. A spline also lets the sun find its
own place between the planets.

### Allowable surface pressure

The default of {{ui shafthub_in_pall_MPa}} is for torque in one direction with light shocks and a steel hub. Lower it as the
shocks get harder or the torque changes direction; the source text of the input gives the values of four cases. This choice
changes the result most.

## Step by step

1. Choose the kind in the list {{ui shafthub_in_joint}} and enter the torque.
2. For a spline choose the module and the tooth number from the shaft diameter: the major diameter of the external teeth is
   $D_{ee} = m (z_{s} + 1)$. If the shaft has a bore, enter it in the field {{ui shafthub_in_dis_mm}}.
3. For a key enter the shaft diameter and the length only; its section comes from the standard table.
4. For a press fit enter the fit diameter, the outside diameter of the hub, the length and the two tolerance classes.
5. Press {{ui page_compute}}.
6. The main result is the smallest ratio; next to it stands the check that sets the limit.

{{shot calc_shafthub_page}}

## Reading the result

{{results calc.shafthub}}

### Spline

Most of the time the flank pressure is the first limit. It is inversely proportional to the length, but a length far above
the shaft diameter does not help in reality: the load gathers in the teeth at the entry. If it is not enough, increase the
diameter, that is the tooth number; the lever arm grows too, so this works better.

### Key

The rounded ends of a form A key carry no load, so the load-carrying length is shorter than the key. The slot in the hub is
shallower than the one in the shaft, so the pressure is higher in the hub. If the ratio is far below 1, change the kind
instead of making the key longer.

### Press fit

Of the parts made to the same two tolerance classes some come out tight and some loose. The tool looks at both ends
separately:

- the loosest pair has to carry the torque, the slip check is made for it,
- the tightest pair must not crack the hub, the stress checks are made for it.

The assembly temperature is the heating the hub needs to slide onto the shaft easily. Do not bring a case-carburised gear
close to its tempering temperature, its hardness falls; if the temperature is high, think of cooling the shaft.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui shafthub_check_spline_pressure}} | Increase the length to the value of the warning, then the tooth number |
| {{ui shafthub_check_spline_shaft_shear}} | Increase the tooth number or reduce the bore of the shaft |
| {{ui shafthub_check_key_hub}} | Change to a spline or use a second key |
| {{ui shafthub_check_press_slip}} | Choose a tighter shaft class, increase the length |
| {{ui shafthub_check_press_hub_stress}} | Increase the outside diameter of the hub or reduce the interference |

### Formulas

{{panel calc.shafthub formulas}}

## Example

The intermediate shaft of the example gearbox has to transmit a peak torque of {{value spline.in.T_Nm}}. The chapter
{{tool calc.shaft}} settled its diameter. Let us try three connections for the same torque.

### Key

{{given key}}

{{results calc.shafthub key headline}}

{{results calc.shafthub key warnings}}

The pressure in the hub is {{value key.check.key_hub}}, the allowable value {{value key.limit.key_hub}}. A key long enough
would be more than three times as long as the shaft diameter. A key is not suitable for this job.

### Press fit

{{given press}}

{{results calc.shafthub press headline}}

{{results calc.shafthub press warnings}}

The loosest pair carries {{value press.check.press_slip}} only, the tightest {{value press.row.T_max}}. Two gears made to the
same drawing can differ this much. To assemble the hub it has to be heated to {{value press.row.T_joint}}; an ordinary
case-carburised steel loses its hardness at that temperature.

### Spline

{{given spline}}

{{results calc.shafthub spline headline}}

{{results calc.shafthub spline checks}}

The major diameter of the teeth is {{value spline.row.D_ee}}, the same as the shaft diameter. The flank pressure is
{{value spline.check.spline_pressure}}, below its limit. The spline gives the largest margin in the shortest length, so it is
the choice for this shaft.

## Limits and common problems

{{coverage calc.shafthub}}

{{panel calc.shafthub scope}}

### Common questions

- **The safety margin is 0, what does this mean?** The loosest press fit has clearance and friction never builds up. Choose a
  tighter shaft class.
- **Is the allowable pressure of a hardened spline not higher?** It may be. Enter a value whose source you know and write the
  source into your report.
- **What if a press fit turns fast?** The hub widens under its centrifugal force and the pressure falls. The tool calculates
  a fit at rest; on a fast shaft keep a separate reserve for this.
