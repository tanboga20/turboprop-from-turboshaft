# {{tool calc.fits}}

## What it does

From the tolerances of two parts that go into each other it calculates the smallest and the largest clearance or interference
that is left between them. It turns tolerance letters (such as H7, g6, k5) into micrometres and then takes the running
temperature of the parts into account.

It has a mode of its own for bearings: it knows the tolerance band of the bearing ring, says whether the fit is right for the
load, and gives the class the manufacturers recommend.

## When to use it

- When the bearing has been chosen in {{tool calc.bearing}} and you settle the tolerances of the shaft and the housing seat.
- Before you write a fit into a drawing, to see what happens at both ends.
- With an aluminium or magnesium housing, to see whether the fit gets loose when it warms up.

For an interference fit that has to carry torque use {{tool calc.shafthub}}: it also calculates the pressure, the stress and
the torque transmitted.

## Inputs

{{inputs calc.fits}}

### What the letters say

A capital letter stands for the hole, a small letter for the shaft. The letter gives the place of the tolerance band relative
to the nominal size, the number its width; a small number means a narrow band and expensive machining. The letter H starts
exactly at the nominal size and goes up. With an H hole the letter of the shaft alone therefore decides the kind of fit:
letters such as g give clearance, k, m and n an undecided zone, p and beyond interference.

### On which ring the load turns

For a bearing this question decides the right fit. In a turning shaft under a load of fixed direction every point of the inner
ring passes under the load in turn: the inner ring sees a rotating load and has to sit tight. On the outer ring the load is
always at the same point: a small clearance does no harm there, and it also lets the shaft grow lengthwise as it warms up.

In a planet it is the other way round: the planet turns, the load is fixed relative to the carrier. There the outer ring sees
the rotating load.

### Temperature

Enter the real running temperatures. Only a different expansion of the two parts changes the fit. With two parts of the same
material at the same temperature the fit does not change.

### Values from the design

The list holds the inner ring of every main bearing on its shaft; the shaft class comes filled with the one the manufacturers
recommend. In a planetary stage with rollers the bore of the planet comes as a trial too: the design has no separate outer
ring there. The housing seat does not come, because the design holds no housing. For the outer ring enter the kind, the
diameter and the temperature of the housing yourself.

## Step by step

1. Choose the kind in the list {{ui fits_in_fits_mode}}: two classes, inner ring or outer ring.
2. Choose the diameter and the tolerance classes.
3. For two classes choose the kind of fit you want in running. For a bearing enter whether the load turns relative to the
   ring, the type of bearing and the load ratio.
4. Enter the temperature and the expansion coefficient of both parts.
5. Press {{ui page_compute}}.
6. Look at the two tolerance bands in the drawing and at the fit to the right of them. If the temperature changes the fit, the
   fit at 20 °C and the fit in running stand side by side.
7. For a bearing also look at the table of warnings: if your class differs from the one the manufacturers recommend, an
   information row gives the recommended class.

{{shot calc_fits_page}}

## Reading the result

{{results calc.fits}}

### The sign

Clearance is positive, interference negative. The main result is the loosest pair, the largest hole with the smallest shaft.
If it is positive, some of the pairs made will have clearance; if it is negative, all pairs are tight. The tightest pair
matters too: it decides the assembly force and how much the ring expands.

### What to look for in a bearing

- A ring under a rotating load has to be tight on average. A loose ring creeps slowly in its seat under the load, wears the
  shaft and makes chips.
- The clearance of a ring under a stationary load has to stay limited. A ring that is too loose sits at an angle and vibrates.
- Do not make the interference larger than needed: the inner ring expands, the internal clearance of the bearing closes and the
  bearing heats up.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui fits_check_fit_kind}} | Choose a shaft class that suits the deviation in the warning |
| {{ui fits_check_ring_tight}} | Choose the tighter class the page recommends |
| {{ui fits_check_ring_play}} | Choose a tighter housing class; in a light alloy housing put a steel sleeve into the seat |

### Formulas

{{panel calc.fits formulas}}

## Example

Let us seat the roller bearing chosen in the chapter {{tool calc.bearing}}. The load ratio is the load on the bearing divided
by the dynamic load rating of the catalogue: {{value inner.in.PC}}.

### The inner ring on the shaft

The shaft turns, the direction of the gear force is fixed. The inner ring sees a rotating load.

{{given inner}}

{{results calc.fits inner headline}}

{{results calc.fits inner checks}}

Even the loosest pair has interference. If a gear with an H7 bore went onto the same shaft, it would sit between
{{value inner.row.PHmin}} and {{value inner.row.PHmax}}, so some gears would stay loose. The band of a bearing bore goes
downwards, and that is why the same shaft is always tight in the bearing.

### The outer ring in an aluminium housing

The outer ring sees a stationary load. The housing is aluminium and warms up in running; the ring is steel.

{{given housing}}

{{results calc.fits housing headline}}

{{results calc.fits housing warnings}}

{{drawing calc.fits housing 1}}

At {{value inner.in.T_hole_C}} the loosest pair has a clearance of {{value housing.row.P20max}}; when it is warm this becomes
{{value housing.row.Pmax}}. Aluminium expands much more than steel and enlarges the clearance by {{value housing.row.dP}}. The
warning proposes a tighter class; but putting a bearing into such a tight seat is hard when it is cold.

### A seat with a steel sleeve

The usual solution in aircraft gearboxes is a steel sleeve fitted into the light alloy housing. The seat is now steel:
let us set the expansion coefficient of the outer part to {{value sleeve.in.alpha_hole}} and leave the other inputs as they are.

{{results calc.fits sleeve headline}}

The fit does not change with the temperature, and the clearance stays far below its limit. The interference fit of the sleeve in
the housing has to be calculated separately.

## Limits and common problems

{{coverage calc.fits}}

{{panel calc.fits scope}}

### Common questions

- **Is a k5 shaft an interference fit?** In an H7 hole it is undecided, in a bearing it is tight. The shaft class alone does not
  tell the fit.
- **I do not know the load ratio.** Leave the field empty; the tool uses the row for a normal load. If the bearing has been chosen,
  divide the load by the dynamic load rating of the catalogue.
- **The class I chose is not defined at this diameter.** ISO 286 does not give every letter at every diameter. Follow the warning
  and choose a neighbouring class.
