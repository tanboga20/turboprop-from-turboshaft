# {{tool calc.shaft}}

## What it does

It checks a single section of a shaft and the behaviour of that shaft as a whole. It answers five questions:

- Does the bending stress, which alternates all the time in a turning shaft, break it by fatigue?
- Does it stay bent or break under the largest load?
- Is the running speed far enough from the critical speed at which the shaft starts to bend and vibrate?
- Does the shaft deflect so much under the gear that the mesh suffers?
- How large is the slope at the bearings?

## When to use it

- After the gear forces are known and before you choose the bearings and the connections. The shaft diameter decides both.
- To open a shaft of the design and change its bore, its material or the bearing span.
- To find the most dangerous section of a stepped shaft: enter each section on its own and take the smallest safety.

## Inputs

{{inputs calc.shaft}}

### Finding the loads of the section

You give the moments and forces for the strength; the tool does not derive them from a sketch of the shaft. For the middle
section of a shaft with one gear in the middle of two bearings:

- the torsional moment is the torque the shaft transmits,
- the bending moment follows from $M = F \cdot L/4$; $F$ is the resultant of the tangential and the radial force, $L$ the
  bearing span,
- the axial force is the axial force of the helical gear.

With an overhung propeller the bending moment comes from the weight of the propeller and from the gyroscopic moment, and its
largest value is at the outer bearing. Write the largest short values into the fields of the limit load.

### Alternating and steady stress

The direction of the gear force is fixed in space, but the shaft turns. A fibre of the section is pulled and then pressed in
every turn. Bending is therefore a fully alternating stress and does most of the fatigue. The torque stays constant, so
torsion enters the mean stress.

### Notch factors

A groove, a shoulder, a spline or a press fit raises the stress locally. {{ui shaft_in_Kf}} and {{ui shaft_in_Kfs}} stand
for this; the defaults are the values of the design and are not calculated for a certain fillet radius. For a plain section
set both to 1. For a shoulder with a tight fillet enter the value you read from a notch chart.

### Values from the design

The list holds the shafts of the design. The moments and forces of the section, the diameters, the bearing span and the
material come from the calculation trace, so the result gives the numbers of the trace. In a shaft that carries both a gear
and the propeller, or two gears, the disc mass that comes is not the mass of a part: it is an equivalent value that stands
for the two masses.

## Step by step

1. Choose the model in the list {{ui shaft_in_shaft_model}}: a gear between two bearings or an overhung propeller.
2. Enter the diameters and the bearing span. If the dangerous section is a bearing seat, use the diameter there.
3. Enter the mass of the gear or the propeller in the field {{ui shaft_in_md_kg}}; it acts on the critical speed only.
4. Enter the resultant force that pushes the gear in the field {{ui shaft_in_Fr_N}}; it acts on deflection and slope only.
5. Enter the continuous loads and the limit loads of the section.
6. Press {{ui page_compute}} and look at the deflection curve in the drawing.
7. When the strength passes, look at the deflection and the critical speed.

{{shot calc_shaft_page}}

## Reading the result

{{results calc.shaft}}

### The main result

The main result is the smallest of the three strength safeties, each relative to its own lower limit. Deflection and
critical speed are not part of this number. If the main result is large and there is still a finding, look at the table of
checks.

### How much the diameter does

The stress falls with the cube of the diameter, the deflection with its fourth power. A diameter one tenth larger lowers the
stress by about a quarter and the deflection by about a third. A bore is a cheap way to save mass: a bore of half the
diameter takes a quarter of the mass away and lowers the bending strength by only about six per cent.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui shaft_check_n_f}} | Increase the diameter or soften the notch. The warning gives the diameter that is about enough |
| {{ui shaft_check_n_y}} | Increase the diameter or the yield strength |
| {{ui shaft_check_critical}} | Bring the bearings closer, increase the diameter or reduce the mass carried |
| {{ui shaft_check_deflection}} | Bring the bearings closer; half the span lowers the deflection to one eighth |

### Formulas

{{panel calc.shaft formulas}}

## Example

Let us size the intermediate shaft of the example gearbox. The shaft carries the gear of the first stage in the middle of two
bearings and passes the power on to the sun of the second stage. Its torque is {{value thin.in.T_Nm}}, its speed
{{value thin.in.n_rpm}}. The transverse load is the resultant of the tangential and the radial force on the gear. The
relation above gives a bending moment of {{value thin.in.Malt_Nm}}. The limit loads are raised by the ratio of the peak
torque. The shaft is hollow so that oil can pass through it.

{{given thin}}

{{results calc.shaft thin headline}}

{{results calc.shaft thin warnings}}

The static safeties are sufficient ({{value thin.check.n_y}} and {{value thin.check.n_u}}), but the fatigue safety is
{{value thin.check.n_f}}, below its limit. A short overload does not bend this shaft, but millions of turns break it. In
turning shafts this is the usual case.

The diameter in the warning is enough for the strength. We still choose a larger one: a spline for the sun will be cut at
the end of the shaft, and the diameter of the bearing seat has to be in the catalogue. Let us set the outer diameter to
{{value seat50.in.do_mm}} and leave the other inputs as they are.

{{results calc.shaft seat50 headline}}

{{results calc.shaft seat50 checks}}

The fatigue safety becomes {{value seat50.check.n_f}}. The deflection under the gear is {{value seat50.check.deflection}},
its limit {{value seat50.limit.deflection}}. The critical speed is far above the running speed; for short and thick shafts
this is normal.

{{drawing calc.shaft seat50 1}}

## Limits and common problems

{{coverage calc.shaft}}

{{panel calc.shaft scope}}

### Common questions

- **The shaft is strong enough but there is a finding on deflection, does it matter?** Yes. A bent shaft makes the teeth
  mesh at an angle and the load gathers at one end of the tooth. The face load factor in the gear calculation exists for
  this.
- **How do I enter a shaft with two gears?** For the strength find the total moment of each section by hand and enter it.
  The deflection is calculated for a single load; enter the larger force and treat the result as a first value.
- **The critical speed of my propeller shaft is very high, can I rely on it?** The model takes the bearings and the housing
  as rigid. The real critical speed is lower; a large margin is good to see, but do not take it as proof.
