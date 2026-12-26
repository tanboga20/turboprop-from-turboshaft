# {{tool design.audit}}

## What it does

This page answers the question “does this design meet all conditions?”. While the app searches for a design, it only checks the teeth, the shafts and the bearings. Here the oil, the temperature, the vibration, the joints, the housing and the manufacture are added.

At the bottom, every condition has its value, its limit and the source of the limit beside it. So a single page shows you whether something has been forgotten.

## When to use it

- Use it when you like a design. Look here before you go on to the CATIA parts and the reports.
- Use it after you have chosen another design on the page {{tool design.goals}}.
- Use it when you answer somebody who asks “why is this design safe?”.

> Caution: This page is a check of a preliminary design. Even if all conditions pass, it does not replace a certificate of airworthiness. For the certificate, the tests the authority asks for are needed.

## Inputs

You enter no value for the design itself here. There are two things you can set:

- **{{ui auditpage_auto}}.** If you tick this box, you wait 10 to 35 minutes after every calculation. Keep it off while you try inputs, and turn it on for the final design.
- **{{ui auditpage_own}}.** If the company you work for has another limit, you enter it. Click the row of the condition in the table, and the field opens there. Write the document the limit comes from in the field {{ui auditpage_own_source}}. The button {{ui auditpage_own_reset}} brings back the limit of the app.

Do not loosen a limit just to make a condition pass. If there is no document behind the limit, the result has no meaning either.

## Step by step

1. Calculate the design. The quick check runs by itself and takes a few seconds.
2. Open this page and read the answer at the top. It says how many conditions are not met and how many could not be evaluated.
3. Read the cards under the heading {{ui auditpage_head_fail}} in their order. The conditions that rule out the design come first.
4. Look at the remedies on a card. Start with one that adds no mass.
5. When your design passes the quick check, press the button {{ui auditpage_run_final}}. The app first sizes the housing walls and the planet carrier. Then it calculates the stresses and the temperatures. This takes 10 to 35 minutes, depending on the engine and the computer.
6. Above the table {{ui auditpage_head_table}}, press the button {{ui auditpage_word_not_evaluated}}. Read the reasons in the rows that remain and try to find the missing data.
7. Write the report of the page with the button {{ui page_export_pdf}} at the top right.

{{shot design_audit_page}}

## Reading the result

After the check, the answer at the top can be of four kinds. “Yes” says that all conditions that can be checked are met. “Yes, but” says that only minor conditions are not met. “So far yes” means that only the quick check is finished. “No” means that at least one condition that rules out the design is not met. If you stop the check, the answer is “Not known yet”.

The column {{ui auditpage_col_state}} of the table holds five different entries:

| Entry | Meaning | What to do |
| --- | --- | --- |
| {{ui auditpage_word_pass}} | The value is inside its limit. | Look at the column {{ui auditpage_col_margin}}. Note the ones with a small margin. |
| {{ui auditpage_word_cured}} | The app added a measure, and the condition is met with it. | Read in the table {{ui auditpage_head_cures}} what was added. |
| {{ui auditpage_word_fail}} | The value is beyond its limit. | Apply one of the remedies on its card. |
| {{ui auditpage_word_not_evaluated}} | The check could not be made. This does not mean that it passes. | Open the row and read the reason. |
| {{ui auditpage_word_info}} | It has no limit. | If your company has a limit, enter it. |

If you click a row, you read what the condition means, where the limit comes from and in which part it is worst. The button there opens the calculation on its own page.

**{{ui auditpage_col_origin}}** A limit from a regulation or a standard is not open to discussion. A limit that says {{ui audit_origin_assumption}} can be replaced with your own document.

### If a check fails

1. Read the reason on the card first. Find out in which part and in which load case it happens.
2. If the remedy is to change an input, go back to the page {{tool design.engine}} and calculate again.
3. If the remedy is another design, search for one with a larger margin on the page {{tool design.goals}}.
4. The row of the gear bodies has fields for the thickness of the rim and of the web. If the app advises a thicker part, its value stands there already. Change it if you like and press the button {{ui audit_gear_try}}. The app calculates and checks a new design with these thicknesses. The page {{tool design.compare}} shows both designs side by side and asks which one stays. Your old design does not change until you answer.
5. For a condition that is only a warning, you do not have to change the design. Write it in your report.

## Example

The gearbox of the T700 example has a mass of {{value study.mass}}. When you open this page after the calculation, the quick check is finished. Look at the numbers below the answer in the picture.

Most of the conditions that could not be evaluated wait for the detailed check. For the others some data is missing, or the app cannot make that calculation. So you may see such rows in the table even when both checks are finished. Do not hide them in your report, write why they remain.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The answer says it is not known yet | The check has not run or was stopped. | Press the button {{ui auditpage_run_fast}}. |
| It says that the check belongs to the old design | An input has changed. | Calculate the design again. |
| The quick check passes, the detailed one fails | The housing bends and warms up. The teeth then press unevenly. | Read the remedy on the card and look at the page {{tool advanced.housingfea}}. |
| A row says that the turbine data is not known | The inertia of the engine's turbine has not been published. | Ask the manufacturer for it. Do not enter the value of another engine. |

- For the conditions of the accessory gearbox, calculate that box first on the page {{tool design.agb}}.
- The limits you enter are saved with the project and are marked as your own on the page.
