# {{tool calc.gearpair}}

## What it does

This page calculates two cylindrical gears that run together. The pair is two external gears, or a pinion and a ring. A ring is a gear whose teeth point inwards. The page answers two separate questions:

- **Geometry:** Can these two gears be made and assembled, and do they mesh without a gap? The checks of undercut, interference, tip thickness, contact ratio and backlash tell you.
- **Strength:** Do the tooth flank and the tooth root hold against pitting and breakage? The safety factors are calculated separately for the continuous torque and for the short-time torque. The short-time torque is above the rated torque and is allowed only for a short time.

The results table holds three tooth forces: $F_{t}$, $F_{r}$ and $F_{a}$. The shaft and bearing calculations start with these forces. If you calculate a gearbox by hand, open this page first.

## When to use it

- To look at one mesh of the design on its own. The button {{ui page_from_design}} brings every mesh of the design with its own values.
- To see an option the design does not try. Such options are profile shift, a shortened tooth tip, a centre distance fixed beforehand and tooth thickness deviations.
- To calculate a profile-shifted mesh of a planetary stage. A whole stage without shift belongs to the page {{tool calc.planetary}}.

A change you make on this page is not written into the design. The design searches for its own teeth. Give the pair you find here as a separate calculation in your report.

## Inputs

{{inputs calc.gearpair}}

### What changes the result most

| Input | What it changes |
| --- | --- |
| {{ui gearpair_in_T1_Nm}} | If the torque doubles, the tooth root safety factor halves. The pitting safety factor falls less, because it follows the square root of the torque. |
| {{ui gearpair_in_mn_mm}} | With the same tooth counts the diameter grows too. The pitting safety factor rises with the module, the tooth root safety factor about with its square. |
| {{ui gearpair_in_b_mm}} | The pitting safety factor rises about with the square root of the width. The tooth root safety factor is about proportional to the width. |
| {{ui gearpair_in_sHlim1_MPa}}, {{ui gearpair_in_sFlim1_MPa}} | The safety factors are proportional to them. They stand for the steel and its heat treatment. |
| {{ui gearpair_in_x1}} | A positive value makes the tooth thicker at the root and thinner at the tip. It prevents undercut. |

### What do the load factors mean?

The app does not calculate these factors on this page, you enter their values. The real force on a tooth is larger than the torque divided by the radius. Each factor gives one reason for this:

- $K_{A}$: the torque of the engine and of the propeller fluctuates.
- $K_{v}$: the teeth vibrate while they run. It grows with speed and with lower gear accuracy.
- $K_{H\beta}$: the load is not even across the face width, because the shaft bends and the axes are not exactly parallel. It grows with a wider tooth.
- $K_{H\alpha}$: several teeth carry the load at the same time, but the load is not split equally between them.
- $K_{\gamma}$: planets do not share the load equally. It stays 1 in a parallel stage.
- $K_{st}$: the ratio of the short-time torque to the continuous torque. It changes only the safety factors at the short-time torque.

> Caution: When you increase the face width, the app does not raise $K_{H\beta}$ by itself. If the width comes close to the diameter of the pinion, choose this factor again. Otherwise the gain looks larger than it is.

### Centre distance and profile shift

If you leave the field {{ui gearpair_in_aw_mm}} empty, the app finds it from the shifts. If you enter a value, the shifts stay as they are. The results table then shows the shift sum this distance asks for.

To fit the gears into a housing of a given size, do this: Enter the centre distance first. Read the shift sum in the table. Divide this sum between the two gears and give the larger part to the gear with fewer teeth.

### Values from the design

The list next to the button {{ui page_from_design}} holds every mesh of the design. A planetary stage gives two meshes. The tooth counts, the module, the width, the torque and speed of the pinion, the factors and the limits come from the design. The shifts become 0, because the design uses no profile shift.

The list {{ui gearpair_in_root_method}} goes back to the simple method of the design too. This method does not cover profile shift. Choose Method B before you try a shift.

In the planet–ring mesh of the design the interference check shows {{ui page_state_finding}}. Interference means that the tip of one gear touches the root of the other below its involute. The design calculates the ring with its full tooth height. The tip of the ring therefore enters the root of the planet a little. The app therefore does not evaluate the strength. Write the diameter given by the warning into the field {{ui gearpair_in_da2_mm}} and calculate again.

## Step by step

1. Choose the pair in the list {{ui gearpair_in_pair_type}}. In an internal pair the gear is the ring. Enter its tooth count as a positive number.
2. Enter the tooth counts, the module, the helix angle and the face width. Leave the values of the rack alone, they describe the standard cutter.
3. Enter the continuous torque and the speed of the pinion. Do not make a separate calculation for the short-time torque, $K_{st}$ stands for it.
4. Check the material and the required limits. Leave Method B in the list {{ui gearpair_in_root_method}}. The simple method is needed only for a comparison with the page {{tool design.trace}}.
5. Press {{ui page_compute}}. The main result, the drawing of the six safety factors and the tables appear on the right.
6. Look at the geometry checks first, then at the strength. The strength of a pair with faulty geometry is not calculated.
7. If there is a warning, click it. The page shows the field you have to change.
8. Take $F_{t}$, $F_{r}$ and $F_{a}$ over to the shaft and bearing calculation.

{{shot calc_gearpair_page}}

## Reading the result

{{results calc.gearpair}}

### The strength margin

The main result is the strength margin. Each safety factor is divided by its smallest allowed value. The strength margin is the smallest of these. Below 1 is not enough.

What this margin means for the load depends on the safety factor that sets it. Contact stress grows with the square root of the load. A margin of 1.1 in pitting therefore means that the torque may rise to about 1.2 times. Tooth root stress is proportional to the load. There a margin of 1.1 is also 1.1 times in torque.

In fast case-hardened gears pitting sets the limit most of the time. If the tooth root safety factor is very large and the pitting safety factor is at its limit, you can make the module smaller. Keep the centre distance and increase the tooth counts. The surplus at the tooth root falls and the mesh runs quieter. The pitting safety factor stays almost the same.

### When a check fails

| Check | What happens? | What to do? |
| --- | --- | --- |
| {{ui gearpair_chk_S_H}} | Pieces break out of the tooth flank with time. | Increase the width or the diameter of the pinion. The warning gives the width needed. |
| {{ui gearpair_chk_S_F1}} | The tooth can break at its root. | Increase the module. If the centre distance must stay, reduce the tooth counts. |
| {{ui gearpair_chk_undercut1}} | The cutter takes material from the tooth root and weakens the tooth. | Increase the shift to the value of the warning, or add teeth. |
| {{ui gearpair_chk_mesh_start1}} | The tip of the other gear rubs in the tooth root. | Increase the shift, or reduce the tip diameter of the other gear. |
| {{ui gearpair_chk_tip_thick1}} | A thin tip is hardened through and can break. | Reduce the shift or the tip diameter. |
| {{ui gearpair_chk_eps_alpha}} | When one tooth leaves, the next one is not in mesh yet. | Reduce the shift sum, or increase the tooth counts. |
| {{ui gearpair_chk_v}} | The speed is outside the experience this limit comes from. | Reduce the speed or the diameter of the pinion. |

If a tooth tip is thin but not pointed, the strength is still calculated. In four cases the strength is not calculated: contact ratio below 1, pointed teeth, interference or no backlash. The standard does not cover such pairs. Do not use the stresses of the table then.

### Formulas

{{panel calc.gearpair formulas}}

## Example

The examples of the calculator chapters follow the same small gearbox. The power of the turbine shaft first passes a helical pair. Then it passes a planetary stage and reaches the propeller. The result of one chapter is an input of the next one.

The pinion of the first stage carries a torque of {{value stage1.in.T1_Nm}} and turns at {{value stage1.in.n1_rpm}}. Let the tooth counts be {{value stage1.in.z1}} and {{value stage1.in.z2}}, and the module {{value stage1.in.mn_mm}}. The question is: How wide must the teeth be? Let us start with a narrow tooth. The other inputs are the default values of the page.

{{given narrow}}

{{results calc.gearpair narrow headline}}

The pitting safety factor is {{value narrow.check.S_H}}, but it must be at least {{value narrow.limit.S_H}}. The tooth root safety factor is {{value narrow.check.S_F1}}, far above its limit. In this pair the tooth flank sets the limit, not the tooth root.

{{results calc.gearpair narrow warnings}}

The warning gives the width needed. Let us round it up and calculate again.

{{given stage1}}

{{results calc.gearpair stage1 headline}}

The pitting safety factor becomes {{value stage1.check.S_H}} and all checks pass. The torque of the pinion is the same, so the tooth forces do not change:

- tangential force {{value stage1.row.Ft}},
- radial force {{value stage1.row.Fr}},
- axial force {{value stage1.row.Fa}}.

The gear has {{value stage1.in.z2}} teeth. The intermediate shaft therefore turns more slowly, and its torque grows by the ratio of the tooth counts. The sun of the planetary stage starts with this torque and speed. The example goes on on the page {{tool calc.planetary}}.

## Limits and common problems

{{coverage calc.gearpair}}

{{panel calc.gearpair scope}}

### Questions often asked

- **Why is the tooth root safety factor of a mesh taken from the design different?** The button chooses the simple method, so the result matches the value on the page {{tool design.trace}}. If you choose Method B in the list {{ui gearpair_in_root_method}}, you see the detailed value of the standard.
- **Why is the tooth root safety factor not evaluated once I enter a shift?** The simple method is chosen, and it does not cover profile shift. Choose Method B.
- **Why are there no rows for the backlash?** The backlash is calculated once the tooth thickness deviations of both gears are entered. The page {{tool calc.stack}} shows how much the tolerances change it.
- **Where do I enter the life?** The life is inside the factors $Z_{NT}$ and $Y_{NT}$. This page does not find these factors from the number of load cycles. For another life, read their values from ISO 6336 and enter them. A pair taken from the design
  brings the factors of its mission with it.
