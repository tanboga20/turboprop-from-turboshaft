# {{tool calc.gdt}}

## What it does

It helps you to build and to read the geometric tolerance frame of a drawing. It does three jobs:

- it explains what the characteristic you choose asks for, how it is measured and what it is mistaken for,
- it checks whether the frame follows the rules: is a datum needed, may Ø be written, is a material condition possible,
- it says whether a measured part stays inside the tolerance, and adds the bonus tolerance if there is a material condition.

A size tolerance limits how wide a hole is. A geometric tolerance limits where it is, how square or how round. A hole of the
right diameter can be in the wrong place.

## When to use it

- When you write geometric tolerances into drawings of shafts, gears, carriers and housings.
- When you judge a deviation in an inspection report.
- To learn a frame: the app explains fourteen characteristics.

The tool does not recommend tolerance values. The value comes from the function: what the bearing manufacturer asks of the seat,
what lets a bolt into its hole, or what the chain in {{tool calc.stack}} can stand.

## Inputs

{{inputs calc.gdt}}

### Values from the design

The list holds the tolerances on the drawings of the parts of the design. Each names the part, the surface and the
characteristic. The value of the tolerance, the shape of the zone, the material condition and the datums come from the drawing
rules. If the surface has a fit, its two limits of size come too. The measured values stay empty, because you measure them on the
part.

### Four questions

Build the frame in this order:

1. **What do I limit?** The form of the surface, its direction, its place, or its run-out as it turns? The answer gives the
   characteristic.
2. **Relative to what?** A form tolerance needs nothing but itself and takes no datum. Tolerances of orientation, location and
   run-out ask for a datum; in a turning part it is mostly the common axis of two bearing seats.
3. **What is the zone like?** If an axis may move equally in every direction, Ø is written. The zone of a surface lies between two
   limits.
4. **May the tolerance change when the size changes?** Only for holes that serve the assembly; Ⓜ says so. For a centring
   surface or a bearing seat the answer is no.

### Common uses in a gearbox

| Place | Characteristic | Why |
| --- | --- | --- |
| Bearing seat | Cylindricity, and run-out relative to the axis A-B | The thin ring takes the form of the seat |
| Shaft shoulder | Axial run-out relative to the axis | The bearing must not sit at an angle |
| Face of a gear | Perpendicularity to the bore | The load spreads evenly over the face width |
| Pin holes of the carrier | Position relative to the main axis | The planets share the load equally |
| Two bearing seats of the housing | Parallelism and position | Parallel axes at the right centre distance |
| Bolt holes of a flange | Position with Ⓜ | All bolts go in |

These pairs are a suggestion of the app, not a requirement of a standard.

## Step by step

1. Choose the characteristic in the list {{ui gdt_in_characteristic}} and press {{ui page_compute}}. Read the explanation in the
   drawing {{ui gdt_fig_frame}}.
2. Enter the tolerance value, the shape of the zone, the material condition and the datums.
3. Compute again. If the frame breaks a rule, the warning says which field is wrong and why.
4. Choose hole, shaft or surface in the list {{ui gdt_in_feature}} and enter the two limits of the size.
5. Enter the measured size. For position enter the offset in x and y, for the others the deviation the instrument gives.
6. Compute and see in the second drawing whether the measured centre lies inside the zone.

{{shot calc_gdt_page}}

## Reading the result

{{results calc.gdt}}

### Twice the offset in position

A position tolerance is a diameter. The centre may be away from its theoretical place by at most half of this diameter. The
measured deviation is therefore written as twice the offset of the centre. Do not compare anything before you know which of the
two an inspection report gives.

### Bonus tolerance

The tolerance of a hole written with Ⓜ holds when the hole has its smallest size. A larger hole leaves the bolt more room, and the
position tolerance grows by the same amount. The tool finds the bonus from the measured size.

The virtual size is the free opening that is left when the hole is smallest and farthest out of place. If a gauge of this
diameter goes into the hole, the part is good; there is no need to measure each hole.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui gdt_check_size}} | Correct the size first. A small hole and a large shaft can be saved by machining, the opposite cannot |
| {{ui gdt_check_deviation}} | Reduce the offset; for a hole think about whether Ⓜ can be written |

### Formulas

{{panel calc.gdt formulas}}

## Example

The ring flange of the chapter {{tool calc.bolt}} is fixed to the housing with {{ui choice_thread_M10}} bolts. The clearance hole
in the flange is at least {{value mmc.in.gdt_dmin_mm}} in diameter. Let the hole in the flange and the thread in the housing share
the clearance between bolt and hole equally: each gets a position zone of {{value mmc.in.gdt_t_mm}} in diameter. Datum A is the
face of the flange, datum B its centring diameter.

A measured hole is {{value rfs.in.gdt_d_mm}} wide, and its centre is off by {{value rfs.in.gdt_dx_mm}} in x and
{{value rfs.in.gdt_dy_mm}} in y. First let there be no material condition.

{{given rfs}}

{{results calc.gdt rfs headline}}

{{results calc.gdt rfs warnings}}

The part is rejected. Yet the hole is larger than its smallest size, and the bolt would still go in. Let us judge the same hole again, with
Ⓜ in the frame.

{{results calc.gdt mmc headline}}

{{results calc.gdt mmc rows}}

The bonus is {{value mmc.row.bonus}}, the deviation allowed rises to {{value mmc.row.allowed}} and the part passes. The virtual
size is {{value mmc.row.virtual}}: even in the worst hole this much room is left for the bolt. A single sign has saved a part
without harm to the function.

{{drawing calc.gdt mmc 2}}

### The bearing seat

Let us write a circular run-out relative to the common axis of two bearings for the shaft seat of the chapter
{{tool calc.fits}}. Ⓜ is not written here: the seat centres the bearing, and a larger or smaller size does not excuse an axis out
of place.

{{given seat}}

{{results calc.gdt seat headline}}

{{drawing calc.gdt seat 1}}

## Limits and common problems

{{coverage calc.gdt}}

{{panel calc.gdt scope}}

### Common questions

- **Does someone who reads the same drawing by ASME understand it differently?** Yes. The most important difference is whether the
  form has to stay inside the size limits. Write into the title block which standard holds.
- **Should I write coaxiality or run-out?** For a turning part mostly run-out: it sees both the axis and the surface, and it is easy
  to measure.
- **Do gear teeth get geometric tolerances?** No. Teeth are limited by an accuracy class; geometric tolerances are for the bore,
  the faces and the tip cylinder.
