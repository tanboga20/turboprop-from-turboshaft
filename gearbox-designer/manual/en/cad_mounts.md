# {{tool cad.mounts}}

## What it does

This page sizes the walls of the housing. Each zone gets the thinnest wall the conditions allow.

Where planets drive the propeller it does one thing more. It chooses the parts that keep the planets upright and takes the lightest way it finds. These parts are the coupling, the planet pins and the carrier.

Under load the housing bends a little, and the planets tilt with it. The load does not spread evenly over the tooth of a tilted planet. One end of the tooth carries more. So the thickness of the housing decides the life of the teeth as well.

## When to use it

Use it after you have calculated the design, before you build the parts and make the drawings. The first walls of the design are only a start.

It is best to select the bearings on the page {{tool cad.parts}} first. The nose of the housing and its bearing seats are drawn for the bearings you select, and the strength is calculated with these dimensions.

The sizes that are found belong to the design. They go into the 3D model, the drawings, the parts list and the mass. That is why the mass shown changes.

## Inputs

| Field or button | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no current design and takes you to the page where you calculate it. |
| {{ui ladder_coupling}} | Selects the joint between the carrier and the propeller shaft. Its cards are {{ui ladder_spline}} and {{ui ladder_diaphragm}}. |
| {{ui ladder_mount}} | Selects how the carrier holds the planet pin. Its cards are {{ui ladder_straddle}} and {{ui ladder_flexpin}}. |
| {{ui ladder_auto}} | Leaves both choices to the app. The app compares all the ways and takes the lightest one it finds. A way that leaves a tooth or a bearing without oil is taken only where no other holds. |
| {{ui ladder_compute}} | Starts the calculation. The housing is solved many times. This takes 5 to 30 minutes, depending on the engine and the computer. |
| {{ui ladder_further}} | Goes on from the housing found and tries slightly thinner walls. It becomes active once the sizes found meet every condition. This search takes another 5 to 10 minutes. |
| {{ui ladder_clear}} | Removes the sizes that were found. The design goes back to its first sizes. |
| {{ui cadpages_tab_guide}} | The tab with a short guide to this page. |

In an arrangement without planets, or where the planets do not drive the propeller, there is no coupling and no pin to select. The app then sizes the housing only.

## Step by step

1. Leave the card {{ui ladder_auto}} selected for {{ui ladder_coupling}} and {{ui ladder_mount}}.
2. Press {{ui ladder_compute}} and wait until the work is done. The page says which step is running.
3. Read the new wall thicknesses in the tab {{ui ladder_tab_zones}}.
4. Look in the tab {{ui ladder_tab_limits}} whether every row holds.
5. If you like, press {{ui ladder_further}}. This search can make the design 1 to 2 % lighter, and never heavier.
6. Open the page {{tool design.result}} and look at the new mass.

## Reading the result

The table in the tab {{ui ladder_tab_zones}}:

| Column | Meaning |
| --- | --- |
| {{ui ladder_col_number}}, {{ui ladder_col_zone}} | The zone of the housing. It has the same number and colour in the picture. |
| {{ui ladder_col_before}}, {{ui ladder_col_after}} | The wall thickness of the zone. |
| {{ui ladder_col_kg_before}}, {{ui ladder_col_kg_after}} | The mass of the zone. |
| {{ui ladder_col_why}} | Why the wall cannot be thinner. |

The tab {{ui ladder_tab_limits}} lists the conditions the housing has to meet. The columns {{ui ladder_col_limit}} and {{ui ladder_col_asked}} say what is asked, the columns {{ui ladder_col_was}} and {{ui ladder_col_now}} give the value of the housing. The column {{ui ladder_col_verdict}} says whether the condition holds.

The tab {{ui ladder_tab_steps}} compares the ways that were tried:

| Column | Meaning |
| --- | --- |
| {{ui ladder_col_step}}, {{ui ladder_col_coupling}}, {{ui ladder_col_mount}} | The way that was tried. |
| {{ui ladder_col_SH}} | The safety of the planet teeth against pitting of the surface. |
| {{ui ladder_col_SF}} | The safety of the planet teeth against breaking at the root. |
| {{ui ladder_col_crown}} | How much higher the middle of the tooth is ground than its ends. |
| {{ui ladder_col_mass}} | How many kilograms heavier or lighter this way is than the first. |
| {{ui ladder_col_result}} | Whether the teeth and the parts hold. |

The tab {{ui ladder_tab_checks}} shows every check of the selected coupling and pin.

## Example

Choose the PT6A engine, calculate it with the steps of the chapter {{ref start_first}} and open this page. Press {{ui ladder_compute}}.

Zones with {{ui ladder_why_zone_cast}} in the column {{ui ladder_col_why}} are as thin as they can be. A zone with {{ui ladder_why_zone_planets}} is thick to keep the planets upright.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The mass grew after the calculation | The first walls bent too much under load. | Use the new mass. The first one was too small. |
| {{ui ladder_no_step}} | The teeth or a part did not hold in any of the ways. | Look for a design with wider teeth on the page {{tool design.engine}}. |
| The card you selected does not hold | The app calculated only your card. | Select the card {{ui ladder_auto}} and calculate again. |
| {{ui ladder_further_none}} | Near the housing found, no lighter one meets every condition. | You need not do anything, your sizes are valid. The button turns off, because another search would give the same result. It turns on again when you size the housing anew. |
| The sizes are gone | The design changed. The old sizes do not fit the new design. | Press {{ui ladder_compute}} again. |
| {{ui statuspage_size_bearings}} | The nose of the housing and its seats are now drawn for the new bearings. The results were found with the ones before. | Press {{ui ladder_compute}} again. |

- The plates of the carrier are sized when MATLAB has the PDE Toolbox. Without it they keep their first thickness, and the design does not count as finished.
- The search does not guarantee the lightest housing. A small change of the inputs can move the mass it finds by some percent.
- You select the material of the housing on the page {{tool design.materials}}, not here.
- The calculation is a preliminary design. The company that casts the housing has to confirm the thinnest wall and the ribs.
