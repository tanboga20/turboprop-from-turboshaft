# {{tool calc.efficiency}}

## What it does

It calculates how much of the power that enters the gearbox turns into heat, and where this heat arises. It adds up three
sources separately:

- **mesh:** the tooth flanks slide on each other; the loss grows with the load,
- **bearing:** one part grows with the load, another with the speed and the oil,
- **windage:** fast gears stir the oily air; it depends on speed and diameter only.

The efficiency comes out close to one hundred per cent and differs little between two good designs. What a designer really
looks for is the heat: all of the loss goes into the oil and asks for a cooler. The result of this tool is the input of
{{tool calc.lube}}.

## When to use it

- Before you size the lubrication system.
- To compare two architectures or two designs by their efficiency. The button {{ui page_from_design}} writes all meshes,
  bearings and turning gears into the tables.
- To see how much the efficiency falls at the part load of cruise.

## Inputs

{{inputs calc.efficiency}}

### Three tables

When you fill them by hand, every row is one part and the columns stand in the order of the page.

- {{ui efficiency_in_eff_mesh}}: a planetary stage needs two rows, one with the sun and one with the ring. In both gear 1 is
  the planet, its speed is relative to the carrier and the count is the number of planets. The torque is the one the planet
  carries in that mesh.
- {{ui efficiency_in_eff_brg}}: the load that changes with the torque and the load that does not have separate columns. For a
  planet bearing the second one is the centrifugal force; the load share does not reduce it.
- {{ui efficiency_in_eff_disc}}: here the speed is relative to the housing. The carrier is written as a turning part too, a
  ring at rest is not.

Set the count of the sample rows you do not use to 0.

### Load share

{{ui efficiency_in_fT_pct}} scales the torque and leaves the speed as it is. A turboprop works this way: the propeller speed
stays constant and the power changes with the blade angle.

### Values from the design

There is one choice: the whole design at its maximum continuous power. The three tables fill with all parts. The design does not
name bearings, so the mean diameter of the main bearings is estimated from the catalogue; if you have chosen the bearing in
{{tool calc.bearing}}, write its value into the table. The oil, its temperature and the roughness do not come from the design.

## Step by step

1. If you have a design, press {{ui page_from_design}}; if not, fill in the three tables.
2. Enter the input power and the oil temperature. The temperature is the mean of the oil inlet and outlet.
3. Press {{ui page_compute}}.
4. Find the largest loss in the first drawing. The second drawing is the change of the efficiency with the load share.
5. Take the heat that goes into the oil over to {{tool calc.lube}}.
6. Add the pump power you find there to the value in the field {{ui efficiency_in_Pextra_W}} and compute once more.

{{shot calc_efficiency_page}}

## Reading the result

{{results calc.efficiency}}

### How good is it

The loss of one mesh is a very small part of the power it carries. If one item is much larger than the others, first check
the torque and the speed in the table; the tool also warns about a row that does not agree with the input power.

### Part load

When the power halves, the loss does not halve. The windage does not change at all, and the part of the bearing loss that
comes from the speed stays. The efficiency in cruise is therefore a little lower than at take-off, but there is less heat, so
take-off and climb decide the cooler.

### Reducing the loss

| Source | What helps |
| --- | --- |
| Mesh | A smaller module with more teeth reduces the sliding; smoother flanks and a suitable oil reduce the friction |
| Bearing | A bearing of smaller diameter; avoiding an oil thicker than needed |
| Windage | A smaller diameter and a narrow gear; the speed grows with the diameter, so the effect is large |

Warmer oil is thinner. The bearing and windage losses fall, but the oil film gets thinner too. Choose the oil temperature for
the bearing life and the limit of the oil, not for the efficiency.

> Caution: The note on the range of the tests appears for every aircraft gear, because the friction relation was measured on
> much slower gears. Use the result with a margin when you choose a cooler.

### Formulas

{{panel calc.efficiency formulas}}

## Example

Let us add up all losses of the example gearbox. The gears are those of the chapters {{tool calc.gearpair}} and
{{tool calc.planetary}}, the bearings those of {{tool calc.bearing}}. The load of the four-point bearing is written into the
table as one and a half times the axial force; the source of the input says so. A mean diameter is assumed for the bearings
of the input shaft, and the bearings of the propeller shaft are left out to keep the example short.

{{given gearbox}}

The numbers of the tables stand in the order of the columns on the page. For a mesh: the two tooth numbers, module, helix
angle, width, whether gear 2 is a ring (1 yes, 0 no), torque and speed of gear 1, count. For a bearing: mean diameter, speed,
load that changes with the torque, constant load, the two loss factors, count. For a turning gear: diameter, width, speed,
count.

{{results calc.efficiency gearbox headline}}

{{drawing calc.efficiency gearbox 1}}

Of an input power of {{value gearbox.in.P_kW}}, {{value gearbox.row.P_loss}} turn into heat:

- meshes {{value gearbox.row.P_mesh}},
- bearings {{value gearbox.row.P_brg}},
- windage {{value gearbox.row.P_wind}}.

The largest single item are the sun–planet meshes. Most of the windage comes from the large gear of the first stage: it is
large in diameter and turns fast.

### At half load

Let us set the load share to {{value half.in.fT_pct}}.

{{results calc.efficiency half headline}}

The loss becomes {{value half.row.P_loss}}; the power has halved, while the loss has fallen by less than half. The windage
stays the same.

### With the pumps

The example of the chapter {{tool calc.lube}} gives the power of the two oil pumps. Let us write the rounded value,
{{value pumps.in.Pextra_W}}, into the field {{ui efficiency_in_Pextra_W}}.

{{results calc.efficiency pumps headline}}

The pumps alone take more power than all of the windage. A report that calculates the efficiency from the gears only forgets
this part.

## Limits and common problems

{{coverage calc.efficiency}}

{{panel calc.efficiency scope}}

### Common questions

- **What if I multiply the efficiencies of the stages?** You come close to the same result. The tool adds up losses, so that
  you can see where the heat comes from.
- **A warning says that a mesh row does not agree with the power.** See whether the torque is written per mesh. With three
  planets the torque of the sun is divided by three.
- **I changed the oil and the efficiency hardly changed.** This is what to expect. The oil acts mainly on the bearing life and
  on cold starting.
