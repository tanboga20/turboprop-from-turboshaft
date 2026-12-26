# Comparison with real gearboxes

A calculation can be free of errors and still describe reality wrongly. This is why the app was compared with real gearboxes whose data are published. This chapter explains how the comparison was made, where it agreed and where it did not. All its rows are on the page {{tool design.validation}}.

## The gearboxes compared

| Example | Real arrangement | Published data |
| --- | --- | --- |
| T56-A-1 | M1 | The ratios of the two stages, and that the gears are spur gears (SAE 550075, PDF p. 2). The number of planets is that of the T56/501 gearbox of the same family (NASA TM-87014, PDF p. 19). |
| CT7-9B/-9C | M3 | The total ratio (EASA TCDS IM.E.010, PDF p. 15), the number of power paths (ASME 84-GT-257, PDF p. 6) and an upper limit of the mass. The stage ratios are not published. |
| PT6A (1971) | M2 | The tooth numbers, numbers of planets, modules, pressure angles and face widths of the two stages (SAE 710433, Table 2, PDF p. 5). |

No turboprop gearbox with published data was found for the arrangements M0 and M4. The single stage of M4 was checked separately with the first stage of the PT6 turboshaft. This compares one stage only and does not validate an arrangement.

## Two calculations

Every example is calculated twice:

- **Free calculation.** The arrangement, the propeller axis and the direction of rotation are left free. The result passes if the real arrangement comes out in the first two places.
- **Fixed arrangement.** The calculation is given the real arrangement and the number of planets of the real gearbox. The stage ratios may differ from the published ones by at most 10 per cent. The number of power paths must be exactly the same.

The app can also choose the number of planets itself. It then takes the lightest design. If this choice differs from the real gearbox, its result stands in a second row. This row does not change the mark of the arrangement.

The conditions “10 per cent” and “the first two places” are the app's own rules and come from no document.

An arrangement that passes both calculations on at least one real example is marked {{ui arch_label_validated}}. An arrangement that does not pass, or that has no example, is marked {{ui arch_label_experimental}}. An example that uses a looser limit than the default validates no arrangement.

{{shot method_validation_page}}

## The results

| Arrangement | Mark | Free calculation | Fixed arrangement |
| --- | --- | --- | --- |
| M0 | {{ui arch_label_experimental}} | no example | no example |
| M1 | {{ui arch_label_validated}} | passed (T56-A-1) | passed (T56-A-1) |
| M2 | {{ui arch_label_experimental}} | passed (PT6A), but does not validate it | failed (PT6A) |
| M3 | {{ui arch_label_experimental}} | passed (CT7-9) | failed (CT7-9) |
| M4 | {{ui arch_label_experimental}} | no example | no example |

{{shot method_validation_rows}}

### The T56-A-1 agreed

| Quantity | Published | The app (M1) |
| --- | --: | --: |
| Number of planets | 5 | {{value t56real.select.N}} |
| Ratio of the first stage | 3.125 | {{value t56real.select.u_1}} |
| Ratio of the second stage | 4.0 | {{value t56real.select.i_2}} |
| Outer diameter of the propeller shaft | 125 mm | {{value t56real.layout.shafts.d_o,prop}} |
| Mass | 254.9 kg | {{value t56real.mass}} |
| Mass, with the shaft arrangement of the real T56 | 254.9 kg | {{value t56real.real_shafts.mass}} |

The published shaft diameter and mass are not those of the T56-A-1 itself. Both come from other gearboxes of the same family. The diameter is that of the T56/501 (NASA TM-87014, PDF p. 19 and 21). The mass is that of the T56-A-14 (NASA CR-168115, PDF p. 105). These rows only inform. They do not decide the mark of the arrangement.

In the arrangement M1 the app found the number of planets of the real gearbox itself. Giving the number therefore does not change the result.

This result has three weak points:

- Arrangements that gave a design in the free calculation: {{value t56.arch.select.n_ranked}}. The real one came out as number {{value t56.arch.select.rank,M1}}. That alone is weak evidence.
- The first place depends on a bearing. The search found a lighter design in the arrangement M2, but it does not hold once it is warm. Its planet bearing then lasts {{value t56.reached.M2}}. The life asked for is {{value t56.asked.M2}}. With a longer-lived bearing M2 could come out first.
- The real number of planets comes from the table of the T56/501 gearbox of the same family (NASA TM-87014, PDF p. 19). The second stage of that gearbox has the ratio 4.33, that of the T56-A-1 has 4.0.

### The shafts of the real T56 have other bearing places

The propeller shaft of the real T56 is carried in another way than in the app (NASA TM-87014, PDF p. 21, Fig. 1). There are three differences:

- In the real gearbox the propeller shaft and the planet carrier are one part. The app joins the two with a coupling.
- In the real gearbox the rear bearing of the shaft stands behind the planets. The app puts it in the nose in front as well.
- The nose of the real gearbox is therefore short. Two bearings stand in it side by side.

The app weighs its own gearbox with this arrangement too. The gears, the shaft diameters and the bearings in front stay the same:

| What changes | Mass |
| --- | --: |
| The nose gets {{value t56real.real_shafts.cut}} shorter | {{value t56real.real_shafts.nose}} less |
| The coupling and the housing around it fall away | {{value t56real.real_shafts.coupling}} less |
| A bearing seat comes behind the planets | {{value t56real.real_shafts.rear}} more |

In the app the two bearings stand {{value t56real.real_shafts.span_app}} apart. In the real arrangement it would be {{value t56real.real_shafts.span}}. With a longer distance the bearings carry less.

This arrangement is only for the comparison. The app does not use it in a design. The natural frequency of the shaft was not calculated for this distance.

The comparison is not exact with this arrangement either. The published mass is that of the T56-A-14. The ratio of that gearbox is 13.54, that of the T56-A-1 is 12.5. It also gives the propeller a larger torque: 34.9 kNm, not 22.3 kNm. Measured by torque, the app's gearbox is even heavier than the table shows. It is not stated either which parts the published mass includes.

### The mass of the CT7-9 stayed below the upper limit

In the free calculation the rank of the real arrangement is {{value ct7.arch.select.rank,M3}}. The calculation with the fixed arrangement cannot pass, because no stage ratio is published to compare with.

The calculated mass of the M3 design is {{value ct7.arch.select.m_total,M3}}. The real gearbox has at most 170.5 kg. This value includes the accessory connections and the front support structure (EASA TCDS IM.E.010, Issue 10, p. 10). It is only an upper limit. A calculated mass below it does not validate the mass.

### The numbers of planets of the PT6A agreed, the stage ratios did not

The real gearbox of the PT6A has two planetary stages on the same axis. The app also puts this arrangement in first place. The numbers of planets are the same (3 and 5). The total ratio is almost the same too.

But the stage ratios differ from the published ones by 11 and 12 per cent. The limit is 10 per cent. The app divides the total ratio between the two stages so that the design becomes as light as possible. For this it chooses wide teeth. The teeth of the real gearbox are narrower: 29.7 mm in the first stage and 22.6 mm in the second (SAE 710433, Table 2, PDF p. 5).

Even if the ratios agreed, this example would not validate the arrangement, because one limit was loosened in it. The limit for the temperature of the oil leaving the plain planet bearing is {{value pt6a.in.T_oil_out_C}}. The default limit is 100 °C (ISO 7902-3:2026, Table 4). With that limit no bearing of the first stage passes all checks.

The new limit is not data of the engine. It is an assumption. It rests on the fact that aircraft bearings run hotter. In a NASA test of a planet bearing the oil entered at about 120 °C. In the bearing it warmed up by at most 30 °C (NTRS 20010033258, PDF p. 6). But a limit that was loosened to get a design cannot validate anything. The allowable pressure stays at {{value pt6a.in.p_plain_MPa}}.

In a design the app uses no profile shift and takes a pressure angle of 20°. In the PT6A this angle is 22.5° in the first stage and 25° in the second (SAE 710433, Table 2, PDF p. 5).

### The first stage of the PT6 turboshaft did not agree

The stage of M4 is checked with a planet bearing with rollers. None of the choices of tooth numbers that fit the ratio gives a suitable design. The reason is that the life of the planet bearing is much shorter than the life asked for.

### In the temperatures the planet bearing agreed, the gears did not

The calculated temperatures were compared with those measured in the main gearbox of the UH-60A helicopter (NASA TP-2911). The app allows a difference of 15 K at most. This limit is a rule of the app.

At full torque the planet bearing came out 6 K too cold, so it agreed. The sun gear came out 16 K and the ring gear 24 K too hot, so these two did not. The details are in the chapter {{tool calc.thermal}}.

### The check for scuffing agreed for all eight gears

Scuffing means that the teeth weld for an instant when the oil film breaks. The app made the same calculation for eight gears whose fate is published. One scuffed in a test. Seven ran sound for hours.

- The gear that scuffed came out above the mean scuffing temperature of its oil.
- The seven sound gears came out below it.

The index of the older method gives the wrong answer for half of these gears. So the app does not let it decide. The list of the gears and the sources are on the page {{tool design.validation}}.

The weak side of this test is that only one of the gears scuffed. Most of them are also small test gears of the same size.

## Comparison with ANSYS

The app calculates the housing with its own finite element solver. The same housings were also solved with ANSYS 2023 R1. ANSYS is a finite element program that is common in industry. The comparison answers two separate questions: Does the solver calculate correctly? Is the calculated model like the drawn housing?

### Does the solver calculate correctly?

The finite element method divides the housing into small pieces. The divided housing is called a mesh. Both programs got the same mesh, the same material and the same limit load. If they work correctly, they have to give the same result.

{{ansys same}}

Displacement, force, energy and tilt came out the same in both programs. The differences that remain have no meaning in engineering.

Only the last row of each engine shows a visible difference. Several elements meet at a point of the mesh. Each element gives a slightly different stress for that point. The two programs take the average of these values in different ways. Here the stress that the app finds is slightly larger.

### Is the model like the drawn housing?

The model of the app is a simple form of the housing. It has no details such as bolt holes. So the housings of the M601E and of the T700 were drawn in CATIA and solved in ANSYS with the same loads.

{{ansys housing}}

The ribs carry the highest stress of the housing. The end of a rib has a sharp corner. The stress there keeps growing as the mesh gets finer, so it has no definite value. For this reason the stress was read at the same distance from the corner in both models. This distance is measured in thicknesses of the rib.

{{ansys stress}}

In the table, “moment reversed” is the load case in which the propeller moment turns the other way. In two rows the rib of the drawn housing had a slightly higher stress than that of the app. So the app raises the stress that it finds in a rib. This covers the largest difference.

On the front wall, away from the ribs, the app finds too little stress. The stress of the drawn housing there is also less than half of what is allowed.

When the housing deforms under load, the bearing seats tilt a little. The tilt makes it harder for the teeth to meet evenly.

{{ansys tilt}}

The seats of the propeller shaft have the largest tilts. The app finds these tilts slightly too large, so it stays on the safe side. At the seat of the ring gear and at the middle seat of the intermediate shaft of the M601E it finds too little tilt. The tilt of these seats is much smaller than that of the propeller shaft.

The tilts of the M601E were calculated with the moment reversed, those of the T700 with the moment the other way. The tilts of the T700 and the stress of its front wall come from an earlier mesh. In that mesh the ends of the ribs were slightly different.

### What was not compared?

- The housings of only two engines were drawn and solved. For the other engines the difference can be another one.
- Only the front housing of the T700 was solved. Its middle and rear housings were not compared.
- The drawn housing of the T700 had no rounded corners.
- The finite element calculations of the teeth and of the planet carrier were not compared with ANSYS.
- This is not a test. Both programs can share the same wrong assumption. No stress measured on a real housing was found.

The whole gearbox that the app has drawn in CATIA can also be opened in ANSYS. {{ref cad_export}} explains how.

{{ansys assembly}}

## What do these results tell you?

- The **stage ratios** agreed with one real gearbox (M1). For the PT6A the stage ratios did not agree, only the numbers of planets did (M2).
- The **number of planets** agreed in both examples. The app itself found 3 and 5 planets for the PT6A and 5 for the T56-A-1. The arrangement of the CT7-9 (M3) has no planets.
- The **mass** is validated by no example. No published value was found for the mass of these three gearboxes themselves. In the T56-A-1 example the calculated mass is larger than the published mass of a gearbox of the same family.
- The **safety factors and lives** are not validated. The comparison has no row for these values.
- The **temperatures of the gears** are not validated. The app finds them too hot. The verdict on scuffing can therefore be a little too strict.
- In **planetary stages at high speed** the app is more cautious than real engines.

So the mark {{ui arch_label_validated}} does not mean “the result is right”. It means “with the real number of planets given, the stage ratios of this arrangement agreed with one real example”.

## How is the calculation itself checked?

Validation asks whether the result agrees with reality. Whether the calculation is free of errors is another question. For this, the T700 example is calculated again in every version of the app and compared with its known results. This calculation is given a face width ratio of {{value fixed.in.face_width_ratio}}. The number of choices of tooth numbers must be {{value fixed.teeth.rules.n_gap}}, the number of suitable designs {{value fixed.designs}} and the mass {{value fixed.mass}}. When the app looks for the ratio itself, it finds a lighter design: {{value study.mass}}.

Two tooth calculations are checked separately at the bottom of the page:

- **Micropitting** is compared with two published examples. For the fast gear the result is the same. For the slow test gear the app finds a thicker film than the paper. This difference is not on the safe side.
- **Fracture below the hard layer** has no published example with complete numbers that we could find. So the app also calculates the stresses in a second way and shows both results side by side.

> Note: The comparisons of the gearboxes are stored results. The temperatures and the tooth calculations are calculated again when the page opens. Your own design is not compared with them.
