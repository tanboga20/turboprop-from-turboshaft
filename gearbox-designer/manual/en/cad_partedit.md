# {{tool cad.partedit}}

## What it does

On this page you change a shaft, planet pin or gear of the design yourself. You see every change in the drawing at once.

The part is described as a list. The list has steps and the features on them. A step is a section of the shaft with a single diameter. A feature is a groove, a hole or a broken edge added to the step.

The design itself does not change. The app keeps only your list of changes.

## When to use it

Use it when the part the app draws does not quite suit your work. For example, you add a keyway to a shaft or make the middle of a gear lighter.

Do this before you build the parts in CATIA. The changed part goes into the lists, the drawing and the production pages by itself.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadedit_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadedit_part}} | Chooses the part you will change. |
| {{ui cadedit_col_item}} | The name of the step or feature. |
| {{ui cadedit_col_place}} | The place of the item on the part. |
| {{ui cadedit_col_size}} | The size of the item. |
| {{ui cadedit_col_mass}} | What the item adds to the mass of the part. |
| {{ui cadedit_col_state}} | Says whether the item keeps the rules. |
| {{ui cadedit_add}} | Adds an item of the kind you chose in the list beside it. |
| {{ui cadedit_remove}} | Deletes the chosen item and the features on it. |
| {{ui cadedit_up}}, {{ui cadedit_down}} | Change the place of the chosen step in the order. |
| {{ui cadedit_undo}}, {{ui cadedit_redo}} | Undo the last change or make it again. |
| {{ui cadedit_reset}} | Removes all changes to this part. |
| {{ui cadedit_keep_length}} | When the length of a step changes, gives the difference to the step beside it. |
| {{ui cadedit_tab_warnings}} | The tab that shows the warnings of the chosen part. |
| {{ui cadedit_tab_differences}} | The tab that shows where the part differs from the design. |
| {{ui cadedit_col_field}} | In the table of differences, the name of the dimension that changed. |
| {{ui cadedit_col_design}}, {{ui cadedit_col_edited}} | Show side by side the value of that dimension in the design and the one you gave. |
| {{ui cadedit_tab_guide}} | The tab with the short instructions and the sources of this page. |

{{shot cad_partedit_page}}

If you have to check the strength again, one more button appears:

| Button | When does it appear? |
| --- | --- |
| {{ui cadedit_strength_calc_shaft}} | When a shaft is weaker than the diameter checked in the design. |
| {{ui cadedit_strength_calc_planetary}} | When the same happens to a planet pin. |
| {{ui cadedit_strength_calc_gearpair}} | When the same happens to a gear. |

## Step by step

1. Choose a part from the list {{ui cadedit_part}} (1).
2. Click a row of the table (2). The item turns blue in the drawing and its dimensions open below the list.
3. Change a dimension and press Enter. The drawing, the mass and the warnings are updated at once.
4. For a new feature, choose the step first. Then choose its kind and press the button {{ui cadedit_add}} (3).
5. Read the warnings. If you click a warning, you go to its item.
6. If the strength button appears, press it. Enter the diameters given in the warning on that page and calculate.

For a change you do not like, press the button {{ui cadedit_undo}}.

## Reading the result

The column {{ui cadedit_col_state}} has three states:

| State | Meaning |
| --- | --- |
| {{ui cadedit_item_ok}} | The item keeps all rules. |
| {{ui cadedit_item_warning}} | The item breaks a rule, but the part can be made. Read the reason and decide. |
| {{ui cadedit_item_error}} | The part cannot be made like this. If you do not correct this item, the app uses the design’s own part. |

Most of the features come with their standard dimensions:

| Feature | What is it for? |
| --- | --- |
| {{ui cadedit_type_groove}} | The groove for the spring ring that holds parts on the shaft. |
| {{ui cadedit_type_keyway}} | The seat of the small steel piece that turns the shaft and the hub together. |
| {{ui cadedit_type_relief}} | The groove in which the thread-cutting tool stops without hitting the shoulder. |
| {{ui cadedit_type_centre_hole}} | The small conical hole that holds the shaft on the lathe. |
| {{ui cadedit_type_fillet}} | The rounded corner between two diameters. The larger it is, the better the shaft withstands fatigue. |
| {{ui cadedit_type_web}} | The thin disc that joins the hub and the rim of the gear. |

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose the propeller shaft from the list and click one of its steps. Choose {{ui cadedit_type_cross_hole}} from the list of kinds and press the button {{ui cadedit_add}}.

The hole appears in the drawing and the mass of the shaft falls a little. You find the row of the new item on the tab {{ui cadedit_tab_differences}}. Now make the diameter of the hole larger than that of the step. The item turns red, because such a hole cuts the shaft in two. Go back to the start with the button {{ui cadedit_reset}}.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| A warning that a seat has moved | The length of a step changed and a bearing or gear moved from its place. | Tick the box {{ui cadedit_keep_length}} and enter the length again. |
| A warning that the edited part was not used | The list has a red item. | Correct or delete the red item. |
| A warning that the design changed | The design was calculated again after your edit. | Look at the list again or go back to the design. |

- The page does not calculate the strength itself. Check a weakened section yourself on the calculation page.
- The teeth of splines and the threads are not drawn. Their places and dimensions are still kept.
- The thinnest wall and the largest cross hole are assumptions of the app. Ask the workshop before you make the part.
