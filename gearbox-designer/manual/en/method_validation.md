# Comparison with real gearboxes

A calculation can be free of errors and still describe reality wrongly. This is why the app was compared with real gearboxes whose data are published. This chapter explains how the comparison was made, where it agreed and where it did not. All its rows are on the page {{tool design.validation}}.

## The gearboxes compared

| Example | Real arrangement | Published data |
| --- | --- | --- |
| T56-A-1 | M1 | The ratios of the two stages, and that the gears are spur gears (SAE 550075, PDF p. 2). The number of planets is taken from a patent (US 2,936,655, PDF p. 3–4). The patent does not name the T56. |
| CT7-9B/-9C | M3 | The total ratio (EASA TCDS IM.E.010, PDF p. 15), the number of power paths (ASME 84-GT-257, PDF p. 6) and an upper limit of the mass. The stage ratios are not published. |
| PT6A (1971) | M2 | The tooth numbers, numbers of planets, modules, pressure angles and face widths of the two stages (SAE 710433, Table 2, PDF p. 5). |

No turboprop gearbox with published data was found for the arrangements M0 and M4. The single stage of M4 was checked separately with the first stage of the PT6 turboshaft. This compares one stage only and does not validate an arrangement.

## Two calculations

Every example is calculated twice:

- **Free calculation.** The arrangement, the propeller axis and the direction of rotation are left free. The result passes if the real arrangement comes out in the first two places.
- **Fixed arrangement.** Only the real arrangement is calculated. The stage ratios may differ from the published ones by at most 10 per cent. The numbers of planets and power paths must be exactly the same.

The conditions “10 per cent” and “the first two places” are the app's own rules and come from no document.

An arrangement that passes both calculations on at least one real example is marked {{ui arch_label_validated}}. An arrangement that does not pass, or that has no example, is marked {{ui arch_label_experimental}}. An example that uses a looser limit than the default validates no arrangement.

{{shot method_validation_page}}

## The results

| Arrangement | Mark | Free calculation | Fixed arrangement |
| --- | --- | --- | --- |
| M0 | {{ui arch_label_experimental}} | no example | no example |
| M1 | {{ui arch_label_validated}} | passed (T56-A-1) | passed (T56-A-1) |
| M2 | {{ui arch_label_experimental}} | passed (PT6A), but does not validate it | passed (PT6A), but does not validate it |
| M3 | {{ui arch_label_experimental}} | passed (CT7-9) | failed (CT7-9) |
| M4 | {{ui arch_label_experimental}} | no example | no example |

{{shot method_validation_rows}}

### The T56-A-1 agreed

| Quantity | Published | App |
| --- | --: | --: |
| Ratio of the first stage | 3.125 | {{value t56.select.u_1}} |
| Ratio of the second stage | 4.0 | {{value t56.select.i_2}} |
| Number of planets | 5 | {{value t56.select.N}} |

This result has two weak points. In the free calculation only {{value t56.arch.select.n_ranked}} arrangements gave a design. So a place among the first two proves nothing. The number of planets comes from a patent too, not from a document of the T56 itself.

### The mass of the CT7-9 stayed below the upper limit

In the free calculation the rank of the real arrangement is {{value ct7.arch.select.rank,M3}}. The calculation with the fixed arrangement cannot pass, because no stage ratio is published to compare with.

The calculated mass of the M3 design is {{value ct7.arch.select.m_total,M3}}. The real gearbox has at most 170.5 kg. This value includes the accessory connections and the front support structure (EASA TCDS IM.E.010, Issue 10, p. 10). It is only an upper limit. A calculated mass below it does not validate the mass.

### The ratios of the PT6A agreed, but with an assumption

The real gearbox of the PT6A has two planetary stages on the same axis. The app also puts this arrangement in first place. The stage ratios differ from the published ones by less than 7 per cent. The numbers of planets are the same (3 and 5).

This result still does not validate the arrangement, because one limit was loosened in the example. The limit for the temperature of the oil leaving the plain planet bearing is {{value pt6a.in.T_oil_out_C}}. The default limit is 100 °C (ISO 7902-3:2026, Table 4). With that limit no bearing of the first stage passes all checks.

The new limit is not data of the engine. It is an assumption. It rests on the fact that aircraft bearings run hotter. In a NASA test of a planet bearing the oil entered at about 120 °C. In the bearing it warmed up by at most 30 °C (NTRS 20010033258, PDF p. 6). But a limit that was loosened to get a design cannot validate anything. The allowable pressure stays at {{value pt6a.in.p_plain_MPa}}.

In a design the app uses no profile shift and takes a pressure angle of 20°. In the PT6A this angle is 22.5° in the first stage and 25° in the second (SAE 710433, Table 2, PDF p. 5).

### The first stage of the PT6 turboshaft did not agree

The stage of M4 is checked with a planet bearing with rollers. None of the choices of tooth numbers that fit the ratio gives a suitable design. The reason is that the life of the planet bearing is much shorter than the life asked for.

## What do these results tell you?

- The **stage ratios and the number of planets** agreed with one real gearbox (M1). They also agreed for the PT6A, but only with a loosened limit (M2).
- The **mass** is validated by no example. No published value was found for the mass of these three gearboxes themselves. In the T56-A-1 example the calculated mass is larger than the published mass of a gearbox of the same family.
- The **safety factors and lives** are not validated. The comparison has no row for these values.
- In **planetary stages at high speed** the app is more cautious than real engines.

So the mark {{ui arch_label_validated}} does not mean “the result is right”. It means “the stage ratios and the number of planets of this arrangement were compared with one real example, and they agreed”.

## How is the calculation itself checked?

Validation asks whether the result agrees with reality. Whether the calculation is free of errors is another question. For this, the T700 example is calculated again in every version of the app and compared with its known results. The number of choices of tooth numbers must be {{value study.teeth.rules.n_gap}}, the number of suitable designs {{value study.designs}} and the mass {{value study.mass}}.

> Note: The comparisons on the page are stored results. Your own design is not compared with them.
