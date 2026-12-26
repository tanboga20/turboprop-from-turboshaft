# {{tool production.dfm}}

## What it does

A part can be strong enough in the calculation and still not be possible on a machine. This page compares the dimensions of every part with the dimensions machines can make. This check is called DFM for short.

A deep and narrow hole, for example, is not easy to drill. A very thin wall shakes while it is machined.

## When to use it

Use it after the page {{tool production.route}}. Look again when you change the dimensions of the parts.

This page also gathers the warnings of all production pages. Come back here last, before you finish the production plan.

## Inputs

You enter no numbers on this page. The tab {{ui prodviews_tab_checks}} changes with the row you choose in the list:

- If {{ui prodpage_all}} is chosen, you see the warnings of all parts as cards.
- If a part is chosen, each check of that part stands in a row.

{{shot production_dfm_page}}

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

1. Choose the row {{ui prodpage_all}} in the list (1).
2. If there is a warning, click its card (2). The app opens the part and the page where you can correct it.
3. When the warnings are dealt with, choose a single part from the list.
4. Read the table and see how close the checks are to their limit.

## Reading the result

| Column | What does it show? |
| --- | --- |
| {{ui production_col_check}} | What is checked. |
| {{ui production_col_state}} | Whether the check is OK. |
| {{ui production_col_evidence}} | The dimension of the part and the limit of the rule side by side. |
| {{ui production_col_action}} | What you can do to correct it. |

The state is one of three kinds:

- A green row is OK.
- A red row is not OK. The part cannot be made like this, or only with difficulty.
- A yellow row could not be evaluated. The app does not know something and does not count this row as OK.

The words “Unverified limit” say that the limit does not come from a document. Confirm such a limit by talking to the workshop.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. The row {{ui prodpage_all}} gives the number of warnings in the parts.

If there is a warning, click its card. The page named on the card opens. Make the change there that the card suggests. You can change a dimension of the part on the page {{tool cad.partedit}}. Then come back here and see whether the warning has gone.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The check of a shoulder is yellow | The bearing has not been selected yet. | Select the bearing on the page {{tool cad.parts}}. |
| A part has no checks at all | The part is bought or its route could not be made. | Read the reason on the page {{tool production.route}}. |
| The warning is right but you cannot change the dimension | The dimension is needed for strength. | Ask the workshop. It may be possible with a special tool. |

- The rules of casting moulds and forging dies are not checked, because the company that makes them decides these.
- Splines, seal grooves and threads are not in the part model, so they are not checked.
