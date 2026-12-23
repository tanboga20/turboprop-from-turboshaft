# {{tool calc.film}}

## What it does

It answers two questions. Does the contact get hot enough for the tooth surfaces to weld? Is the oil film thick enough to
keep the teeth apart?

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

## Step by step

1. Choose a mesh from the list {{ui page_from_design}}. The sizes of the gear pair, its torque and the oil temperature are
   filled in.
2. Check the roughness of the flanks and the tip relief.
3. Press {{ui page_compute}}. The main result is the scoring index.
4. Find the hottest place in the first drawing. In the middle, where the teeth do not slide, there is no rise.
5. In the second drawing, see which change lowers the index most.
6. Repeat these steps for the other meshes.

## Reading the result

{{results calc.film headline}}

{{results calc.film checks}}

### Classes of risk

| Scoring index | Risk | Scuffing in old aircraft gears |
| --- | --- | --- |
| up to 136 °C | low | at most 5 per cent |
| 136 to 170 °C | medium | between 5 and 30 per cent |
| above 170 °C | high | more than 30 per cent |

A medium risk passes the check, but the page writes a note. The teeth must be looked at after the first run.

### Why there are two methods

The index grows with the speed without end. Tests show that fast gears carry more again. So the page looks at a second
measure too and compares it with gears that scuffed in tests.

### Formulas

{{panel calc.film formulas}}

## Example

The example is the gear pair of the article that describes this method. The pinion turns at {{value default.in.n1_rpm}}.

{{drawing calc.film default 1}}

The index is {{value default.headline}}. The risk is low.

### Teeth without tip relief

Let us load the same gears like a fast first stage and leave the tips as they are.

{{given sharp}}

{{results calc.film sharp warnings}}

The warning says which change is enough and to what the index falls.

## Limits and common problems

{{coverage calc.film}}

{{panel calc.film scope}}

### Questions and answers

- **The film ratio is below 1. Is that bad?** Most aircraft gears run like this. The ratio grows as the surface gets
  smoother.
- **Why is the true temperature of the tooth not used?** The limits of the index were found with the mean temperature of the
  oil. With the temperature of the tooth the index cannot be compared with these limits.
- **Why does cooler oil come last?** The heat stays the same. The oil cooler of the aircraft gets larger and heavier.
