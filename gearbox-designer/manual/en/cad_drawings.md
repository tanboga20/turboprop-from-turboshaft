# {{tool cad.drawings}}

## What it does

This page prepares the drawing of every part to be made. A page of a drawing is called a sheet. The sheet has the views, dimensions, tolerances and surface roughness of the part.

A tolerance is how far a dimension may be off. Roughness says how smooth the surface has to be. The app proposes both by rules, and you can change them.

You see the sheets here first. Then you have them drawn in CATIA or take them as a PDF.

## When to use it

Use it after you have selected the bearings and dealt with the warnings of the parts. The tolerances depend on the bearings and the fits. When a bearing changes, the sheet changes too.

The parts need not have been built in CATIA. A missing part is built by itself before its drawing is made.

## Inputs

The tab {{ui drawpage_tab_sheets}} has these:

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui drawpage_language}} | The texts of the sheet are in {{ui drawpage_turkish}} or {{ui drawpage_english}}. |
| {{ui drawpage_revision}} | The revision letter in the title block. If you change a sheet you have handed over, type the next letter. |
| {{ui drawpage_col_part_no}}, {{ui drawpage_col_name}} | The number of the sheet and the part it shows. |
| {{ui drawpage_col_paper}}, {{ui drawpage_col_scale}} | The size of the paper and the scale of the drawing. |
| {{ui drawpage_col_catia}} | Shows whether the sheet has been drawn in CATIA. |
| {{ui drawpage_pdf}} | Makes a PDF of the chosen sheet in its true size. CATIA is not needed. |
| {{ui drawpage_edit_sheet}} | Opens the sheet on the page {{tool cad.sketch}}. |

{{shot cad_drawings_page}}

The tab {{ui drawpage_tab_tolerances}} has these:

| Button or column | What does it do? |
| --- | --- |
| {{ui drawpage_col_kind}}, {{ui drawpage_col_surface}} | The kind of the tolerance and the surface it belongs to. |
| {{ui drawpage_col_value}} | The deviation allowed, the fit class or the roughness value. You can type in its cell to change it. |
| {{ui drawpage_col_datums}} | The letters that show from which surfaces the tolerance is measured. PD beside a letter in the drawing means the axis of the pitch circle of the spline. |
| {{ui drawpage_col_origin}} | Says whether the value comes from the rule or from you. |
| {{ui drawpage_col_remove}} | If you tick it, the tolerance leaves the sheet. |
| {{ui drawpage_col_source}}, {{ui drawpage_col_reason}} | Give the name, the source and the reason of the rule. |
| {{ui drawpage_reset_row}} | Deletes your change in the chosen row. |
| {{ui drawpage_reset_all}} | Deletes your changes on all sheets. |

The tab {{ui drawpage_tab_catia}} has these:

| Field or button | What does it do? |
| --- | --- |
| {{ui drawpage_scope_one}}, {{ui drawpage_scope_all}} | Choose how many sheets will be drawn. |
| {{ui cadpages_folder}} | The place where the files will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui drawpage_write}} | Adds the drawing scripts to the job folder. CATIA does not have to be open. |
| {{ui cadpages_run}} | Draws the sheets in the open CATIA. |
| {{ui cadpages_stop}} | Stops the job when the sheet being drawn is finished. |
| {{ui drawpage_compare}} | Reads sheets drawn outside the app and compares them. |

The other three tabs give information:

| Tab | What does it show? |
| --- | --- |
| {{ui cadpages_tab_warnings}} | What you have to look at on the sheets. |
| {{ui cadpages_tab_coverage}} | What the sheet has and what is missing from it. |
| {{ui cadpages_tab_guide}} | The short instructions for this page. |

## Step by step

### Look through the sheet

1. Choose a sheet from the table (1). Its picture appears beside it.
2. Go to the tab {{ui drawpage_tab_tolerances}}. If you click a row, its rule and reason are written below.
3. To change a value, type in its cell. Put a line between the datum letters, for example `A | B`.
4. To add a line or a text, press the button {{ui drawpage_edit_sheet}} (3).
5. If you do not want CATIA, make a PDF of the sheet with the button {{ui drawpage_pdf}} (2).

### Edit the sheet

{{ui drawpage_edit_sheet}} opens the sheet on the page {{tool cad.sketch}}. There you can change the tolerances and add lines, circles and texts. The views of the part and the title block are locked, because they come from the design.

When you have finished, press the button {{ui sketchpage_tool_to_sheet}} there. What you added goes to this page and to the drawing in CATIA too.

### Have it drawn in CATIA

1. Open CATIA V5 yourself and close its open windows.
2. Go to the tab {{ui drawpage_tab_catia}} and press the button {{ui cadpages_check}} (1).
3. Choose {{ui drawpage_scope_one}} (2) first. If the result is good, have the others drawn afterwards.
4. Press the button {{ui cadpages_run}} (3) and do not touch CATIA until the job is finished.
5. Look at the comparison of the sheet in the table.

{{shot cad_drawings_catia}}

A sheet takes about one minute. If its part has not been built, that is built first.

## Reading the result

When the drawing is finished, the app reads the drawing in CATIA. It compares the dimensions, texts and views with the sheet one by one. The value column shows the drawing in CATIA, the limit column shows the sheet.

If the column {{ui drawpage_col_catia}} says {{ui drawpage_state_changed}}, the sheet has changed since it was drawn. Have it drawn again. The earlier drawing is not deleted, it is kept inside the folder Resimler.

Know two things about the drawing in CATIA:

- The views are linked to the 3D model. The dimensions and texts are not linked. When the design changes, have the sheet drawn again.
- The tolerance frames consist of lines and texts. A double click on them does not open CATIA’s tolerance window. The reason is that CATIA V5 R19 does not open its own frames to scripts.

So change a tolerance on this page and not in CATIA. Corrections you make in CATIA do not come back to the app.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose the propeller shaft from the list and go to the tab {{ui drawpage_tab_tolerances}}. Find the fit class of a surface that carries a bearing and click its row. The rule and the reason of this class are written below.

Change a roughness value of the same shaft. The column {{ui drawpage_col_origin}} shows {{ui drawpage_origin_user}} in place of {{ui drawpage_origin_rule}}. The button {{ui drawpage_reset_row}} brings back the value of the rule.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| There is no assembly sheet | Some parts on the page {{tool cad.parts}} are not ticked. | Tick all parts there. |
| Some sheets cannot be drawn | The job folder does not build these parts. | Write the scripts again on the page {{tool cad.parts}}. |
| The revision is not accepted | The field takes at most three letters or digits. | Type a short letter, for example B. |
| A surface has no tolerance | There is no rule for this surface, and the app does not make up a value. | Decide the tolerance yourself and add it to the sheet. |

- Fits are written as a class, for example k6. The page {{tool calc.fits}} gives their deviations in micrometres.
- The DXF files CATIA writes can be very large. For a light DXF, use the page {{tool cad.export}}.
- The sheets are for a preliminary design. An engineer must check and approve each one before production.
