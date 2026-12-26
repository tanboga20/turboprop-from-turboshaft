# {{tool calc.bolt}}

## What it does

This page calculates the torque a bolt is tightened with. It then checks whether the tightened joint holds under load.

A bolt works like a spring that presses the parts together. When it is tightened, it stretches and presses the parts with the force $F_{M}$. This force is called preload. If the outer load cannot separate or slide the parts, only a small share of it reaches the bolt. This is why a bolt calculation first finds the preload.

## When to use it

- Use it when you choose the size, the strength class and the number of bolts for a cover or a flange. Examples are the housing cover, a bearing cover and the flange of the ring.
- Use it before you write a tightening torque on an assembly drawing.
- Use it for a first look at whether friction carries the torque of a flange.

## Inputs

{{inputs calc.bolt}}

### Values from the design

The list has two flanges. The load of both is the limit load.

- **The joint flange of the housing:** The size, the strength class, the number and the places of the bolts come from the design. The load is the force that all bearings in front of the flange and the ring put on the housing. It is assumed that the engine side holds the housing. Only friction carries the torque, the dowel pins are not counted. The page can therefore ask for many bolts. If the pins take part of the torque, fewer are enough.
- **The propeller flange:** The thrust, the bending moment and the bolts come from the design. If the propeller has a published flange, its bolts are used. Otherwise the app chooses the bolts. The text in the list tells you which one it is. Here pins carry the torque, and the bolts carry only the thrust and the moment. If the published bolt has an inch size, the page takes the next smaller metric bolt. The strength class of the bolts of a published flange is not known. Choose the strength class of your own bolt yourself.

The friction class and the tightening factor do not come from the design. Choose both yourself to suit the assembly.

### Why does friction matter so much?

Most of the torque you put on the wrench is used up by friction. Only a small part of it stretches the bolt. If you tighten two bolts with the same torque, the oiled one is stretched much more. Choose the class that suits the real assembly in the list {{ui bolt_in_friction_class}}. On the drawing, write the state of the surface and the oil next to the torque.

### Tightening factor

{{ui bolt_in_alphaA}} describes the way of tightening. It is the preload of the most stretched bolt divided by that of the least stretched one. The app calculates the force in the bolt with the largest preload. It calculates the force that presses the parts with the smallest preload. A good way of tightening makes this factor smaller. The same bolt then carries more load.

### Load factor

{{ui bolt_in_Phi}} is the share of the outer load that goes into the bolt. It is small for thick and stiff parts. It is large for thin parts and for joints with a gasket. The app does not calculate this factor. If you are not sure, try a few values and see whether the result changes.

## Step by step

1. Choose the size, the strength class and the friction class of the bolt.
2. Choose the type of loading in the list {{ui bolt_in_bolt_mode}}. If a force tries to separate the parts, choose the axial load. If a moment tries to turn two flanges against each other, choose the flange.
3. Enter the axial load for a single bolt. For a flange, enter the torque of the whole flange, the number of bolts and the diameter of the bolt circle.
4. Press {{ui page_compute}}.
5. The main result is the tightening torque. Do not write this torque on a drawing before all checks pass.
6. If a check fails, read the warning. It gives the number of bolts needed or the largest load.

{{shot calc_bolt_page}}

## Reading the result

{{results calc.bolt}}

### When the tightening torque is red

The tightening torque depends only on the bolt, so the app always calculates it. The checks set its colour. A red torque means that the bolt can be tightened with this torque. But the joint does not carry the load.

### When a check fails

| Check | What happens? | What to do? |
| --- | --- | --- |
| {{ui bolt_check_bolt_load}} | The share of the outer load that reaches the bolt can make it yield. | Choose a larger bolt or a higher strength class. Check also that the load factor is right. |
| {{ui bolt_check_separation}} | The parts come apart. The bolt carries the whole load and gets tired. | Increase the preload or the number of bolts. |
| {{ui bolt_check_slip}} | The flange slips and the bolts are sheared. | Increase the number of bolts, the diameter of the bolt circle or the size of the bolt. |

A larger bolt circle helps in two ways. The same force has a longer lever, and more bolts fit on the circle. Pins or a spline can also carry the torque. The app does not count them in the flange calculation.

### Formulas

{{panel calc.bolt formulas}}

## Example

The ring of the example gearbox is connected to the housing with a flange. The ring does not turn, but it gives the difference between the torques of the sun and the carrier to the housing. This torque is at most {{value bolts24.in.Tf_Nm}}. The bolts are outside the ring, let the diameter of the bolt circle be {{value bolts24.in.Dt_mm}}. The teeth of the ring are straight, so there is no axial load.

{{given bolts24}}

{{results calc.bolt bolts24 headline}}

{{results calc.bolt bolts24 checks}}

The app finds the tightening torque, but the flange slips. The clamping force left in one bolt is {{value bolts24.check.slip}}, and the force needed is {{value bolts24.limit.slip}}.

{{results calc.bolt bolts24 warnings}}

The warning gives the smallest number of bolts needed. Let us choose a multiple of four, so that the bolts are spread evenly around the circle: {{value bolts28.in.nb}} bolts.

{{results calc.bolt bolts28 checks}}

The flange no longer slips. The tightening torque to write on the drawing is {{value bolts28.headline}}. Write the friction class and the way of tightening next to it.

{{drawing calc.bolt bolts28 1}}

## Limits and common problems

{{coverage calc.bolt}}

{{panel calc.bolt scope}}

### Questions often asked

- **What happens if I oil the bolt and tighten it with the same torque?** The preload rises, and the bolt can yield. If you want to oil it, change the friction class and calculate the torque again. The torque needed then becomes smaller.
- **I chose a higher strength class, why is a larger torque needed?** A bolt is tightened up to a certain share of its yield strength. When the yield strength rises, the preload and the torque rise too. The joint also becomes tighter.
- **I screw the bolt into a light alloy housing, what should I look at?** The app does not check whether the thread strips. For aluminium and magnesium, check the length of the thread with the table of the maker.
