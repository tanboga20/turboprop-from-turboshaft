# {{tool production.cutplan}}

## What it does

The workshop buys steel bars in long lengths and cuts them with a saw. This page finds the smallest number of bars that gives the lengths you want. It also draws which lengths are cut from each bar.

A piece that is cut off and not yet machined is called a blank. The part of the bar that is left unused is called scrap.

## When to use it

Use it when the list of the parts made from bar is settled. Do not write forged or cast parts in this list. This calculation helps more when many of the same part are made.

## Inputs

{{inputs production.cutplan}}

{{ui cutplan_in_trim_mm}} and {{ui cutplan_in_kerf_mm}} depend on the saw. Ask the workshop for these two values. In the table {{ui cutplan_in_blanks}} each row is one size: diameter, length and number.

The length of the blank has to be larger than that of the finished part. The extra is removed when the ends are made flat.

The button {{ui page_from_design}} writes the blanks of the parts made from bar in the design to the table. The numbers are for one gearbox. If you make more gearboxes, multiply the numbers by the number of gearboxes.

## Step by step

1. Type the length of the bar (1). Use the length the supplier gives.
2. Enter the two values of the saw.
3. Write the blanks in the table (2) or use the button {{ui page_from_design}}.
4. Press the button {{ui page_compute}} (3).
5. Read the number of bars (4) and the drawing.
6. Save the list and give it to the workshop.

{{shot production_cutplan_page}}

## Reading the result

{{results production.cutplan}}

{{drawing production.cutplan stock 1}}

Each strip in the drawing is a bar. Bars cut in the same way stand in one strip, and their number is written on the left.

### What does the lower bound mean?

The lower bound is calculated in a separate way from the total length of all blanks. Fewer bars than this are certainly not enough. If the number of bars in the plan equals the lower bound, there is no better plan.

If the two numbers are not equal, you can still use the plan. The app has only not been able to prove that there is no better one.

### Formulas

{{panel production.cutplan formulas}}

## Example

A workshop will cut blanks from bars of two different diameters.

{{given stock}}

{{results production.cutplan stock headline}}

{{results production.cutplan stock rows}}

At least {{value stock.row.lower}} are needed, and the plan uses {{value stock.row.bars}}. Of the steel, {{value stock.row.scrap}} becomes scrap.

The supplier also has shorter bars. Let us cut the same blanks from them.

{{given short}}

{{results production.cutplan short headline}}

The scrap is now {{value short.row.scrap}}. Shorter bars do not always give less scrap. So try all lengths of the supplier one by one and choose the one with the least scrap.

## Limits and common problems

{{coverage production.cutplan}}

{{panel production.cutplan scope}}

### Common questions

- **Why was no plan made?** Most likely the longest blank does not fit in the bar. Choose a longer bar or shorten the blank.
- **What should I do with the lengths left over?** Label them with their diameter and keep them. You can use them for short blanks in the next job.
- **Can I write different steels in the same table?** Do not do that. The app looks only at the diameter and cuts two steels from the same bar. Make a separate calculation for each steel.
