# {{tool cad.stages}}

## What it does

This page shows step by step in which order the gearbox is put together. Each step gives the part being fitted, the way it is joined and the check to make.

The order follows from which part sits on which. Some parts cannot pass over the teeth of their shaft. The shaft is then put together outside the housing and goes in with the parts on it. What cannot pass a shoulder in the housing comes last, from the other side. A design that cannot be put together cannot be produced, however strong it is.

## When to use it

Use it after you have selected the bearings and before you give the parts to production. At this stage it is still cheap to change a part.

The tightening torque and the heating temperature on the page come from the calculation pages. If you have calculated the joints before, these values are filled in.

## Inputs

The tab {{ui cadstage_tab_steps}} has these:

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadstage_col_no}}, {{ui cadstage_col_step}} | List the steps in order. If you click a row, that step is shown. |
| {{ui cadstage_previous}}, {{ui cadstage_next}} | Go to the step before or the step after. |
| {{ui cadstage_play_button}} | Plays all steps one after the other. While it plays, the button says {{ui cadstage_pause}}. |
| {{ui cadstage_speed}} | Chooses how long a step stays on the screen: {{ui cadstage_slow}}, {{ui cadstage_normal}} or {{ui cadstage_fast}}. |
| {{ui cadstage_facts}} | Gives the facts about the joint of the step. It has the columns {{ui cadstage_col_what}} and {{ui cadstage_col_value}}. |
| {{ui cadstage_checks}} | Says what to check in that step. |
| {{ui cadstage_open_tool}} | Opens the page that calculates a missing value. |

{{shot cad_stages_page}}

The tab {{ui cadstage_tab_output}} has these:

| Button | What does it do? |
| --- | --- |
| {{ui cadstage_sheet}} | Writes the assembly sheet, with a page for each step. |
| {{ui cadstage_capture}} | Takes a picture of each step from the assembly in CATIA. |
| {{ui cadpages_folder}} | The place where the pictures will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui cadpages_stop}} | Stops the job when the script being run is finished. |
| {{ui cadpages_tab_guide}} | The tab with the short instructions for this page. |

## Step by step

1. Press the button {{ui cadstage_play_button}} (1) and watch the order once from start to end.
2. Choose a step from the list (2). The part being fitted is coloured, the parts fitted before are pale.
3. Read the facts about the joint and the checks on the right.
4. If a value says {{ui cadstage_not_calculated}}, go to the calculation page with the button. Calculate that joint and come back here.
5. Go to the tab {{ui cadstage_tab_output}} and save the sheet as a PDF.

### Put CATIA pictures in the sheet

1. Open CATIA V5 yourself and close its open windows.
2. See with the button {{ui cadpages_check}} that it answers.
3. Press the button {{ui cadstage_capture}} and do not touch CATIA until the job is finished.
4. Save the sheet. If the pictures are ready the sheet uses them, otherwise it takes the app’s own pictures.

If the assembly has not been built yet, it is built first. The job then takes a few minutes longer.

## Reading the result

The front housing is put together apart with its own parts and fitted last. It cannot go in any other way, because the propeller shaft has its bearings in the front housing.

These appear in the facts of a step:

| Fact | Meaning |
| --- | --- |
| {{ui cadstage_fit_shaft}}, {{ui cadstage_fit_housing}} | How tightly the bearing sits on the shaft and in the housing. |
| {{ui cadstage_press_heat}} | How hot to make a tightly fitting part so that it can be fitted. |
| {{ui cadstage_torque}} | The turning effect to give the bolt with the spanner. |
| {{ui cadstage_check_play}} | The clearance a part has along its axis. |
| {{ui cadstage_check_phase}} | Whether the planets mesh with the teeth at equal spacing. |

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose the step in which the planets are fitted. Find the row {{ui cadstage_check_phase}} in the checks.

The row holds a short division made with the numbers of teeth of the planetary stage. If the result is a whole number, the planets go in at equal spacing. If it is not, the last planet does not go in between the teeth.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| No steps are shown | The box of a part on which another part sits is not ticked. | Tick all parts on the page {{tool cad.parts}}. |
| It says {{ui cadstage_not_calculated}} | That joint has not yet been calculated on its own page. | Open the page with the button beside it and calculate. |
| The pictures could not be taken | CATIA is not open, or a window is waiting for an answer. | Open CATIA, close the window and try again. |

- The picture on the page does not show teeth. The gears appear as cylinders with the tip diameter.
- The app does not look whether a spanner can reach every bolt. Check this yourself in the CATIA assembly.
- The order is a proposal for a preliminary design. Talk it over with the person who will do the assembly before you use it.
