# {{tool calc.gdt}}

## What it does

This page helps you set up and read the frame of a geometric tolerance on a drawing. It does three things:

- It explains what the type of tolerance you chose asks for, how it is measured and what it is confused with.
- It checks whether the frame follows the rules. Is a datum needed? May Ø be written? Is a material condition possible?
- It tells you whether a measured part stays inside the tolerance. If there is a material condition, it also adds the bonus tolerance.

A size tolerance limits how wide a hole may be. A geometric tolerance limits its place, how square it is or how round it is. A hole with the right diameter can still be in the wrong place.

## When to use it

- Use it when you write geometric tolerances on drawings of shafts, gears, carriers and housings.
- Use it when you check whether a deviation in a measuring report is allowed.
- Use it to learn a type of tolerance. The app explains all fourteen types.

This page does not recommend a tolerance value. The value comes from what the part has to do. The value the maker of a bearing asks for on its seat is one example. The bolt that has to enter its hole is another. The chain on the page {{tool calc.stack}} can also give a limit.

## Inputs

{{inputs calc.gdt}}

### Values from the design

The list has the tolerances from the drawings of the parts of the design. Each row names the part, the surface and the type of tolerance. The tolerance value, the shape of the zone, the material condition and the datums come from the drawing. If the surface has a fit class, the two limits of its size come too. The measured values stay empty, because you measure them on the part.

### Four questions

Set up the frame in this order:

1. **What do I limit?** You can limit the form of a surface, its direction, its place or how much it moves when it turns. The type of tolerance follows from this.
2. **Relative to what?** A form tolerance has no datum. Tolerances of direction, place and run-out need one. On a turning part the datum is mostly the common axis of two bearing seats.
3. **What does the zone look like?** If an axis may move the same distance in every direction, Ø is written. The zone of a surface lies between two limits.
4. **May the tolerance change when the size changes?** It may change for holes that a bolt passes through. The sign Ⓜ says this. It may not change on a surface that centres a part or on a bearing seat.

### What a gearbox often uses

| Place | Type of tolerance | Why? |
| --- | --- | --- |
| Bearing seat | Cylindricity and run-out to the axis A-B | A thin ring takes the form of the seat. |
| Shaft shoulder | Axial run-out to the axis | The bearing must not sit at an angle. |
| Face of a gear | Perpendicularity to the bore | The load has to spread evenly over the face width. |
| Pin holes of the carrier | Position to the main axis | The planets have to share the load equally. |
| Two bearing seats in the housing | Parallelism and position | The axes have to be parallel and the centre distance right. |
| Bolt holes of a flange | Position with Ⓜ | All bolts have to enter their holes. |

This table is a recommendation of the app. No standard asks for it.

## Step by step

1. Choose the type in the list {{ui gdt_in_characteristic}} and press {{ui page_compute}}. Read the explanation in the drawing {{ui gdt_fig_frame}}.
2. Enter the tolerance value, the shape of the zone, the material condition and the datums.
3. Calculate again. If the frame breaks a rule, the warning tells you which field is wrong and why.
4. Choose a hole, a shaft or a surface in the list {{ui gdt_in_feature}}. Then enter the two limits of the size.
5. Enter the measured size. For a position tolerance, enter the offset in x and y. For the other types, enter the deviation the measuring device gives.
6. Calculate again. In the second drawing, see whether the measured centre lies inside the zone.

{{shot calc_gdt_page}}

## Reading the result

{{results calc.gdt}}

### Why is the position deviation twice the offset?

A position tolerance is a diameter. The centre may be at most half of this diameter away from where it should be. This is why the app gives the measured deviation as twice the offset of the centre. A measuring report sometimes gives the offset and sometimes twice the offset. Check which one it is before you compare.

### Bonus tolerance

With Ⓜ the tolerance of a hole holds when the hole has its smallest size. As the hole gets larger, the bolt gets more room. The position tolerance grows by the same amount. This growth is called the bonus. The app finds the bonus from the measured size.

The virtual size is the free diameter that is left when the hole is smallest and has moved the most. If a gauge of this diameter enters the hole, the position of the hole is good. The holes do not have to be measured one by one.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui gdt_check_size}} | First correct the size. A small hole or a thick shaft can be machined again. Machining does not help a hole that is too large or a shaft that is too thin. |
| {{ui gdt_check_deviation}} | Reduce the offset. If the hole is for a bolt, see whether Ⓜ can be written. |

### Formulas

{{panel calc.gdt formulas}}

## Example

The ring flange in the chapter {{tool calc.bolt}} is connected to the housing with {{ui choice_thread_M10}} bolts. The hole in the flange has a diameter of at least {{value mmc.in.gdt_dmin_mm}}. The bolt passes through this hole with a clearance. Let the hole in the flange and the thread in the housing share this clearance equally. Each of them gets a position zone with a diameter of {{value mmc.in.gdt_t_mm}}. Datum A is the face of the flange, datum B is the centring diameter.

We measured a hole, and its diameter is {{value rfs.in.gdt_d_mm}}. Its centre has moved by {{value rfs.in.gdt_dx_mm}} in x and by {{value rfs.in.gdt_dy_mm}} in y. First let us write no material condition.

{{given rfs}}

{{results calc.gdt rfs headline}}

{{results calc.gdt rfs warnings}}

This part fails. But the hole is wider than its smallest size, and the bolt still enters it. Now let us write Ⓜ in the frame and calculate the same hole again.

{{results calc.gdt mmc headline}}

{{results calc.gdt mmc rows}}

The bonus is {{value mmc.row.bonus}}. The deviation allowed rises to {{value mmc.row.allowed}}, and the part passes. The virtual size is {{value mmc.row.virtual}}. Even in the worst hole the bolt has this much room. This sign keeps a good part from being thrown away.

{{drawing calc.gdt mmc 2}}

### Bearing seat

Let us write a circular run-out on the shaft seat from the chapter {{tool calc.fits}}. The datum is the common axis of the two bearings. Ⓜ is not written here, because the seat centres the bearing. The axis must not move, even if the diameter of the seat changes.

{{given seat}}

{{results calc.gdt seat headline}}

{{drawing calc.gdt seat 1}}

## Limits and common problems

{{coverage calc.gdt}}

{{panel calc.gdt scope}}

### Questions often asked

- **Does somebody who reads the same drawing by ASME understand it differently?** Yes. The main difference is whether the form has to stay inside the size limits. Write in the title block which standard holds.
- **Should I write coaxiality or run-out?** On a turning part, run-out is mostly written. Run-out limits both the axis and the surface, and it is easy to measure.
- **Do the teeth get a geometric tolerance?** No. The accuracy grade limits the teeth. A geometric tolerance is for the bore, the face and the tip cylinder.
