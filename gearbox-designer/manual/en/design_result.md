# {{tool design.result}}

## What it does

This is the first page to look at when the calculation is finished. It sums up the chosen design: which arrangement, how many teeth, which module, how much mass. Below stand the points the app warns you about and the subjects it did not calculate.

You also look here when no design was found. The page then gives the reason, and says which input you have to change and by how much.

## When to use it

- Use it after every calculation. Do not read the mass alone, read the warnings too.
- Use it when no design was found.
- Use it when you have to explain the design to somebody in two minutes.

## Inputs

You enter no value on this page. But the buttons here take you to the right page:

| Button | Where does it take you? |
| --- | --- |
| {{ui goalpage_open_goals}} | To the designs found for a goal other than the mass. |
| {{ui goalpage_open_audit}} | To the list of all conditions. |
| {{ui comparepage_line_button}} | To the reason for the difference from the previous calculation. |
| A warning itself | To its field on the page {{tool design.engine}}. |

## Step by step

1. At the very top, see which goal the design was searched for and the state of its check. If it says {{ui auditpage_state_none}}, only the teeth, the shafts and the bearings have been sized.
2. Read the arrangement, the tooth counts and the mass from the card. If {{ui arch_label_experimental}} stands beside the arrangement, it has not been validated on a real gearbox. The page {{tool design.validation}} tells more.
3. Above the card stands the difference in mass from the previous calculation. If you did not expect it, press the button {{ui comparepage_line_button}} beside it.
4. Look at the other options in the table. The green row is the chosen design.
5. Go down to the heading {{ui design_result_warnings}} and read every card. If you click a card, its field opens.
6. Read the table {{ui design_result_coverage}} Note the subjects that are not calculated, because you will check them in another way.

{{shot design_result_page}}

## Reading the result

**Card.** Its corner says whether the result is current. If it says {{ui ui_badge_stale}}, an input has changed after the calculation, and the numbers no longer belong to your inputs.

**Mass.** The mass of a preliminary design is approximate. It is reliable for comparing two designs, but not enough by itself for the weight list of an aircraft. How it is calculated is explained in the chapter {{ref method_mass}}.

**Table.** In an arrangement with planets, every row is a number of planets. The app finds the best design for each number separately. Few planets mean few parts. Many planets divide the load but may not fit side by side. If a row has no design, the reason stands at the end of the row.

| Column | What does it say? |
| --- | --- |
| {{ui ui_col_group}} | The number of planets of the row. |
| {{ui ui_col_teeth}} | How many teeth each gear has. |
| {{ui ui_col_modules}} | The size of the teeth, for each stage on its own. |
| {{ui ui_col_i}} | The speed of the engine divided by the speed of the propeller. |
| {{ui ui_col_mass}} | The mass of the best design of that row. |
| {{ui ui_col_state}} | The chosen row, or the reason the other rows were left out. |

**Warnings.** There are two kinds. Some warnings say that an assumption or a missing value affects the result. Others show a design risk you have to solve. For example, if no catalogue bearing carries the load, you have to find that bearing or have it made. For assumptions and missing values you have three answers:

- You find the missing value and enter it.
- You look into the subject in detail on its calculation page.
- You write in your report why you accept it.

### If no design was found

The card turns red and gives the reason. Below it stands what you have to do: the present value of the input and the value it should have. Follow this order:

1. Of the changes suggested, choose the one closest to reality. Do not change the power or the speed of the engine to get a design, because they are the data of the engine.
2. If a single arrangement is chosen in the field {{param architecture}}, leave it open.
3. Calculate again and see whether the reason has changed. If it has moved on to another condition, you are making progress.

## Example

For the T700 example the app finds {{value study.designs}} suitable designs and chooses the one with a mass of {{value study.mass}}. The module of its first stage is {{value study.stage1.m_n}}, that of its second stage {{value study.stage2.m}}.

The teeth of the second stage carry a larger load, because the first stage increases the torque. The app keeps the teeth small by dividing the load among the planets. When you compare the rows of the table, you see how the number of planets changes the mass.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The card says {{ui ui_badge_stale}} | An input changed after the calculation. | Calculate again. |
| {{ui ui_card_start_title}} | A value of the inputs is missing or contradicts another. | Correct the fields named on the card. |
| {{ui ui_card_error_title}} | An error occurred in the app. Your inputs are not wrong. | Calculate again. If it goes on, follow the chapter {{ref app_messages}}. |
| The table has a single row | The chosen arrangement has no planetary stage. | Compare the arrangements on the page {{tool design.arch}}. |

- The design on this page is a preliminary design. Do not treat it as the final result before the check on the page {{tool design.audit}} is finished.
- You find the formula of every number on the page {{tool design.trace}}.
