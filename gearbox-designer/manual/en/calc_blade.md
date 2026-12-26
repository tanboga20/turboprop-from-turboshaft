# {{tool calc.blade}}

## What it does

This page calculates how much thrust a propeller blade gives with your engine. The blade comes from one of two ways.

- **The app calculates it:** The app finds the blade with the least loss for the power, the diameter and the speed.
- **Test propeller:** The blade of a propeller that NACA measured in the wind tunnel is scaled to your diameter.

Both ways give the thrust, the efficiency, the speed of the blade tip, the mass of the propeller and the load at the hub. The table also says how far the result lies from measurements.

## When to use it

- Use it to see what blade you need when the propeller is not chosen yet.
- Use it for an estimate when the maker gives no mass or moment of inertia.
- Use it to see what the diameter, the number of blades and the speed do to the thrust.
- Use it to learn whether the thrust is enough for your aircraft.

This page does not change the inputs of the gearbox. You enter the values you like on the page {{tool design.engine}} yourself.

## Inputs

{{inputs calc.blade}}

### Origin of the blade

| Option | When does it suit? |
| --- | --- |
| {{ui choice_bl_way_own}} | Choose it when the propeller is not decided yet. The app finds the width and the twist for your flight. |
| {{ui choice_bl_way_clark}} | Choose it for a known blade that was measured. Its section is Clark Y, which is good at low speed. It was measured with 3 and 4 blades. |
| {{ui choice_bl_way_high}} | Choose it for a measured blade of a fast aircraft. Its section is NACA 16. It was measured with 2 blades. |

### Mostly for which flight?

No blade is the best in every flight. A fast cruise wants a narrow blade with much twist, a slow flight wants a wide one. The field {{ui blade_in_bl_use}} says which flight matters. With {{ui choice_bl_use_mixed}} the app weighs the flights by their time shares.

### Values of the aircraft

The field {{ui blade_in_bl_LD}} is optional. If you fill it in, the app also says whether the thrust is enough for the aircraft. If {{ui blade_in_bl_span_m}} is filled in as well, it answers the same question for climb and loiter.

## Step by step

1. Press {{ui page_from_design}}. The app brings the powers, the diameter, the speeds and the mass of the aircraft.
2. Choose where the blade comes from in {{ui blade_in_bl_way}}.
3. Choose the most important flight in {{ui blade_in_bl_use}}. For climb or loiter, enter the speed, too.
4. Press {{ui page_compute}}. The main result is the efficiency in the flight you chose.
5. Look at the last drawing. It shows what another number of blades or another diameter gives.
6. If you need them, enter the mass, the moment of inertia and the blade width of the propeller on the page {{tool design.engine}}.
7. If you want to see the blade in CATIA, press {{ui page_cad}} and choose a folder. The note in the folder says how to run the script.

{{shot calc_blade_page}}

## Reading the result

{{results calc.blade headline}}

{{results calc.blade checks}}

### How good is the calculation?

The app calculates the propellers NACA measured anew at the same power and compares the thrust. The last four rows of the table give the difference. A minus sign means that the calculation gives less thrust than was measured. That is the safe side. With a plus sign the real propeller gives less thrust. The mean is positive with NACA 16 sections, so leave a margin in the thrust. No factor was changed to close the gap.

The largest differences appear when the air separates from the surface of the blade. A propeller comes into this range at low speed and high power. For the Clark Y blade the calculation was {{value tested.row.acc_lo}} off there. The propeller with NACA 16 sections was not measured under such a load. So its error there is not known. The app warns you when one of your flights lies in this range.

### Drawings

| Drawing | What does it show? |
| --- | --- |
| {{ui blade_fig_blade_title}} | The shape of the blade from the front. Below it are five sections and their angles in cruise. |
| {{ui blade_fig_thrust_title}} | How the thrust falls when the speed rises. No propeller of this diameter can exceed the dotted line. On a thin dashed line the blade works outside the section data. The thrust there is not certain. |
| {{ui blade_fig_measured_title}} | The measured efficiencies are lines, the calculated ones are circles. |
| {{ui blade_fig_choices_title}} | What one blade more or less and a slightly different diameter would do. |

### If a check is not met

| Check | What to do? |
| --- | --- |
| {{ui blade_check_power}} | Raise the number of blades or the diameter. |
| {{ui blade_check_width}} | Raise the number of blades or the diameter. |
| {{ui blade_check_tip}} | Lower the diameter or the propeller speed. |
| {{ui blade_check_stress}} | Choose a stronger material or lower the speed. A hollow blade never counts as suitable here, solve it in ANSYS. |
| {{ui blade_check_thrust}} | Raise the power in this flight or the diameter. |

You see the last check only when {{ui blade_in_bl_LD}} is filled in. The width is checked only for a blade the app calculates. The stress of a composite blade is not judged.

### How far can you trust the stress?

The app calculates the blade like a bar. We also solved the same blade in ANSYS, with three materials. It is the blade NACA 5868-9 with a diameter of 3.048 m at 1000 rpm. Kind of comparison: {{ui compare_same_inputs}}.

| Blade | Place | App | ANSYS |
| --- | --- | --- | --- |
| Solid aluminium | Largest stress | 37 MPa | 28 MPa |
| Glass fibre with foam | Largest stress | 46 MPa | 32 MPa |
| Hollow steel | Root of the blade | 66 MPa | 83 MPa |
| Hollow steel | 39% of the radius | 83 MPa | 106 MPa |
| Hollow steel | Where the shank turns into the blade section | 60 MPa | 240 MPa |
| Hollow steel | The end of this part, 20% of the radius | 54 MPa | 80 MPa |

- **Solid or foam filled blade:** The calculation lies on the safe side. The centrifugal force pulls the bent blade straight and lowers the stress. The app leaves this out.
- **Hollow blade:** The calculation may not lie on the safe side. The thin wall also bends by itself, which a bar does not know. If the stress is above the limit, the blade is not suitable. If it is below, the result is not certain and you have to solve the blade in ANSYS. The button {{ui blade_next}} takes you to that page.
- **Where the shank turns into the blade section:** The shape of this part is an assumption of the app. The stress there is not that of a real blade. But the app cannot show that a real shape is better either.

These are the numbers of one flight point, your blade will have another difference.

### Formulas

{{panel calc.blade formulas}}

## Example

Think of a propeller that takes {{value default.in.bl_to_P}} at take-off. Its diameter is {{value default.in.bl_D_m}}, its speed is {{value default.in.bl_n_rpm}} and it has 5 blades. Let the app calculate the blade.

The efficiency in cruise is {{value default.headline}}. The propeller gives {{value default.row.T_to}} at take-off and {{value default.row.T_cr}} in cruise. The whole propeller weighs about {{value default.row.m}}.

{{drawing calc.blade default 1}}

{{drawing calc.blade default 2}}

### A lighter material

In the aluminium blade the steady stress is {{value default.row.sigma}}. This is more than allowed, so the check {{ui blade_check_stress}} is not met. Now let us make the blade of glass fibre composite.

{{given glass}}

The propeller then weighs about {{value glass.row.m}}. The thrust and the efficiency do not change. The app does not judge the stress of this material. Ask the maker for its strength.

### A measured blade

Now let the same engine turn the blade of the propeller NACA 5868-9.

{{given tested}}

The efficiency in cruise becomes {{value tested.headline}}. The take-off thrust is {{value tested.row.T_to}}. This blade was made for slower aircraft.

{{drawing calc.blade tested 3}}

### Few blades, small diameter

{{given small}}

Two short blades would have to be very wide to take this power. The activity factor is {{value small.row.AF}}, while blades in use have at most 230. So the check {{ui blade_check_width}} is not met. More blades or a larger diameter are needed.

## Limits and common problems

{{coverage calc.blade}}

{{panel calc.blade scope}}

### Questions people ask

- **Can I make this blade?** No, this is a preliminary design. Vibration, fatigue, bird strike and ice were not calculated. A blade is certified for them by test.
- **What does the CATIA part show?** It shows the outer shape of the blade and its round shank that goes into the hub. It is solid. The inside of a hollow or foam-filled blade is not drawn.
- **Which data do I use if the maker gives some?** Use the data of the maker. This page gives an estimate for a propeller without data.
- **Where is the thrust at the very start of the take-off?** The blade is loaded most when the aircraft stands. This case was not compared with measurements, so it is not given. Enter a speed of the take-off run in {{ui blade_in_bl_to_V}}.
- **Why does the whole propeller weigh twice as much as its blades?** In older metal propellers the hub and the mechanism that turns the blades weigh about as much as the blades. For a composite blade this is an assumption.
