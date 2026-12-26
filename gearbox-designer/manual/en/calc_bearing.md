# {{tool calc.bearing}}

## What it does

This page does two jobs for the bearing of a shaft. With {{ui choice_brg_mode_select}} it tries every bearing of the catalogue and finds the lightest suitable one. If none of them is enough for the speed or the load, it looks at aircraft bearings. With {{ui choice_brg_mode_check}} it calculates the life and the static safety of a bearing you already have.

A bearing can fail for three reasons. The app checks each of them separately:

- **Fatigue:** The surface of the rings and balls flakes off after millions of turns. The measure of this is the life of the bearing.
- **Crushing:** A large load of short duration leaves a permanent mark in the track of the balls. The measure of this is the static safety factor.
- **Speed:** The bearing gets hot, and its cage and oil cannot keep up. For a standard bearing the limiting speed counts, for an aircraft bearing the DN value. The DN value is the bore times the speed.

## When to use it

- Use it once the diameter of the shaft and the loads on the bearings are known. The loads come from the tooth forces on the page {{tool calc.gearpair}} and from the layout of the shaft.
- Use it to look for a real bearing for the main bearings of the design. The design calculation gives no bearing name, only the load rating needed.
- Use it before you decide on the diameter of the shaft. The app shows at once whether a suitable bearing exists for that diameter.

The bearing inside the planet is not on this page. The page {{tool calc.planetary}} calculates it.

## Inputs

{{inputs calc.bearing}}

When the app selects the bearing, the load ratings, the outside diameter and the limiting speed also come from the catalogue. You fill in these fields only when you check your own bearing.

### Which type should you choose?

| Type | What does it carry? | Its place in the gearbox |
| --- | --- | --- |
| {{ui choice_brg_type_deep_groove}} | It carries a radial load and some axial load. | It is used on lightly loaded shafts and accessory shafts. |
| {{ui choice_brg_type_cyl_roller}} | It carries only a radial load, but more of it than a ball bearing of the same size. | It is used at both ends of gear shafts and propeller shafts. |
| {{ui choice_brg_type_angular_40}} | It carries a large axial load in one direction. | It is mostly used in pairs. |
| {{ui choice_brg_type_four_point}} | It carries an axial load in both directions. | It takes the axial force of a helical gear or of the propeller. |

On a shaft with a helical gear the common layout is two cylindrical roller bearings and one four-point bearing. The roller bearings carry the radial load. The four-point bearing carries only the axial load. For this its housing leaves a gap of 1 mm all round (SKF recommends 1 to 2 mm). The shafts the app designs also have this layout.

If the direction of the load does not suit the type you chose, the app chooses no bearing of that type. It tells you which type suits. A cylindrical roller bearing carries no axial load. In a four-point bearing the axial load has to be at least 1.27 times the radial load.

### Where do the loads come from?

If the gear is exactly in the middle of two bearings, each bearing carries half of the load. The load here is the resultant of the tangential and the radial force. If the gear is closer to one bearing, that bearing carries more. Its share is the distance from the gear to the other bearing divided by the distance between the bearings. The axial force also bends the shaft and changes the load of the roller bearings a little. A first calculation mostly neglects this effect.

Write the parts of the mission into the table {{ui bearing_in_load_spectrum}}. For a single load one row is enough, its time share is then one hundred per cent. The static loads are separate. Enter the load of the worst moment in the fields {{ui bearing_in_Fr0_N}} and {{ui bearing_in_Fa0_N}}.

### Values from the design

The list holds the main bearings of the design. When you choose one, the shaft diameter, the loads, the speed, the required life and the limits are filled in. The design calculation finds only the load rating each bearing needs. Here you look for the real bearing that fits the place. The design does not say how much room there is for the bearing. Fill in the fields {{ui bearing_in_Dmax_mm}} and {{ui bearing_in_Bmax_mm}} yourself.

## Step by step

1. Choose the selection from the catalogue in the list {{ui bearing_in_brg_mode}} and the type of the bearing in the list {{ui bearing_in_brg_type}}.
2. Enter the diameter of the shaft in the field {{ui bearing_in_d_mm}} and the speed in the field {{ui bearing_in_n_rpm}}. Write the loads into the table.
3. Check the required life and the smallest static safety. If there is little room, enter the largest outside diameter and width too.
4. Press {{ui page_compute}}. The main result gives the name and the life of the bearing. If it must be ordered, the warning tells you what to ask the maker for.
5. Compare the bearings in the drawing. The horizontal axis shows the mass, the vertical axis the life.
6. The bearings tried are listed below the results table. Each one that does not suit has its reason beside it. If the lightest one is very close to a limit, look at the next one too.
7. When you have chosen the bearing, go to the page {{tool calc.fits}} for the tolerances of the shaft and the housing.

{{shot calc_bearing_page}}

## Reading the result

{{results calc.bearing}}

### Which bearing do you need?

The limiting speed of the catalogue is for a standard bearing with ordinary lubrication. In an aircraft bearing the oil comes from a jet and the cage is machined from metal. The DN value sets the limit of such a bearing. The stronger the cage, the higher this limit. Three results are possible:

- **A standard bearing fits.** The speed is below the limiting speed of the bearing. The main result is the lightest suitable bearing of the catalogue.
- **An aircraft bearing is ordered.** Standard bearings are not enough for the speed or the load, but the DN value is below the limit of a cage. The warning also names the cage. For a roller bearing the main result is a bearing from the maker's aerospace guide. The result is often {{ui page_state_not_evaluated}}, because the maker has to confirm the life of this bearing. The warning lists the values you give to the maker. You also ask the maker for a size that is not in the guide. This is the case for the four-point bearing of the input shaft.
- **No bearing fits.** The DN value is above the limit of the strongest cage or of the design. Or the load is very large. Or the type you chose carries no load in this direction. The warning tells you which value to change.

The maker does not publish the mass and the fatigue load limit $C_{u}$ of aircraft bearings. The app therefore gives no mass and calculates the life with a rough estimate of $C_{u}$. If the life is too short with this estimate, the app does not choose the bearing. If the life is long enough, it offers the bearing but does not count it as passed. If the life is long enough even with a $C_{u}$ of zero, the result is certain. The same rule holds if you check your own bearing and leave the fatigue load limit empty.

### Basic life and modified life

The basic life $L_{10h}$ is the time that ninety per cent of equal bearings reach without fatigue. It depends only on the load. The modified life $L_{nm}$ also counts the thickness of the oil film and the cleanliness of the oil. Compare the two:

- If the modified life is shorter, the oil film is thin or the oil is dirty. Before you look for a larger bearing, look at the inputs {{ui bearing_in_Top_C}} and {{ui bearing_in_cleanliness}}.
- If the modified life is much longer, the load is close to the fatigue load limit or below it. A result of hundreds of thousands of hours does not promise a time. It only says that this bearing will not fail by fatigue. Wear, dirt or sliding will end it.

The viscosity ratio $\kappa$ shows how well the oil film separates the metal surfaces. Below 1 the surfaces touch in places. Above 1 the film separates them better.

### The steel of the bearing

A fatigue crack mostly starts at foreign particles inside the steel. Steel melted in vacuum has few of them. If you choose such a steel, the life grows by the factor $a_S$. The published factor is 6 for CEVM steel and 12 for VIM-VAR M50 steel (NASA TM-87014).

- Today the load rating $C$ already holds a part of this gain. The app divides by that part. For CEVM steel 4.4 remains for a roller bearing and 2.7 for a ball bearing.
- With clean oil and a thick film ISO 281 lengthens the life too, because it also counts clean steel. The app does not multiply the two gains, it takes the larger one. Poor oil still shortens the life.
- The steel only changes the fatigue life. The static safety, the speed limit, the clearance and the stresses of the shaft stay the same. When the life is long enough, they decide the size.

Think of the required life on the same basis. The usual 8,000 hours of gearboxes are a catalogue life (NASA CR-135192). With a better steel this requirement is easier to meet. You decide whether to raise it. This is why catalogue steel is the default. The T56 is the exception, the steel of its bearings is published.

### What does the life depend on?

If the load rises by ten per cent, the basic life of a ball bearing falls by about twenty-five per cent. For a roller bearing it falls by about twenty-seven per cent. If the speed doubles, the life in hours halves. If the life is only a little too short, the next heavier series of the same bore is mostly enough.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui bearing_chk_life}} | Choose a heavier series or a bearing with a larger bore. Look at the temperature and the cleanliness of the oil too. |
| {{ui bearing_chk_static}} | Choose a bearing with a larger static load rating. Check also that the load of the worst moment is right. |
| {{ui bearing_chk_speed}} | This bearing is not suitable for this speed. Ask the maker for the aircraft version or reduce the speed. |
| {{ui bearing_chk_speed_cage}} | Reduce the speed or the diameter of the shaft. No cage can run at this speed. |
| {{ui bearing_chk_DN}} | Reduce the diameter or the speed of the shaft. |
| {{ui bearing_chk_axial}} | Give the axial load to a ball bearing. |
| {{ui bearing_axial_least}} | Give the radial load to a separate roller bearing. |
| {{ui bearing_axial_most}} | Choose a larger bearing or a four-point bearing. |

### Formulas

{{panel calc.bearing formulas}}

## Example

The intermediate shaft of the example gearbox carries the gear of the first stage and the sun of the second stage. The gear is in the middle of two roller bearings. Take the resultant of the tangential and the radial force from the chapter {{tool calc.gearpair}}. One bearing carries half of it. The load of the worst moment is found with the short-time torque factor of the gears. The chapter {{tool calc.shaft}} sets the diameter of the shaft. Here we use that diameter: {{value roller.in.d_mm}}.

{{given roller}}

{{results calc.bearing roller headline}}

{{results calc.bearing roller checks}}

The modified life is {{value roller.check.life}}, and the basic life is {{value roller.row.L10h}}. The load is small compared with the fatigue load limit. This is why the modified life is longer. The viscosity ratio is {{value roller.row.kappa}}, so the film does not fully separate the surfaces. If the oil gets hotter, the film becomes thinner and the life shorter.

### Axial load

On the same shaft a four-point bearing carries the axial force of the helical gear. The housing of this bearing has a radial gap. The bearing therefore takes no radial load. A pin in the liner keeps the ring from turning.

{{given ball}}

{{results calc.bearing ball headline}}

The life is very long. Here the diameter of the shaft decides the choice, not the load.

### Fast shaft

The input shaft carries the same radial load, but its speed is {{value fast.in.n_rpm}}. Let us try a thinner shaft.

{{given fast}}

{{results calc.bearing fast headline}}

{{results calc.bearing fast warnings}}

This result is expected for the input shafts of turboprop gearboxes. A standard bearing is not made for this speed. The DN value {{value fast.check.DN}}, however, is below the limit of an aircraft bearing with a brass cage. The app therefore picks the bearing of the aerospace guide that comes closest to this load.

The basic life of this bearing is a little below the required one. The rough estimate that also counts the oil film is far above it. The result is therefore {{ui page_state_not_evaluated}}, and the maker confirms the life. Do not write a catalogue bearing into your report that does not fit. Give the name, the cage and the DN value of the bearing. Write down the load ratings needed as well, and ask the maker for the bearing:

- dynamic load rating at least {{value fast.row.C_req}},
- static load rating at least {{value fast.row.C0_req}}.

## Limits and common problems

{{coverage calc.bearing}}

{{panel calc.bearing scope}}

### Questions often asked

- **What do I do if the catalogue does not have my diameter?** The app looks only at bearings with the bore you enter. The warning gives the smallest and the largest bore of the catalogue and the nearest suitable one. Change the shaft to that diameter.
- **The life of a lightly loaded roller bearing is very long, can this be a problem?** Yes, it can. Under a very small load the rollers slide instead of rolling and damage the surface. The app does not check this. Look at the minimum load relation of the maker.
- **Why was the life not evaluated?** The viscosity ratio is below 0.1, and the standard gives no factor there. Lower the temperature of the oil or enter a thicker oil.
