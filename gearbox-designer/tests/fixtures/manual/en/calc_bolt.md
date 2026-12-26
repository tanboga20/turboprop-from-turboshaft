# {{tool calc.bolt}}

## What it does

This page finds the torque a bolt is tightened with. It also checks whether the bolt carries its working load. The main result is the {{ui bolt_headline}}. Under it are the assembly preload ($F_{M}$) and the static checks.

## When to use it

Use it to choose the bolt of a part such as a housing cover, a bearing cover or a flange. The design of the app has no bolts. The page therefore has no {{ui page_from_design}} button, and you type the load.

> Note: Do not make the final calculation of a critical joint with this page. Fatigue and embedding loss are not computed.

## Inputs

{{inputs calc.bolt}}

There are two kinds of loading:

- {{ui choice_bolt_mode_axial}}: the load acts along the axis of the bolt and is given per bolt.
- {{ui choice_bolt_mode_flange}}: the torque passes by the friction of the faces.

## Step by step

1. Open the {{tool calc.bolt}} page in the {{ui group_calc}} group. The fields hold their default values.
2. Choose a value in each of the lists {{ui bolt_in_thread}}, {{ui bolt_in_strength_class}} and {{ui bolt_in_friction_class}}.
3. Type the load per bolt into the field {{ui bolt_in_FA_N}}.
4. Press {{ui page_compute}} (1). The main result (2) appears on the right, with the tables {{ui page_results}} and {{ui page_checks}} under it.

{{shot calc_bolt_page}}

## Reading the result

{{results calc.bolt}}

| Check | When the limit is exceeded |
| --- | --- |
| {{ui bolt_check_bolt_load}} | Choose a larger bolt or a higher property class. |
| {{ui bolt_check_separation}} | Decrease the working load or increase the preload. |

The residual clamp load is found as follows:

$F_{KR} = F_{M,min} - (1 - \Phi)\,F_{A}$

### Formulas

{{panel calc.bolt formulas}}

## Example

The bolt of a cover carries an axial load. First compute with these inputs:

{{given m12}}

The additional bolt force is {{value m12.FSA}}. The allowed value is {{value m12.limit.bolt_load}}, so the check fails. The residual clamp load is {{value m12.FKR}}, so the cover opens.

Change the thread to {{value m16.in.thread}} and compute again:

{{results calc.bolt m16 checks}}

The tightening torque is now {{value m16.headline}} and both checks pass.

{{drawing calc.bolt m16 1}}

## Limits and common problems

{{coverage calc.bolt}}

> Caution: When you do not know the friction class, choose the lowest friction. A friction higher than the real one gives a larger torque and can bring the bolt to yield.

**Why does the torque differ from the one in a catalogue?** Catalogue values hold for one friction coefficient. The values come closer when the class of the catalogue is chosen in the list {{ui bolt_in_friction_class}}.
