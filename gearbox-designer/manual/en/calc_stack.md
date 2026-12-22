# {{tool calc.stack}}

## What it does

It calculates how much a resulting dimension varies when the tolerances of several parts add up. Deviations that look small one
by one collect in a chain; in the end teeth can jam or a shaft can float lengthwise.

The tool has four chains:

- **backlash:** from tooth thickness, centre distance, runout and temperature,
- **axial clearance:** from the widths of the housing, the parts between and the bearings,
- **shim:** how many thicknesses of shim to keep ready for the clearance you want,
- **your own chain:** a table you fill with your own parts.

## When to use it

- Before you write the tolerances of the gears and the housing: to see whether they keep the function safe.
- When you want to loosen a tolerance and make it cheaper. The drawing of the shares shows which one does not matter.
- To check whether the gearbox jams in the cold.

## Inputs

{{inputs calc.stack}}

Only the section of the chain you chose is used. The tolerance values are assumptions and do not come from the design either. Enter
the values of your own gear accuracy class and way of machining.

### Building your own chain

1. Sketch the result: the gap or the distance between two surfaces.
2. Start at one surface and step from part to part until you reach the other. Every dimension you pass is a row.
3. If the result grows when the dimension grows, its coefficient is 1; if the result shrinks, it is −1. The coefficient of a
   dimension that lies at an angle to the chain is smaller than 1.
4. Write the upper and lower deviations with their signs.

### Which criterion

| Criterion | What it assumes | When |
| --- | --- | --- |
| {{ui choice_stack_criterion_worst}} | All parts are at their worst end at the same time | When safety depends on the result, with few parts |
| {{ui choice_stack_criterion_rss}} | The deviations are independent and partly cancel | In chains of many parts made in series |

Monte Carlo is a check between the two. It puts together thousands of random sets and counts how many fall outside the range you
want.

### Values from the design

The button {{ui page_from_design}} brings the backlash chain of every mesh. Teeth, module and angles are those of the design. The
tolerances of tooth thickness, centre distance and runout are assumptions of the app; the names in the list say so too. In a
planetary stage the carrier holds the centre distance, not the housing, so the expansion coefficient is that of steel.

## Step by step

1. Choose the chain in the list {{ui stack_in_stack_template}}.
2. Enter the smallest and the largest result you want. For backlash the smallest value is the room left for the oil film and for
   warming up.
3. Enter the dimensions and tolerances of the chain. The button {{ui page_from_design}} brings a mesh of the design.
4. Enter the temperature of the housing and of the gears. Try the running temperature and the coldest start separately.
5. Press {{ui page_compute}}.
6. In the first drawing look at the place of the spread relative to the range you want, in the second at the largest share.

{{shot calc_stack_page}}

## Reading the result

{{results calc.stack}}

### Wrong place or wrong width

A result outside the range can have two separate causes:

- **The spread is narrow but in the wrong place:** move the nominal value. With too little backlash make the tooth a little thinner,
  with too little axial clearance make the part between shorter. A tighter tolerance does not help here.
- **The spread is wider than the range:** make a tolerance tighter or adjust at assembly. Start with the largest share; tightening
  a tolerance with a small share only adds cost.

The warning tells the two cases apart and names the input to change.

### How much backlash

Below zero is not acceptable at any temperature: the teeth touch on both flanks, no oil film is left and the load grows fast. Too
much backlash hits when the torque changes direction. Enter both limits.

### Formulas

{{panel calc.stack formulas}}

## Example

Let us look at the backlash of the pair in the chapter {{tool calc.gearpair}}. For the oil film we want at least
{{value bench.in.lo_mm}} of backlash to remain. The housing is aluminium, the gears are steel. The tolerances of tooth thickness and
runout are the default values of the page.

### In the measuring room

{{given bench}}

{{results calc.stack bench headline}}

{{results calc.stack bench checks}}

At {{value bench.in.TH_C}} even the worst pair has the backlash we want. The largest share of the spread,
{{value bench.row.share_Esn2}}, belongs to the tooth thickness of the gear; the share of the centre distance is
{{value bench.row.share_a}}. Whoever wants a narrower backlash should have the gear made more accurately, not the housing.

### In running

Let the housing be at {{value warm.in.TH_C}} and the gears at {{value warm.in.TG_C}}.

{{results calc.stack warm headline}}

The gears are hotter than the housing, yet the backlash grows by {{value warm.row.thermal}}. Aluminium expands more and moves the
axes apart.

### A cold morning

Let the gearbox have cooled down to {{value cold.in.TH_C}} in an aircraft that stood outside all night.

{{results calc.stack cold headline}}

{{results calc.stack cold warnings}}

The aluminium housing shrinks much more than the steel gears, the axes come closer and the backlash changes by
{{value cold.row.thermal}}. The worst pair no longer gives the backlash we want. The warning sees that the place is wrong and
proposes a thinner tooth on the gear. Let us round the value and set the
upper deviation to {{value thinner.in.Esns2_um}} instead of {{value bench.in.Esns2_um}}.

{{results calc.stack thinner checks}}

The condition is met. The tooth gets a little thinner; this has little effect on the strength. In a gearbox with a light alloy
housing the least backlash is mostly decided by the cold start, not by hot running.

{{drawing calc.stack cold 1}}

### The shim

Let us set the axial clearance between the two bearings of the intermediate shaft in the chapter {{tool calc.shaft}} with a shim. The
lengths suit the bearing span of that shaft and the width of the bearing.

{{given shim}}

{{results calc.stack shim headline}}

The thinnest shim has to be {{value shim.row.shim_min}}, the thickest {{value shim.row.shim_max}}. The fitter measures the clearance
and takes the right shim from the set. Without this set all length tolerances would have to be much tighter.

## Limits and common problems

{{coverage calc.stack}}

{{panel calc.stack scope}}

### Common questions

- **Is RSS safe?** Only if the dimensions are independent of each other. Two parts made on the same machine with the same setting
  drift the same way; then expect a result closer to the worst case.
- **Why is the Monte Carlo result the same every time I press?** The random numbers start from a fixed value. This way the number in
  your report can be reproduced.
- **How do I add tolerances of position and perpendicularity?** As a row of their own in your own chain, with the coefficient that
  describes their effect.
