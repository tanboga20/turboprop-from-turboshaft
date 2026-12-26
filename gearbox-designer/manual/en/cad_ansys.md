# {{tool cad.ansys}}

## What it does

ANSYS is a widely used program that calculates the stress in parts. This page writes a ready folder that solves the housing in ANSYS. You double-click a file in the folder and it does the rest. At the end, the results of ANSYS stand beside those of the app in one table.

In this way you check the housing with an independent program.

The package covers the housing alone. Shafts, gears and planet carriers will follow in a later version.

## When to use it

Use it after you have sized the housing on the page {{tool cad.mounts}}. CATIA is not needed. Writing the package does not need ANSYS either: you can take the folder to a computer that has it.

It has to be ANSYS 2023 R1 or later, with a licence.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui ansyspack_tab_write}} | The tab that shows what the package holds and writes it. |
| {{ui cadpages_folder}} | The place where the package is written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui ansyspack_write}} | Solves the housing once more and writes the folder. |
| {{ui ansyspack_open}} | Opens the folder of the last package. |
| {{ui ansyspack_tab_results}} | The tab that shows the results of ANSYS. |
| {{ui ansyspack_results}} | Lets you choose the folder of a package and reads its results. |
| The two lists beside {{ui ansyspack_results}} | The first chooses whose results you see, `1_MAPDL.bat` or `2_WORKBENCH.bat`. The second chooses the load set. |
| {{ui ansyspack_head_what}}, {{ui ansyspack_head_where}} | Tell what is compared and at which place of the housing. |
| {{ui ansyspack_head_app}}, {{ui ansyspack_head_ansys}} | The values the two programs found. |
| {{ui ansyspack_head_diff}} | Shows by how many per cent the result of ANSYS is larger. |
| {{ui ansyspack_head_allowed}} | The highest stress allowed at this place. |
| {{ui cadpages_tab_guide}} | The tab with a short guide to this page. |

{{shot cad_ansys_page}}

## Step by step

1. Choose a folder with {{ui ui_out_choose}} (1).
2. Press {{ui ansyspack_write}} (2). This can take a minute or two.
3. Press {{ui ansyspack_open}} (3) and read the file `BENI_OKU.txt`. Its second half is in English.
4. Double-click `1_MAPDL.bat`. ANSYS solves the housing without a window.
5. To look at the housing in ANSYS, double-click `2_WORKBENCH.bat` too. It sets up the project, solves it and saves it.
6. On this page go to the tab {{ui ansyspack_tab_results}}, press {{ui ansyspack_results}} and choose the folder.

## Reading the result

The two files check two different things:

| File | What does it solve? | What does it check? |
| --- | --- | --- |
| `1_MAPDL.bat` | The mesh of the app itself | Whether the app solves the equations correctly |
| `2_WORKBENCH.bat` | The housing from CATIA, if there is a STEP file of the assembly | Whether the simplified shape in the app is good enough |

`1_MAPDL.bat` should find the same displacements and reactions. Stresses can differ by a few per cent, because the two programs average the stress of neighbouring elements in different ways.

With `2_WORKBENCH.bat` the differences are larger. It makes a new mesh if there is a STEP file. It also spreads the load of a seat round the whole seat. The app puts the load of a roller bearing on the pressed half of its seat. So ANSYS can find a lower stress in the bearing hubs. The difference is largest in the ring at the end of the nose. Go by the value of the app there.

The housing of the M601E, drawn in CATIA, is an example. At the limit load the highest stress in the ribs was 89.9 MPa in the app and 82.7 MPa in ANSYS. The largest displacement was 0.217 mm in the app and 0.162 mm in ANSYS.

A red value is above the allowed stress. First look at which load set and which place it belongs to.

The page {{tool cad.export}} writes the STEP file of the assembly. If it exists, the package takes it by itself.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Press {{ui ansyspack_write}} and open the folder. If you have ANSYS, run `1_MAPDL.bat`. At the end, the displacements in the file `karsilastirma_mapdl.txt` in the folder sonuc should differ by almost nothing.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The window says ANSYS was not found | This computer has no ANSYS 2023 R1 or later. | Take the folder to a computer that has ANSYS. |
| The window reports a licence problem | There is no licence, or it cannot be reached. | Open ANSYS itself and try a solution there. |
| There are too many nodes | The free student version solves at most 128,000 nodes. The mesh of the housing is mostly larger. | Use ANSYS with a full licence. You can also solve the housing from CATIA with a coarser mesh. To do so, set the first number in the line SIZES to 15, in the file `kur.py` in the folder betik. |

- The housing is held at the rim where it meets the engine. Bolts and seals are not in the model.
- The weight of the housing itself and temperature differences are not given as loads.
- If the design changes, write the package again.
