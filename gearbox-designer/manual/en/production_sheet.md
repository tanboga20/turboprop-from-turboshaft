# {{tool production.sheet}}

## What it does

The production sheet is the document of a part that goes to the workshop. It has the picture of the part, its material, its steps and its inspection.

This page prepares the sheet of every part and writes it as a PDF.

## When to use it

Use it at the end of the production plan. Look through the route, the material, the manufacturability and the inspection first. The sheet has the latest state of those pages.

## Inputs

In the tab {{ui prodoutput_tab_preview}} the sheet of the chosen part is shown as it will be printed. The tab {{ui prodoutput_tab_write}} has these:

| Field or button | What does it do? |
| --- | --- |
| {{ui cadpages_folder}} | The place where the files will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui prodoutput_sheet_write}} | Writes a PDF for every ticked part. |
| {{ui prodoutput_sheet_book}} | Writes the whole plan to one Excel file. |
| {{ui cadpages_stop}} | Stops when the sheet being written is finished. The files already written stay. |
| {{ui prodoutput_sheet_all}}, {{ui prodoutput_sheet_none}} | Ticks all parts or removes the ticks. |
| {{ui prodoutput_sheet_col_take}} | You tick the parts whose sheet will be written in this column. |
| {{ui cadrun_col_part}} | Gives the name of the part. |
| {{ui prodoutput_sheet_col_result}} | Shows how the writing went. |

{{shot production_sheet_page}}

### The buttons all production pages share

These fields are the same on most production pages. The part you choose and the changes you make on one page go to the others too.

| Field, button or tab | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui prodpage_parts}} | The list of the parts. The details of the part you click open beside it. |
| {{ui prodpage_form_open}} | Opens a form for a part the design does not have. |
| {{ui prodpage_form_kind}}, {{ui prodpage_form_name}}, {{ui prodpage_form_qty}} | The kind, name and number of the part you add. |
| {{ui prodpage_size_z}}, {{ui prodpage_size_mn}} (mm), {{ui prodpage_size_b}} (mm), {{ui prodpage_size_bore}} (mm) | The sizes a gear needs. These fields change when you choose another kind. |
| {{ui prodpage_size_alpha_n}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_beta}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_x}}, {{ui prodpage_form_optional}} · {{ui prodpage_size_da}} (mm), {{ui prodpage_form_optional}} | When you leave them empty, the app takes a spur gear with the standard pressure angle. It calculates the tip diameter itself. |
| {{ui prodpage_form_add}}, {{ui ui_cancel}} | Adds the part to the list or closes the form. |
| {{ui prodpage_form_remove}} | Deletes a part you added by hand. The parts of the design are not deleted. |
| {{ui prodpage_reset}} | Deletes only your changes on this page. |
| {{ui prodpage_copy}} | Copies the table to the clipboard. You can paste it into Excel. |
| {{ui prodpage_excel}} | Writes the plan of all parts to one Excel file. |
| {{ui prodpage_pdf}} | Makes a PDF of the production sheet of the chosen part. |
| {{ui prodpage_tab_sources}} | Shows where the numbers of the plan come from. |
| {{ui prodpage_tab_coverage}} | Lists what the app does not calculate. |
| {{ui cadpages_tab_guide}} | Shows the short instructions for this page. |

## Step by step

1. Choose a part from the list (1) and read its sheet (2).
2. Look at the section {{ui prodsheet_watch}} at the start of the sheet. If there is a warning, deal with it on its page first.
3. Go to the tab {{ui prodoutput_tab_write}} and tick the parts.
4. Choose the folder and press the button {{ui prodoutput_sheet_write}}.
5. See in the result column that every sheet was written.

The app reads every file again after writing it. If a file is incomplete, the table says so.

## Reading the result

The sentence at the top of the page says whether the sheet is ready. If there is a warning, do not give the sheet to the workshop.

The empty boxes on the sheet are for the workshop. The person who does the job signs the step and writes the measured value. So it is clear who took each measurement.

> Caution: The sheet is the output of a preliminary design. A responsible engineer must approve it before a part is made.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose the propeller shaft and read the preview downwards. You see the picture first, then the material, the steps and the inspection.

Then press the button {{ui prodoutput_sheet_none}} in the tab {{ui prodoutput_tab_write}} and tick only this shaft. The button {{ui prodoutput_sheet_write}} writes a single PDF.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| A web page was written instead of a PDF | Microsoft Edge on the computer could not convert the file. | Open the web page in a browser and print it as a PDF there. |
| A sheet could not be written | A file with the same name is open in another program. | Close the file and write it again. |
| No file is written at all | The inputs of the design have changed. | Calculate the design again. |

- The picture on the sheet shows the main dimensions. Take the drawing with dimensions and tolerances from the page {{tool cad.drawings}}.
- The app does not approve any part for production.
