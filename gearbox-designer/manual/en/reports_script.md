# {{tool reports.script}}

## What it does

This page writes a file that calculates your design again in MATLAB. Such a file is called a script. MATLAB runs the lines of the script one after the other.

In the script every input is a line. The name, the unit and the source of the input are given beside it. In the end you get the numbers of the app.

## When to use it

- You want to use the calculation in your own MATLAB work.
- You want to try an input with many values. A loop in the script is enough.
- Somebody wants to repeat your result on their own computer.

You do not need a script to see the effect of a single input. The page {{tool design.sensitivity}} does this for you.

## Inputs

This page has no numerical input. The script takes the inputs of the last calculation.

| Field or button | What does it do? |
| --- | --- |
| {{ui ui_out_folder}} | Shows the folder the script is written to. The report and Excel pages use the same folder. |
| {{ui ui_out_choose}} | Lets you choose this folder. |
| {{ui ui_out_script}} | Writes the script. |

{{shot reports_script_page}}

## Step by step

1. Calculate the design on the page {{tool design.engine}}.
2. On this page choose the folder with the button {{ui ui_out_choose}} (1).
3. Press the button {{ui ui_out_script}} (2). The file `gearbox_design.m` is made in the folder.
4. If you installed the app in MATLAB, skip this step. If you downloaded the source code as a folder, open that folder in MATLAB.
5. Open the script in MATLAB and press the button Run.

The script calculates with the source code of the app. How to get the source code is explained in the chapter {{ref start_install}}.

## Reading the result

When the script has finished, the summary of the design appears in the command window of MATLAB. The same summary is in the report.

All results of the calculation are in the variable `res`. The inputs are in the variable `S`. To change an input, change the number in its line and run the script again.

In the script the decimal sign is a point, because MATLAB does not read a comma that way. Calculated values are written only as comments. Changing them does not change the result.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and write the script. Run the script in MATLAB without a change. The mass in the summary must be {{value ct7.mass}}. This shows you that the calculation in MATLAB is the same as in the app. Then change an input and see how the mass changes.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The button cannot be pressed | Nothing has been calculated yet, or the inputs have changed since the calculation. | Calculate again on the page {{tool design.engine}}. |
| MATLAB does not know the name `gbd_setup` | The folder of the app is not in the places MATLAB searches. | Open that folder in MATLAB, then run the script again. |

- The script calculates only the design. The separate calculations of the calculation pages are not in it.
- Its comments are in Turkish. This does not change when you use the app in English.
- The ready program writes the script but does not run it. MATLAB is needed to run it.
