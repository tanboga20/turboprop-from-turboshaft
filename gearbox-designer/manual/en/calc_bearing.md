# {{tool calc.bearing}}

## What it does

It does two jobs for a shaft bearing. In selector mode it tries every bearing of the catalogue and finds the lightest one
that meets the conditions. If none is enough for the speed of the shaft, it looks at aircraft bearings made to order. In check
mode it calculates the life and the safety of a bearing you already have.

A bearing can fail for three separate reasons, and the tool checks each of them:

- **fatigue:** the rings and rolling elements flake after millions of revolutions; the measure is the life,
- **indentation:** a large short load leaves marks in the raceway; the measure is the static safety,
- **speed:** the bearing heats up, the cage and the lubrication cannot keep up; the measure is the limiting speed of a
  standard bearing and the DN value of an aircraft bearing.

## When to use it

- When the diameter of the shaft and the bearing loads are known. The loads come from the tooth forces of
  {{tool calc.gearpair}} and from the layout of the shaft.
- When you look for a real catalogue bearing for the main bearings of the design. The design does not name a bearing, it
  only gives the load rating it needs.
- Before you fix the shaft diameter: the selector shows at once whether a suitable bearing exists at that diameter.

The bearing inside a planet is not a subject of this tool; {{tool calc.planetary}} calculates it.

## Inputs

{{inputs calc.bearing}}

In selector mode you do not enter the load ratings, the outside diameter and the limiting speed, they come from the
catalogue. Those fields are used in check mode only.

### Which type to choose

| Type | What it carries | Its place in a gearbox |
| --- | --- | --- |
| {{ui choice_brg_type_deep_groove}} | Radial load and some axial load | Lightly loaded shafts, accessory shafts |
| {{ui choice_brg_type_cyl_roller}} | Radial load only, more than a ball bearing of the same size | Both ends of gear and propeller shafts |
| {{ui choice_brg_type_angular_40}} | A large axial load in one direction | Usually in pairs |
| {{ui choice_brg_type_four_point}} | Axial load in both directions | The axial force of a helical gear or of the propeller |

The usual arrangement of a shaft with a helical gear is two cylindrical roller bearings and one four-point bearing. The
rollers take the radial load, the four-point bearing the axial load only. The design of the app uses this arrangement too.

### Where to find the loads

If the gear sits exactly in the middle of two bearings, each bearing carries half of the resultant of the tangential and the
radial force. If the gear is nearer to one end, the nearer bearing is loaded more: its load is the ratio of the distance to
the other bearing to the span. The axial force also tries to bend the shaft and changes the load of the rollers a little; a
first calculation usually leaves this out.

Write the steps of the mission into the table {{ui bearing_in_load_spectrum}}. A single load needs a single row with a time
share of one hundred per cent. The static loads are separate: enter the largest load of the mission, however short, in the
fields {{ui bearing_in_Fr0_N}} and {{ui bearing_in_Fa0_N}}.

### Values from the design

The list holds the main bearings of the design; they come in selector mode. The shaft diameter, the loads of the mission, the
speed, the life asked for and the limits are filled in. For each bearing the design finds only the load rating needed; here
you look for the real bearing for that place. The design does not say how little room there is: you enter
{{ui bearing_in_Dmax_mm}} and {{ui bearing_in_Bmax_mm}} yourself.

## Step by step

1. Choose the selector in the list {{ui bearing_in_brg_mode}} and the type in the list {{ui bearing_in_brg_type}}.
2. Enter the shaft diameter in the field {{ui bearing_in_d_mm}}, the loads in the table and the speed in the field
   {{ui bearing_in_n_rpm}}.
3. Check the life asked for and the least static safety. If space is short, also enter the largest outside diameter and width.
4. Press {{ui page_compute}}. The main result is the name of the bearing. If it has to be ordered, the warning says what to
   write to the maker.
5. Compare the candidates in the drawing: the horizontal axis is the mass, the vertical axis the life.
6. For each candidate at the bottom of the results table the reason is given why it does not fit. If the lightest bearing is
   very close to a limit, look at the next one.
7. When the bearing is chosen, go to {{tool calc.fits}} for the tolerances of the shaft and the housing.

{{shot calc_bearing_page}}

## Reading the result

{{results calc.bearing}}

### A standard bearing, an order or neither

The limiting speed in a bearing catalogue holds for a standard bearing in ordinary lubrication. For an aircraft bearing with a
machined cage and oil jets the DN value sets the limit: the bore times the speed. The stronger the cage, the higher this limit.
The page therefore gives one of three results:

- **A standard bearing fits.** The speed is below the limiting speed of the bearing. The main result is the lightest catalogue
  bearing that fits.
- **An aircraft bearing is ordered.** The speed is too high for standard bearings, but the DN value is below the limit of a
  cage. The page also gives the cage and the lubrication. For roller bearings the main result is a bearing from the aerospace
  guide of a maker. For a size the guide does not have, the result is “Not evaluated” and the warning gives the values to ask
  the maker for. This is so for the four-point ball bearing of the input shaft.
- **Neither fits.** The DN value exceeds the limit of the best cage too, or the load is too large. The warning says what to
  change.

The mass and the fatigue load limit of the aircraft bearings are not published. For them the basic life is checked, and their
mass is shown as not known.

### Basic life and modified life

The basic life $L_{10h}$ is the time ninety per cent of equal bearings reach; it looks at the load only. The modified life
$L_{nm}$ also takes the thickness and the cleanliness of the oil into account. The difference between the two tells something:

- If $L_{nm}$ is shorter than the basic life, the oil is thin or dirty. Before you look for a larger bearing, look at the
  inputs {{ui bearing_in_Top_C}} and {{ui bearing_in_cleanliness}}.
- If $L_{nm}$ is many times the basic life, the load has come near the fatigue limit. A result of hundreds of thousands of
  hours is no promise of real time; it says that this bearing will not end by fatigue. Wear, dirt or slip will end it.

The viscosity ratio $\kappa$ shows how far the oil film separates the rolling surfaces. Below 1 the surfaces touch in
places, above 1 the film separates them.

### What the life is sensitive to

With ten per cent more load the basic life of a ball bearing falls by about twenty-five per cent, that of a roller bearing by
about twenty-seven. The life in hours is inversely proportional to the speed. If the life is a little too short, the next
heavier series is usually more than enough.

### When there is a finding

| Check | What to do |
| --- | --- |
| {{ui bearing_chk_life}} | Choose the next heavier series or a larger bore; check the oil conditions |
| {{ui bearing_chk_static}} | Choose a bearing with a larger C0; check whether the peak load is really that large |
| {{ui bearing_chk_speed_cage}} | Reduce the speed or the diameter of the shaft; no cage lasts at this speed |
| {{ui bearing_chk_DN}} | Reduce the shaft diameter or the speed |
| {{ui bearing_chk_axial}} | Give the axial load to a ball bearing |

### Formulas

{{panel calc.bearing formulas}}

## Example

The intermediate shaft of the example gearbox carries the gear of the first stage and the sun of the second. The gear is in
the middle of two roller bearings. Half of the resultant of the tangential and the radial force in the chapter
{{tool calc.gearpair}} falls on one bearing. The short peak load is found with the same factor as in the static check of the
gear. The chapter {{tool calc.shaft}} will settle the shaft diameter; here we use its result, {{value roller.in.d_mm}}.

{{given roller}}

{{results calc.bearing roller headline}}

{{results calc.bearing roller checks}}

The modified life is {{value roller.check.life}}, the basic life {{value roller.row.L10h}}. The load is small compared with
the fatigue limit, so the modified life is the longer one. The viscosity ratio is {{value roller.row.kappa}}: the film does
not separate the surfaces fully, and warmer oil would shorten the life.

### The axial load

The same shaft gives the axial force of the helical gear to a four-point bearing. The seat of this bearing has radial
clearance, so it takes no radial load.

{{given ball}}

{{results calc.bearing ball headline}}

The life is very long. Here the shaft diameter decides the choice, not the load.

### The fast shaft

The input shaft carries the same radial load but turns at {{value fast.in.n_rpm}}. Let us try a thinner shaft.

{{given fast}}

{{results calc.bearing fast headline}}

{{results calc.bearing fast warnings}}

This is what to expect on the input shaft of a turboprop gearbox. A standard catalogue bearing is not made for this speed. The
DN value is {{value fast.check.DN}}, which is below the limit of an aircraft bearing with a brass cage. The page therefore takes
the bearing of the aerospace guide that comes closest to this load. Its basic life is a little below the one asked for, and the
rough estimate with the effect of the oil is far above it. The result is therefore “Not evaluated”, and the maker confirms the
life. Do not force a catalogue bearing into your report: give the
name of the bearing, its cage, the load ratings needed ({{value fast.row.C_req}} dynamic, {{value fast.row.C0_req}} static) and
the DN value, and ask the manufacturer for the bearing.

## Limits and common problems

{{coverage calc.bearing}}

{{panel calc.bearing scope}}

### Common questions

- **The catalogue does not have my diameter.** The selector looks at the rows of the type with the given bore. The warning
  gives the range of bores in the catalogue and the nearest one that suits; bring the shaft to that diameter.
- **A lightly loaded roller bearing passes the life check easily, is there a problem?** There may be. Under a very light load
  the rollers slide instead of rolling and damage the surface. The tool does not check this; look at the manufacturer's
  relation for the least load.
- **Why was the life not evaluated?** The viscosity ratio is below 0.1, and the standard gives no factor there. Cool the oil
  or enter a thicker one.
