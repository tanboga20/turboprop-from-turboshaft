**English** | [Türkçe](README.tr.md)

# From Turboshaft to Turboprop: the Power Transmission

[![MATLAB tests](https://github.com/tanboga20/turboprop-from-turboshaft/actions/workflows/matlab-tests.yml/badge.svg)](https://github.com/tanboga20/turboprop-from-turboshaft/actions/workflows/matlab-tests.yml) [![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=tanboga20/turboprop-from-turboshaft&file=try_it.m)

How do you turn a helicopter engine into an aircraft engine? A turboshaft's power turbine spins at 22,000 rpm; a propeller has to turn at 1,700 rpm. This repository designs everything in between for a 1,200 shp (895 kW) turboprop built on a T700-class core: the output shaft, a two-stage reduction gearbox (RGB), bearings, accessory drives and lubrication, from requirements to manufacturing drawings.

<p align="center">
  <img src="docs/figures/readme/gear_train.gif" width="720" alt="The gear train of the reduction gearbox turning at its true speed ratios">
  <br><em>The gear train at its true speed ratios: a helical pinion (31 teeth) drives the first-stage gear (110), whose sun (45) drives four planets (37) inside a fixed ring (119); the carrier turns the propeller. 22,000 rpm in, 1,700 rpm out.</em>
</p>

<p align="center">
  <img src="docs/figures/overview/cutaway_en.png" width="820" alt="Where the design sits in the engine">
  <br><em>Blue is designed in this work; grey is the given gas generator.</em>
</p>

This is an individual design study by Hamit Tanboğa. It follows an aero-engine design process with four reviews (SRR, PDR, CDR, final). Nothing is manufactured, and nothing here is meant for use on a real aircraft.

## The result in 30 seconds

| | |
| --- | --- |
| Gearbox | Offset helical first stage + four-planet planetary stage, 31/110 \| 45/37/119, **12.93:1** |
| Torque | 389 N·m in, 5,030 N·m out |
| Mass | **109.72 kg** against a 110 kg limit (propeller shaft and accessory drives included) |
| Efficiency | **98.71 %** |
| Requirements | 69 tracked: 34 met, 19 met in part, 7 open (need tests), 9 waiting for supplier data |
| Safety | Fault tree, 100-mode FMEA, 7 critical parts, damage tolerance, fire |
| Tools | 238 MATLAB files with 20 test suites, Python cross-checks, CATIA V5 parts built by script from the calculations |
| Report | 53-page final report in [English](docs/final_report_en.pdf) and [Turkish](docs/final_report_tr.pdf) |

<p align="center">
  <img src="docs/figures/readme/rgb_internals.png" width="45%" alt="Inside the gearbox">
  <img src="docs/figures/readme/modules.gif" width="45%" alt="The gearbox comes apart in modules">
  <br><em>Left: inside the gearbox. Right: the modules that come off the aircraft separately (removal and refit planned at 7.3 h).</em>
</p>

## Try it yourself

**No software needed**

- **Rotate the gearbox in your browser:** open [`cad/rgb_assembly_3d.stl`](cad/rgb_assembly_3d.stl); GitHub shows it in a 3D viewer.
- **Read the design story:** the [final report](docs/final_report_en.pdf), or the one-page [phase notes](docs/notes/).
- **Open the CAD in a free viewer:** every part and the whole assembly are in [`cad/step/`](cad/step/) as STEP files (FreeCAD, eDrawings, CAD Assistant).

**With MATLAB (R2023b or newer)**, on your computer or in the browser with the MATLAB Online button above

```matlab
% in the repository folder
setup          % adds the tools to the path
try_it         % size a gearbox for your own engine (about 15 s)
run_all_tests  % check every tool against its independent reference values
```

[`try_it.m`](try_it.m) runs the study's sizing tool on your numbers. Change the power, the turbine and propeller speeds, the planet count, the gear steel or the bearing life; it scans every valid tooth combination (over 6,000 for the baseline), rates the gears with a simplified ISO 6336, sizes the planet bearings, checks the shafts and critical speeds, and prints the lightest gearbox for 3, 4 and 5 planets. Ready-made scenarios are in the file: a stronger engine, a faster propeller, three planets only, a cheaper steel.

[`run_all_tests.m`](run_all_tests.m) runs all 20 test suites and prints one table. The housing and dynamics finite element steps need the PDE Toolbox; the two longest (steps 3.5 and 3.6, about 1.5 h together) run only with `run_all_tests('full')`.

**With CATIA V5 (R19 or newer)**

The parts are not drawn by hand. MATLAB writes the design values (`calc/cad_export/cx_export.m` → `cad/params/*.txt`), and one VBScript per part builds, weighs and saves it in CATIA, so the model always matches the calculation. Change a value, rerun the script, get a new part. Commands and the build order are in [`cad/README.md`](cad/README.md).

<p align="center"><img src="docs/figures/readme/parts_from_calc.png" width="760" alt="Parts built in CATIA from the calculation values"></p>

## Why a T700, and why this power class?

The study asks what it takes to turn a turboshaft into a turboprop, and which reduction gearbox to design for it. A T700-class core is the demonstrator engine. The target is a 1,200 shp (895 kW) flat-rated turboprop driving a pusher propeller from the rear, the power class of the PT6A-67A, which serves as the reference engine for power, propeller speed and mass. The idea has a precedent: GE's CT7 turboprop family is exactly this conversion, which gives public data to check against.

- **Power to spare is useful.** The T700-GE-700 makes about 1,622 shp; flat-rating it at 1,200 shp keeps take-off power on hot days and up to 45,000 ft, the highest altitude the study assumes.
- **A local supply chain.** TEI produces the T700 under licence in Eskişehir ([T700-TEI-701D](https://www.tei.com.tr/en/projects/ait-mro/t700-tei-701d-2584)), shared with the T-70 helicopter fleet.
- **The honest cost.** The converted engine comes out about 85.3 kg heavier than the PT6A-67A (step 3.12). Whether better fuel burn pays that back on long flights needs an engine cycle study that is outside this work.

## How the design was checked

- **Two independent implementations.** Every MATLAB tool has a separate Python reference, and the 20 test suites compare them value by value (pass within 0.1 %). This shows the code does what the method says. It does not by itself show the method is right, so:
- **Checks against the standards and by hand.** [`docs/verification/`](docs/verification/) has the results of running the gear and bearing tools on the worked examples of the ISO technical reports, and hand checks of the main numbers.
- **The known limits** are written down, not hidden: the mass margin is only 0.28 kg; the fire seals (SAF-05) are open; the engine mount reaction (7.45 kN·m) is above the 6.4 kN·m interface value and not rechecked; the CATIA model does not yet carry the last Phase 3 detail changes (open item OI-16: flange bolt circle 308 mm, damping-ring groove, nose parts P116 to P120).

## Drawings and GD&T: where they stand

The geometric tolerances are designed and analysed: datum schemes chosen by function, 34 GD&T callouts to ASME Y14.5-2018 for 9 parts ([`manufacturing/gdt_v1.csv`](manufacturing/gdt_v1.csv)) and 72 tolerances from fits, splines, gear grades and Monte Carlo stack-ups ([`manufacturing/tolerances_v1.csv`](manufacturing/tolerances_v1.csv)). Four representative sheets carry them: the planet P107, the carrier with the propeller shaft P103, the planetary case P101 and the assembly ([`cad/drawings/`](cad/drawings/)). On these sheets the tolerances are a callout table beside the views, not yet feature control frames on the views. **In progress:** the drawing set is being redrawn with the symbols on the views and extended to every manufactured part.

<p align="center"><img src="docs/figures/readme/assembly_section.png" width="760" alt="Section of the assembly drawing with item balloons"><br><em>Section of the assembly drawing.</em></p>

## Repository layout

| Folder | Content |
| --- | --- |
| [`docs/`](docs/) | Final report (English and Turkish), figures, one-page phase notes, verification notes |
| [`requirements/`](requirements/) | Requirements v1 to v4, traceability, compliance, verification and test plan |
| [`calc/`](calc/) | MATLAB design tools (one folder per step), their tests and the Python references |
| [`rotordynamics/`](rotordynamics/) | Rotordynamics models built with [ROSS](https://github.com/petrobras/ross) (Python) |
| [`cad/`](cad/) | CATIA parts, assembly, STEP files, drawings and the scripts that build them |
| [`manufacturing/`](manufacturing/) | Bill of materials, materials, processes, routes, GD&T and tolerances |
| [`safety/`](safety/) | Fault tree, FMEA, critical parts, damage tolerance, fire |
| [`maintenance/`](maintenance/) | Maintenance tasks, borescope access, condition monitoring thresholds |
| [`comparison/`](comparison/) | Comparison with the CT7-9 and the PT6A-67A |

## Data and method

- Public sources only: EASA type certificate data sheets, NASA technical reports, patents, U.S. Army manuals and manufacturer brochures; every number in the reports cites its source. Licensed ISO standards were used from the author's copies and are not in the repository.
- SI units throughout; shp and rpm where the sources use them. Every report and README is in Turkish and English.
- **Method note:** the requirements, trade-offs and all design decisions are Hamit Tanboğa's. The calculation tools, CAD scripts and report drafts were developed with the help of an AI assistant and reviewed by the author; every MATLAB tool is checked against an independent Python reference.

---

© 2026 Hamit Tanboğa. You are welcome to read, run and learn from this work; please ask before reusing it elsewhere.
