# {{tool design.failure}}

## What it does

This page answers four questions for every part of the design on the screen. How does the part fail? What happens then? How is it noticed? How does the design prevent it?

The answer to the last question is what the app has calculated for this design. The page calculates no new number.

## When to use it

- Use it to see which part can stop the propeller or let it go.
- Use it to understand why a check matters.
- Use it when you compare two arrangements, to see the parts the power passes through.

> Note: This app is made for preliminary design. This page is no certification document.

## Inputs

You enter no value on this page. The page uses the design on the screen and the results of the page {{tool design.audit}}.

## Step by step

1. Calculate the design and open this page.
2. Read the answer at the top. It names the parts in which a single failure can be dangerous.
3. Press a row of the table {{ui failure_head_single}}. The failures of this part open below.
4. Look at the picture under the heading {{ui failure_head_tree}}. The parts the power passes through are numbered in order.
5. Choose a part under the heading {{ui failure_head_table}} and read its rows.
6. Press the name of a calculation in the last column. The page of that calculation opens.

The design report, the Excel workbook and the production package hold this analysis too.

{{shot design_failure_page}}

## Reading the result

| Entry | Meaning |
| --- | --- |
| {{ui failure_cell_alone}} | In this part a single failure can lead to this effect. |
| {{ui failure_cell_second}} | Something else must fail too for this effect. |
| {{ui failure_state_none}} | The app does not calculate this. The reason stands beside it. |
| {{ui failure_state_waiting}} | The full check has not run yet. |

**Classes.** The engine rules call every effect minor, major or hazardous. The class is for the engine. For the aircraft the result can be worse.

**Critical part.** A part whose failure alone can lead to a hazardous effect. The material, the manufacture and the inspection of such a part are fixed by plans. Its life is limited too.

**Marks in the picture.** A part with a red bar is enough alone. A part with a blue bar shares the load with others like it. A part with a green bar is guarded by another part. Each box says the same in words.

## Example

In a planetary stage several planets share the load. If the bearing of one breaks up, the others may carry the load. But if the pieces get between the teeth, the stage locks. So the planet bearing stands in two places: on the path of the power and in the column of the gears that lock.

The propeller shaft is different. There is no second one, so the propeller comes off if it breaks.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The last column reads {{ui failure_state_waiting}} | The check has not run. | Press the button {{ui auditpage_run_fast}} on the page {{tool design.audit}}. |
| There is no number beside the housing | Only the detailed check calculates the housing. | Press the button {{ui auditpage_run_final}} on the page {{tool design.audit}}. |
| A calculation is red | This design does not meet that condition. | Press the name of the calculation and read its remedy. |

- The app calculates no probability of a failure. A safety analysis with numbers belongs to certification.
- The app does not calculate how fast a crack grows in a tooth or a rim.
- The failures of the accessory gearbox, of the engine and of the propeller themselves are not on this page.
