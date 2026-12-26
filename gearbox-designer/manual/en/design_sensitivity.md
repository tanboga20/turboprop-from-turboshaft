# {{tool design.sensitivity}}

## What it does

This page shows which input changes the design, and by how much. The app lowers and raises the inputs you choose a little, one after the other. Each time it makes a new design.

In a preliminary design some of the inputs are estimates. You do not have the time to settle all of them. Here you see which one is worth looking into.

## When to use it

- Use it when you are not sure of the value of an input. If it changes the result little, your estimate is good enough.
- Use it when you want to lower the mass. You see which condition adds the most mass.
- Use it to show in your report how solid the result is.

The page needs a design. Make your calculation on the page {{tool design.engine}} first.

## Inputs

**The boxes of the inputs.** Tick the inputs to change. The text above them says how many you can choose at most. Choose those you are not sure of, because there is no point in changing a value you read in a document.

| Boxes | When do you choose them? |
| --- | --- |
| {{ui sensitivity_var_P_TO_kW}}, {{ui sensitivity_var_n_prop_rpm}} | If the engine or the propeller is not fixed yet. |
| {{ui sensitivity_var_K_transient}} | If the maker did not give the short-time torque of the engine. |
| {{ui sensitivity_var_SH_min}}, {{ui sensitivity_var_SF_min}} | To see how many kilograms the safety margin costs. |
| {{ui sensitivity_var_L10_req_h}} | If the maintenance interval is under discussion. |
| {{ui sensitivity_var_prop_mass_kg}}, {{ui sensitivity_var_thrust_N}} | If the loads of the propeller are only an estimate. |
| {{ui sensitivity_var_M_tip_max}} | If a slower propeller is considered because of the noise. |
| {{ui sensitivity_var_gear_steel}}, {{ui sensitivity_var_planet_bearing}} | If the choice of the steel or of the bearing is open. |

**{{ui sensitivity_delta}}.** This is how much each input is lowered and raised. Enter as much as you are unsure of. A very small percentage may not change the design at all, a very large one describes an engine that does not exist.

**{{ui sensitivity_way}}.** You choose what happens to the tooth counts in each trial.

- {{ui sensitivity_way_search}}: The app tries all tooth counts again. The result is the lightest design found with the new value. The page opens with this one.
- {{ui sensitivity_way_teeth}}: The app searches only the dimensions again. Choose this for a quick look at which inputs matter.

The column {{ui sensitivity_col_way}} of the table says in each row which of the two was done.

Some inputs are a choice and not a number, for example {{ui sensitivity_var_gear_steel}}. No percentage is used for them. The app tries the other option.

## Step by step

1. Tick the inputs you are not sure of. The first time, you can start with those already ticked.
2. Enter how unsure you are in the field {{ui sensitivity_delta}}.
3. Read the text beside the button. It says how many calculations will be made and how long they take. If that is long, choose fewer inputs.
4. Press the button {{ui sensitivity_run}}. While it calculates, you can stop it with the button {{ui sensitivity_cancel}}. The rows finished by then stay.
5. Find the longest bar in the drawing. That input changes your design most.
6. Read the rows of that input in the table, and look at the column {{ui sensitivity_col_outcome}} to see what has changed.

{{shot design_sensitivity_page}}

## Reading the result

The bar shows by how many per cent the total mass has changed from the unchanged design. One colour means the input was lowered, the other that it was raised.

| How is the bar? | What does it mean? | What to do |
| --- | --- | --- |
| Long | The design depends strongly on this input. | Find the real value of the input. If you cannot, write in your report that it is an assumption. |
| Short | The input has little effect on the result. | Your estimate is good enough, spend your time on the others. |
| Zero | Another condition decides the design in this range. | Make the range larger and try once more. |
| On one side only | The input reaches a limit in one direction. | Choose the value on the safe side. |

A sudden jump of the mass is not an error. Tooth counts are whole numbers, and the module and the bearings are chosen from a list. A small change can take the app to another tooth count. The column {{ui sensitivity_col_outcome}} says so.

The quick estimate can show an increase of the mass larger than it is, and a decrease smaller. This was tried on eight designs with {{param SH_min}} 10 % higher. The mass rose by 6 to 16 % in the quick estimate and by 2 to 10 % in the full search. So calculate the inputs with a large effect once more with {{ui sensitivity_way_search}}. Give no meaning to a difference of less than 1 %. Even two sizings with the same inputs can end a few tenths of a percent apart.

Beside the mass, the table also has the efficiency, the stage ratios and the number of planets. These may have changed while the mass stayed the same.

## Example

The mass of the example gearbox is {{value study.mass}}. The app changes the power of the engine, the factor for short torque peaks and two safety limits. The picture shows the bars of these four inputs.

Look at the power of the engine first, because the torque depends on it. Then compare the two safety limits. The limit with the long bar decides the design, the one with the short bar has margin anyway. If you want to lower the mass, check the basis of the long one first.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| The button is off | There is no design, or an input has changed. | Calculate the design again. |
| A box cannot be ticked | The largest number of inputs is already chosen. | Remove another tick first. |
| A row says {{ui sensitivity_word_no_design}} | No design meets all conditions with that value. | Read the reason at the end of the row. You are close to a limit in this input. |
| A row says {{ui sensitivity_word_conflict}} | The changed value contradicts another input. | Choose a smaller percentage. |
| You chose the quick estimate, but every row says {{ui sensitivity_way_did_search}} | You gave a value for the input {{param face_width_ratio}}. The quick estimate searches the face width itself. | Leave the input empty if the app may choose this ratio. |

- The inputs change one at a time. Two uncertainties together can make a larger difference, and you do not see that on this page.
- All searches keep the same arrangement. Whether another arrangement is better is shown on the page {{tool design.arch}}.
