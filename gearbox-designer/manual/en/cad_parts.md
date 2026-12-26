# {{tool cad.parts}}

## What it does

This page lists all the parts of your design. It then builds them for you in CATIA V5.

The app has CATIA measure every part it builds. The measured value is compared with the value the design wants. So you see a fault in the model before it goes to the workshop.

## When to use it

Use it when you have an up-to-date design. The drawings, the assembly and the production pages take the parts from here too.

The page is still useful without CATIA. You select the bearings, read the warnings and write the scripts for CATIA. A script is a small program that makes CATIA draw a part step by step.

## Inputs

The tab {{ui cadpages_tab_parts}} has these:

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadpages_select_bearings}} | Finds for each place the lightest bearing that carries the load and the speed. |
| {{ui tool_calc_bearing_title}} | This button opens the page where you can select a bearing yourself. |
| {{ui cadpages_oil_switch}} | When ticked, the oil jets, the pipes and the oil holes are drawn too. Your choice counts on all CAD and production pages. |
| {{ui cadpages_col_take}} | A ticked part is built and goes into the list and the drawings. |
| {{ui cadpages_col_part_no}} | The number of the part. |
| {{ui cadpages_col_name}} | The name of the part. |
| {{ui cadpages_col_qty}} | Shows how many of this part the gearbox has. |
| {{ui cadpages_col_material}} | The material of the part and the kind of its steel, such as “AISI 4340, quenched and tempered steel”. |
| {{ui cadpages_col_mass}} | The mass calculated from the dimensions of the part. |
| {{ui cadpages_col_source}} | Says where the dimensions come from. |
| {{ui cadpages_col_catia}} | Shows whether the part has been built in CATIA. |

{{shot cad_parts_page}}

The tab {{ui cadpages_tab_build}} has these:

| Field or button | What does it do? |
| --- | --- |
| {{ui cadpages_folder}} | The place where the files will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui cadpages_write}} | Writes the scripts and a note on how to use them. CATIA does not have to be open. |
| {{ui cadpages_run}} | Runs the scripts one after the other in the open CATIA. |
| {{ui cadpages_stop}} | Stops the job when the part being built is finished. |
| {{ui cadpages_compare}} | Reads a job built on another computer and compares it with the design. |
| {{ui cadpages_all_parts}} | In this list you choose which part you see in the comparison table. |

The other three tabs give information:

| Tab | What does it show? |
| --- | --- |
| {{ui cadpages_tab_warnings}} | Parts that touch each other, are too thin or do not fit in their place. |
| {{ui cadpages_tab_coverage}} | What the model shows and what is missing from it. |
| {{ui cadpages_tab_guide}} | The short instructions for this page. |

## Step by step

### Prepare the parts

1. Press the button {{ui cadpages_select_bearings}} (1). A bearing marked {{ui cad_representative}} has not been selected yet.
2. Click a row of the table (2) and look at the picture of the part.
3. Read the warnings on the tab {{ui cadpages_tab_warnings}}. It is easy to deal with them before you build the parts.
4. Clear the box {{ui cadpages_col_take}} of a part you do not want.

### Build in CATIA

1. Open CATIA V5 yourself. The app does not start it, it connects to the one that is open.
2. If a window in CATIA is waiting for an answer, close it.
3. Go to the tab {{ui cadpages_tab_build}} and press the button {{ui cadpages_check}} (1).
4. If CATIA is connected, press the button {{ui cadpages_run}} (2).
5. Do not touch CATIA until the job is finished. A selection you make with the mouse can confuse the running script.
6. When the job is finished, look at the comparison of each part in the table.

{{shot cad_parts_build}}

The whole job takes a few minutes. The time depends on the number of parts and on your computer. You can work in other programs meanwhile.

### If CATIA is on another computer

1. Press the button {{ui cadpages_write}} (3).
2. Take the whole job folder to the computer that has CATIA.
3. Follow the note `NASIL_CALISTIRILIR.txt` there. The file `run_all.bat` runs all scripts one after the other.
4. Bring the folder back and choose the file `job.json` in it with the button {{ui cadpages_compare}}.

## Reading the result

In the comparison table every check has a value and a limit. The value is what was measured in CATIA. The limit is what the design wants.

Every job makes a new folder inside the output folder. Existing files are not overwritten. The job folder holds these:

| Folder | What is in it? |
| --- | --- |
| CAD | The CATIA parts and the assembly. |
| Resimler | The drawings made in CATIA. |
| Aktarım | The files written for other programs. |
| GeriOkuma | The values CATIA measured. |
| Betikler | The scripts that run in CATIA. |

In a job you stopped, the parts already built remain. If you press the button {{ui cadpages_run}} again, the job goes on from where it stopped.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Look at the column {{ui cadpages_col_source}} of the bearings, then press the button {{ui cadpages_select_bearings}}. The source and the mass of the selected bearings change. The dimensions of the shafts and seats follow the new bearings.

If your CATIA is open, build the parts. When the job is finished, the table has a row for the volume and dimensions of each part.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| It says CATIA is not open | CATIA is not running. | Open CATIA and check the connection again. |
| CATIA is open but does not answer | A command is running, a window was left open, or CATIA was opened as administrator. | Finish the command and close the window. Then open CATIA as a normal user. |
| The job stopped halfway | A window in CATIA is waiting for an answer. | Go to CATIA, close the window and press the button again. |
| The result is not the same as the present parts | The design, a part or the numbers changed after that job. | Write the scripts again and build the parts again. |
| A bearing stayed representative | The catalogue has no bearing that is good enough for this load and speed. | See the reason on the page {{tool calc.bearing}}. |

- The teeth are drawn with their true involute shape. The root fillet and the tip chamfer are not drawn.
- The list first shows only the parts of the reduction gearbox. If you want those of the accessory gearbox too, first calculate it on the page {{tool design.agb}}.
- Bearings are drawn without balls and rollers. Small parts such as bolts are in the list. The page {{tool cad.assembly}} takes them from the catalogue of CATIA into an assembly of its own.
- Where an axial load pushes a bearing liner, a ring screwed to the housing holds it. A bearing without a shoulder on its shaft rests on a spacer ring. Both are in the list.
- No pin is drawn that locks the liner against turning. Only its tight fit holds it. You must add this lock before the parts are made (MIL-T-5955C, 3.4.4).
- The oil transfer sleeve gives oil to the turning carrier. Where this saves mass it is made of aluminium. The steel ring pressed into it stands up to the rubbing of the piston rings.
- This is a preliminary design model. An engineer must check the model before the parts are made.
