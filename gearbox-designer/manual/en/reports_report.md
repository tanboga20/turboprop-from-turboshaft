# {{tool reports.report}}

## What it does

This page writes the whole calculation of the last design to a report. In the report the reader can follow from which formula and which input every number comes.

The report is written in two forms. The HTML form opens in a browser. The PDF form is for printing and sending. If you like, the page also saves the figures of the report as picture files.

## When to use it

Use it before you show the design to your teacher or put it into an assignment. It is also good for checking your own calculation, because the report gives the steps in the order of the calculation.

If you only want the result of a single calculation page, the button {{ui page_export_pdf}} on that page is enough.

## Inputs

This page has no numerical input. The report follows from the last calculation.

| Field or button | What does it do? |
| --- | --- |
| {{ui ui_out_folder}} | Shows the folder the files are written to. The report, script and Excel pages use the same folder. |
| {{ui ui_out_choose}} | Lets you choose this folder. |
| {{ui ui_out_report}} | Writes the report as HTML. |
| {{ui page_pdf}} | Writes the same report as PDF. |
| {{ui ui_out_figures}} | Writes the figures of the report as separate picture files. |

{{shot reports_report_page}}

## Step by step

1. Calculate the design on the page {{tool design.engine}}.
2. Choose the language of the report. The report is written in the language the app shows at that moment.
3. Choose the folder with the button {{ui ui_out_choose}} (1).
4. Press the button {{ui ui_out_report}} (2), or use the button {{ui page_pdf}} (3) for the PDF.
5. See in the message below where the file was written, and open it.

## Reading the result

The following is made in the folder you chose:

| File | What is in it? |
| --- | --- |
| `report/index.html` | The report. It opens in a browser. |
| `report/report.pdf` | The same report as PDF. |
| The folder `figures` | The 3D view, the breakdown of the mass, the safety factors and the comparison of the arrangements. |

Read the report in this order. First look at the summary: the arrangement, the ratio, the mass and the smallest safety factor. Then look at the inputs: the source of every input is given beside it. If an input was assumed by the app, the result rests on it. Last, find the calculation step of a result you doubt. Every step gives the formula, the numbers put into it and the source side by side.

In an English report the decimal sign is a point everywhere (as in 2.5). A comma separates the thousands (as in 1,703.5).

## Example

On the page {{tool design.engine}} choose the CT7-9 example in the list {{ui ui_example}} and calculate. Then write the report and open its summary. The mass is the same as the mass on the page {{tool design.result}}. If they differ, the report is left from an old calculation.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The buttons cannot be pressed | Nothing has been calculated yet, or the inputs have changed since the calculation. | Calculate again on the page {{tool design.engine}}. |
| The PDF cannot be written | Microsoft Edge makes the PDF file, and it has not answered. | Open the HTML report in a browser and save it as PDF from the print window. |
| The file cannot be written | The folder is closed for writing, or the old file is open in another program. | Close the file or choose another folder. |

- If you write to the same folder a second time, the new report takes the place of the old one. If you want to keep the old one, choose another folder.
- The report does not contain the results of the separate calculation pages. The page {{tool reports.package}} brings all of them together.
