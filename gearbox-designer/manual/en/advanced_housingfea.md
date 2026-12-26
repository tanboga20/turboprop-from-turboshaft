# {{tool advanced.housingfea}}

## What it does

The housing is more than a cover that keeps the oil inside. The thrust, the weight and the shocks of the propeller pass through it to the engine. The bearings, too, give the forces of the teeth to the housing.

Under these loads the housing gives way a little. When the bearing seats move, the shafts tilt and the teeth work with one end only. This page calculates how much the housing gives way, whether it is strong enough and at which frequencies it vibrates.

## When to use it

- Use it after you have chosen the layout and the gears, before you call the housing finished.
- Use it when you want to make the wall thinner or add ribs.
- Use it to compare the vibration of the housing with the frequencies of the propeller and the teeth.

The effect of a temperature difference is not on this page. The page {{tool advanced.housingtherm}} calculates it.

## Inputs

{{inputs advanced.housingfea}}

### Values from the design

Filling in this page by hand takes long. The button {{ui page_from_design}} brings the sizes of the housing, the bearing seats and the force on each seat. The list has two loads, each in two directions:

- The load of one hundred per cent is long-term operation. Judge the tilt of the teeth with it.
- The limit load is the largest load the aircraft is expected to meet in service. Judge the strength of the housing with it.

The moment of the propeller can come from both directions. So calculate the reversed rows as well.

### The input you have to decide

{{ui housingfea_in_housingfea_support}} describes how the housing is connected to the engine. Choose the option closest to the real connection of the engine. In preliminary design the connection is often not known. Then calculate both options and use the worse one.

## Step by step

1. Calculate the design on the page {{tool design.engine}}.
2. Press the button {{ui page_from_design}} on this page and choose the row with one hundred per cent load.
3. Choose the connection on the engine side.
4. Press the button {{ui page_compute}}. The first calculation can take a few minutes. If you only change the loads, the result arrives at once.
5. Read the tilt of the teeth and the natural frequencies.
6. Choose the row with the limit load, calculate again and read the safety against yield.
7. If a check is not satisfied, change the ribs first and then the wall.

{{shot advanced_housingfea_page}}

## Reading the result

Each check answers a different question:

| Check | What happens if it is not satisfied? | What to do |
| --- | --- | --- |
| {{ui housingfea_check_mesh_tilt}} | The teeth work at a slant, and the load gathers at one end. | Give the teeth the correction written in the warning or make the housing stiffer. |
| {{ui housingfea_check_coupling_tilt}} | The spline that joins the carrier to the shaft wears quickly. | Add ribs to the nose on the propeller side. |
| {{ui housingfea_check_yield}} | The housing bends for good. | Find the place of the largest stress in the picture and strengthen it. |
| {{ui housingfea_check_resonance}} | The housing vibrates together with the propeller or the teeth. | Stiffen the vibrating wall with ribs. |
| {{ui housingfea_check_mesh_convergence}} | The numbers are not final yet. | Reduce the value {{ui housingfea_in_h_mm}}. |

A rib is often better than a thick wall. If you make the wall thicker, the mass grows everywhere. A rib puts the material only where it is needed. The stress read at a rib is multiplied by 1.04, because the real housing with its fillets can have a little more.

Be careful with the natural frequencies. The calculation treats the engine as a part that never gives way. In reality the engine gives way too, and the frequencies fall a little. So do not count a frequency close to the limit as passed.

The detailed check on the page {{tool design.audit}} therefore looks at the stress of the vibration and not at the frequency:

- **The largest vibration.** The vibration of every engine is measured before delivery. The limit has been 0.15 mm peak to peak and 20 g so far (MIL-HDBK-1783B, A.4.13.1).
- **Its stress.** The stress in a vibrating wall is proportional to the velocity of the vibration. The frequency, the damping and the stiffness of the mounts do not change this ratio (NASA-HDBK-7005, 8.2.1.1).
- **Strength.** The strength of the casting was measured for 10 million load cycles. The vibration repeats more often. The app therefore lowers the strength by 10 % for each tenfold number of cycles. This ratio is an assumption of the app.
- **Result.** If the housing stands the steady stress and this vibration together, the condition is met. If it does not, the result is undecided, because the engine may vibrate less than the limit. The row then says how large the vibration measured in the engine test may be. The limit of the acceptance test stands beside it. This result does not rule out the design.

> Caution: A condition that is met does not mean that the engine vibrates little. The app does not calculate the real vibration or the force that reaches the aircraft. Only the engine test shows them.

### Formulas

{{panel advanced.housingfea formulas}}

## Example

Let us calculate the housing of the example gearbox with the limit load. The sizes of the housing and the bearing loads come from the design.

{{results advanced.housingfea limit headline}}

{{results advanced.housingfea limit checks}}

{{drawing advanced.housingfea limit 1}}

The change of shape in the picture is enlarged so that you can see it. The stress is largest at the yellow places. If you have to strengthen the housing, look at these places first.

If a row is not satisfied, the warning says which value has to change and by how much. Enter that value and calculate again. Write your decision and its reason in your report.

## Limits and common problems

{{panel advanced.housingfea scope}}

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The calculation takes very long | The element size is small for this housing. | Leave the field {{ui housingfea_in_h_mm}} empty. |
| It says that a cell is empty | A value of the engine or the propeller is not known. | Fill in the row named in the warning. |
| The model of the housing could not be built | A seat reaches beyond the outline, or two seats overlap. | Take the values again with the button {{ui page_from_design}}. |
