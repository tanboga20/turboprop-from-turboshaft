[Documents](../README.md) · **English** · [Türkçe](../tr/limits.md)

# Limits of the app

- **It is a preliminary design, not an approval for production.** The app is not certified. A part that will fly needs a detailed calculation, tests and the approval of the authority.
- **It cannot calculate every condition.** It has no calculation for <!-- sayi:conditions_open -->17<!-- /sayi --> of the conditions of the full check. Blade loss, bird strike, fire and lightning are among them. The page gives the reason for each.
- **Some checks give no certain answer.** If the method cannot decide, the app says that the result is not certain. If data is missing, it says "Not evaluated". Neither counts as passed.
- **It does not calculate how strongly the housing vibrates.** If a natural frequency of the housing is close to a frequency of the gears or the propeller, the question of vibration stays open.
- **It does not copy the shaft layout of the T56.** The real gearbox has no long nose. The app puts both bearings of the propeller shaft in such a nose. This is one reason why the calculated mass is larger.
- **It searches five arrangements only.** There are no bevel gears, no differential arrangement and no planetary stage with a fixed carrier.
- **The search uses a simple gear method.** The load factors are assumptions, and there is no profile shift. The detailed calculation is on the pages **Gear pair** and **Planetary stage**.
- **It has no FEA for shafts, bearings and connections.** These are calculated with formulas.
- **Missing engine data is filled with estimates.** A value that is not published is marked "assumption" or "estimate". If you know a better value, enter it.

## What needs which program?

| Task | Ready program (.exe) | With MATLAB |
| --- | --- | --- |
| Design, all calculation pages, drawing preview, production, reports | No add-on | No add-on |
| FEA of the tooth root, the planet carrier and the housing | No add-on | Partial Differential Equation Toolbox |
| Second method for torsional vibration | No add-on | Simulink, Simscape and Simscape Driveline |
| PDF file of the report | Microsoft Edge | Microsoft Edge |
| CATIA files of the parts, the assembly and the drawings | CATIA V5 | CATIA V5 |

DXF files need no CATIA. The app was tried with CATIA V5 R19. The material file and the script for ANSYS have not been tried inside ANSYS yet.
