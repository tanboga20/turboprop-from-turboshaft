# {{tool design.view}}

## What it does

This page shows the chosen design in three dimensions and turns its gears. Reading the tooth counts does not show how the gears are placed. Here you see which part drives which.

The drawing is made with the sizes of the design. The diameters and widths of the gears and the distances between them are the values of the result.

## When to use it

- Use it right after the calculation. This is where you notice an arrangement you did not expect most quickly.
- Use it when you explain the arrangement to somebody. A drawing that turns says more than a table.
- Use it to see how far the propeller shaft lies from the axis of the engine.

This drawing is not a technical drawing. The parts to be made are prepared by the page {{tool cad.parts}}, their drawings by the page {{tool cad.drawings}}.

## Inputs

You enter no value on this page. You turn the drawing with the mouse:

| Movement | What happens? |
| --- | --- |
| Drag with the left button | The gearbox turns. |
| Wheel | You move closer to the pointer or away from it. |
| Drag with the right button | The drawing moves with the mouse. |
| Double-click | The view returns to how it was at the start. |

The button {{ui ui_view_reset}} does the same. The button {{ui design_view_play}} starts the motion. You choose the speed in the list beside it.

## Step by step

1. Calculate the design and open this page. At the top stand a summary of the arrangement and the total mass.
2. Find the parts with the list of colours on the right. The labels in the drawing show where the power goes in and out.
3. Turn the drawing and look at it from the side. From there you see the length of the box and the offset between the shafts best.
4. Press the button {{ui design_view_play}}. The button changes to {{ui design_view_pause}} and the gears turn.
5. Compare the input gear, which turns fast, with the propeller shaft, which turns slowly. The difference is the gear ratio.
6. Look at the directions of rotation. Every pair of external gears reverses the direction.

{{shot design_view_page}}

## Reading the result

The gears turn at their true ratios, only the motion is slowed down. In a planetary stage, watch three things:

- The sun gear in the middle turns fastest.
- The planets turn both about their own axes and around the sun.
- The ring gear stands still. The part that carries the planets turns the propeller.

If an arrangement has no planets, you see large and small gears side by side instead. The arrangements are explained in the chapter {{ref method_screening}}.

## Example

In the example gearbox the engine shaft turns at {{value study.in.n_out_rpm}}. The propeller shaft turns at {{value study.in.n_prop_rpm}}. Start the motion at the lowest speed and watch a point on the propeller flange. While it makes one turn, the input gear makes about {{value study.in.i_total}} turns.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| A sentence stands in place of the drawing | There is no calculation yet, or it found no design. | Calculate the design, or read the reason on the page {{tool design.result}}. |
| The heading carries the mark of an old result | An input has changed, and the drawing is that of the old design. | Calculate again. |
| The box has left the screen | You came too close or moved the drawing. | Press the button {{ui ui_view_reset}}. |
| The motion is not smooth | The drawing is hard work for your computer. | Close other programs or choose a lower speed. |

- The drawing does not show how the teeth touch each other. The contact of the teeth is calculated on the page {{tool calc.gearpair}}.
- Do not judge from this drawing whether parts collide. That is checked on the page {{tool cad.assembly}}.
