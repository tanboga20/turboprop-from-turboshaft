# {{tool production.materials}}

## What it does

This page is the catalogue of the materials used in aviation. Here you see the material of every part and choose another one.

The same steel can have many names. The app links the American, European and German numbers to each other.

## When to use it

You can use it before or after you look at the production route. When the material changes, the heat treatment, route, inspection and time are worked out again.

If the workshop proposes another steel, look for it here.

## Inputs

The tab {{ui prodoutput_tab_grades}} has these:

| Field, button or column | What does it do? |
| --- | --- |
| {{ui prodoutput_mat_search}} | Filters the list when you type a name or number. |
| {{ui prodoutput_mat_col_grade}} | The name of the material. |
| {{ui prodoutput_mat_col_use}} | Says whether the material suits the part you chose in the list. |
| {{ui prodoutput_mat_col_heat}} | The heat treatment the material gets. |
| {{ui prodoutput_mat_col_Rm}} | The largest stress the material carries before it breaks. |
| {{ui prodoutput_mat_col_case}}, {{ui prodoutput_mat_col_core}} | The hardness of the surface and of the inside. |
| {{ui prodoutput_mat_col_Tmax}} | The highest temperature the material can work at. |
| {{ui prodoutput_mat_use}} | Gives the part the material you chose in the table. |
| {{ui prodoutput_mat_default}} | Brings back the first choice of the app. |

The tab {{ui prodoutput_tab_heat}} shows the case depth of the part and the time in the furnace. The button {{ui prodoutput_mat_heat}} there takes you to the calculation {{tool production.heat}}.

{{shot production_materials_page}}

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

1. Choose a part from the list. Its material is already selected in the table.
2. Type the name or number of the material you look for in the search field (1).
3. Click a row in the table (2) and read the details below.
4. If the material suits the part, press the button {{ui prodoutput_mat_use}} (3).
5. Look at the new case depth in the tab {{ui prodoutput_tab_heat}}.
6. See on the page {{tool production.route}} which steps have changed.

## Reading the result

The column {{ui prodoutput_mat_col_use}} can say three things: {{ui prodoutput_mat_in_use}}, {{ui prodoutput_mat_fits}} or {{ui prodoutput_mat_fits_not}}. If you click a row that does not suit, the reason is written below.

An empty cell shows that the maker of the material has not published this value. The app does not fill an empty cell with a guess.

The first material is not the result of a calculation. The app gives the same kind of part the same material in every engine. If you know the real material of the engine, choose that.

> Caution: The choice here changes only the production plan. The strength of the teeth was calculated with the steel of the design. If you want the strength with another steel, use the page {{tool calc.gearpair}}.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose a gear and type 17CrNiMo6 in the search field. The app finds this steel by its other names and says whether it suits the gear.

Press the button {{ui prodoutput_mat_use}} and read the message below. Then go back to the earlier choice with the button {{ui prodoutput_mat_default}}.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The steel you look for is not there | The catalogue has no value with an open source for this steel. | Look at the close materials left in the list, but remember that they are not the same. |
| A material does not suit | Its heat treatment or strength does not fit the part. | Read the reason below and choose another row. |
| You cannot give a bearing a material | A bearing is bought. | You need not do anything, its maker chooses the material. |

- The price and the delivery time are not in the catalogue. You enter the price on the page {{tool production.cost}}.
- The mass of the part does not change with the material, because it is calculated with the density of the design.
