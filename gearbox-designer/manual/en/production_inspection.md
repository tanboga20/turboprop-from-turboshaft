# {{tool production.inspection}}

## What it does

Inspection means checking whether the finished part has the dimensions asked for. This page says what is measured on each part, how, and how often.

Every row has the value allowed and the reason for measuring. The order is the order of the production route.

## When to use it

Use it when the route and the material are settled. You also choose the accuracy class of the teeth on this page.

## Inputs

| Field | What does it do? |
| --- | --- |
| {{ui prodviews_insp_class}} | Chooses how accurately the teeth are made. A small number is more accurate. |
| {{ui prodviews_insp_group}} | Shows only the rows of one subject in the table. With {{ui prodviews_insp_all}} chosen, all are shown. |

With {{ui prodviews_insp_class_drawing}} chosen, the app uses the class on the drawing. An accurate class runs quietly and evenly but costs more.

These are the columns of the table in the tab {{ui prodviews_tab_plan}}:

| Column | What does it show? |
| --- | --- |
| {{ui prodviews_insp_col_what}} | What is measured or checked. |
| {{ui prodviews_insp_col_allowed}} | The range the measured value has to be in. |
| {{ui prodviews_insp_col_how}} | The method and how many parts are measured. |
| {{ui production_col_state}} | Whether the limit of the row is known. |
| {{ui prodviews_insp_col_why}} | Why this measurement is needed. |

{{shot production_inspection_page}}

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

1. Choose a part from the list. For the teeth, start with a gear.
2. Choose the accuracy class (1). If you are not sure, leave the first choice of the list.
3. Read the table (3) from top to bottom.
4. To look at one subject only, use the list {{ui prodviews_insp_group}} (2).
5. Save the plan with the button {{ui prodpage_excel}}.

## Reading the result

A row whose limit is known says {{ui production_state_planned}}. In a row that says {{ui production_state_not_evaluated}}, the app does not know a limit. The reason column says what is missing.

The table has rows of these kinds:

- The tooth measurements check the spacing and the shape of the teeth.
- Hardness and case depth show that the heat treatment was done correctly.
- The crack check has no number. No mark may be seen on the surface.
- The bore, the outer diameter and the run-out of every bearing that arrives are checked against the limits of class P5. This class says how accurate a bearing is.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose a gear and note the value allowed for one deviation of the teeth.

Then choose the class whose number is two higher in the list {{ui prodviews_insp_class}}. The limit of the same deviation becomes about twice as large. The teeth get cheaper but share the load less well. So the app warns you when a class is coarser than the one in the calculation of the design.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The tooth thickness was not evaluated | The design gives no tolerance to the tooth thickness. | Look at the backlash on the page {{tool calc.gearpair}} and set the limit with the quality department. |
| The accuracy class gives a warning | The class you chose is coarser than the one in the calculation. | Choose a class with a smaller number. |
| A tolerance you changed on a sheet is not here | This plan uses the values of the rules. | Read the change on the page {{tool cad.drawings}} and add it to the plan by hand. |

- The error of the measuring tool itself is not included. The quality department chooses the right tool.
- The plan is for a preliminary design and needs the approval of a quality engineer.
