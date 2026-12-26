# {{tool design.trace}}

## What it does

This page answers the question “where does this number come from?”. It opens the whole calculation of the design step by step. Every step has its formula, the numbers that go into it, the result, the checks and the source.

To trust a result, the word of whoever made it is not enough. You must be able to calculate it with the same formula yourself. This page gives you all you need for that.

## When to use it

- Use it when a result is larger or smaller than you expected. You find the step where it starts.
- Use it when a check fails. You read what brings the value close to its limit.
- Use it before you explain your report to somebody. Most of the answers are here.

The page does not calculate. To change a value, go back to the page {{tool design.engine}}.

## Inputs

You enter no value on this page. The list of the steps stands on the left, and you click a step. The step itself opens on the right.

## Step by step

1. Calculate the design and open this page. If a step has a failed check, the page opens with it, otherwise with the first step.
2. Go through the list from top to bottom. In a red step at least one check fails.
3. Click the step you want to know about. Look at the formula and the explanation below it first.
4. Go down to the heading {{ui html_guide_design}}. The same formula stands there with the numbers of this design. If you like, do it yourself with a pocket calculator.
5. If you want to know where an input comes from, read the column {{ui html_source}} in the table. If it comes from an earlier step, go to that step.

{{shot design_trace_page}}

## Reading the result

The signs in the list, the parts of a step and the way the sources are written are explained in the chapter {{ref method_trace}}. Three habits are enough here:

- **First find what is close to its limit.** Often a single check decides how large the design is. It is the one with the smallest margin.
- **Then look at its input.** The part {{ui html_guide_meaning}} says which input changes that check.
- **Separate the assumptions.** If an input whose source says assumption changes, the result changes too. When you find the real value, enter that one first.

A step whose check could not be evaluated does not count as passed. The missing information is written in that step.

## Example

Let us open the second stage of the example gearbox. It is the planetary stage. In the teeth between the sun and the planet, the pitting safety factor is {{value study.stage2.S_H,sp}}. The smallest value required is {{value study.in.SH_min}}. The difference between them is the margin of the stage.

If you want a larger margin, look at the formula. The stress on the surface falls when the face width and the diameter of the gear grow. The app, however, looks for the lightest design. If you raise the limit, it makes these sizes larger by itself.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The page is empty and shows one sentence only | No calculation has been made yet. | Calculate the design first. |
| Your own calculation differs in the last digit | The table rounds the numbers, the calculation does not. | A small difference is normal. |
| The steps of the arrangement you look for are missing | The page shows the steps of the chosen design. | Choose that arrangement in the field {{param architecture}} and calculate again. |

- The steps of the calculation pages are not here. Every calculation page has its own part {{ui page_panel_formulas}}.
- The same steps are also in the design report. To give them to somebody, use the page {{tool reports.report}}.
