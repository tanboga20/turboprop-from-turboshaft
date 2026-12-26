# {{tool calc.efficiency}}

## What it does

This page calculates how much of the power that enters the gearbox turns into heat. It also shows where the heat is made. It adds up three sources separately:

- **Gear mesh:** The tooth flanks slide on each other. This loss grows with the load.
- **Rolling bearing:** One part of the loss grows with the load. The other part grows with the speed and with the thickness of the oil.
- **Windage:** Fast gears stir the oily air. This loss depends only on the speed and the diameter.

The efficiency is close to one hundred per cent and changes little between two good designs. What really matters in the design is the heat. All of the loss goes into the oil, and a cooler has to cool the oil. The page {{tool calc.lube}} takes the heat from here as an input.

## When to use it

- Use it before you size the lubrication system.
- Use it to compare two arrangements or two designs by their efficiency. The button {{ui page_from_design}} writes all meshes, bearings and turning gears into the tables.
- Use it to see how much the efficiency falls at the small load of cruise.

## Inputs

{{inputs calc.efficiency}}

### Three tables

If you fill the tables by hand, write one part in each row. The order of the columns is the one on the page.

- {{ui efficiency_in_eff_mesh}}: A planetary stage needs two rows. One is the mesh with the sun, the other is the mesh with the ring. In both of them gear 1 is the planet, and its speed is relative to the carrier. The count is the number of planets. The torque is the one the planet carries in that mesh.
- {{ui efficiency_in_eff_brg}}: The load that changes with the torque and the load that does not are in separate columns. In a planet bearing the load that does not change is the centrifugal force. The load share does not reduce it.
- {{ui efficiency_in_eff_disc}}: Here all speeds are relative to the housing. The carrier turns too, so write it as well. The ring stands still, so do not write it.

Set the count of the example rows you do not use to 0.

### Load share

{{ui efficiency_in_fT_pct}} changes only the torque, not the speed. A turboprop works in the same way. The speed of the propeller stays constant, and the power changes with the blade angle.

### Values from the design

The list has a single row. That row brings the whole design at maximum continuous power. The three tables are filled with all parts. The design calculation does not choose the bearings by name. This is why the app estimates the mean diameter of the main bearings from the catalogue. If you have chosen the bearing on the page {{tool calc.bearing}}, write its value into the table. The oil, its temperature and the roughness do not come from the design.

## Step by step

1. If you have a design, press {{ui page_from_design}}. Otherwise fill in the three tables.
2. Enter the input power and the oil temperature. This temperature is the mean of the inlet and outlet temperatures.
3. Press {{ui page_compute}}.
4. Find the largest loss in the first drawing. The second drawing shows how the efficiency changes with the load share.
5. Write the heat that goes into the oil on the page {{tool calc.lube}}.
6. Add the pump power you find there to the value in the field {{ui efficiency_in_Pextra_W}} and calculate again.

{{shot calc_efficiency_page}}

## Reading the result

{{results calc.efficiency}}

### Is the result right?

A single mesh loses a very small part of the power it carries. If one loss is much larger than the others, first check the torque and the speed in the table. If a row does not fit the input power, the app gives a warning as well.

### Part load

When the power falls to half, the loss does not. The windage does not change at all. The part of the bearing loss that comes from the speed also stays. This is why the efficiency in cruise is a little lower than at take-off. But the heat is smaller in cruise too. Take-off and climb decide the size of the cooler.

### How does the loss become smaller?

| Source | What helps? |
| --- | --- |
| Gear mesh | A small module and many teeth reduce the sliding. A smooth flank and a suitable oil reduce the friction. |
| Rolling bearing | A bearing with a smaller diameter reduces the loss. An oil thicker than needed increases it. |
| Windage | A gear that is smaller and narrower reduces the loss. The diameter matters a lot, because the pitch line speed grows with it too. |

Hot oil is thinner. The loss of the bearings and the air falls, but the oil film gets thinner as well. Do not choose the oil temperature for the efficiency. Choose it for the life of the bearings and the temperature limit of the oil.

> Caution: The friction formula was measured on much slower gears. This is why a note on the test range appears for aircraft gears. Add some reserve to the result when you choose the cooler.

### Formulas

{{panel calc.efficiency formulas}}

## Example

Let us add up all losses of the example gearbox. The gears come from the chapters {{tool calc.gearpair}} and {{tool calc.planetary}}. The bearings come from the chapter {{tool calc.bearing}}. The load of the four-point bearing is written into the table as one and a half times the axial force. The “?” button of the input gives the source of this. The mean diameter for the bearings of the input shaft is an assumption. The bearings of the propeller shaft are left out to keep the example short.

{{given gearbox}}

The numbers in the tables are in the order of the columns on the page:

- For the meshes the order is: the two tooth numbers, module, helix angle, face width, ring (1 yes, 0 no), torque and speed of gear 1, count.
- For the bearings the order is: mean diameter, speed, load that changes with the torque, load that does not change, two loss factors, count.
- For the turning gears the order is: diameter, width, speed, count.

{{results calc.efficiency gearbox headline}}

{{drawing calc.efficiency gearbox 1}}

The power that enters is {{value gearbox.in.P_kW}}, and the power that turns into heat is {{value gearbox.row.P_loss}}. The heat has these sources:

- the meshes {{value gearbox.row.P_mesh}},
- the bearings {{value gearbox.row.P_brg}},
- windage {{value gearbox.row.P_wind}}.

The parts that lose most are the sun–planet meshes. Most of the windage comes from the large gear of the first stage. This gear has a large diameter and turns fast.

### At half load

Let us set the load share to {{value half.in.fT_pct}}.

{{results calc.efficiency half headline}}

The loss is now {{value half.row.P_loss}}. The power has fallen to half, but the loss has fallen by less than half. The windage stays the same.

### With the pumps

The example in the chapter {{tool calc.lube}} gives the power of two oil pumps. The rounded value is {{value pumps.in.Pextra_W}}. Let us write it into the field {{ui efficiency_in_Pextra_W}}.

{{results calc.efficiency pumps headline}}

The pumps alone use more power than all of the windage. A report that calculates the efficiency from the gears only forgets this share.

## Limits and common problems

{{coverage calc.efficiency}}

{{panel calc.efficiency scope}}

### Questions often asked

- **Can I find the efficiency by multiplying the efficiencies of the stages?** Yes, you get close to the same result. The app adds up the losses instead. This also shows where the heat comes from.
- **A warning says that a mesh row does not fit the power, what should I do?** Check whether the torque is written for one mesh. With three planets the torque of the sun is divided by three.
- **I changed the oil, why did the efficiency change so little?** This is expected. The oil mostly affects the life of the bearings and starting in the cold.
