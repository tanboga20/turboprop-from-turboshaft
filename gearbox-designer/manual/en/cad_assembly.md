# {{tool cad.assembly}}

## What it does

This page puts the parts in their places in CATIA V5 and builds the whole gearbox. The place of each part comes from the design.

Four separate files are made:

| File | What is it for? |
| --- | --- |
| {{ui cadrun_file_normal}} | All parts are in their places. You go on working with this one. |
| {{ui cadrun_file_exploded}} | The parts are moved away from each other. You see where each part goes. |
| {{ui cadrun_file_motion}} | The gears turn together with the right ratio. |
| {{ui cadrun_file_fasteners}} | The bolts, nuts, washers and pins stand round the assembly too. |

The bolts and pins come from the catalogue of standard parts of CATIA. If it is not installed, {{ui cadrun_file_fasteners}} is not made and the other three files are built. A size the catalogue does not have is left out of the assembly. The tab {{ui cadrun_tab_compare}} names such sizes.

If you have the oil system drawn, its parts are only in the file {{ui cadrun_file_normal}}. The exploded view and the moving assembly are built without it.

## When to use it

Use it after you have looked through the parts on the page {{tool cad.parts}}. Deal with the warnings there first. A part that does not fit in its place spoils the assembly too.

You do not have to build the parts beforehand. This page has the missing ones built itself.

## Inputs

The tab {{ui cadrun_tab_build}} has these:

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadrun_col_file}} | The names of the files to be built. |
| {{ui cadrun_col_what}} | Says what the file is used for. |
| {{ui cadrun_col_catia}} | Shows whether the file or the constraint has been built in CATIA. |
| {{ui cadrun_gap}} | The gap left between two neighbouring parts in the exploded view. |
| {{ui cadpages_num_reset}} | Sets this gap back to the value of the app. |
| {{ui cadpages_folder}} | The place where the files will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui cadpages_write}} | Writes the scripts. CATIA does not have to be open. |
| {{ui cadpages_run}} | Builds the missing parts and then the assembly files in CATIA. |
| {{ui cadpages_stop}} | Stops the job when the file being built is finished. |
| {{ui cadrun_film}} | Makes an MP4 film of the turning gears. |

{{shot cad_assembly_page}}

The other tabs are these:

| Tab or column | What does it show? |
| --- | --- |
| {{ui cadrun_tab_compare}} | The comparison of the files built with the design. You choose in the list on the tab which assembly you see. |
| {{ui cadrun_tab_places}} | The place of each part in the assembly. |
| {{ui cadrun_tab_holds}} | The conditions that hold the parts in place in CATIA. |
| {{ui cadpages_tab_guide}} | The short instructions for this page. |
| {{ui cadrun_col_instance}} | The name of the part in the assembly. The same part can be used several times. |
| {{ui cadrun_col_part}} | Which part it is. |
| {{ui cadrun_col_x}}, {{ui cadrun_col_y}}, {{ui cadrun_col_z}} | The place of the part. z grows forwards along the propeller axis. |
| {{ui cadrun_col_moved}} | How far the part is moved in the exploded view. |
| {{ui cadrun_col_hold}} | The kind of the constraint. |
| {{ui cadrun_col_onto}} | The part to which this part is held. |

## Step by step

1. See on the page {{tool cad.parts}} that all parts are ticked. The assembly needs every part on which another part sits.
2. Open CATIA V5 yourself and close its open windows.
3. Press the button {{ui cadpages_check}} (1) on this page.
4. Change the gap (2) if you wish. This value affects only the exploded view.
5. Press the button {{ui cadpages_run}} (3). Do not touch CATIA until the job is finished.
6. Go to the tab {{ui cadrun_tab_compare}} and see whether a row is red.

The job takes a few minutes. If the parts have not been built yet, they take most of the time.

### Watch the gears turn

Open the moving assembly in CATIA. The note `NASIL_CALISTIRILIR.txt` in the job folder says which button to press.

For a film, press the button {{ui cadrun_film}}. CATIA takes the pictures and the app joins them. This takes one or two minutes, and you must not touch CATIA then either.

## Reading the result

The tab {{ui cadrun_tab_compare}} checks the place of each part, the constraints and the number of parts. The value is what was measured in CATIA. The limit is the value the design wants, or the largest difference it allows.

CATIA also looks for parts that run into each other. This is called an interference check and needs the DMU Space Analysis licence of CATIA. Without the licence the row says {{ui page_state_not_evaluated}}. Then check the interference in CATIA by eye.

A constraint is a condition that holds one part in place relative to another. If CATIA cannot make a constraint, the part is fixed in its right place. Its place is right, but it does not move along when its neighbour moves.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Find a planet gear on the tab {{ui cadrun_tab_places}}. It has as many rows as its quantity, and their x and y values differ. This is because the planets stand around the propeller axis.

Look at the column {{ui cadrun_col_moved}} too. In the exploded view the parts move along the propeller axis. The planet gears also move a little outwards.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The assembly is not built | The box of a part on which another part sits is not ticked. | Tick all parts on the page {{tool cad.parts}}. |
| The job stopped halfway | A window in CATIA is waiting for an answer. | Close the window and press the button again. Finished files are skipped. |
| The film button does not work | The moving assembly has not been built yet. | Press the button {{ui cadpages_run}} first. |
| A row is red | The part is not where the design wants it, or it runs into another part. | Read the reason in the row and build the parts again. |

- When the design changes, build the assembly again. The old files stay in their own folder.
- This page does not show whether the parts can be fitted. See that on the page {{tool cad.stages}}.
