# {{tool cad.bom}}

## What it does

This page lists all the parts needed to make the gearbox. Each row has the number, quantity, material and mass of a part. The row also says whether the part is made or bought.

Such a list is called a BOM (bill of materials). Purchasing, the workshop and assembly all work from the same list.

## When to use it

Use it after you have selected the bearings. The mass of a bearing not yet selected comes from a rough rule. If you also want the masses from CATIA, build the parts on the page {{tool cad.parts}} first.

If you also want to see the bars to be cut, open the page {{tool production.cutplan}}.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadpages_bom_csv}} | Writes only the parts list. Every spreadsheet program opens this file. |
| {{ui cadpages_bom_xlsx}} | Writes the list, the totals, the manufacturing rules and the product tree. |
| {{ui cadbom_sheet_list}} | The tab that shows every part in a row. |
| {{ui cadbom_sheet_tree}} | The tab that shows the parts under their groups. |
| {{ui cadbom_totals}} | The tab that shows the number of parts and the total masses. |
| {{ui cadpages_tab_guide}} | The tab with the short instructions for this page. |

The columns of the list are these:

| Column | What does it show? |
| --- | --- |
| {{ui cadpages_bom_col_part_no}} | The number of the part. The page {{tool cad.numbering}} sets its form. |
| {{ui cadpages_bom_col_name}} | The name of the part. |
| {{ui cadpages_bom_col_qty}} | How many of this part the gearbox has. |
| {{ui cadpages_bom_col_material}} | The material of the part. |
| {{ui cadpages_bom_col_make_buy}} | Whether the part is made or bought. |
| {{ui cadpages_bom_col_mass_each_kg}} | The calculated mass of a single part. |
| {{ui cadpages_bom_col_mass_total_kg}} | The mass of the whole quantity. |
| {{ui cadpages_bom_col_mass_readback_kg}} | The mass of the part measured in CATIA. |
| {{ui cadpages_bom_col_mfg_type}} | From which blank the part is made: forging, bar or casting. |
| {{ui cadpages_bom_col_position}} | The place of the part in the product tree. This column is on the tab of the tree. |

{{shot cad_bom_page}}

## Step by step

1. Read the list (3) from start to end and see that the quantities are as you expect.
2. Click a row. How the part is made, and why, is written below the table.
3. Open the tab {{ui cadbom_totals}} and compare the calculated mass with the rough estimate of the design.
4. Save the list with the button {{ui cadpages_bom_csv}} (1) or {{ui cadpages_bom_xlsx}} (2).

## Reading the result

The tab {{ui cadbom_totals}} has five rows:

| Row | Meaning |
| --- | --- |
| {{ui cadpages_bom_total_pieces}} | The sum of all quantities in the list. |
| {{ui cadpages_bom_total_cad}} | The mass found from the volume of the parts and the density of their materials. |
| {{ui cadpages_bom_total_readback}} | The mass found from the volumes CATIA measured. |
| {{ui cadpages_bom_total_model}} | The quick mass estimate used during the search for the design. |
| {{ui cadpages_bom_total_difference}} | The difference between the calculated mass and the rough estimate. |

The rough estimate is made to compare layouts with each other. For the mass of the parts, look at the calculated value.

If a mass is not known, the total stays empty and the reason is written beside it. This is so that you do not take an incomplete total for a complete one.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. On the tab {{ui cadbom_totals}}, look at the row {{ui cadpages_bom_total_cad}}. Its value should be {{value ct7.mass}}, because this is the mass of the design itself.

The row {{ui cadpages_bom_total_model}} differs from it a little. It is the rough calculation the app uses during the search. The row {{ui cadpages_bom_total_readback}} stays empty until you build the parts in CATIA.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| A part is missing from the list | Its box on the page {{tool cad.parts}} is not ticked. | Tick the box there again. |
| The CATIA column shows a dash | The part has not yet been built and measured in CATIA. | Build the parts on the page {{tool cad.parts}}. |
| The total mass is empty | The mass of at least one part is not known. | Read the reason beside the row and complete that part. |

- If a file with the same name exists, it is not overwritten. A number is added to the name of the new file.
- The material in the list is the material of the design. Your choice on the page {{tool production.materials}} changes only the production plan.
