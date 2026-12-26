# {{tool production.cost}}

## What it does

This page calculates how long it takes to make the parts of a gearbox. If you know the machine rates and material prices, it gives the cost too.

The time comes from the production route. The time of each step is multiplied by the hourly rate of the machine.

The parts of an oil system that is drawn count in the total too. If you change the material of a part on the page {{tool production.materials}}, its time and cost change too.

## When to use it

Use it when the route and the materials are settled. Open this page also before you ask a workshop for prices. You save the table the workshop fills in here.

## Inputs

The tab {{ui prodoutput_tab_cost}} has only one field:

| Field | What does it do? |
| --- | --- |
| {{ui prodoutput_cost_batch}} | For how many gearboxes the parts are made at the same time. The time to set up the machine and heat the furnace is divided among these parts. |

The tab {{ui prodoutput_tab_prices}} has these:

| Field or button | What does it do? |
| --- | --- |
| {{ui prodoutput_cost_mode}} | Chooses whether the prices come from the general model or from the workshop. |
| {{ui prodoutput_cost_currency}} | The currency of the prices. The app does not convert currencies. |
| {{ui prodoutput_cost_open}} | Reads the table the workshop has filled in. |
| {{ui prodoutput_cost_save}} | Writes all items needed to a table. |
| {{ui prodoutput_cost_copy}} | Puts the general rates into the workshop table as a start. |
| {{ui production_col_item}}, {{ui maintdoc_col_unit}} | These two columns of the table give the work or material to pay for and its unit. |
| {{ui production_col_price}}, {{ui maintdoc_data_source}} | You type the price and where it comes from in these two columns. The price of a yellow cell is missing. |
| {{ui page_col_state}} | Shows whether the row is complete or missing. |

The tab {{ui prodoutput_tab_times}} has these:

| Field | What does it do? |
| --- | --- |
| {{ui prodoutput_cost_furnace_width_mm}}, {{ui prodoutput_cost_furnace_length_mm}}, {{ui prodoutput_cost_furnace_height_mm}} | The inner dimensions of the workshop’s furnace. |
| {{ui prodoutput_cost_furnace_mass_kg}} | The largest load the furnace takes at a time. |
| {{ui production_col_op}}, {{ui prodoutput_cost_col_per}} | These two columns of the time table give the operation and what the time belongs to. |
| Time columns | You type the workshop’s own times over the others. What you type is shown in blue. |

Parts that fit in the same furnace share the time. If you do not know the dimensions of the furnace, leave the fields empty. The app then uses a furnace it assumes.

{{shot production_cost_page}}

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

1. Choose the row {{ui prodpage_all}} in the list (1) and look at the total time.
2. Type how many gearboxes are made together (2). You see that the time per part gets shorter.
3. Go to the tab {{ui prodoutput_tab_missing}} and click the cards in order. The app opens the place where the price goes.
4. Type the price and where it comes from.
5. When you have entered the last price, the total cost appears at the top.

If a workshop gives the prices, do this:

1. Press the button {{ui prodoutput_cost_save}} and send the file to the workshop.
2. Read the filled file back with the button {{ui prodoutput_cost_open}}.

## Reading the result

In the row {{ui prodpage_all}} the table gives the time and the number of missing prices of every part. If you choose a part, its time is shown step by step:

| Column | What does it show? |
| --- | --- |
| {{ui prodoutput_cost_col_main}} | The time in which the machine works on the part. |
| {{ui prodoutput_cost_col_aux}} | The time in which the part is clamped, removed and measured. |
| {{ui production_col_setup_min}} | The time in which the machine is prepared for the job. |

The app writes no total cost while even one price is missing. An incomplete total could be taken for the real cost.

The times are rough estimates. Use them to compare two ways or two materials. They do not take the place of an offer from a workshop.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. The row {{ui prodpage_all}} gives the total time of one gearbox. See which part takes longest.

Now type 10 in the field {{ui prodoutput_cost_batch}}. The time of one gearbox gets shorter, because the set-up and furnace time is now divided among ten gearboxes.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The total cost is not shown | At least one price is missing. | Click the cards in the tab {{ui prodoutput_tab_missing_n}} and type the prices. |
| A file is not read as a price table | The file does not have the form this page writes. | Take an empty table with the button {{ui prodoutput_cost_save}} and fill it in. |
| The price does not match reality | The general rates come from the lists of universities or from the assumptions of the app. | Enter the workshop’s own prices. |

- Special cutters, clamping fixtures, assembly, transport, tax and profit are not in the total.
- The cost of faulty parts is not included either.
