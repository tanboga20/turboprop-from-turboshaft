**English** · [Türkçe](README.tr.md)

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/banner_en_dark.svg">
    <img src="docs/images/banner_en_light.svg" alt="Turboprop Gearbox Designer" width="100%">
  </picture>
</p>

<p align="center">
  A free MATLAB app for the preliminary design of the gearbox between a turboprop engine and its propeller.<br>
  For students of aviation and for engineers at the start of a project.
</p>

<p align="center">
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest"><img src="docs/images/badge_release_en.svg" alt="Latest release" height="20"></a>
  <a href="#requirements"><img src="docs/images/badge_matlab.svg" alt="MATLAB R2023b" height="20"></a>
  <a href="LICENSE"><img src="docs/images/badge_licence_en.svg" alt="Licence: BSD 3-Clause" height="20"></a>
</p>

<p align="center">
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest"><b>Download</b></a> &nbsp;·&nbsp;
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest/download/User_Manual-1.0.0.pdf"><b>User manual</b></a> &nbsp;·&nbsp;
  <a href="#your-first-gearbox"><b>First example</b></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="The gearbox designed for the CT7-9 example, with its housing opened: the engine side on the left, the propeller side on the right" width="880">
  <br>
  <sub>The gearbox the app designs for the CT7-9 example, with its housing opened. It is not a copy of the engine's real gearbox. On the left you see the engine side, on the right the propeller side without the ring gear and the planet carrier. The scripts of the app built this model in CATIA V5.</sub>
</p>

## From engine data to drawings

The output shaft of a turboprop engine can turn tens of thousands of times a minute. The propeller has to turn much more slowly. The gearbox between them lowers the speed and raises the torque by the same ratio.

You enter the data of the engine and the propeller. The app sizes the gearbox and shows every step of the calculation. Then it prepares the model, the drawings and the reports of the same design.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/steps_en_dark.svg">
    <img src="docs/images/steps_en_light.svg" alt="Six steps: engine and propeller data, arrangement and gears, shafts, bearings and housing, checks and FEA, model and drawings, production and reports" width="100%">
  </picture>
</p>

The menus, the reports and the manual are in English and Turkish. The app has <!-- sayi:pages -->67<!-- /sayi --> pages. The [list of the pages](docs/en/pages.md) says what each group does.

## What it does

### Design

The app tries five gear arrangements and lists those that suit, from light to heavy. It sizes the gears, the shafts, the bearings and the housing. Every step has its formula, its inputs, its result and its source.

![Design result: the chosen gearbox with its tooth counts and its mass](docs/screenshots/en/1_result.png)

On the page **3D view and motion** you turn the gearbox around and watch the gears move.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/gears_dark.gif">
    <img src="docs/images/gears_light.gif" alt="The gears of a designed gearbox turn: two planetary stages, one behind the other, drive the propeller shaft" width="560">
  </picture>
  <br>
  <sub>The gearbox of the PT6A example. The gears turn at their true ratios.</sub>
</p>

### Checks

The page **Full check** compares the design with <!-- sayi:conditions -->100<!-- /sayi --> conditions asked for in aviation. You read which are met, which are not, and why. A condition the app cannot calculate is listed as open, not as passed.

![Full check: the answer at the top, the conditions below it](docs/screenshots/en/6_audit.png)

### Finite element analysis

The tooth root, the planet carrier and the housing are calculated by finite element analysis (FEA). This method divides a part into small elements and finds the stress in each of them. The results of the example engines come with the app.

![FEA results: the stress in a tooth root](docs/screenshots/en/4_fea.png)

### CATIA and drawings

The parts and the assembly are built in CATIA V5. Without CATIA, the app writes the scripts that build them. You see the drawings with their dimensions and tolerances in the app and save them as PDF. The page **Export** writes the outlines of the parts as DXF, without dimensions.

<p align="center">
  <img src="docs/images/exploded.png" alt="All parts of the gearbox of the CT7-9 example, pulled apart along the axis" width="880">
  <br>
  <sub>The parts of the gearbox above, pulled apart along the axis. The app writes this second assembly too.</sub>
</p>

![Drawings: a sheet with its dimensions](docs/screenshots/en/7_drawings.png)

### Production

The app writes a manufacturing route, an inspection plan and a cost for the parts. It also prepares the heat treatment, a bar cutting plan, production sheets and a maintenance plan.

![Manufacturing route of a part](docs/screenshots/en/8_route.png)

### Reports

The report is saved as HTML and PDF, and all the results as one Excel file. The app also writes a MATLAB script that calculates the design again. The page **Create production package** gathers all these files in one folder.

![Calculation steps. The report has the same steps](docs/screenshots/en/3_steps.png)

## How close are the results to real gearboxes?

The published values of three real gearboxes were compared with the results of the app. In these calculations the app was given the real arrangement and the real number of planets.

<!-- sayi:compare_table -->

| Engine | Value | Published | App | Difference of the app |
| --- | --- | --- | --- | --- |
| PT6A (1971 production standard, SAE 710433) | Stage ratio (stage 1) | 5.33 | 4.76 | 10.7% smaller |
| PT6A (1971 production standard, SAE 710433) | Planet count (stage 1) | 3 | 3 | the same |
| PT6A (1971 production standard, SAE 710433) | Stage ratio (stage 2) | 2.83 | 3.16 | 11.7% larger |
| PT6A (1971 production standard, SAE 710433) | Planet count (stage 2) | 5 | 5 | the same |
| T56-A-1 (SAE 550075) | Stage ratio (stage 1) | 3.12 | 3.13 | 0.2% larger |
| T56-A-1 (SAE 550075) | Stage ratio (stage 2) | 4.00 | 4.00 | the same |
| T56-A-1 (SAE 550075) | Planet count (stage 2) | 5 | 5 | the same |
| T56-A-1 (SAE 550075) | Outer diameter of the propeller shaft | 125 mm | 140 mm | 12.0% larger |
| T56-A-1 (SAE 550075) | Gearbox mass (the published value is that of another gearbox of the family) | 254.9 kg | 287.4 kg | 12.7% larger |
| CT7-9B/-9C (TCDS) | Power paths | 2 | 2 | the same |
| CT7-9B/-9C (TCDS) | Gearbox mass (the published value is only an upper bound) | 170.5 kg | 144.6 kg | only an upper limit |

<!-- /sayi -->

**The gearbox mass of no engine has been validated yet.** The mass and the shaft diameter of the T56 come from other gearboxes of the same family. The mass of the CT7-9 is only an upper limit. The page [Results and validation](docs/en/results.md) gives the sources and the designs of all the example engines.

### Comparison with ANSYS

The calculation of the housing was compared with ANSYS in two ways. First both programs got the same mesh and the same loads. Displacements, forces and tilts came out the same in both. Then the housings of the M601E and of the T700 were drawn in CATIA and solved in ANSYS. The stresses below were found at the limit load.

<!-- sayi:ansys_table -->

| Engine | Value | App | ANSYS, drawn housing | Difference of the app |
| --- | --- | --- | --- | --- |
| M601E (TCDS) | Rib, 1 thickness away from the corner, moment reversed | 99.0 MPa | 99.9 MPa | 0.9% smaller |
| M601E (TCDS) | Rib, 1.4 thicknesses away from the corner, moment reversed | 93.1 MPa | 92.6 MPa | 0.5% larger |
| T700 (turboshaft, 1,200 shp) | Rib, 1 thickness away from the corner | 77.5 MPa | 72.8 MPa | 6.5% larger |
| T700 (turboshaft, 1,200 shp) | Rib, 1 thickness away from the corner, moment reversed | 76.1 MPa | 77.0 MPa | 1.2% smaller |
| T700 (turboshaft, 1,200 shp) | Front wall, away from the ribs | 26.7 MPa | 38.7 MPa | 31.0% smaller |

<!-- /sayi -->

In two rows the rib of the drawn housing had a slightly higher stress. So the app raises the stress that it finds in a rib. On the front wall the app finds too little stress. The stress there is less than half of what is allowed in the drawn housing too.

Only these two engines were tried. Of the T700 only the front housing was solved. The chapter on validation in the manual has the whole comparison.

<p align="center">
  <img src="docs/images/ansys_housing.png" alt="Stress of the housing of the M601E, drawn in CATIA and solved in ANSYS. The largest stresses are at the ends of the ribs" width="49%">
  <img src="docs/images/ansys_assembly.png" alt="The gearbox that the app had drawn for the M601E, open in ANSYS" width="49%">
</p>

## Start in three steps

**1. Download the file for your computer** from the [download page](https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest).

| What is on your computer? | File |
| --- | --- |
| No MATLAB | `GearboxDesigner-…-Kurulum.exe` |
| MATLAB Runtime R2023b | `GearboxDesigner-…-exe.zip` |
| MATLAB R2023b | `GearboxDesigner-….mltbx` |

**2. Open it.** The installer also downloads the free MATLAB Runtime of MathWorks. In MATLAB, double-click the `.mltbx` file, then type `GearboxDesigner` in the command window.

**3. Choose an example** and press **Calculate**.

The program is not signed. Windows may therefore show a blue window when you open it for the first time. Click **More info**, then **Run anyway**.

To start from the source code, open MATLAB R2023b in the folder of this repository and type:

```matlab
GearboxDesigner
```

### Your first gearbox

1. On the page **Engine and mission**, choose the PT6A row in the **Example** list. All the fields are filled.
2. Press **Calculate**. The calculation takes about 1 to 9 minutes, depending on the engine and the computer.
3. The page **Design result** opens by itself. Read the arrangement, the tooth counts and the mass on the card. Look at the warnings below it too.
4. Turn the gearbox around on the page **3D view and motion**.
5. Choose a step on the page **Calculation steps**. There you see where a result comes from.
6. Go back to **Engine and mission**, change an input and press **Calculate** again. The button **Why?** beside the difference in mass explains it.
7. Save a PDF on the page **Report**.

## Requirements

| Task | Ready program (.exe) | With MATLAB R2023b |
| --- | --- | --- |
| Design, all calculation pages, drawing preview, production, reports | No add-on | No add-on |
| FEA of the tooth root and the planet carrier, sizing of the carrier plates (the housing FEA needs no add-on) | No add-on | Partial Differential Equation Toolbox |
| Second method for torsional vibration | No add-on | Simulink, Simscape and Simscape Driveline |
| PDF file of the report | Microsoft Edge | Microsoft Edge |
| CATIA files of the parts, the assembly and the drawings | CATIA V5 | CATIA V5 |

You need Windows 10 or Windows 11 (64 bit). DXF files need no CATIA.

## What it does not do

- **It is a preliminary design, not an approval for production.** The app is not certified. A part that will fly needs a detailed calculation, tests and the approval of the authority.
- **It cannot calculate every condition.** It has no calculation for <!-- sayi:conditions_open -->17<!-- /sayi --> of the conditions of the full check. Blade loss, bird strike, fire and lightning are among them.
- **It searches five arrangements only.** There are no bevel gears, no differential arrangement and no planetary stage with a fixed carrier.
- **It has no FEA for shafts, bearings and connections.** These are calculated with formulas.

The [full list of the limits](docs/en/limits.md) gives the reasons.

## What is where?

| Folder or file | What is in it? |
| --- | --- |
| `GearboxDesigner.m` | The window of the app. This is where it starts. |
| `+gbd`, `sizing` | The calculations, the pages, the drawings and the reports |
| `data`, `cad_templates` | Engines, propellers, materials and texts, each value with its source |
| `manual` | The source of the user manual |
| `tests` | The automatic tests |
| `docs` | [Documents](docs/README.md) and the pictures of this page |
| `tools`, `build_exe.m` | Scripts that make the manual, the pictures and the files for the download |

## Take part, cite, licence

**A fault, an idea or a question?** [Open an issue](https://github.com/tanboga20/turboprop-gearbox-designer/issues/new/choose). [CONTRIBUTING.md](CONTRIBUTING.md) says how to report a fault and how to change the code.

**Citation.** If you use the app in your work, you can cite it like this. The button **Cite this repository** on GitHub gives the same as BibTeX.

> Hamit Tanboğa, *Turboprop Gearbox Preliminary Design (GearboxDesigner)*, version <!-- sayi:version -->1.0.0<!-- /sayi -->, <https://github.com/tanboga20/turboprop-gearbox-designer>

**Licence.** The source code is under the [BSD 3-Clause licence](LICENSE). The ready program also contains parts of the MATLAB Runtime of MathWorks. Their terms are in the file `LICENSE-exe.txt` of the download.

**Sources.** The calculations use the methods of standards such as ISO 6336, ISO 281, ISO 7902, ISO 286, DIN 3990 and AGMA 6123. The text of the standards is not in the app. The data of the engines comes from SAE papers, NASA reports and EASA documents. In the app the source of every number stands beside it.

**Author.** Hamit Tanboğa, space engineering student at Istanbul Technical University. What is new in each version is in the [CHANGELOG](CHANGELOG.md).
