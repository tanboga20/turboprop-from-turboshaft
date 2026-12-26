# {{tool calc.lube}}

## What it does

This page sizes the oil system that carries the heat out of the gearbox. It finds how much oil flows, how many jets are needed and how large they are. It also calculates the size of the pipes, the pumps, the cooler and the tank.

The oil has two tasks. The first is to get between the surfaces and separate them. Very little oil is enough for this. The second is to carry the heat. This second task decides the oil flow. This is why the calculation starts with the heat.

## When to use it

- Use it after you have found the losses on the page {{tool calc.efficiency}}.
- Use it when you choose the inlet temperature and the temperature rise of the oil. These two values together decide the flow, the jets, the cooler and the bearing life.
- Use it before you ask a maker of coolers. The page gives you the thermal conductance you need.

## Inputs

{{inputs calc.lube}}

### The table of heat items

Each row is a group of parts that do the same work. The heat is the sum of all parts in the group. The count is the number of parts in it. The type decides how the jets are placed:

| Type | Where is it used? |
| --- | --- |
| 1 | A mesh. Each mesh has one jet on the side going into mesh and one on the side coming out. |
| 2 | A mesh with one jet. |
| 3 | A rolling bearing or a plain bearing. |
| 4 | A spline. Its flow is not calculated from the heat, you enter it. |
| 5 | Heat without its own jet. A part that is oiled by thrown oil is an example. |

Add the windage of a gear to the row of the mesh that cools it. Add the heat of the ring mesh to the row of the sun mesh. The ring has no jet of its own. It gets its oil from the oil thrown off by the sun meshes and the planet bearings.

### Inlet temperature and temperature rise

If you let the oil get hotter, less oil is needed. The pump, the pipes and the jets become smaller. But the oil that leaves the teeth is hotter and thinner. If you raise the inlet temperature, the cooler becomes smaller, because the oil and the air are further apart. But the bearing life becomes shorter.

### Values from the design

Only the table of heat items comes from the design. In a design whose planets turn on plain bearings, the inlet temperature of the oil comes too. You choose the jet pressure, the pipes, the pumps, the air and the tank. If you do not touch them, the result is for the default oil system of the page.

## Step by step

1. Take the heat items of the design with the button {{ui page_from_design}}. If you have no design, fill in the table by hand.
2. Enter the inlet temperature and the temperature rise of the oil.
3. Press {{ui page_compute}}.
4. In the first drawing, compare the flow each item gets with the flow it needs. If an item gets far too much oil, its jet has the smallest diameter.
5. In the second drawing, look at the speed in the three pipes. If a speed is above the recommended range, increase the inner diameter of that pipe.
6. Check the cooler for the hottest day and the least air.
7. Add the power of the pumps to the field {{ui efficiency_in_Pextra_W}} on the page {{tool calc.efficiency}}.

{{shot calc_lube_page}}

## Reading the result

{{results calc.lube}}

### Jets

A very thin jet can be blocked by a small particle that passes the filter. This is why there is a smallest jet diameter. For an item with little heat the jet stays at this diameter and gives more oil than needed. If there is much more oil than needed, reduce the number of jets or the pressure.

### Pipes

The widest pipe is the suction line. The oil has to flow slowly there. Otherwise the pressure falls at the inlet of the pump, and bubbles form in the oil. A speed below the recommended range does no harm. The pipe is only heavier than needed.

### Pumps

At the bottom of the gearbox the oil mixes with air. The scavenge pump carries this foam as well. This is why it is chosen larger than the supply pump. {{ui lube_in_kscav}} gives this ratio.

### Cooler

The value to look for in a cooler catalogue is the thermal conductance (W/K). As the effectiveness gets close to 1, the cooler needed grows fast. If the effectiveness goes over the limit, first increase the air. If that is not enough, run the oil hotter.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui lube_check_v_suction}} | Increase the inner diameter of the suction line to the value in the warning. |
| {{ui lube_check_v_pressure}} | Increase the inner diameter of the pressure line. The pressure loss falls too. |
| {{ui lube_check_v_return}} | Choose a wide return line, because the oil in it is full of foam. |
| {{ui lube_check_cooler}} | Increase the air or run the oil hotter. |

### Formulas

{{panel calc.lube formulas}}

## Example

We found the losses of the example gearbox in the chapter {{tool calc.efficiency}}. Now let us gather them into heat items:

- The first row is the mesh of the first stage with the windage of its two gears.
- The second row is the sun and ring meshes with the windage of that stage. The count is three, because there are three planets.
- The next rows are the bearings.

{{given gearbox}}

The numbers in each row are the type, the total heat, the count and the smallest flow of one part, in this order.

{{results calc.lube gearbox headline}}

The flow needed is {{value gearbox.headline}}. The pump delivers a little more, {{value gearbox.row.Q_pump}} at a pressure of {{value gearbox.row.dp_pump}}. The two pumps together use {{value gearbox.row.P_pumps}} of power. This power turns into heat as well. The heat the cooler has to remove is {{value gearbox.row.Q_cool}}, and the volume of the tank is {{value gearbox.row.V_tank}}.

{{drawing calc.lube gearbox 1}}

### A thin pressure line

Let us make the pressure line thinner to save space. Its inner diameter is {{value narrowline.in.dp_mm}} instead of {{value gearbox.in.dp_mm}}.

{{results calc.lube narrowline warnings}}

The speed goes over the limit. The pressure of the pump also becomes {{value narrowline.row.dp_pump}} instead of {{value gearbox.row.dp_pump}}. A thin pipe is light, but the pump uses more power.

### On the ground on a hot day

When the aircraft is on the ground, little air passes through the cooler. Let the air flow be {{value lessair.in.mair_kgs}} instead of {{value gearbox.in.mair_kgs}}.

{{results calc.lube lessair warnings}}

No cooler can remove the heat with this air. If the air took all the heat, it would be hotter than the oil, and that is not possible. A larger cooler does not help here. Either there must be more air, or the oil must run hotter. This is why the oil gets hot when an aircraft waits on the ground for a long time.

## Limits and common problems

{{coverage calc.lube}}

{{panel calc.lube scope}}

### Questions often asked

- **Why do the jets give more oil than needed?** Some jets were made larger to reach the smallest diameter.
- **Do I have to write the heat of the pump into the table as well?** No. The app adds it to the calculation of the cooler by itself. If you write it into the table, it is counted twice.
- **Why is the heat given off by the housing 0?** The cooling surface of the housing was entered as 0. This is on the safe side, because the cooler is then sized for all of the heat. If you know the surface, enter it, and the cooler becomes smaller.
