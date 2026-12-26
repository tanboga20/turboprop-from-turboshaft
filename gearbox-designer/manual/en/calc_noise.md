# {{tool calc.noise}}

## What it does

This page estimates how much sound the gears make. It gives two results.

- **Noise index:** It serves to compare two designs. The design with the lower index is expected to be quieter.
- **Range of the sound power:** It is all the sound the gearbox gives off. A lower end and an upper end are given, not one number.

Why do gears make a sound? The teeth bend a little under load. The gear therefore does not turn quite evenly and lags slightly once at each tooth. This is called transmission error. The small vibration passes through the shafts and bearings into the housing. The housing vibrates and gives sound to the air.

## When to use it

- Use it when you want to know which of two designs will be quieter.
- Use it to choose the torque the tip relief is to fit.
- Use it to see how close you are to a limit for sound power, if you have one.

This page does not calculate the sound in the cabin. That sound also depends on the fuselage, its insulation and the engine mounts.

It does not show either whether the shafts whirl at their running speed. The critical speed is on the page {{tool calc.shaft}}. The page {{tool advanced.torsion}} looks at the joint vibration of the propeller, the shafts and the engine.

## Inputs

{{inputs calc.noise}}

### Tip relief

A bent tooth makes the next pair of teeth meet too early and knock. If a few micrometres are taken off the tooth tip, this knock is avoided. The teeth bend differently at each torque. A relief therefore fits one torque only.

| Choice | When does it fit? |
| --- | --- |
| {{ui choice_nz_relief_max}} | Choose it if you want no knock at the largest torque. In cruise the teeth bend less, and the relief is a little too large there. |
| {{ui choice_nz_relief_cruise}} | Choose it if the cruise is to be quiet. At the largest torque the relief is a little too small. |
| {{ui choice_nz_relief_none}} | Choose it to see what the relief gains. |
| {{ui choice_nz_relief_own}} | Choose it if you know the relief of the gear. Write the amount into the field {{ui noise_in_nz_Ca_um}}. |

### The table of the meshes

Each row is a pair of gears that drive each other. The button {{ui page_from_design}} fills in all the rows. If you set the count of a row to 0, that pair takes no part.

In a planetary stage the sun and the ring have rows of their own. In these rows the speed of the planet is given relative to the carrier. The column {{ui noise_col_z_c}} is filled in for these rows only. The app finds the phase of the planets from it. If the planets do not enter the teeth at the same moment, their sounds partly cancel each other.

## Step by step

1. Press the button {{ui page_from_design}}. The app brings the power, the torque in cruise and all the meshes.
2. In the list {{ui noise_in_nz_relief}} choose the torque the relief is to fit.
3. Press the button {{ui page_compute}}. The main result is the index in cruise.
4. In the table of results, look at the rows whose names begin with “Change”. Each row says how far a single change would move the index.
5. Try the change with the largest negative value in your design. Then come back to this page and calculate again.

{{shot calc_noise_page}}

### Comparing two designs

1. Calculate with the first design and write down its index.
2. Open the second design and press the button {{ui page_from_design}} on this page.
3. Enter the index you wrote down into the field {{ui noise_in_nz_ref_dB}}.
4. Press the button {{ui page_compute}}. The summary says which design is expected to be quieter.

Small differences say nothing. The fourth drawing shows which differences the app counts as equal.

## Reading the result

{{results calc.noise headline}}

{{results calc.noise checks}}

### What does decibel mean?

Decibels measure a sound against a reference value. A sound that is 10 dB lower seems about half as loud to the ear (UFC 3-450-01, Table A-3).

The zero of the index is test gear pair no. 1 of NASA. A positive value means more vibration than that pair. The index is not a sound level. Do not compare it with the number a sound level meter shows.

### Drawings

| Drawing | What does it show? |
| --- | --- |
| {{ui noise_fig_ways_title}} | It has the sound power given by each published method. A method whose field does not fit this gearbox takes no part in the range. |
| {{ui noise_fig_error_title}} | It is the lag of the loudest pair over one tooth. The flatter the curve, the quieter the pair. |
| {{ui noise_fig_torque_title}} | It shows how the index changes with the torque. The teeth are quietest at the lowest place of the curve. |
| {{ui noise_fig_nasa_title}} | It compares the index with the measurements of six pairs of test gears. |

### If a check is not met

| Check | What to do? |
| --- | --- |
| {{ui noise_check_eps}} | Raise the tooth counts of the pair or reduce the helix angle. |
| {{ui noise_check_contact}} | Let the relief fit the cruise torque. If you entered an amount of your own, reduce it. |
| {{ui noise_check_level}} | Choose a design with a lower index. Measure the sound once the housing is made. |

The last check appears only if the field {{ui noise_in_nz_limit_dB}} is filled in.

### Formulas

{{panel calc.noise formulas}}

## Example

Let the maximum continuous power of the T700 example be {{value default.in.nz_P_kW}}. The gearbox has one gear pair and one planetary stage. The relief fits the largest torque.

The index in cruise is {{value default.headline}}. The sound power is estimated between {{value default.row.L_lo}} and {{value default.row.L_hi}}. The range is wide because the methods give different values.

{{drawing calc.noise default 1}}

### Fitting the relief to the cruise

Now let the relief fit the cruise torque.

{{given cruise}}

{{drawing calc.noise cruise 3}}

The index in cruise becomes {{value cruise.headline}}, so it falls clearly. At the largest torque the index becomes {{value cruise.row.I_mc}} in place of {{value default.row.I_mc}}. This difference does not matter.

### Without a relief

{{given norelief}}

This time the index in cruise is {{value norelief.headline}}. This value is a little lower than that of the first calculation, but the app counts the two as equal. In this example a relief that fits the largest torque does not make the cruise quieter.

## Limits and common problems

{{coverage calc.noise}}

{{panel calc.noise scope}}

### Frequent questions

- **Why is no single sound power given?** The vibration of the housing sets the sound. In a preliminary design the final shape of the housing is not known.
- **Is the gearbox the loudest part of the aircraft?** This page cannot say so. It does not calculate the sound of the propeller and the engine.
- **Why did the app leave a mesh out of the sum?** That mesh is outside the field in which the helicopter method was tested. The index counts it all the same.
- **What is the easiest way to reduce the sound?** Look at the rows “Change” first. Lower speeds or more oblique teeth change the whole design. A relief changes only the grinding of the gear.
