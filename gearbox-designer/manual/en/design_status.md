# {{tool design.status}}

## What it does

This page answers the question “what comes next in this design?”. Each row of the table is a part. Each column is a step: size, strength, finite element analysis (FEA), material, drawing and CATIA.

You do not fill in the table. The app reads from its own records which calculation, analysis and file is ready.

## When to use it

- Use it after you have calculated a design, to see which steps are left.
- Use it after you have changed an input, a material or a part, to see what to verify again.
- Use it when you come back to a project after a long break, to see where you stopped.

> Note: This page calculates nothing. You see the values and the limits of the conditions on the page {{tool design.audit}}.

## Inputs

You enter no value on this page. The page uses the design shown and the records of that design.

## Step by step

1. Calculate the design and open this page.
2. Read the line at the top. It says how many steps are done.
3. Look at the cells of the table that read {{ui statuspage_state_again}} and {{ui statuspage_state_finding}}.
4. Hold the pointer over a cell and read the reason.
5. Work through the boxes under the heading {{ui statuspage_next}} from top to bottom. Each box names the button to press and its page.
6. Come back to this page when you are ready. The table updates by itself.

{{shot design_status_page}}

## Reading the result

| Entry | Meaning | What to do |
| --- | --- | --- |
| {{ui statuspage_state_done}} | The step is done for this design and its conditions are met. | You do not have to do anything. |
| {{ui statuspage_state_finding}} | The step is done, but a condition is not met. | Click the cell and read the condition. |
| {{ui statuspage_state_uncertain}} | The step is done, but a condition could not be evaluated. | Find the missing data. |
| {{ui statuspage_state_todo}} | The step is not done yet. | Press the button named in the box. |
| {{ui statuspage_state_again}} | The step was done, then something in the design changed. | Read what changed and do the step again. |

A dash shows that this part has no such step. The oil system, for example, has no finite element analysis.

**What changed.** The app knows this only while its window is open. When you open a project again, unfinished steps read {{ui statuspage_state_todo}}.

**Accessory gearbox.** This row is optional. If you have not calculated that gearbox, you see dashes in the row.

### If a step fails

1. Click the cell. The page concerned opens.
2. Read the reason and the remedy on that page.
3. If you changed the design, come back to this page. The steps to verify again appear here.

## Example

The mass of the example gearbox is {{value study.mass}}. The quick check runs by itself after the calculation. So the columns for size and strength fill at once. The CATIA column reads {{ui statuspage_state_todo}}, because the parts have not been built yet.

Now suppose that you change the output speed of the engine. The steps you finished then read {{ui statuspage_state_again}}. If you hold the pointer over a cell, you read the name of the input that changed.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The strength column reads {{ui statuspage_state_todo}} | The check has not run or was stopped. | Press the button {{ui auditpage_run_fast}} on the page {{tool design.audit}}. |
| A step you finished reads {{ui statuspage_state_again}} | This is not an error. The result belongs to the earlier design. | Read what changed and do the step again. |
| The scripts are ready, but the CATIA column reads {{ui statuspage_state_todo}} | CATIA has not run the scripts yet. | Click the cell and start CATIA on the page that opens. |

- The design is not finished when every cell is green. The table shows the steps of a preliminary design. A certificate needs the tests the authority asks for.
- This page has no calculation of its own. The conditions come from the page {{tool design.audit}}, the analyses from the page {{tool design.fea}}. The steps CATIA and drawing read the result files of the scripts the app writes.
