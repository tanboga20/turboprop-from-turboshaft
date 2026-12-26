# {{tool design.compare}}

## What it does

This page puts two calculations side by side and explains why the result has changed. It starts from the input that changed and goes step by step to the new mass.

When you change an input, you see anyway that the mass has grown. What matters is what happened in between. Did the load grow, did a check exceed its limit, or was another arrangement chosen? This page tells these apart.

## When to use it

- Use it when the new result surprises you.
- Use it when you explain to somebody how many kilograms a change costs.
- Use it when you have changed several inputs together. The page can find the share of each one.

You also reach this page with the button {{ui comparepage_line_button}} on the page {{tool design.result}}. That button compares the last calculation with the one before it.

The button {{ui audit_gear_try}} on the page {{tool design.audit}} brings you here as well. A table then stands at the top. It shows the mass, the conditions and the vibration of the gear bodies of both designs. The sentence above it says whether every condition still holds. The button {{ui comparepage_trial_keep}} makes the new design the valid one. If you change your mind, the button {{ui comparepage_trial_return}} brings the old one back with its checks. It stays there as long as you do not change the inputs. The button {{ui comparepage_trial_back}} leaves the old design from the start.

## Inputs

**{{ui comparepage_old}} and {{ui comparepage_new}}.** These are lists of the calculations in the history. At first the last two are chosen. You know a row by its number, its time and its mass. The button between them swaps the two.

Which one is the old one only changes the direction of the explanation. “The mass has grown” becomes “the mass has fallen” when you swap them.

## Step by step

1. Change a single input on the page {{tool design.engine}} and calculate again. If you change several at once, it is harder to separate the reasons.
2. Open this page. Check that the lists hold the two calculations you want.
3. Press the button {{ui comparepage_compare}}. If one of the calculations was made in an earlier session, the app calculates it again first. The time stands beside the button.
4. Read the sentence with the outcome at the top. The boxes below it show the way from the input to the result.
5. Read the questions under the heading {{ui comparepage_steps}} in their order. Every answer builds on the one before it.
6. If several inputs changed, press the button {{ui comparepage_share}}. The app changes each input alone and searches again. You can stop it with the button {{ui comparepage_cancel}}.

{{shot design_compare_page}}

## Reading the result

The question that tells you most is whether the old design still meets the new conditions:

- **If it does not,** the change was necessary. The page names the check that exceeds its limit. To win the mass back, look at that check.
- **If it does,** you could have used the old design too. The app has found a better one for the new conditions.

Below every answer stands how the app knows it. Some are found by putting the two results side by side, some by calculating the old design again under the new conditions.

The tables below show the same in numbers:

| Table | What do you look for? |
| --- | --- |
| {{ui diff_table_inputs}} | Has an input changed that you did not expect? |
| {{ui diff_table_loads}} | Did the torque change, or the speed? |
| {{ui diff_table_design}} | Did the teeth grow, or only their width? |
| {{ui diff_table_masses}} | Which part does the difference in mass come from? |
| {{ui diff_table_checks}} | Which limit is the new design close to? |
| {{ui diff_table_candidates}} | Has the order of the arrangements changed? |

The shares may not add up exactly to the difference in mass. Two inputs together can have another effect than each of them alone.

## Example

In the example gearbox the value {{param SH_min}} is {{value study.in.SH_min}}, and the mass comes out as {{value study.mass}}. Let us change this limit to {{value safer.in.SH_min}} and calculate again. The new mass is {{value safer.mass}}.

The engine has not changed, so the load on the gears is the same. What changed is the safety you ask for on the tooth surface. Read on the page whether the old design meets the new limit. Then look at the table {{ui diff_table_masses}} to see which parts the difference comes from.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The lists show text, but the button is off | The history has fewer than two calculations, or both lists hold the same one. | Change an input and calculate again, or choose another calculation. |
| A repeated calculation differs from its record | The app was updated after that calculation. | The comparison uses the result of today. Renew your old report too. |
| Some of the reasons are missing | You stopped the repeated calculation. | Press the button {{ui comparepage_compare}} once more. |

- The page only compares calculations of the history. A calculation you deleted does not appear here.
- The comparison does not change your open design or your inputs. The only exception is the button {{ui comparepage_trial_keep}} at the end of a trial.
