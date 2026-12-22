# Validation and labels

That a calculation is done correctly does not mean that it describes reality correctly. The app has therefore been compared with real gearboxes whose data are published. This chapter explains how the comparison was made, where it held and where it did not. All the comparisons stand line by line in the {{tool design.validation}} tool.

## The gearboxes compared

| Example | Real architecture | Published data |
| --- | --- | --- |
| T56-A-1 | M1 | The ratios of the two stages and that the gears are spur (SAE 550075, PDF p. 2). The planet count is inferred from a patent (US 2,936,655, PDF p. 3–4); the patent does not name the T56. |
| CT7-9B/-9C | M3 | The overall ratio (EASA TCDS IM.E.010, PDF p. 15), the number of power paths (ASME 84-GT-257, PDF p. 6), an upper bound of the mass. The stage ratios are not published. |
| PT6A (1971) | M2 | The tooth counts, planet counts, modules, pressure angles and face widths of the two stages (SAE 710433, Table 2, PDF p. 5). |

For M0 and M4 no turboprop gearbox with published data was found. The single stage of M4 was tested separately with the first stage of the PT6 turboshaft. This test compares one stage only, so it gives no label.

## Two runs

Each example is computed twice:

- **The free run.** The architecture, the axis and the direction of rotation are left free. Does the app place the real architecture among the first two?
- **The forced run.** The real architecture is forced. Do the stage ratios the app finds deviate from the published ones by 10 per cent at most? Are the numbers of planets and power paths exactly the same?

The criteria “10 per cent” and “among the first two” are the app's own rule and come from no document.

An architecture that passes both runs on at least one real example gets the label {{ui arch_label_validated}}. The label of an architecture that does not pass, or that has no example, is {{ui arch_label_experimental}}.

{{shot method_validation_page}}

## The results

| Architecture | Label | Free run | Forced run |
| --- | --- | --- | --- |
| M0 | {{ui arch_label_experimental}} | no example | no example |
| M1 | {{ui arch_label_validated}} | passed (T56-A-1) | passed (T56-A-1) |
| M2 | {{ui arch_label_experimental}} | failed (PT6A) | failed (PT6A) |
| M3 | {{ui arch_label_experimental}} | passed (CT7-9) | failed (CT7-9) |
| M4 | {{ui arch_label_experimental}} | no example | no example |

### T56-A-1: it held

| Quantity | Published | App |
| --- | --: | --: |
| Ratio of the first stage | 3.125 | {{value t56.select.u_1}} |
| Ratio of the second stage | 4.0 | {{value t56.select.i_2}} |
| Planet count | 5 | {{value t56.select.N}} |

This result has two weak points. In the free run only {{value t56.arch.select.n_ranked}} architectures gave a design, so a place among the first two is no achievement. And the planet count comes from a patent, not from a document of the T56 itself.

### CT7-9: the ratio held, the mass did not

In the free run the app gives the real architecture rank {{value ct7.arch.select.rank,M3}}. The forced run cannot pass, because no stage ratio is published to compare with.

The total mass of the M3 design found is {{value ct7.arch.select.m_total,M3}}. The real gearbox has 170.5 kg at most, even together with its accessory pads and the front structure (EASA TCDS IM.E.010, Issue 10, p. 10). The app finds this gearbox heavier than it is.

### PT6A: it did not hold

The real gearbox of the PT6A is two coaxial planetary stages. The app finds no design with this architecture. Almost all the pairs of tooth sets fail at the same condition: in the plain planet bearing of the first stage the mean pressure exceeds the allowed {{value pt6a.in.p_plain_MPa}}.

This does not show that the PT6A is designed wrongly. The limit of the app is for general machinery (ISO 7902-3:2026, Table 3). A bearing proven by tests can run at a higher pressure: NASA's 45 mm test bearing ran at 9.4 MPa (NTRS 20010033258). The limit was left unchanged in the example on purpose: a limit changed to make the result fit is no validation.

The app also uses no profile shift and takes a pressure angle of 20°. In the first stage of the PT6A this angle is 22.5°, in the second 25° (SAE 710433, Table 2, PDF p. 5).

### The first stage of the PT6 turboshaft: it did not hold

The stage of M4 is tested with roller planet bearings. None of the tooth sets that fit the ratio can be sized, because the life of the planet bearing stays far below the life asked for.

### Temperatures: the planet bearing held, the gears did not

The temperature calculation was compared with values measured in the main gearbox of the UH-60A helicopter (NASA TP-2911). The limit is 15 K and is the app's own rule. At full torque the planet bearing came out 6 K too cold and stayed inside the limit. The sun gear came out 16 K too hot and the ring gear 21 K, so both are outside it. The details are in the chapter {{tool calc.thermal}}.

## What these results say

- The **stage ratios and the planet count** held on one real gearbox (M1).
- The **mass** is validated on no example. No weighed gearbox is at hand, and against the only upper bound the app came out too high.
- The **safety factors and the lives** are not validated. The comparison has no line for these values.
- The **gear temperatures** are not validated. The app finds them too hot. This makes most verdicts stricter. Where it makes one milder, the app looks at the bad end of the range.
- In **planetary stages at high speed** the app is more conservative than real engines.

The label {{ui arch_label_validated}} therefore does not mean “the result is right”. It means “the main dimensions of this architecture were compared with one real example, and they held”.

## How the calculation itself was checked

Validation is about reality, checking is about the calculation itself. The search and sizing steps of M1 use the tested calculation of an earlier project (turboprop-from-turboshaft). The T700 study is computed again in every version and its result compared with that of the earlier project: the same {{value study.teeth.rules.n_gap}} tooth sets, the same {{value study.designs}} valid designs and the same mass, {{value study.mass}}.

> Note: The comparisons on the page are recorded data. Only the temperatures are calculated again when the page opens. Your own design is not compared with them.
