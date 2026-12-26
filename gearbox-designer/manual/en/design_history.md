# {{tool design.history}}

## What it does

This page keeps the calculations you have made. If you try something and want to go back to an earlier design, you find it here.

The app adds a row to the table after every calculation. Calculations without a design are listed too, because it is also useful to know which input did not work. When the table is full, the oldest row is deleted.

## When to use it

- Use it when a change has made the design worse. It loads the earlier inputs again and you go on from there.
- Use it when you want to see two trials side by side.
- Use it to open a calculation you made yesterday.

The history stays on this computer and does not move to another one. To keep your work or to give it to somebody, write a project file on the page {{tool reports.project}}.

## Inputs

You enter no value on this page. You select a row of the table and press one of the buttons below it.

| Column | What does it say? |
| --- | --- |
| {{ui ui_hist_col_no}} | The order of the calculation. The newest one is at the top. |
| {{ui ui_hist_col_time}} | The date and the time at which the calculation ended. |
| {{ui ui_hist_col_inputs}} | The power of the engine, the speeds of the engine and the propeller, and the ratio between them. You recognise the row by these. |
| {{ui ui_hist_col_arch}} | The arrangement found. Beside it stands whether the app chose it or you did. |
| {{ui ui_hist_col_teeth}} | The tooth counts of the design. |
| {{ui ui_hist_col_n}} | The number of planets. |
| {{ui ui_hist_col_mass}} | The mass of the design. |
| {{ui ui_hist_col_state}} | {{ui ui_hist_ok}} or {{ui ui_hist_failed}}. |

| Button | What does it do? |
| --- | --- |
| {{ui ui_hist_load}} | Writes the inputs of that calculation into the page {{tool design.engine}}. It does not calculate. |
| {{ui ui_hist_show}} | Opens the result of that calculation on all pages. |
| {{ui comparepage_hist_button}} | Compares the two calculations you selected on the page {{tool design.compare}}. |
| {{ui ui_hist_delete}} | Deletes the selected row. |
| {{ui ui_hist_clear}} | Deletes all rows. |

## Step by step

1. Find the calculation you want to go back to by its mass and its time. Click the row, and the buttons below it become active.
2. If you only want to look at the result, press {{ui ui_hist_show}}. If the calculation was made in this session, the result opens at once. If it is older, the app calculates it again.
3. If you want to go on from that calculation, press {{ui ui_hist_load}}. The values on the page {{tool design.engine}} change. Change an input and calculate again.
4. To compare two calculations, click one, hold the Ctrl key and click the other. The button {{ui comparepage_hist_button}} becomes active.
5. Delete trials that did not work with the button {{ui ui_hist_delete}}. In a short table you find what you look for more quickly.

{{shot design_history_page}}

## Reading the result

The order of the rows shows how the design has developed. If the mass changed much from one row to the next, select the two rows and compare them. You do not have to guess the reason.

A row that says {{ui ui_hist_failed}} has no mass and no tooth counts. The button {{ui ui_hist_show}} shows why that calculation found no design.

> Note: An old calculation can give a different result when it is made again. If the app was updated in between, its method may have changed. The page {{tool design.compare}} reports such a difference.

## Example

The main result of the example gearbox is a mass of {{value study.mass}}. Suppose that you raise the bearing life in the third step and calculate again. The table then has two rows. If you select both and compare them, you read where the difference in mass comes from. If the new limit is not needed, select the first row and load its inputs again.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The buttons cannot be pressed | No row is selected, or a calculation is running. | Click a row, and wait until the calculation has ended. |
| The button {{ui comparepage_hist_button}} cannot be pressed | Two rows are not selected. | Select the second row with the Ctrl key too. |
| The calculation you look for is missing | When the table is full, the oldest rows are deleted. | Keep an important calculation as a project file. |

- The history keeps the design calculation only. The results of calculation pages such as {{tool calc.shaft}} do not appear here.
- A deleted row does not come back.
