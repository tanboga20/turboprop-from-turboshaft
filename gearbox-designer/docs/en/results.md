[Documents](../README.md) · **English** · [Türkçe](../tr/results.md)

# Results and validation

## Which design do the example engines give?

<!-- sayi:engines_table -->

| Engine | Arrangement of the real gearbox | Arrangement the app chose | Mass | Speed divided by |
| --- | --- | --- | --- | --- |
| PT6A (1971 production standard, SAE 710433) | M2 | M2 | 36.5 kg | 15.05 |
| T56-A-1 (SAE 550075) | M1 | M1 | 287.4 kg | 12.53 |
| CT7-9B/-9C (TCDS) | M3 | M1 | 137.0 kg | 15.92 |
| M601E (TCDS) | not published | M1 | 47.5 kg | 14.92 |
| TWD-10B (TCDS) | not published | M1 | 64.5 kg | 13.41 |
| T700 (turboshaft, 1,200 shp) | none, example of converting a turboshaft | M1 | 76.9 kg | 12.90 |

<!-- /sayi -->

The mass is the one that these examples show after **Calculate**. At that moment the walls of the housing have not been sized yet. When you size them on the page **Housing and planets**, the mass changes, and most of the time it rises.

The table of labels below says what M0–M4 stand for. The app chooses the lightest design. This may not be the arrangement of the real gearbox.

![Arrangement comparison](../screenshots/en/5_arrangements.png)

## How close are the results to real gearboxes?

The published values of three real gearboxes were compared with the results of the app. In these calculations the app was given the real arrangement and the real number of planets:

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

What you should know when you read this table:

- The mass and the shaft diameter of the T56 are not its own. Both come from other gearboxes of the same family (NASA CR-168115 and NASA TM-87014).
- The value of the CT7-9 is only an upper limit. It is the difference in mass of two engines and includes other parts than the gearbox.
- The mass of the T56 is different in the table above. There the shafts and bearings were sized again for their working temperature. The validation calculation does not have this step.
- The overall ratio is not in this table, because it is not a result. It follows from the speeds of the engine and the propeller.

From this comparison the app gives each arrangement a label:

<!-- sayi:arrangements_table -->

| Arrangement | What is it? | Its label |
| --- | --- | --- |
| M0 | offset helical stage | experimental |
| M1 | offset first stage + planetary | validated |
| M2 | two planetary stages | experimental |
| M3 | two-path compound gearbox | experimental |
| M4 | single planetary stage | experimental |

<!-- /sayi -->

"Validated" does not mean "the result is right". It means that the stage ratios of this arrangement agreed with one real example. The gearbox mass of no engine has been validated yet. The page **Validation** gives the sources line by line.
