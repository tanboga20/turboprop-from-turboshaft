# {{tool advanced.torsion}}

## What it does

The turbine of the engine, the gears and the propeller form a long line. The shafts and teeth of this line give way like springs. If something pushes the line regularly, it can twist back and forth.

If the rhythm of the push meets the rhythm of the line, the twisting becomes very large. This is called resonance, and it fatigues the shafts. This page finds the frequencies of the line itself and says whether they are far enough from the pushes. It also calculates what happens when the turbine stops suddenly.

## When to use it

- Use it after you have chosen the layout, the shafts and the propeller.
- Use it again when you change the number of blades, the speed of the propeller or the diameter of a shaft.
- Use it to see whether the propeller shaft survives a sudden stop of the engine.

This calculation is not the vibration of the housing. The frequencies of the housing are on the page {{tool advanced.housingfea}}. For a shaft that vibrates by bending, use the page {{tool calc.shaft}}.

## Inputs

{{inputs advanced.torsion}}

### Values from the design

The button {{ui page_from_design}} writes the whole line into two tables. The table {{ui torsion_in_rotors}} holds the parts that turn. The table {{ui torsion_in_links}} holds the shafts and gear meshes that join them.

The design does not know the inside of the engine. So the inertia of the turbine and the stiffness of the input line can arrive empty. Ask the maker of the engine for both. The list {{ui torsion_in_torsion_engine}} must then say {{ui choice_torsion_engine_own}}.

The inertia of the propeller is the largest of the line. The data sheet of the propeller gives it. Without this value no frequency can be found.

### Inertia and stiffness

Inertia is how hard it is to speed up a part. Stiffness is how hard it is to twist a shaft. A heavy and soft line swings slowly. A light and stiff line swings fast.

## Step by step

1. Press the button {{ui page_from_design}} and take the line.
2. Fill in the empty cells from the documents of the engine and the propeller.
3. Enter the speed range in which the engine works continuously.
4. Press the button {{ui page_compute}}.
5. Read the distance from resonance. Then look at the Campbell diagram.
6. Read the checks for the sudden stop and the sudden rise of the torque.
7. If a check is not satisfied, change the shaft named in the warning and calculate again.

{{shot advanced_torsion_page}}

## Reading the result

| Check | What does it ask? | What to do if it is not satisfied |
| --- | --- | --- |
| {{ui torsion_check_resonance}} | Does the line reach resonance in continuous operation? | Change the length or the diameter of the shaft named in the warning. |
| {{ui torsion_check_stop_torque}} | Is the propeller shaft damaged when the turbine jams? | Make the shaft thicker. If the stopping time is an assumption, ask the maker of the engine for the real one. |
| {{ui torsion_check_step_factor}} | How hard is the line loaded when the torque of the engine rises suddenly? | Ask for a slower rise of the torque. |

In the Campbell diagram the level lines are the frequencies of the line itself. The sloping lines are the pushes, which get faster with the speed. There is resonance at the speed where two lines cross. If they cross outside the grey band, the gearbox only passes that speed for a short time.

The number of blades is a strong tool. The propeller pushes the line each time a blade passes. When the number of blades changes, the frequency of this push changes too, and the resonance moves to another speed. If the propeller of the aircraft is not chosen yet, try this before you make a shaft thicker.

Remember one thing when you change a shaft. A thick shaft raises the frequency, a thin shaft lowers it. Check again on the page {{tool calc.shaft}} whether a thin shaft carries the torque.

### Formulas

{{panel advanced.torsion formulas}}

## Example

Let us take the line of the example gearbox from the design. The turbine turns at {{value line.in.n1_rpm}}, and the propeller has {{value line.in.blades}} blades.

{{results advanced.torsion line headline}}

{{results advanced.torsion line checks}}

{{drawing advanced.torsion line 1}}

Look inside the grey band of the diagram. If a level line passes through a coloured box, the line must not work at that speed for long.

The text below the main result names the nearest excitation. What you try next depends on it:

- If it comes from the propeller, raise the number of blades by one and calculate again. The frequencies of the line itself do not change, because the shafts are the same. Only the push of the propeller moves to another frequency.
- If it comes from the turbine, another number of blades does not help. Change the {{ui torsion_col_k}} of a shaft in the table {{ui torsion_in_links}} and calculate again. This time the frequencies of the line itself move.

After each attempt, look at whether the distance has grown.

## Limits and common problems

{{panel advanced.torsion scope}}

| What do you see? | Reason | What to do |
| --- | --- | --- |
| No frequency was found | The inertia of the propeller or the turbine is missing. | Fill in the empty cell of the table {{ui torsion_in_rotors}}. |
| It says that the line is not in one piece | A rotor is not joined to any link. | Add the missing link to the table {{ui torsion_in_links}}. |
| A check could not be evaluated | The speed range or the stopping time is empty. | Enter the value from the document of the engine or ask its maker. |
