# {{tool calc.bolt}}

## What it does

It calculates the torque a bolt is tightened with, and whether the clamped joint holds under load.

A bolt is a spring that presses parts together. Tightening stretches it, and it clamps the parts with the preload $F_{M}$.
This clamping makes the joint work: as long as the outside load cannot open or shift it, the bolt feels only a small share of
the load. A bolt calculation is therefore a calculation of the preload before it is one of the outside load.

## When to use it

- To choose the thread size, the property class and the number of bolts for a housing cover, a bearing cover or the flange of a
  ring gear.
- Before you write a tightening torque into an assembly drawing.
- For a first look at whether friction carries the moment of a propeller flange.

## Inputs

{{inputs calc.bolt}}

### Values from the design

The list holds two flanges, both at the limit load.

- **The joint flange of the housing.** The size, the number and the places of the bolts come from the part plan of the design.
  The load is what all bearings and the ring gear ahead of this flange give to the housing. The housing is assumed to be held at
  its engine side.
- **The propeller flange.** The torque, the thrust and the moment come from the design. The design has no bolts in this flange.
  Their size, number and circle are assumptions; enter your own values.

The property class, the friction and the tightening factor do not come from the design. In both flanges friction alone carries the
torque: dowels are not taken into account. The page may therefore ask for many bolts. If dowels or flange teeth take a part of
the torque, fewer are enough.

### Why friction matters so much

Most of the torque you put on the wrench goes into friction; only a small part stretches the bolt. Of two bolts tightened with
the same torque the oiled one is stretched much more. Choose the class in the list {{ui bolt_in_friction_class}} that fits the
real condition at assembly, and write the surface and the oil into the drawing together with the torque.

### Tightening factor

{{ui bolt_in_alphaA}} is the ratio of the most stretched bolt to the least stretched one and describes the way of tightening.
The tool finds the force in the bolt from the largest preload and the clamp load left in the joint from the smallest. A good
method makes the factor smaller, and you get more out of the same bolt.

### Load factor

{{ui bolt_in_Phi}} is the share of the outside load that goes into the bolt. It is small in thick, stiff parts and large in a
thin joint or one with a gasket. The tool does not calculate it. If you are not sure, try a few values and see whether the
result changes.

## Step by step

1. Choose the thread, the property class and the friction class.
2. Choose the loading in the list {{ui bolt_in_bolt_mode}}. If a force tries to pull the parts apart, take the axial load; if
   a moment tries to turn two flanges against each other, take the flange.
3. Enter the axial load per bolt and the flange moment for the whole flange. For a flange also enter the number of bolts and
   the circle diameter.
4. Press {{ui page_compute}}.
5. The main result is the tightening torque. Do not write it into the drawing before the checks pass.
6. If there is a finding, the warning gives the number of bolts or the diameter needed.

{{shot calc_bolt_page}}

## Reading the result

{{results calc.bolt}}

### When the main result is not green

The tightening torque is always calculated, because it depends on the bolt only. The checks set its colour. A red tightening
torque says that the bolt can be tightened with it but the joint does not carry the load.

### The checks

| Check | What happens in the joint | What to do |
| --- | --- | --- |
| {{ui bolt_check_bolt_load}} | The share of the outside load in the bolt takes it to yield | A larger thread or class; think about the load factor again |
| {{ui bolt_check_separation}} | The parts separate, the bolt feels the whole load and fatigues | Increase the preload or the number of bolts |
| {{ui bolt_check_slip}} | The flange slips, the bolts are sheared | Increase the number of bolts, the circle diameter or the thread |

In a flange a larger bolt circle pays twice: the same force works on a longer lever arm, and more bolts fit on the circle. Pins
or a splined joint can also carry the moment without leaving it to friction; the tool does not take them into account.

### Formulas

{{panel calc.bolt formulas}}

## Example

The ring gear of the example gearbox is bolted to the housing by a flange. The ring does not turn, but it passes the difference
between the torques of the sun and the carrier on to the housing. The peak value of this reaction torque is
{{value bolts24.in.Tf_Nm}}. The bolt circle lies outside the ring and has a diameter of {{value bolts24.in.Dt_mm}}. The ring has
spur teeth, so there is no axial load.

{{given bolts24}}

{{results calc.bolt bolts24 headline}}

{{results calc.bolt bolts24 checks}}

A tightening torque is found, but the flange slips: the clamp load left at one bolt is {{value bolts24.check.slip}}, the one
needed {{value bolts24.limit.slip}}.

{{results calc.bolt bolts24 warnings}}

The warning gives the least number of bolts. Let us take a multiple of four for an even pattern: {{value bolts28.in.nb}} bolts.

{{results calc.bolt bolts28 checks}}

With this number the joint does not slip. The value for the drawing is a tightening torque of
{{value bolts28.headline}}; the friction class and the way of tightening have to stand next to it.

{{drawing calc.bolt bolts28 1}}

## Limits and common problems

{{coverage calc.bolt}}

{{panel calc.bolt scope}}

### Common questions

- **What if I oil the bolt and tighten it with the same torque?** The preload rises and the bolt may yield. If it will be oiled,
  change the friction class and compute the torque again; it gets smaller.
- **Why does a higher class ask for more torque?** The bolt is tightened up to a fixed share of its yield strength. With a higher
  yield strength the preload and the torque rise too; the joint gets tighter.
- **I screw into a light alloy housing.** The tool does not check whether the thread strips. For aluminium and magnesium check the
  length of engagement separately in the manufacturer's tables.
