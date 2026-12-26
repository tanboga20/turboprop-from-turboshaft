# {{tool calc.shaft}}

## What it does

This page calculates the strength of a single section of a shaft. It also finds how much the whole shaft bends, and its critical speed. It answers these five questions:

- The bending stress changes direction all the time as the shaft turns. Does this break the shaft by fatigue?
- Does the shaft bend permanently or break under the largest load?
- Is the operating speed far enough from the critical speed? At the critical speed the shaft vibrates and bends more and more.
- Does the shaft bend so much under the gear that it disturbs the mesh? This bending is called deflection.
- How large is the slope of the shaft at the bearings?

## When to use it

- Use it once the tooth forces are known. Choose the bearing and the hub connection later, because both depend on the diameter of the shaft.
- Use it to change the diameter, the material or the bearing distance of a shaft of the design and see the result.
- Use it to find the weakest section of a stepped shaft. Calculate each section on its own and take the smallest safety factor.

## Inputs

{{inputs calc.shaft}}

### How do you find the loads of the section?

The torque, the bending moment and the axial force of the section are inputs. The app does not calculate them from the layout of the shaft. Let a shaft carry one gear in the middle of two bearings. The loads of the section in the middle are found like this:

- The torque is the torque the shaft transmits.
- The bending moment is $M = F \cdot L/4$. $F$ is the resultant of the tangential and the radial force, $L$ is the distance between the bearings.
- The axial force is the axial force of the helical gear.

The propeller stands outside the last bearing. The bending moment there comes from the weight of the propeller and from its gyroscopic moment. The moment is largest at the bearing closest to the propeller. Write the largest short-time values into the fields of the limit load.

### Alternating and steady stress

The direction of the tooth force does not change, but the shaft turns. A point on the surface of the shaft is therefore pulled once and pressed once in every turn. The bending stress changes all the time in this way, and it causes most of the fatigue. The torque stays the same, so its stress is steady.

### Notch factors

A groove, a shoulder, a spline and an interference fit raise the stress at their place. The inputs {{ui shaft_in_Kf}} and {{ui shaft_in_Kfs}} stand for this rise. The default values are those of the design, they are not calculated for a certain fillet. For a plain section set both to 1. For a shoulder with a small fillet, read the value from a notch chart.

### Values from the design

The list holds the shafts of the design. The loads, the diameters, the bearing distance and the material are the values of the page {{tool design.trace}}. The results are therefore the same as on that page. Some shafts carry two parts, for example a gear and the propeller. The disc mass is then not the mass of a real part. It is an equivalent mass that stands for the two masses.

## Step by step

1. Choose the place of the gear or the propeller in the list {{ui shaft_in_shaft_model}}. The disc can be between two bearings or outside the last bearing.
2. Enter the diameters and the distance between the bearings. If the weakest section is the seat of a bearing, use the diameter there.
3. Enter the mass of the gear or the propeller in the field {{ui shaft_in_md_kg}}. This value changes only the critical speed.
4. Enter the resultant force that pushes the gear in the field {{ui shaft_in_Fr_N}}. This value changes only the deflection and the slope.
5. Enter the continuous loads and the limit loads of the section.
6. Press {{ui page_compute}} and look at the deflection curve in the drawing.
7. If the strength is enough, look at the deflection and the critical speed.

{{shot calc_shaft_page}}

## Reading the result

{{results calc.shaft}}

### The strength margin

The main result is the strength margin. The three safety factors are divided by their smallest allowed values. The strength margin is the smallest of these. The deflection and the critical speed are not part of this number. If the margin is large but a check fails, look at the table of checks.

### How much does the diameter help?

The stress falls with the cube of the diameter, the deflection with its fourth power. If the diameter grows by one tenth, the stress falls by about a quarter and the deflection by about a third. A bore also saves mass cheaply. If the bore is half the outer diameter, the mass falls by a quarter. The bending strength falls by only about six per cent.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui shaft_check_n_f}} | Increase the diameter or make the notch smoother. The warning gives a diameter that is about enough. |
| {{ui shaft_check_n_y}} | Increase the diameter or choose a steel with a higher yield strength. |
| {{ui shaft_check_critical}} | Move the bearings closer, increase the diameter or reduce the mass of the disc. |
| {{ui shaft_check_deflection}} | Move the bearings closer. If the distance between them halves, the deflection falls to one eighth. |

### Formulas

{{panel calc.shaft formulas}}

## Example

Let us size the intermediate shaft of the example gearbox. The shaft carries the gear of the first stage in the middle of two bearings. It passes the power to the sun of the second stage. Let its torque be {{value thin.in.T_Nm}} and its speed {{value thin.in.n_rpm}}.

The transverse load is the resultant of the tangential and the radial force on the gear. The relation above gives the bending moment, and it is {{value thin.in.Malt_Nm}}. The limit loads are raised with the short-time torque factor. Oil flows through the shaft, so the shaft is hollow.

{{given thin}}

{{results calc.shaft thin headline}}

{{results calc.shaft thin warnings}}

At the limit load two safety factors are enough: {{value thin.check.n_y}} and {{value thin.check.n_u}}. The fatigue safety factor, however, is below its limit: {{value thin.check.n_f}}. A short large load does not bend this shaft, but millions of turns break it. This is common for rotating shafts.

The diameter in the warning is enough for the strength. Let us still choose a larger one. The end of the shaft gets a spline that holds the sun. The seat of the bearing must also be a diameter of the catalogue. Let the outer diameter be {{value seat50.in.do_mm}} and keep the other inputs.

{{results calc.shaft seat50 headline}}

{{results calc.shaft seat50 checks}}

The fatigue safety factor becomes {{value seat50.check.n_f}}. The deflection under the gear is {{value seat50.check.deflection}}, and its limit is {{value seat50.limit.deflection}}. The critical speed is far above the operating speed. This is expected for short and thick shafts.

{{drawing calc.shaft seat50 1}}

## Limits and common problems

{{coverage calc.shaft}}

{{panel calc.shaft scope}}

### Questions often asked

- **The strength is enough but the deflection is above its limit, does this matter?** Yes, it matters. When the shaft bends, the teeth no longer touch in parallel and the load gathers at one end of the tooth. The factor $K_{H\beta}$ of the gear calculation stands for this effect.
- **How do I enter a shaft with two gears?** For the strength, find the total moment of each section by hand and enter it. The deflection is calculated with a single load. Enter the larger force and treat the result as a first value.
- **The critical speed of the propeller shaft is very high, can I trust this value?** The app treats the bearings and the housing as fully rigid. The real critical speed is therefore lower. A large distance is good, but it is no proof on its own.
