# {{tool calc.gearpair}}

## What it does

It calculates two cylindrical gears that run together: two external gears, or a pinion and an internal ring. It answers two
separate questions:

- **Geometry:** Can these two gears be cut, assembled and kept in mesh without a gap? The checks of undercut, interference,
  tip thickness, contact ratio and backlash tell.
- **Strength:** Do the tooth flank and the tooth root hold against pitting and breakage? The safeties are calculated
  separately for the continuous load and for a short peak load.

The three tooth forces of the results table ($F_{t}$, $F_{r}$, $F_{a}$) are inputs of the shaft and bearing calculations.
A gearbox calculated by hand therefore starts with this tool.

## When to use it

- To look at one mesh of the design on its own: the button {{ui page_from_design}} brings every mesh of the design with its
  own values.
- To see an option the design does not try: profile shift, a shortened tip diameter, a centre distance fixed beforehand,
  tooth thickness deviations.
- To calculate a profile-shifted mesh of a planetary stage. A whole stage without shift belongs to {{tool calc.planetary}}.

A change on this page is not written into the design. The design searches for its own teeth; give the pair you find here as
a separate calculation in your report.

## Inputs

{{inputs calc.gearpair}}

### What changes the result most

| Input | What it changes |
| --- | --- |
| {{ui gearpair_in_T1_Nm}} | The pitting safety falls with the square root of the torque, the bending safety with the torque itself |
| {{ui gearpair_in_mn_mm}} | With the same tooth numbers the diameter grows too: the pitting safety rises with the module, the bending safety about with its square |
| {{ui gearpair_in_b_mm}} | The pitting safety rises about with the square root of the width, the bending safety about with the width |
| {{ui gearpair_in_sHlim1_MPa}}, {{ui gearpair_in_sFlim1_MPa}} | The safeties are proportional to them; they stand for the steel and its heat treatment |
| {{ui gearpair_in_x1}} | A positive value makes the tooth thicker at the root and thinner at the tip; it prevents undercut |

### What the load factors mean

The tool does not calculate these factors, it asks you for them. Each says why the real load is larger than the force found
from torque divided by radius:

- $K_{A}$: the torque of the engine and of the propeller fluctuates.
- $K_{v}$: the teeth vibrate while they run. It grows with speed and with lower gear accuracy.
- $K_{H\beta}$: the load is not spread evenly over the face width, because the shaft bends and the axes are not exactly
  parallel. It grows with a wider tooth.
- $K_{\gamma}$: planets do not share the load equally. It stays 1 in a parallel stage.
- $K_{st}$: the ratio of the largest short torque to the continuous torque; it enters the static safeties only.

> Caution: When you increase the face width, the tool does not raise $K_{H\beta}$ by itself. If the width comes close to the
> diameter of the pinion, think about this factor again, or the gain looks larger than it is.

### Centre distance and profile shift

When {{ui gearpair_in_aw_mm}} is empty, the tool finds it from the shifts. If you enter a value, the shifts stay as they are
and the results table shows the shift sum this distance asks for. To fit gears into a given housing, enter the distance
first, read the sum in the table, then divide it between the two gears. Give the larger part to the gear with fewer teeth.

### Values from the design

The list next to the button {{ui page_from_design}} holds every mesh of the design; a planetary stage gives two. Teeth,
module, face width, torque and speed of the pinion, factors and limits come from the design. The shifts become 0, because
the design uses no shift. The list {{ui gearpair_in_root_method}} goes back to the design's approach too: choose Method B
before you try a shift.

The planet–ring mesh of the design comes with a finding of interference, because the design cuts the ring with a full addendum
whose tip enters the root of the planet a little. Write the tip diameter of the warning into the field
{{ui gearpair_in_da2_mm}} and compute again.

## Step by step

1. Choose the pair in the list {{ui gearpair_in_pair_type}}. In an internal pair gear 2 is the ring; its tooth number is
   written as a positive number.
2. Enter the tooth numbers, the module, the helix angle and the face width. Leave the values of the rack alone: they
   describe the standard tool.
3. Enter the continuous torque and the speed of the pinion. Do not make a separate calculation for the peak torque,
   $K_{st}$ stands for it.
4. Check the material and the criteria. Leave Method B in the list {{ui gearpair_in_root_method}}; the design's approach is
   needed only for a comparison with the calculation trace.
5. Press {{ui page_compute}}. The main result, the drawing of the six safeties and the tables appear on the right.
6. Look at the geometry checks first, then at the strength: the safety of a pair with faulty geometry is not evaluated.
7. If there is a warning, click it. The page shows the field to change.
8. Take $F_{t}$, $F_{r}$ and $F_{a}$ over to the shaft and bearing calculation.

{{shot calc_gearpair_page}}

## Reading the result

{{results calc.gearpair}}

### The main result

The main result is the smallest of six safeties, each divided by its own lower limit. 1 means exactly at the limit.

What the margin means for the load depends on the kind of safety. Contact stress grows with the square root of the load, so
a margin of 1.1 in pitting means that the torque may rise to about 1.2 times. Bending stress is proportional to the load:
there a margin of 1.1 is also 1.1 times in torque.

In fast case-carburised gears pitting sets the limit most of the time. If the bending safety is very large while the
pitting safety is at its limit, a smaller module with more teeth can be used at the same centre distance: the surplus in
bending is spent, the mesh runs quieter, and the pitting safety stays almost the same.

### When there is a finding

| Check | What happens | What to do |
| --- | --- | --- |
| {{ui gearpair_chk_S_H}} | Small pieces break out of the tooth flank with time | Increase the face width or the diameter of the pinion; the warning gives the width needed |
| {{ui gearpair_chk_S_F1}} | The tooth breaks at its root | Increase the module; at the same centre distance reduce the tooth number |
| {{ui gearpair_chk_undercut1}} | The tool cuts into the tooth root and weakens the tooth | Increase the shift to the value of the warning, or add teeth |
| {{ui gearpair_chk_mesh_start1}} | The tip of the mate rubs in the tooth root | Increase the shift, or reduce the tip diameter of the mate |
| {{ui gearpair_chk_tip_thick1}} | A thin tip is hardened through and breaks | Decrease the shift, or reduce the tip diameter |
| {{ui gearpair_chk_eps_alpha}} | One tooth leaves before the next one meshes | Decrease the shift sum, increase the tooth number |
| {{ui gearpair_chk_v}} | The speed lies outside the experience the limit comes from | Decrease the speed or the diameter of the pinion |

A thin tip is a finding, but the strength is still calculated. With a contact ratio below 1, a pointed tooth, interference
or teeth without backlash the strength is not calculated, because the standard does not cover such pairs. Do not use the
stresses in the table then.

### Formulas

{{panel calc.gearpair formulas}}

## Example

The examples of the calculation chapters follow the same small gearbox. The power of the turbine shaft first goes through a
helical pair, then through a planetary stage to the propeller. The result of one chapter becomes the input of the next.

The pinion of the first stage carries a torque of {{value stage1.in.T1_Nm}} and turns at {{value stage1.in.n1_rpm}}. Let the
tooth numbers be {{value stage1.in.z1}} and {{value stage1.in.z2}} and the module {{value stage1.in.mn_mm}}. The question
is: how wide does the tooth have to be? Let us start with a narrow one. The other inputs are the default values of the page.

{{given narrow}}

{{results calc.gearpair narrow headline}}

The pitting safety comes out as {{value narrow.check.S_H}}, but at least {{value narrow.limit.S_H}} is needed. The bending
safety is {{value narrow.check.S_F1}}, far above its limit. What limits this tooth is contact, not breakage.

{{results calc.gearpair narrow warnings}}

The warning gives the width needed. Let us round it up and compute again.

{{given stage1}}

{{results calc.gearpair stage1 headline}}

The pitting safety becomes {{value stage1.check.S_H}} and all checks pass. The torque of the pinion is the same, so the
tooth forces do not change:

- tangential force {{value stage1.row.Ft}},
- radial force {{value stage1.row.Fr}},
- axial force {{value stage1.row.Fa}}.

The gear has {{value stage1.in.z2}} teeth, so the intermediate shaft turns slower and its torque is larger by the ratio of
the tooth numbers. The sun of the planetary stage starts with this torque and speed: the example goes on in
{{tool calc.planetary}}.

## Limits and common problems

{{coverage calc.gearpair}}

{{panel calc.gearpair scope}}

### Common questions

- **Why does the bending safety of a mesh taken from the design differ from that of the default method?** Taken from the
  design, the tooth root is calculated by the design's approach, so that the value of the calculation trace comes out.
  Choose Method B in the list {{ui gearpair_in_root_method}} to see the detailed value of the standard.
- **Why are the root safeties not evaluated once I enter a shift?** The design's approach is chosen, and it knows no shift.
  Choose Method B.
- **Why are there no backlash rows?** The backlash is calculated once the tooth thickness deviation of both gears is given.
  To see how much the tolerances move the backlash, use {{tool calc.stack}}.
- **Where do I enter the life?** The life is inside the factors $Z_{NT}$ and $Y_{NT}$. The tool does not find them from the
  number of load cycles; for another life read their values in ISO 6336 yourself and enter them.
