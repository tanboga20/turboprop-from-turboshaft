# {{tool cad.ansys}}

## What it does

ANSYS is a widely used program that calculates the stress in parts. This page writes a ready folder that solves the housing in ANSYS. You double-click a file in the folder and it does the rest. At the end, the results of ANSYS stand beside those of the app in one table.

In this way you check the housing with an independent program.

The package covers the housing and the propeller shaft. The other shafts, gears and planet carriers will follow in a later version.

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
| {{ui ansyspack_mount}} | How stiff the engine mount is against a tilt. If you leave it empty, the mount is taken as stiff. Only `4_PERVANE.bat` uses it. |
| {{ui ansyspack_src_what}}, {{ui ansyspack_src_mapdl}}, {{ui ansyspack_src_workbench}}, {{ui ansyspack_src_isil}}, {{ui ansyspack_src_pervane}} | The table of what ANSYS gets in each file, and where it comes from. |
| {{ui ansyspack_write}} | Solves the housing once more and writes the folder. |
| {{ui ansyspack_open}} | Opens the folder of the last package. |
| {{ui ansyspack_tab_results}} | The tab that shows the results of ANSYS. |
| {{ui ansyspack_results}} | Lets you choose the folder of a package and reads its results. |
| The two lists beside {{ui ansyspack_results}} | The first chooses whose results you see, `1_MAPDL.bat`, `2_WORKBENCH.bat`, `3_ISIL.bat` or `4_PERVANE.bat`. The second chooses the load set. For the heat it chooses the heat transfer of the oil. |
| The bold text above the table | The kind of comparison. {{ui compare_same_inputs}} checks the solving only. {{ui compare_own_model}} checks the model itself too. |
| {{ui ansyspack_head_what}}, {{ui ansyspack_head_where}} | Tell what is compared and at which place of the housing. |
| {{ui ansyspack_head_app}}, {{ui ansyspack_head_ansys}} | The values the two programs found. |
| {{ui ansyspack_head_diff}} | Shows by how many per cent the result of ANSYS is larger. |
| {{ui ansyspack_head_allowed}} | The highest stress allowed at this place. |
| {{ui cadpages_tab_guide}} | The tab with a short guide to this page. |

{{shot cad_ansys_page}}

## Step by step

1. Choose a folder with {{ui ui_out_choose}} (1).
2. Press {{ui ansyspack_write}} (2). This can take a few minutes.
3. Press {{ui ansyspack_open}} (3) and read the file `BENI_OKU.txt`. Its second half is in English.
4. Double-click `1_MAPDL.bat`. ANSYS solves the housing without a window.
5. To look at the housing in ANSYS, double-click `2_WORKBENCH.bat` too. It sets up the project, solves it and saves it.
6. For the temperature of the housing, double-click `3_ISIL.bat`.
7. To solve the housing together with the propeller shaft and the turning propeller, double-click `4_PERVANE.bat`.
8. On this page go to the tab {{ui ansyspack_tab_results}}, press {{ui ansyspack_results}} and choose the folder.

## Reading the result

ANSYS does not get the displacements, stresses and temperatures the app found. This table shows what it gets, and where that comes from:

| What? | `1_MAPDL.bat` | `2_WORKBENCH.bat` | `3_ISIL.bat` | `4_PERVANE.bat` |
| --- | --- | --- | --- | --- |
| Shape | Plain shape of the app | Shape in CATIA, if there is a STEP file of the assembly | Plain shape of the app | Plain shape and the propeller shaft of the drawing |
| Mesh | From the app | Made by ANSYS, if there is a STEP file | From the app | Housing from the app, shaft by ANSYS |
| Support | Fixed at the engine rim | Fixed at the engine rim | Only kept from drifting away, free to expand | Fixed at the rim, or with the give you enter |
| Material | From the app | From the app | From the app | From the app |
| Load | Bearing forces of the app | Bearing forces of the app | Heat of the bearings, oil and air | Forces of the gears and of the propeller |
| What does it check? | The solving only | The solving, the shape and the mesh | The solving only | The bearing forces, the give and the critical speed |

`1_MAPDL.bat` finds almost no difference, because mesh and forces are the same. This only shows that the solving is right. The bearing forces come from the shaft calculation of the app. `4_PERVANE.bat` checks those of the propeller shaft. The package does not check those of the other shafts.

`1_MAPDL.bat` should find the same displacements and reactions. Stresses can differ by a few per cent, because the two programs average the stress of neighbouring elements in different ways.

With `2_WORKBENCH.bat` the differences are larger. It makes a new mesh if there is a STEP file. It also spreads the load of a seat round the whole seat. The app puts the load of a roller bearing on the pressed half of its seat. So ANSYS can find a lower stress in the bearing hubs. The difference is largest in the ring at the end of the nose. Go by the value of the app there.

The housing of the M601E, drawn in CATIA, is an example. At the limit load the highest stress in the ribs was 89.9 MPa in the app and 82.7 MPa in ANSYS. The largest displacement was 0.217 mm in the app and 0.162 mm in ANSYS.

### The heat

ANSYS gets only the mesh, the material, the heat of the bearings, and the temperature and heat transfer of oil and air. Heat transfer is the heat a surface exchanges per degree of difference.

`3_ISIL.bat` checks that the app solves the equations correctly and puts the heat in the right place. It does not show that the heat transfer, the heat of the bearings and the plain shape are right, because they come from the app.

If there is a STEP file of the assembly, `2_WORKBENCH.bat` solves the heat too. The shape then comes from CATIA and the mesh from ANSYS. So the plain shape is checked as well.

The heat transfer of the oil is an assumption. So `3_ISIL.bat` also calculates with a low and a high value. The difference shows how much the temperature hangs on this assumption. For the housing of the M601E both programs found a mean temperature of 114.3 °C. It was 111.1 °C with the low value and 116.8 °C with the high one.

### The propeller shaft and the turning propeller

`4_PERVANE.bat` solves the housing together with the propeller shaft, its bearings and the propeller. The shaft has the diameters of the drawing. The bearings are springs with a stiffness calculated by ISO 16281:2025. The propeller is a point with a mass and moments of inertia.

ANSYS gets the forces of the gears and of the propeller. It finds the bearing forces by itself. The app only gives how a roller bearing presses on its seat. The bearing presses more on the loaded half of the seat. The table puts the bearing forces beside those of the app. Equal stresses show that the forces and the solving are right. The mesh is the same in both programs, so they say nothing about it.

The table answers two more questions:

- How far does the shaft bend? A larger slope spoils the contact of the gears.
- Where is the critical speed? There the shaft turns as fast as it vibrates by itself. A design stays away from it.

The columns show the effect of the give step by step. In the first one, bearings and housing are stiff. Then the bearings give, and at last the housing too.

The hub of the propeller does not bend in this model. The app lets the shaft go on to the middle of the propeller. This is why the critical speed of the first two columns can be higher than that of the app.

The propeller shaft rests on two roller bearings. The give does not change the forces of the bearings of such a shaft. It changes the slope of the shaft and the critical speed.

The M601E is again an example. At the limit load the forces of the bearings differ by 0.3 % at most. The highest stress of the housing is 99.0 MPa in the app and 98.8 MPa in ANSYS. The propeller moves sideways by 0.73 mm in the stiff model and by 1.07 mm in the housing that gives. The critical speed the way of the propeller falls from 21,571 rpm to 10,702 rpm. The propeller turns at 2080 rpm, so the critical speed is still five times as high.

The app takes the critical speed with bearings that give and a stiff housing. Once the housing gives too, the value falls. For five engines solved in ANSYS between 29 % and 63 % of the value of the app remained. So the full check calculates once more with a soft housing. If the margin is not kept there, it does not take the result as certain. Then use the result of this file.

### The allowed stress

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
- The weight of the housing itself is not given as a load.
- The four load sets hold no temperature differences. `3_ISIL.bat` solves them in a calculation of their own.
- A propeller that swings with the air is not covered. This is called whirl flutter and needs a calculation of its own.
- `4_PERVANE.bat` leaves out the clearance and the preload of the bearings. Clearance can lower the critical speed at a light load.
- If there is no `4_PERVANE.bat` in the folder, the mass or the moment of inertia of the propeller is not known. Enter both in the inputs of the design.
- If there is no `3_ISIL.bat` in the folder, the app could not calculate the temperature of the housing. The page {{tool advanced.housingtherm}} says why.
- If the design changes, write the package again.
