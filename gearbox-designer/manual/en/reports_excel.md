# {{tool reports.excel}}

## What it does

This page collects all your results in one Excel file. The tables of the design are on separate sheets. Every calculation page you have computed also gets a sheet of its own in the file.

The file is written even if Excel is not installed on your computer.

## When to use it

Use it when you want to work with the numbers yourself. For example, you can put two designs side by side or draw your own diagram.

If you want to show how the calculation was done, {{tool reports.report}} suits better, because it gives the formulas as drawings.

## Inputs

This page has no numerical input.

| Field or button | What does it do? |
| --- | --- |
| {{ui ui_out_folder}} | Shows the folder the file is written to. The report and script pages use the same folder. |
| {{ui ui_out_choose}} | Lets you choose this folder. |
| {{ui export_wb_write}} | Writes the Excel file. |

{{shot reports_excel_page}}

The list under the button shows in advance what the file will hold.

## Step by step

1. Calculate the design on the page {{tool design.engine}}.
2. Open the calculation pages you want to see in the file and press {{ui page_compute}} on each. A calculation without a result does not go into the file.
3. Come back to this page and see that the list is complete.
4. Choose the folder with the button {{ui ui_out_choose}} (1).
5. Press the button {{ui export_wb_write}} (2). The place of the file written appears below.

## Reading the result

The name of the file is `gearbox_workbook.xlsx`. These are the sheets in it:

| Sheet | What is in it? |
| --- | --- |
| {{ui export_sheet_summary}} | A short summary of the design and the estimate of the installed mass. |
| {{ui export_sheet_inputs}} | Every input: its name, value, unit and source. |
| {{ui export_sheet_arch}} | The arrangements compared, their rank, masses and efficiencies. |
| {{ui export_sheet_stages}} | The sizes and checks of the gear stages. |
| {{ui export_sheet_shafts}} | The sizes and critical speeds of the shafts. |
| {{ui export_sheet_bearings}} | The load, speed and life at every bearing position. |
| {{ui export_sheet_mass}} | The mass part by part. |
| {{ui export_sheet_trace}} | All calculation steps: formula, result and source. |
| {{ui sensitivity_sheet}} | The effect of the inputs on mass and safety. It is there only if you have calculated on the page {{tool design.sensitivity}}. |
| {{ui statuspage_doc_title}} | The finished steps and those left for each part. It is the table of the page {{tool design.status}}. |
| {{ui tool_design_failure_title}} | How each part can fail and what the app has calculated against it. |

After these comes a sheet for every calculation page. There you find its inputs, its results and its checks.

The numbers in the cells are real numbers. You can calculate with them directly. A change you make in the file does not change the design in the app.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}}. Then open the page {{tool calc.shaft}} and press the buttons {{ui page_from_design}} and {{ui page_compute}}. When you write the Excel file, the sheet of the shaft calculation follows the sheets of the design. The total on the sheet {{ui export_sheet_mass}} must be {{value ct7.mass}}.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The file is not written because the results are old | An input has changed since the calculation. | Calculate again on the page {{tool design.engine}}. |
| The file cannot be written | The old file is open in Excel, or the folder is closed for writing. | Close the file in Excel or choose another folder. |
| A calculation is missing in the file | You have not pressed {{ui page_compute}} on that page yet. | Open the page, calculate and write the file again. |

- The new file takes the place of the old one in the same folder. If you want to keep the notes you made in Excel, first save the file under another name.
- There is no Excel formula in the file. If you change an input in Excel, the results do not change by themselves. Calculate in the app for a new result.
