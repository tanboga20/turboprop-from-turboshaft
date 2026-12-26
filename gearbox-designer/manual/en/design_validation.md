# {{tool design.validation}}

## What it does

This page answers the question “how far can I trust this app?”. It puts the values the app finds beside the published values of real gearboxes.

A calculation can be free of errors and still describe reality wrongly. The only way to find out is to calculate a gearbox again whose result is known.

## When to use it

- Use it before you write your result in a report. You should know which value has been compared with reality.
- Use it when {{ui arch_label_experimental}} stands beside the name of the chosen arrangement. You read the reason here.
- Use it when somebody asks you what your result rests on.

How the comparisons are made and what came out is explained in detail in the chapter {{ref method_validation}}. This chapter shows you how to read the page.

## Inputs

There is a single choice. If you choose a gearbox in the list {{ui design_val_filter}}, only its rows stay in the tables. With {{ui design_val_all}} you see all rows.

These rows are recorded results. Your own design is not compared here, and your inputs do not change the table.

## Step by step

1. Look at the table {{ui design_val_labels_title}} first. Find the arrangement of your design and read the column {{ui design_val_col_label}}.
2. The column {{ui design_val_col_basis}} gives the reason for this label.
3. Choose the gearbox with that arrangement in the list {{ui design_val_filter}}.
4. In the table {{ui design_val_summary_title}}, compare the column {{ui design_val_col_worst}} with the difference allowed.
5. If you want to know where a difference comes from, go down to the table {{ui design_val_rows_title}}. The column {{ui design_val_col_source}} names the document and its page.

{{shot design_validation_page}}

## Reading the result

The columns of the tables say this:

| Column | What does it say? |
| --- | --- |
| {{ui design_val_col_arch}} | The arrangement the row belongs to. |
| {{ui design_val_col_run}} | The conditions with which the app calculated that gearbox. |
| {{ui design_val_col_stage}} | The stage the value belongs to. |
| {{ui design_val_col_quantity}} | What is compared, for example the speed ratio or the mass. |
| {{ui design_val_col_published}} | The value in the document. |
| {{ui design_val_col_app}} | The value the app found. |
| {{ui design_val_col_unit}} | The unit of the two values. |
| {{ui design_val_col_deviation}} | The difference between the two values. A minus sign shows that the app found the smaller one. |
| {{ui design_val_col_count}} | How many values the row of the summary puts together. |
| {{ui design_val_col_passed}} | How many of these values stay within the difference allowed. |

In the column {{ui design_val_col_band}} you can see four different entries:

| Entry | Meaning |
| --- | --- |
| A percentage | The difference must not exceed this percentage. |
| {{ui design_val_band_exact}} | The number must be the same as the published one. The number of power paths is such a number. |
| {{ui design_val_band_bound}} | The published value is only an upper limit. Staying below it does not validate a value. |
| {{ui design_val_band_none}} | The row is for information. It does not change the label of the arrangement. |

Understand the label {{ui arch_label_validated}} correctly. It means that the calculation was given the number of planets of the real gearbox and the stage ratios agreed. It does not mean that the mass or the life has been validated.

The label {{ui arch_label_experimental}} does not mean “wrong” either. There is not enough data to compare with, or the comparison did not agree. Calculate such a design with another program as well.

The parts below these tables each test a single calculation:

| Part | What is it compared with? |
| --- | --- |
| {{ui design_val_heat_title}} | Temperatures measured in the gearbox of a helicopter. |
| {{ui design_val_scuff_title}} | Gears of which it is known whether they scuffed. |

A part marked {{ui design_val_heat_finding}} in the table of temperatures shows that the calculation is weak there. The table just below says which result this difference makes stricter and which milder.

The two parts at the very bottom are about the teeth themselves. One checks micropitting, the other checks fracture below the hard layer.

## Example

The inputs of the example gearbox choose the arrangement M1. The T56-A-1 has the same arrangement. Choose it in the list {{ui design_val_filter}} and look at the rows of the stage ratios. The calculation was given the number of planets of the real gearbox, which is {{value t56real.select.N}}. The app finds the ratio {{value t56real.select.u_1}} for the first stage and {{value t56real.select.i_2}} for the second. When the number of planets is left free, the app chooses it.

By comparing these with the published values you test how the app divides the ratio in this arrangement. For the mass of your own design, however, you find no support here.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The table is empty and a file name is shown | A data file of the app is missing. | Install the app again or copy its folder completely. |
| A row says {{ui design_val_band_design}} | That calculation found no suitable design. | Read the source of the row and the basis of the arrangement. |
| The engine you look for is not in the list | The data of its gearbox has not been published. | Look at the example with the same arrangement. |

- Little data has been published. Manufacturers seldom share the sizes of their gearboxes.
- This page does not replace a certificate. The safety of a real gearbox is shown by tests.
