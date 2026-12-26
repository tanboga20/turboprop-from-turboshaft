# {{tool cad.export}}

## What it does

This page turns the parts and the assembly into files that other programs open. The app reads every file it writes again and compares it with the design. So you do not send a damaged file to anyone.

There are four formats:

| Format | When do you choose it? |
| --- | --- |
| {{ui cadrun_format_stp}} | When you go on in another CAD program or in ANSYS. The parts go as solid bodies. |
| {{ui cadrun_format_igs}} | When the old program of the receiver cannot open STEP. Only the surfaces of the part go. |
| {{ui cadrun_format_stl}} | When you will print the part on a 3D printer. The surface is divided into small triangles. |
| {{ui cadrun_format_dxf}} | When a drawing program or a cutting machine needs a two-dimensional view. |

If you are not sure, choose STEP. Almost every CAD program opens it.

## When to use it

Use it after the parts have been built without warnings on the page {{tool cad.parts}}. If you only want DXF, CATIA is not needed.

If you will hand over all documents together, go to the page {{tool reports.package}}. That page puts these files, once they are ready, in the package too.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadrun_tab_write}} | The tab on which you choose the formats. |
| {{ui cadrun_format_stp}}, {{ui cadrun_format_igs}}, {{ui cadrun_format_stl}}, {{ui cadrun_format_dxf}} | Files are written in the formats that are ticked. |
| {{ui cadrun_reopen}} | Has the STEP file of every part measured again in CATIA. For the STEP file of the assembly this is always done. |
| {{ui cadpages_folder}} | The place where the files will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui cadrun_export_run}} | Writes the files and checks them. |
| {{ui cadpages_stop}} | Stops the job when the file being written is finished. |
| {{ui cadrun_tab_files}} | The tab that shows the files written and their results. |
| {{ui cadrun_col_export}} | The name of the file. |
| {{ui cadrun_col_part}} | Shows to which part the file belongs. |
| {{ui cadrun_col_format}} | The format of the file. |
| {{ui cadrun_col_size}} | The size of the file. |
| {{ui cadrun_col_state}} | Says whether the file passed the check. |
| {{ui cadpages_tab_guide}} | The tab with the short instructions for this page. |

{{shot cad_export_page}}

## Step by step

1. Tick the formats (1) you want.
2. If you want more than DXF, open CATIA V5 and see with the button {{ui cadpages_check}} (2) that it answers.
3. Press the button {{ui cadrun_export_run}} (3). If the parts have not been built yet, the app builds them first.
4. Do not touch CATIA until the job is finished.
5. Go to the tab {{ui cadrun_tab_files}}. Click the row of a file to see its checks.

CATIA can leave a small window saying “Transfer completed” for every STEP file it opens. Close these windows with “OK” when the job is finished. They do no harm to your files.

## Reading the result

A green file is complete and the same as the design. The app looks at something else in each format:

| Format | What is compared? |
| --- | --- |
| {{ui cadrun_format_stp}} | The volume of the parts. |
| {{ui cadrun_format_igs}} | The area of the surfaces. |
| {{ui cadrun_format_stl}} | The volume and the outer dimensions. |

STEP files are written in the type AP214. Your setting in CATIA is changed for this for a short time and comes back when the job is finished.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Tick only the box {{ui cadrun_format_dxf}} and press the button {{ui cadrun_export_run}}. The files are written even if CATIA is closed.

On the tab {{ui cadrun_tab_files}} you see a row for each part. The gears also have a file with their tooth profile. Open a file in a drawing program and compare its outer diameter with the sheet on the page {{tool cad.drawings}}.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| No file is written | No format is ticked. | Tick at least one box. |
| The job stopped halfway | A window in CATIA is waiting for an answer. | Close the window and press the button again. Finished files are skipped. |
| A file did not pass the check | The file is incomplete, or a dimension differs from the design. | Click its row, read the reason and write it again. |

- An IGES file has no solid body. If you will make a volume mesh in ANSYS, use STEP.
- An STL file consists of triangles. Do not use it to take dimensions or to machine a part.
- The files show the parts as they are at that moment. If the design changes, write them again.
