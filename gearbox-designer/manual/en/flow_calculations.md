# Calculating the design in detail

While the app searches for the arrangement, it checks every part with a simple method. At this stage you study the same parts with more detailed methods. Your goal is to find the weak point of the design.

## How do you use a calculation page?

{{shot flow_calculations_page}}

1. Open the page and press {{ui page_from_design}} (1). The sizes and loads of the design fill the fields.
2. If the design has several parts of the same kind, choose one in the list. Every shaft, for example, has its own row.
3. Press {{ui page_compute}} (2).
4. Look at the main result (3) first, then at the warnings.

> Note: Values come from the design to the calculation page, but they do not go back. A value you try on a calculation page does not change the design. If you like a change, you have to make it on the page {{tool design.engine}} and calculate again.

## In which order?

There is a reason for the order: Every step sets the load or the temperature of the next one.

| Order | Pages | Why at this point? |
| --: | --- | --- |
| 1 | {{tool calc.gearpair}}, {{tool calc.planetary}} | The teeth set the size of the gearbox. |
| 2 | {{tool calc.bearing}}, {{tool calc.plainbearing}} | The forces of the teeth reach the bearings. |
| 3 | {{tool calc.shaft}}, {{tool calc.shafthub}} | The shaft bends between the bearings and carries the torque. |
| 4 | {{tool calc.efficiency}}, {{tool calc.lube}}, {{tool calc.thermal}}, {{tool calc.film}} | Losses turn into heat. The oil carries the heat. Temperature changes the clearances and the thickness of the oil. |
| 5 | {{tool calc.bolt}} | The flange carries the whole load of the propeller. |
| 6 | {{tool calc.fits}}, {{tool calc.gdt}}, {{tool calc.stack}} | Tolerances are chosen when the sizes are known. |
| 7 | {{tool calc.noise}} | When the design is finished, you estimate how loud it is. |
| 8 | {{tool calc.special}} | A gearbox that carries its normal loads is then checked for faults and overloads. |

If your propeller is not decided yet, start with the page {{tool calc.blade}}. There you can try diameters, speeds and numbers of blades.

### 1. Teeth

A tooth can fail in two ways. Small pieces can break out of its surface (pitting), or it can break at its root. Look at the safety factor of each of them. Pitting grows slowly and gives signs. Breaking happens suddenly, so its limit is higher.

### 2. Bearings

The page {{tool calc.bearing}} chooses the lightest bearing in the catalogues that reaches the required life. This choice also goes to the CAD pages. The sizes of a bearing that is not chosen stay a rough estimate.

### 3. Shafts

A shaft has three tests to pass:

- It must not bend for good at the largest load.
- A load that changes direction in every turn must not crack it over time (fatigue).
- The running speed must stay away from the critical speed. At the critical speed the shaft resonates with its own vibration.

### 4. Heat and oil

A small part of the power that enters the gearbox turns into heat. {{tool calc.efficiency}} finds this heat, and {{tool calc.lube}} sizes the oil and the cooler that carry it away. {{tool calc.thermal}} looks at how the parts expand as they warm up. The clearances of the bearings and the teeth must remain when they are hot.

The page {{tool calc.film}} says whether the oil keeps the teeth apart. If the oil is not enough, the teeth can weld for an instant and tear apart. This is called scuffing.

### 5 and 6. Bolts and tolerances

The tightening torque of a bolt is a number used in assembly. Tolerances are numbers that go to the workshop. Calculate both when the design will no longer change.

## A closer study

The pages of the group {{ui group_advanced}} take longer. Do not use them for every try, use them when the design has settled:

| Page | When is it needed? |
| --- | --- |
| {{tool advanced.toothfea}} | If the safety of the tooth root is close to its limit. |
| {{tool advanced.carrierfea}} | If you suspect that the planet carrier bends and moves the teeth. |
| {{tool advanced.housingfea}} | If you have to know how much the housing gives under load. |
| {{tool advanced.housingtherm}} | If you wonder where the bearing seats go when the housing warms up. |
| {{tool advanced.torsion}} | If you ask whether propeller, shafts and engine can vibrate together. |

On these pages, FEA is the calculation that divides a part into small elements. Some of the pages need an extra product. The chapter {{ref start_install}} lists them.

## The decisions you make

| What did you see? | What can you do? |
| --- | --- |
| The safety of the tooth surface is not sufficient | Raise the limit {{param SH_min}} or choose a stronger steel. The app then finds larger teeth. |
| The bearing life is not sufficient | Choose a larger bearing in the list. If there is no room, review the arrangement. |
| The critical speed is close to the running speed | Lower the value {{param span_prop_mm}} or make the shaft thicker on the page {{tool cad.partedit}}. |
| The oil becomes too hot | Raise the oil flow or the size of the cooler. |
| No clearance is left when hot | Choose a bearing class with more clearance. |

Do not loosen a limit only to make a check pass. Read the source of the limit first. If its condition does not apply to your design, write down your reason.

## Before you go on

- The main result of every page must be green, or you must know why it is not.
- You must note the missing data of every check that says {{ui page_state_not_evaluated}}.
- All bearings must be chosen.
- If a calculation made you change the design, go back to the second stage and calculate again.

## What goes to the next stage?

The CAD pages take the sizes from the design and the bearings from the rows you chose. The assembly stages use the calculations of the fits and the bolts. The next chapter: {{ref flow_cad}}.
