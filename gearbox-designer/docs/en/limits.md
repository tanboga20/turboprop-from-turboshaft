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
- **It does not lock a bearing liner against turning.** Only the tight fit holds the liner in the housing. The sources also ask for a lock, for example a pin (AMCP 706-201, p. 7-3 and MIL-T-5955C, 3.4.4). You must add this lock. A pin does not replace the tight fit. AMCP 706-201 asks for a liner that is still tight at its hottest.
- **It does not count an outer ring that gets loose when hot, nor the clearance inside the bearing, in the check of the teeth.** When the housing warms up, the outer ring of a bearing gets loose in its liner. In large and hot seats this clearance is more than 0.1 mm. A pin keeps the ring from turning, but the clearance stays. The ring lies against its bore in the direction of the force. When the two seats move by different amounts, the shaft tilts and the load gathers at one end of the teeth. We calculated this separately for the designs of the six engines in the library. With the loosest seats the face load factor K_Hβ rises in all six, in the worst one to 2.6 times its value (PT6). The teeth of none of the six designs then have the safety asked for. The T56 is 2 % short, the others are 19 % to 47 % short. When the outer ring sits tightly in a bore of class P6, this rise stays below 4 %. But that alone is not enough. The clearance left inside the bearing tilts the shaft in the same way. Even with tight rings, a middle clearance inside the bearings leaves the teeth 9 % to 44 % short. The way out is to make both smaller together (Dudley's Handbook, 4th edition, p. 592).
- **Missing engine data is filled with estimates.** A value that is not published is marked "assumption" or "estimate". If you know a better value, enter it.

## What needs which program?

| Task | Ready program (.exe) | With MATLAB |
| --- | --- | --- |
| Design, all calculation pages, drawing preview, production, reports | No add-on | No add-on |
| FEA of the tooth root, the planet carrier and the housing | No add-on | Partial Differential Equation Toolbox |
| Second method for torsional vibration | No add-on | Simulink, Simscape and Simscape Driveline |
| PDF file of the report | Microsoft Edge | Microsoft Edge |
| CATIA files of the parts, the assembly and the drawings | CATIA V5 | CATIA V5 |

DXF files need no CATIA. The app was tried with CATIA V5 R19. The material file and the script for ANSYS were tried with ANSYS 2023 R1, only on the gearbox of the M601E. Every part got the right material.
