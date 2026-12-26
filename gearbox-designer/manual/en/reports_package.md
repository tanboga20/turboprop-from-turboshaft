# {{tool reports.package}}

## What it does

This page writes all outputs of the design to a single folder. This folder is called the production package. It holds the parts, drawings, tables, reports and the documents the workshop will use.

The app opens the files it has written again and checks them. So you see a damaged or missing file before you hand the package over.

## When to use it

Use it when the design is finished, before you give it to your teacher. An engineer has to check the drawings before they go to a workshop, because this is a preliminary design. The package takes the other pages as they are at that moment. So finish your work on them first.

If you only need a single document, write it from its own page. Making a package can take a few minutes.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui package_tab_contents}} | The tab that lists the outputs for the package. |
| {{ui package_col_take}} | A row that is ticked goes into the package. |
| {{ui package_col_content}} | The name of the output. |
| {{ui package_col_folder}} | Shows to which folder of the package the output is written. |
| {{ui package_col_files}} | Says how many files will be written, or why the output cannot be written. |
| {{ui cadpages_folder}} | Shows the place where the package will be made. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui package_create}} | Writes the package and checks it. |
| {{ui cadpages_stop}} | Stops the work when the file being written is finished. No half package is left. |
| {{ui cadpages_open_folder}} | Opens the folder of the finished package. |
| {{ui package_tab_result}} | The tab that shows the files written and the result of the check. |
| {{ui cadpages_tab_guide}} | The tab with the short instructions for this page. |

{{shot reports_package_page}}

## Step by step

1. See that the design is up to date. If an input has changed, calculate again first.
2. Open the calculation pages you want in the package and calculate. A calculation without a result does not go into the package.
3. If you want the CATIA parts, build them on the page {{tool cad.parts}}. If you do not, CATIA scripts take their place. The app does not open CATIA itself for the package.
4. Read the table (2) on this page. If something is missing, the reason is given in the column {{ui package_col_files}}.
5. Remove the tick from the rows you do not want.
6. Choose the folder and press the button {{ui package_create}} (1).
7. Go to the tab {{ui package_tab_result}} and see whether a file has a problem.

## Reading the result

The name of the package holds the name of the project and the date of the day. There are six folders in it. Their names are Turkish:

| Folder | What is in it? |
| --- | --- |
| CAD | The CATIA parts and assembly, or the scripts that build them. |
| Resimler | The drawings. |
| Aktarım | STEP, IGES, STL and DXF files for other programs. |
| Excel | The tables of the design, the parts list and the bar cutting plan. |
| Raporlar | The design report, the maintenance handbook, the PDFs of the calculation pages, the MATLAB script and the project file. |
| Üretim | The production sheet of every part, the production plan and the prices you entered. |

The file `icindekiler.csv` is beside the folders. This list names every file, and every output that is not in the package with its reason. There the receiver sees what is missing.

The states on the tab {{ui package_tab_result}} mean the following:

| State | Meaning |
| --- | --- |
| {{ui package_state_read}} | The app opened the file again and could read what is in it. |
| {{ui package_state_size}} | The file is in its place and has the size of the list. Nobody looked inside it. |
| {{ui package_state_bad}} | The file is missing or cannot be read. Do not hand the package over, correct the cause and create it again. |
| {{ui package_state_gone}} | This output was not written. The reason is given in its row. |

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}}. Open this page and look at the table. If you have not built the parts in CATIA, the row {{ui package_group_cad}} gives the reason instead of a number of files. The row {{ui package_group_scripts}} takes their place. Create the package and open the design report in the folder Raporlar. The mass in the report must be {{value ct7.mass}}.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The package is not made | There is no design, or the inputs have changed since the calculation. | Calculate again on the page {{tool design.engine}}. |
| The CATIA parts were not taken | The last CATIA job was made for other parts. | Build the parts again on the page {{tool cad.parts}}. |
| A calculation is missing in the package | Nothing has been calculated on that page yet. | Open the page, calculate and create the package again. |

- The app does not write over an existing package. If you make a second package on the same day, a number is added to its name.
- The maintenance handbook goes into the package with your choices of the page {{tool production.maintenance}}. Choose the reliability there.
- A complete package does not mean that the design passes. The report names the checks that failed. Read them before you hand the package over.
