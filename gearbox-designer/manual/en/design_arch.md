# {{tool design.arch}}

## What it does

A turboprop gearbox can be built in five different arrangements. This page shows all five in one table. It ranks those that suit the engine from light to heavy and gives the reason for those that do not.

So you have the answer to the question “why this arrangement?”. You also see how far the arrangements that were not chosen are behind.

## When to use it

- Use it when the position and the direction of rotation of the propeller are not settled yet. That is when the choice of the arrangement is most open.
- Use it when the arrangement chosen is not the one you expected.
- Use it when no design was found. You read here where each arrangement got stuck.

How the arrangements work is explained in the chapter {{ref method_screening}}, the rule for the order in the chapter {{ref method_selection}}.

## Inputs

You enter no value on this page. Three inputs of the page {{tool design.engine}} decide the table:

- **{{param architecture}}.** With {{ui choice_architecture_auto}}, all arrangements that suit are calculated. If you have chosen a single one, the others are ruled out.
- **{{param axis_layout}}.** Is the propeller shaft on the axis of the engine or offset from it? The installation of the engine in the aircraft decides this.
- **{{param prop_rotation}}.** Does the propeller turn in the direction of the engine or against it? If the propeller has been chosen, its document says so.

## Step by step

1. Leave these three inputs open in your first calculation. Only then does the table have rows to compare.
2. Calculate and open this page. Find the rows that say {{ui arch_status_ranked}} in the column {{ui ui_arch_col_status}}.
3. Read the column {{ui ui_arch_col_dm}}. This is how many kilograms you would carry in addition to the lightest design.
4. For the rows with a small difference, compare the columns {{ui ui_arch_col_eta}} and {{ui ui_arch_col_label}}.
5. Click a row. The state of that arrangement and its reason stand below the table in full.
6. When you have decided, choose that arrangement in the field {{param architecture}} and calculate again. The calculations after that take less time.

{{shot design_arch_page}}

## Reading the result

The columns of the table tell you this:

| Column | What is it for? |
| --- | --- |
| {{ui ui_arch_col_code}} and {{ui ui_arch_col_name}} | The short and the long name of the arrangement. |
| {{ui ui_arch_col_axis}} and {{ui ui_arch_col_rotation}} | They show whether it suits the aircraft. |
| {{ui ui_arch_col_status}} | It says whether a design was found. |
| {{ui ui_arch_col_rank}} | Its place by the selection rule. The arrangement in the first place is chosen. |
| {{ui ui_arch_col_mass}} | The mass of the design of that arrangement, with its temperatures while it runs. |
| {{ui ui_arch_col_reason}} | The reason why it does not suit or why no design was found. |

**If the masses are close to each other,** do not trust the first place at once. The mass is calculated for a preliminary design and is approximate. The app treats designs below a certain difference as equally light, and the page says how large this difference is. In such a case the number of parts, the efficiency and the space in the aircraft lead to a better decision.

The table **{{ui near_title}}** makes this decision easier. Designs at most 3 % heavier than the lightest one stand side by side, of the same arrangement or of different ones. The table has the designs that the app drew and weighed in its search and that meet all conditions when they are warm. Below the table you see how many do not, and which condition they miss. For each you see the mass, the efficiency, the shortest bearing life, the number of parts and the load reserve. The mass calculation itself is less exact than 3 %, so do not choose by the mass difference between them. The button {{ui near_choose}} in a row calculates that design and shows it on every page.

**{{ui arch_status_failed}}.** An arrangement with this entry suits the engine but cannot meet a condition. The condition named in the reason often depends on an input. If you can change that input, try the arrangement again.

Some arrangements get this entry only at the end of the calculation. The search finds a design for them, but the design does not hold once it is warm. A bearing may then last too short a time, for example. The reason gives the mass of that design and what it does not withstand.

**{{ui arch_status_screened}}.** There is no such hope for an arrangement with this entry. Its ratio, its axis or its direction of rotation does not fit.

**{{ui ui_arch_col_label}}.** If you choose an arrangement that says {{ui arch_label_experimental}} here, check its result in another way too. The meaning of the label is on the page {{tool design.validation}}.

## Example

Let us calculate the CT7-9 example with all three inputs left open. The app finds a design in {{value ct7.arch.select.n_ranked}} arrangements. The real gearbox of this engine has the arrangement M3, and in the table it stands in place {{value ct7.arch.select.rank,M3}}.

The arrangement M1 comes out as {{value ct7.arch.select.m_total,M1}}, the arrangement M3 as {{value ct7.arch.select.m_total,M3}}. A manufacturer looks at more than the mass. Easy maintenance, existing experience and the space inside the nacelle are among the reasons. The table gives you the options, the decision is yours.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| Only one row has a mass | A single arrangement is chosen, or the others do not suit the engine. | Set the field {{param architecture}} to {{ui choice_architecture_auto}}. |
| All rows are ruled out | Axis and direction together suit no arrangement, or the ratio is too large. | Choose {{ui choice_axis_layout_any}} for the axis and check the speeds. |
| {{ui arch_status_not_run}} | The calculation stopped with an unexpected error. | Calculate again. |
| The table is empty | There is no calculation yet. | Calculate on the page {{tool design.engine}}. |

- The app does not go beyond these five arrangements. Boxes with two propellers turning in opposite directions and boxes with three stages are not in the list.
- If you have searched for a goal, the rows of the other arrangements may not have been searched. Compare them on the page {{tool design.goals}}.
