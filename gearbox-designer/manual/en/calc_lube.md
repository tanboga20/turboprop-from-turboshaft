# {{tool calc.lube}}

## What it does

It sizes the oil system that carries the heat out of the gearbox: how much oil circulates, how many jets of which diameter are
needed, how large the pipes, the pumps, the cooler and the tank have to be.

Oil has two tasks. It gets between the surfaces and separates them; very little oil is enough for that. It carries the heat
away; this is what sets the flow. The calculation therefore starts with the heat.

## When to use it

- After {{tool calc.efficiency}} has given the losses.
- When you choose the inlet temperature and the temperature rise of the oil: these two numbers together decide the flow, the
  jets, the cooler and the bearing life.
- To find the thermal conductance needed before you ask a manufacturer for a cooler.

## Inputs

{{inputs calc.lube}}

### The table of heat items

Each row is a group of parts that do the same job. The heat is the total of all parts of the group; the count is how many
parts there are. The kind decides how the jets are placed:

| Kind | Used for |
| --- | --- |
| 1 | Mesh; each one gets two jets, on the side where the teeth go in and where they come out |
| 2 | Mesh with a single jet |
| 3 | Rolling or plain bearing |
| 4 | Spline; its flow is the value you enter, it does not come from the heat |
| 5 | Heat without a jet of its own, for example a part lubricated by oil thrown from others |

Add the windage of a gear to the row of the mesh that cools it. Add the heat of the ring mesh to the row of the sun mesh: the
ring is lubricated by the oil thrown from there and from the planet bearings.

### Inlet temperature and temperature rise

With a larger temperature rise the flow falls almost in inverse proportion; the pump, the pipes and the jets get smaller. The
price is that the oil leaves the teeth hotter and thinner. With a higher inlet temperature the cooler gets smaller, because
the difference between oil and air grows; the bearing life gets shorter.

### Values from the design

Only the table of heat items comes from the design. For a design with plain planet bearings the oil inlet temperature comes too.
The jet pressure, the pipes, the pumps, the air and the tank are your choice: if you leave them alone, the result is for a
default oil system.

## Step by step

1. Take the heat items of the design with the button {{ui page_from_design}} or fill in the table by hand.
2. Enter the inlet temperature and the temperature rise of the oil.
3. Press {{ui page_compute}}.
4. In the first drawing compare the flow each item gets with the flow it needs. Where an item gets far too much, its jet has
   reached the smallest diameter.
5. In the second drawing look at the speed in the three lines and bring the pipe diameters into the recommended range.
6. Check the cooler for the hottest day and the least air.
7. Add the power of the pumps to the field {{ui efficiency_in_Pextra_W}} of {{tool calc.efficiency}}.

{{shot calc_lube_page}}

## Reading the result

{{results calc.lube}}

### Jets

The smallest jet diameter is a limit of manufacture and of dirt: a finer hole can be blocked by a particle that passes the
filter. For items with little heat the jet stays at this diameter and lets through more oil than needed. If the surplus is
large, it makes sense to reduce the number of jets or the pressure.

### Lines

The suction line is the widest one. The speed has to be low there, or the pressure at the pump inlet falls and the oil foams.
A speed below the range does no harm; the pipe is only heavier than needed.

### Pumps

At the bottom of the box the oil mixes with air. The scavenge pump also has to carry this foam, so it is made larger than the
supply pump; {{ui lube_in_kscav}} gives the ratio.

### Cooler

The thermal conductance (W/K) is the number to look for in a cooler catalogue. As the effectiveness comes close to 1 the
surface needed grows fast. If the limit is exceeded, the first remedy is more air, the second a higher oil temperature.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui lube_check_v_suction}} | Make the suction pipe as large as the warning says |
| {{ui lube_check_v_pressure}} | Make the pressure pipe larger; the pressure loss falls too |
| {{ui lube_check_v_return}} | Choose a generous return pipe, the oil in it is foamy |
| {{ui lube_check_cooler}} | Increase the air flow or run the oil hotter |

### Formulas

{{panel calc.lube formulas}}

## Example

The chapter {{tool calc.efficiency}} found the losses of the example gearbox. Let us collect them into heat items. The first
row is the mesh of the first stage with the windage of its two gears. The second row holds the sun and ring meshes with the
windage of that stage; its count is three for three planets. The other rows are the bearings.

{{given gearbox}}

The numbers of each row are the kind, the total heat, the count and the smallest flow of one, in this order.

{{results calc.lube gearbox headline}}

The flow needed is {{value gearbox.headline}}. The pump delivers {{value gearbox.row.Q_pump}} with its margin and produces a
pressure of {{value gearbox.row.dp_pump}}. The two pumps take a power of {{value gearbox.row.P_pumps}}; this power turns into
heat as well, and the cooler has to reject {{value gearbox.row.Q_cool}}. The volume of the tank is
{{value gearbox.row.V_tank}}.

{{drawing calc.lube gearbox 1}}

### A thin pressure line

To save space let us make the inner diameter of the pressure pipe {{value narrowline.in.dp_mm}} instead of
{{value gearbox.in.dp_mm}}.

{{results calc.lube narrowline warnings}}

The speed exceeds its limit. The pressure of the pump also becomes {{value narrowline.row.dp_pump}} instead of
{{value gearbox.row.dp_pump}}. A thin pipe is light, but the pump pays the difference.

### On the ground on a hot day

On the ground little air passes through the cooler. Let us set the air flow to {{value lessair.in.mair_kgs}} instead of
{{value gearbox.in.mair_kgs}}.

{{results calc.lube lessair warnings}}

With this air no cooler can reject the heat: even if the air took all of it, it would come out hotter than the oil. A larger
cooler does not help here; either the air flow has to grow or the oil has to run hotter. This shows why the oil gets hot when
an aircraft waits on the ground for long.

## Limits and common problems

{{coverage calc.lube}}

{{panel calc.lube scope}}

### Common questions

- **Why do the jets pass more than the flow needed?** Some jets have been raised to the smallest diameter.
- **Do I add the heat of the pumps to the table as well?** No. The tool adds it to the cooler itself; in the table it would
  count twice.
- **Why is the heat rejected by the housing 0?** Its surface is given as 0; this is the safe side. If you know the surface of the
  housing, enter it and the cooler gets smaller.
