# {{tool calc.planetary}}

## What it does

This page calculates a planetary stage as a whole. The stage has a sun, planets, a ring and a carrier. The sun is the input and the carrier is the output. The ring is fixed to the housing and does not turn. The page answers these questions in order:

- Can a stage be built with these tooth counts? Do the planets fit in without touching each other?
- What is the gear ratio of the stage? At which speed do the carrier and the planets turn?
- Do the sun–planet and planet–ring meshes carry the torque?
- Does the roller bearing inside the planet last long enough?

## When to use it

- Use it when you choose the tooth counts of a planetary stage by hand. Many tooth counts give the same ratio, but only some of them can be assembled. The app tells you this before the strength calculation.
- Use it to change a planetary stage of the design and see the result. You can change the number of planets, the module or the face width. The button {{ui page_from_design}} brings the values.
- Use it to see what sets the limit, the planet bearing or the teeth.

If plain bearings carry the planets, calculate the bearing on the page {{tool calc.plainbearing}}. For a mesh with profile shift go to the page {{tool calc.gearpair}}.

## Inputs

{{inputs calc.planetary}}

### How do you choose the tooth counts?

1. Choose the gear ratio: $i = 1 + z_{r}/z_{s}$. The ratio grows as the sun gets smaller. But a sun with few teeth is undercut, and its contact stress rises.
2. The sun and the ring set the tooth count of the planet: $z_{p} = (z_{r} - z_{s})/2$. This must be a whole number.
3. Look at the assembly condition. If $(z_{s} + z_{r})/N$ is not a whole number, equally spaced planets cannot be put in place.
4. When you raise the number of planets, look at the tooth tips of neighbouring planets. There must also be room between them for the post of the carrier.

### What changes the result most

- {{ui planetary_in_Np}}: The force is divided between the planets. With four or more planets the load is not shared equally. If you leave the field $K_{\gamma}$ empty, the app takes the value from the table of the design calculation.
- {{ui planetary_in_m_mm}}: If the tooth counts stay the same, all diameters grow with the module. This makes the teeth stronger than any other change, and it also adds the most mass.
- {{ui planetary_in_ns_rpm}}: The faster the carrier turns, the larger is the centrifugal force of the planets. The planet bearing carries this force. It grows with the square of the speed.
- {{ui planetary_in_mission}}: The fatigue of the teeth and of the planet bearing is added up over the whole mission profile. The take-off is short, but its large torque can use up most of the life. If the gearbox runs at full torque for its whole life, enter 0.85 for {{ui planetary_in_ZNT}} and {{ui planetary_in_YNT}}.

### Values from the design

Every planetary stage of the design is a row of the list. The teeth, the loads, the mission profile, the proportions of the planet bearing and the required limits come together.

> Note: For a stage taken from the design, some results differ a little from those on the page {{tool design.trace}}. The design calculates the ring with its full tooth height. A full tooth touches the root of the planet, so this page shortens the teeth of the ring as far as needed. The safety factors of the planet–ring mesh change for this reason.

## Step by step

1. Enter the tooth counts and the number of planets. Leave the field {{ui planetary_in_dar_mm}} empty. The app shortens the teeth of the ring until they no longer touch the root of the planet.
2. Enter the torque and the speed of the sun. If a parallel stage comes before it, enter the torque and speed of the gear of that stage.
3. Press {{ui page_compute}}.
4. Look at the layout drawing. Solid lines are the pitch circles, dashed lines are the tooth tips. The marked dimension is the gap between two neighbouring planets.
5. Look at the first checks: the assembly condition, the common axis and the neighbouring planets. If one of them fails, do not go on to the strength.
6. Compare the safety factors of the two meshes. Correct the smaller one first.
7. Look at the checks {{ui planetary_chk_L10_mis}} and {{ui planetary_chk_s0}}.

{{shot calc_planetary_page}}

## Reading the result

{{results calc.planetary}}

### Which mesh sets the limit?

In one turn every tooth of the sun is loaded as many times as there are planets. The sun is small, so it also has the highest contact stress. The concave teeth of the ring wrap around the tooth of the planet. The contact stress of the planet–ring mesh is therefore much lower. For this reason the ring can be made of a cheaper steel. The default strength limits are chosen in the same way.

At the tooth root the planet is in the hardest position. In one turn first the sun and then the ring loads its tooth. The two forces bend the tooth in opposite directions. This is why the factor {{ui planetary_in_YMp}} is below 1.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui planetary_chk_assembly}} | Set the number of planets to the value of the warning. Or change the tooth counts of the sun and the ring. |
| {{ui planetary_chk_coaxial}} | Set the tooth count of the ring to the value of the warning. |
| {{ui planetary_chk_neighbour}} | Reduce the number of planets. Or make the sun larger and the planet smaller, the gear ratio then falls. |
| Pitting safety of the sun–planet mesh | Increase the module or the face width. The safety factor is proportional to the module, but it follows only the square root of the width. |
| {{ui planetary_chk_rim}} | Make the rim of the planet thicker. The planet bearing then gets smaller. |
| {{ui planetary_chk_L10_mis}} | If the teeth set the load, increase the face width. If the centrifugal force sets it, make the planet lighter. The warning tells you which one it is. |
| {{ui planetary_chk_mesh_sweep}} | Increase the tooth count of the gear with fewer teeth. If you entered the tip diameter of the ring by hand, clear the field. |

> Caution: A larger face width does not always make the bearing last longer. A wide planet is heavy, and its centrifugal force grows too. With a fast carrier the life becomes shorter again beyond a certain width.

### Formulas

{{panel calc.planetary formulas}}

## Example

This stage is the second stage of the example gearbox. It takes the torque of the gear in the chapter {{tool calc.gearpair}} to the propeller. The torque of the sun is {{value first.in.Ts_Nm}}, its speed is {{value first.in.ns_rpm}}. The tooth counts are {{value first.in.zs}}, {{value first.in.zp}} and {{value first.in.zr}}. These are the default values of the page.

{{given first}}

{{results calc.planetary first headline}}

This stage can be built, and its gear ratio is {{value first.row.i}}. The speed of the carrier is {{value first.row.n_c}}, which suits a propeller. The strength is not enough, though. The pitting safety factor of the sun–planet mesh is {{value first.check.S_H_sp}}, which is below its limit. The tooth root safety factor of the planet is only just above its limit: {{value first.check.S_F2_sp}}.

{{results calc.planetary first warnings}}

The pitting safety grows with the square root of the face width. If you change only the width, it must become about 1.7 times as large. It is better to increase the module and the width a little together.

{{given stage2}}

{{results calc.planetary stage2 headline}}

The pitting safety factor is now {{value stage2.check.S_H_sp}}, and all checks pass. The next chapters use these values:

- the tangential force of one planet {{value stage2.row.F_t}},
- the load of the planet bearing {{value stage2.row.P100}}: {{value stage2.row.F_gear}} comes from the teeth and, at a right angle to it, {{value stage2.row.F_c}} from the centrifugal force,
- the speed of the planet relative to the carrier {{value stage2.row.n_p_rel}}.

The life of the planet bearing is {{value stage2.check.L10_mis}}. This is far above the required life. The teeth set the limit of this stage, not the bearing.

{{drawing calc.planetary stage2 1}}

## Limits and common problems

{{coverage calc.planetary}}

{{panel calc.planetary scope}}

### Questions often asked

- **Why does the bearing life of a stage from the design differ a little from the page {{tool design.trace}}?** The design calculation uses the same geometry factor for every bearing. This page calculates the factor from the size of the rollers. A note on the page gives both lives side by side.
- **What do I do if the ring turns and the carrier is fixed?** This page calculates only a fixed ring. For a stage with a fixed carrier, calculate the sun–planet and planet–ring meshes one by one on the page {{tool calc.gearpair}}.
- **Why is the strength not evaluated when I enter six planets?** The field {{ui planetary_in_Kgam}} is empty, and the table of the design calculation has no row for six planets. Enter a value whose source you know.
