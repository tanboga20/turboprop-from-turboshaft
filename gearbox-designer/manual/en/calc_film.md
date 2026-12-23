# {{tool calc.film}}

## What it does

It answers four questions:

- Does the contact get hot enough for the tooth surfaces to weld?
- Is the oil film thick enough to keep the teeth apart?
- Does this film prevent micropitting?
- Can the tooth break from below its hard layer?

Teeth that push each other also slide on each other. The sliding heats the place where they touch for an instant. If the oil
film breaks, the teeth weld for an instant and tear apart at once. This is called scuffing.

## When to use it

- After {{tool calc.gearpair}} has shown the strength of the teeth, once for each mesh.
- When you choose the module and the finish of a fast first stage.
- To find out whether tip relief is needed.

This page does not calculate the temperature of the tooth itself. Use {{tool calc.thermal}} for that. The two pages judge
scuffing by the same method.

## Inputs

{{inputs calc.film}}

### Tip relief

The tip of the tooth is made a few micrometres thinner. The load at the tip then starts from zero. Teeth slide most at the
tip, so this input changes the result most. If the teeth get relief, it must also stand on the drawing of the gear.

### Limit for the film ratio

The field {{ui film_in_lambda_min}} is empty at first, because there is no limit that everybody accepts. If you leave it
empty, the page writes the ratio and gives no verdict.

### Test class of the oil

The limit for micropitting depends on how well the oil did in a test. The app assumes the weakest class, because it knows
no published test result for aircraft oils. If you have the test result of your oil, change the field
{{ui film_in_mp_class}}.

### Hard layer

The case depth and the hardness values come from the design and are the same as on the drawing. Hardening makes the surface
of a tooth hard and leaves its core soft. Below a thin layer the load reaches the soft core and can damage it.

## Step by step

1. Choose a mesh from the list {{ui page_from_design}}. The sizes of the gear pair, its torque and the temperatures of the
   teeth and of the oil are filled in.
2. Check the roughness of the flanks, the tip relief and the type of oil.
3. Press {{ui page_compute}}. The main result is the temperature between the teeth.
4. Find the hottest place in the first drawing. In the middle, where the teeth do not slide, there is no sudden rise.
5. In the second drawing, see which change lowers the temperature most.
6. In the fifth drawing, see whether the load stays below what the steel can carry.
7. In the sixth drawing, see where the film is thinnest.
8. Repeat these steps for the other meshes.

## Reading the result

{{results calc.film headline}}

{{results calc.film checks}}

### Three results

The temperature between the teeth is the temperature of the tooth itself plus the sudden rise. The page compares it with
two limits.

| Result | When | What to do |
| --- | --- | --- |
| Passed | Even the worst case is below the lower limit of the oil | Nothing |
| Not certain | The best estimate passes, the worst case is above the lower limit | Make the change in the warning, or measure the temperature of the gears in a test |
| Not passed | The best estimate is above the mean scuffing temperature of the oil | Change the design |

The oil film does not break at the same temperature in every test. At the mean scuffing temperature half of the gears
scuff. At the lower limit one in ten does. The worst case also holds the uncertainty of the temperature of the tooth itself.

### Why the method can be trusted

The app makes the same calculation for gears whose fate is known. Most of them are test gears of NASA. Gears that scuffed
must come out above the limit, and gears that ran sound below it. The third drawing shows this.

{{drawing calc.film default 3}}

The index of the older method is in the table of results too, but it does not decide. It calls most of the gears that ran
sound dangerous.

### Micropitting and fracture below the hard layer

The methods of both calculations come from ISO documents. Both are for case-carburized external gears. So the nitrided
ring gear is not evaluated.

The limit for fracture is 0.8. In tests the teeth broke from this value on. This calculation is no proof for a certificate.

The calculation does not judge the thin zone nearest to the surface. The pitting calculation covers that zone.

### Formulas

{{panel calc.film formulas}}

## Example

The example is the gear pair of the article that describes this method. The pinion turns at {{value default.in.n1_rpm}}.

{{drawing calc.film default 1}}

It is {{value default.headline}} between the teeth. The result passes.

### Teeth without tip relief

Let us load the same gears like a fast first stage and leave the tips as they are.

{{given sharp}}

{{results calc.film sharp warnings}}

The warning says which change is enough and to what the temperature falls.

## Limits and common problems

{{coverage calc.film}}

{{panel calc.film scope}}

### Questions and answers

- **The film ratio is below 1. Is that bad?** Most aircraft gears run like this. The ratio grows as the surface gets
  smoother.
- **Where do I find the temperature of the tooth?** If you choose a design, the page takes it from {{tool calc.thermal}}.
  For your own gears, enter a measured value. Do not enter the inlet temperature of the oil, because the tooth is always hotter.
- **When is a gearbox oil needed?** If no other change is enough, the warning suggests the class DOD-PRF-85734. The engine
  cannot share this oil. The gearbox needs an oil circuit of its own.
- **Why does cooler oil come last?** The heat stays the same. The oil cooler of the aircraft gets larger and heavier.
