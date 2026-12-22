# {{tool calc.planetary}}

## What it does

It calculates a stage of sun, planets, ring and carrier as a whole. The sun is the input, the ring is fixed to the housing,
the carrier is the output. The tool answers these questions in turn:

- Do these tooth numbers make a stage, and do the planets fit without touching each other?
- What is the ratio of the stage, and how fast do the carrier and the planets turn?
- Do the sun–planet and the planet–ring mesh carry the torque?
- Does the roller bearing inside the planet live long enough?

## When to use it

- When you choose the tooth numbers of a planetary stage by hand. Only some of the many sets that give a ratio can be
  assembled; the tool says so before any strength calculation.
- To open the planetary stage of the design and see what happens when the number of planets, the module or the face width
  changes. The button {{ui page_from_design}} brings the values.
- To see whether the planet bearing or the teeth are at the limit.

If you want to carry the planets on plain bearings, calculate the bearing in {{tool calc.plainbearing}}. For a mesh with
profile shift go to {{tool calc.gearpair}}.

## Inputs

{{inputs calc.planetary}}

### How to choose the tooth numbers

1. Choose the ratio: $i = 1 + z_{r}/z_{s}$. A small sun makes the ratio large; but very few teeth on the sun lead to
   undercut and to high contact stress.
2. The tooth number of the planet follows from the ratio, you cannot choose it: $z_{p} = (z_{r} - z_{s})/2$ has to be a
   whole number.
3. Check the assembly: if $(z_{s} + z_{r})/N$ is not a whole number, equally spaced planets do not fit the teeth at once.
4. When you add planets, look at the tips of neighbouring planets. There also has to be room for a carrier post between them.

### What changes the result most

- {{ui planetary_in_Np}}: the force is divided between the planets. With four and five planets the load is not shared
  evenly; if you leave the field $K_{\gamma}$ empty, the tool applies the increase of the design's table.
- {{ui planetary_in_m_mm}}: with the same tooth numbers all diameters grow with it. It strengthens the teeth most, and it
  also adds the most mass.
- {{ui planetary_in_ns_rpm}}: as the carrier turns faster, the planets are thrown outwards and this force loads the planet
  bearing. It grows with the square of the speed.
- {{ui planetary_in_mission}}: the bearing life is summed over the whole mission. The take-off torque lasts a short time but
  can use up most of the life.

### Values from the design

Every planetary stage of the design is a choice in the list. Teeth, loads, mission, the ratios of the planet bearing and the
requirements come together.

> Note: A stage taken from the design has a finding in the check {{ui planetary_chk_ring_root_form}}, and the strength of the
> planet–ring mesh is not evaluated. The reason: the design cuts the ring with a full addendum, and the tip of this tooth
> enters the root of the planet a little. Empty the field {{ui planetary_in_dar_mm}} and compute again; the tool shortens
> the tip as much as needed.

## Step by step

1. Enter the tooth numbers and the number of planets. Leave the field {{ui planetary_in_dar_mm}} empty; the tool shortens
   the tooth of the ring just enough to stay clear of the root of the planet.
2. Enter the torque and the speed of the sun. After a parallel stage they are the torque and speed of the gear of that stage.
3. Press {{ui page_compute}}.
4. Look at the drawing of the layout: full lines are the reference circles, dashed lines the tooth tips. The marked gap is
   the one between two neighbouring planets.
5. Do not look at the strength numbers before the checks at the top of the list pass: the assembly condition, the
   coaxiality and the gap between neighbours.
6. Compare the safeties of the two meshes; make the change for the smaller one.
7. Look at the checks {{ui planetary_chk_L10_mis}} and {{ui planetary_chk_s0}}.

{{shot calc_planetary_page}}

## Reading the result

{{results calc.planetary}}

### Which mesh sets the limit

The sun is loaded once per planet in every turn, and because it is small the contact stress is highest there. The concave
flank of the ring wraps around the planet, so the contact stress in the planet–ring mesh is much lower. The ring can
therefore be made of a cheaper steel; the default strength limits show this.

In bending the planet has the hardest task. In one turn its tooth is loaded first by the sun, then by the ring, from two
opposite sides. This is why {{ui planetary_in_YMp}} is below 1.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui planetary_chk_assembly}} | Set the number of planets to the value of the warning, or change the teeth of the sun and the ring |
| {{ui planetary_chk_coaxial}} | Set the ring to the tooth number of the warning |
| {{ui planetary_chk_neighbour}} | Reduce the number of planets; or make the sun larger and the planet smaller, the ratio falls |
| Pitting of the sun–planet mesh | Increase the module or the face width; the width acts by its square root, the module in proportion |
| {{ui planetary_chk_rim}} | Make the rim of the planet thicker; the bearing gets smaller |
| {{ui planetary_chk_L10_mis}} | If the teeth set the load, increase the face width; if the centrifugal force does, make the planet lighter. The warning says which one it is |
| {{ui planetary_chk_mesh_sweep}} | Increase the tooth number of the gear with few teeth; if you typed the tip diameter of the ring, empty the field |

> Caution: More face width does not always save the bearing. A wider planet is heavier and its centrifugal force grows with
> it. With a fast carrier the bearing life gets shorter again beyond a certain width.

### Formulas

{{panel calc.planetary formulas}}

## Example

The second stage of the example gearbox takes the torque of the gear in the chapter {{tool calc.gearpair}} to the propeller.
The sun receives a torque of {{value first.in.Ts_Nm}} at {{value first.in.ns_rpm}}. The tooth numbers are
{{value first.in.zs}}, {{value first.in.zp}} and {{value first.in.zr}}; they are the default teeth of the page.

{{given first}}

{{results calc.planetary first headline}}

The stage can be built and its ratio is {{value first.row.i}}: the carrier turns at {{value first.row.n_c}}, a suitable speed
for a propeller. The strength is not enough. The pitting safety of the sun–planet mesh comes out as
{{value first.check.S_H_sp}}; the bending safety of the planet, {{value first.check.S_F2_sp}}, is also slightly below its
limit.

{{results calc.planetary first warnings}}

Bringing the pitting safety to its limit with the face width alone would take a tooth about twice as wide, because the width
acts by its square root. It is better to increase the module and the width together, a little each.

{{given stage2}}

{{results calc.planetary stage2 headline}}

Now the pitting safety is {{value stage2.check.S_H_sp}} and all checks pass. The next chapters will need these values:

- tangential force per planet {{value stage2.row.F_t}},
- load on the planet bearing {{value stage2.row.P100}}: {{value stage2.row.F_gear}} from the teeth and, at a right angle to it,
  {{value stage2.row.F_c}} from the centrifugal force,
- speed of the planet relative to the carrier {{value stage2.row.n_p_rel}}.

The mission life of the planet bearing, {{value stage2.check.L10_mis}}, is far above the life asked for. The teeth set the
limit of this stage, not the bearing.

{{drawing calc.planetary stage2 1}}

## Limits and common problems

{{coverage calc.planetary}}

{{panel calc.planetary scope}}

### Common questions

- **Why does the bearing life of a stage taken from the design differ a little from the calculation trace?** The design
  takes a constant bearing factor, this tool calculates it from the dimensions of the bearing. A note on the page gives the
  ratio of the two.
- **What if the ring turns and the carrier is fixed?** The tool calculates the fixed ring only. For a fixed carrier
  calculate the sun–planet and the planet–ring mesh separately in {{tool calc.gearpair}}.
- **Why is the strength not calculated with six planets?** The field {{ui planetary_in_Kgam}} is empty, and the design's
  table does not cover six planets. Enter a value whose source you know.
