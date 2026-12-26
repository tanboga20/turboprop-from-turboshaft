# {{tool calc.fits}}

## What it does

This page calculates what happens when a shaft and a hole come together. Is there a clearance between them, or does the shaft sit tightly? The app turns tolerance classes such as H7, g6 or k5 into micrometres. Then it takes the working temperature of the parts into account.

There is a separate choice for rolling bearings. The app knows the tolerance range of the bearing rings. It tells you whether the fit suits the load, and it gives the class the makers recommend.

## When to use it

- Use it after you have chosen the bearing on the page {{tool calc.bearing}}. Here you choose the tolerance of the shaft and of the seat in the housing.
- Use it before you write a fit on a drawing. You see what happens in the loosest and in the tightest pair.
- Use it for an aluminium or magnesium housing. You see whether the fit becomes loose when it gets hot.

For an interference fit that has to carry torque, use the page {{tool calc.shafthub}}. That page also calculates the pressure, the stress and the torque carried.

## Inputs

{{inputs calc.fits}}

### What do the letters mean?

A capital letter describes the hole, a small letter describes the shaft. The letter gives the place of the tolerance range relative to the nominal diameter. The number gives the width of the range. A small number means a narrow range and expensive machining.

The letter H starts exactly at the nominal diameter and goes upwards. This is why only the letter of the shaft decides the kind of fit in an H hole. The letter g gives a clearance fit. The letters k, m and n give a transition fit. In a transition fit some pairs have clearance and some are tight. The letter p and the ones after it give an interference fit.

### Does the load travel around the ring?

This question decides the right fit of a bearing. If the shaft turns under a load of constant direction, every point of the inner ring passes under the load in turn. The inner ring then has a rotating load and must sit tightly. On the outer ring the load is always at the same point. A small clearance does no harm there. This clearance also lets the shaft grow along its axis when it gets hot.

In a planet it is the other way round. The planet turns, but the load always has the same direction relative to the carrier. This is why the outer ring has the rotating load there.

### Temperature

Enter the real working temperatures. The fit changes only if the two parts expand by different amounts. If their materials and temperatures are the same, the fit does not change.

### Values from the design

The list has the inner ring of every main bearing on its shaft. The shaft class comes filled with the class the makers recommend. In a stage whose planets turn on roller bearings, the planet bore is in the list too. This row is only a trial, because the design has no separate outer ring there. The seats in the housing are not in the list. For an outer ring, enter the kind, the diameter and the temperature of the housing yourself.

## Step by step

1. Choose the kind in the list {{ui fits_in_fits_mode}}: two classes, an inner ring or an outer ring.
2. Choose the diameter and the tolerance classes.
3. If you chose two classes, also choose the kind of fit you want in operation. If you chose a bearing, enter the load the ring sees, the type of bearing and the load ratio.
4. Enter the temperature and the thermal expansion of the two parts.
5. Press {{ui page_compute}}.
6. In the drawing, look at the two tolerance ranges and at the fit to their right. If the temperature changes the fit, two fits stand side by side. One is for 20 °C, the other is for the working temperature.
7. For a bearing, look at the warnings as well. If your class differs from the one the makers recommend, the app gives the recommended class.

{{shot calc_fits_page}}

## Reading the result

{{results calc.fits}}

### Plus and minus

A plus value means clearance, a minus value means tightness. The main result is the clearance of the loosest pair. The loosest pair is the widest hole with the thinnest shaft. If this value is plus, some of the pairs you make have clearance. If it is minus, all pairs are tight. The tightest pair matters too. It decides the mounting force and how much the ring widens.

### What should you look at for a bearing?

- A ring with a rotating load has to sit tightly in an average pair. A loose ring turns slowly in its place and wears the surface it sits on.
- The clearance of a ring with a stationary load must not go over the limit. A ring that is too loose sits at an angle and vibrates.
- Do not choose a fit that is tighter than needed. The inner ring widens, the clearance inside the bearing disappears and the bearing gets hot.

### When a check fails

| Check | What to do? |
| --- | --- |
| {{ui fits_check_fit_kind}} | Choose a shaft class that suits the deviation in the warning. |
| {{ui fits_check_ring_tight}} | Choose the tighter class the page recommends. |
| {{ui fits_check_ring_play}} | Choose a tighter class for the seat. In a light alloy housing, put a steel liner in the seat. |

### Formulas

{{panel calc.fits formulas}}

## Example

Let us choose the fits of the roller bearing from the chapter {{tool calc.bearing}}. The load ratio is the load of the bearing divided by the dynamic load rating in the catalogue. In this example it is {{value inner.in.PC}}.

### Inner ring on the shaft

The shaft turns, and the direction of the gear force does not change. The inner ring has a rotating load.

{{given inner}}

{{results calc.fits inner headline}}

{{results calc.fits inner checks}}

Even the loosest pair is tight. If we put the same shaft into a gear with an H7 bore, the clearance would be between {{value inner.row.PHmin}} and {{value inner.row.PHmax}}. So some gears would stay loose. The bore of a bearing is made smaller than its nominal diameter. This is why the same shaft is always tight in a bearing.

### Outer ring in an aluminium housing

The outer ring has a stationary load. The housing is aluminium and gets hot in operation. The ring is steel.

{{given housing}}

{{results calc.fits housing headline}}

{{results calc.fits housing warnings}}

{{drawing calc.fits housing 1}}

The clearance of the loosest pair is {{value housing.row.P20max}} at {{value inner.in.T_hole_C}}. When it gets hot, it becomes {{value housing.row.Pmax}}. Aluminium expands more than steel and increases the clearance by {{value housing.row.dP}}. The warning recommends a tighter class. But it is hard to put a bearing into such a tight seat in the cold.

### A seat with a steel liner

In aircraft gearboxes, a light alloy housing usually gets a steel liner. The seat is now steel. Let us set the expansion of the outer part to {{value sleeve.in.alpha_hole}} and keep the other inputs.

{{results calc.fits sleeve headline}}

The fit does not change with the temperature. The clearance also stays far below the limit. Calculate the interference fit of the liner in the housing separately.

## Limits and common problems

{{coverage calc.fits}}

{{panel calc.fits scope}}

### Questions often asked

- **Is a k5 shaft an interference fit?** That depends on the hole. It gives a transition fit in an H7 hole and sits tightly in a bearing. The shaft class alone does not tell you the fit.
- **I do not know the load ratio, what should I do?** Leave the field empty. The app uses the row for a normal load. If you have chosen the bearing, divide the load by the dynamic load rating in the catalogue.
- **Why is the class I chose not defined for this diameter?** ISO 286 does not give every letter for every diameter. Look at the warning and choose a class close to it.
