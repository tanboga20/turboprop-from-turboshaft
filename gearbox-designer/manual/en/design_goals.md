# {{tool design.goals}}

## What it does

If you ask for nothing else, the app finds the lightest design. On this page you give it another goal: a gearbox that is more efficient, lasts longer, is smaller, cheaper or quieter.

The result is not a single design. The app puts several designs side by side and writes what each one gains and loses against the lightest. You make the choice.

## When to use it

- Use it when you have seen the lightest design and decided that something else matters more.
- Use it when you want to know what a few more kilograms would bring.
- Use it when you have a condition. The diameter of the housing, the efficiency or the time to the first overhaul are such conditions.

In an aircraft every extra kilogram costs fuel. So see the lightest design first, then decide what you would give it up for.

## Inputs

**{{param objective}}.** You choose one of the cards with a picture:

| Goal | When do you choose it? |
| --- | --- |
| {{ui choice_objective_min_mass}} | When the mass matters more than anything else. This is the usual choice. |
| {{ui choice_objective_efficiency}} | When the aircraft flies for a long time. The power lost in the teeth turns into fuel and heat. |
| {{ui choice_objective_overhaul}} | When the box should seldom be opened. |
| {{ui choice_objective_size}} | When the space for the box is small. |
| {{ui choice_objective_cost}} | When the cost of making it decides. |
| {{ui choice_objective_margin}} | When you think the load may grow. |
| {{ui choice_objective_quiet}} | When the noise in the cabin matters. |
| {{ui choice_objective_mix}} | When one goal is not enough for you. You give every goal a weight. |

You can also choose the goal before the calculation, on the page {{tool design.engine}}. These inputs are only there:

- **{{param goal_proof}}.** You see it only while you look for the lightest design. It tells the app how long to look whether a lighter design is left. You can also have the proof completed with the button {{ui proof_button}} on this page.
- **{{param goal_minutes}}.** You see it when you choose another goal. The search stops after this much work. The minutes are those of a usual computer. A slow or busy computer takes longer, but finds the same design. If you stop the search, the best design found until then is kept. If the app says that a better design may be left, give it more time and calculate again. If it finds no design for your goal in this work, it searches for at most half as long again. It then shows the lightest design that meets your conditions, and it says so.
- **{{param goal_mass_pct}}.** This is how much heavier than the lightest design it may be. Even a small allowance sometimes brings a lot, so start with a small value.
- **{{param goal_eta_min_pct}}** and **{{param goal_life_min_h}}.** These are the smallest values you accept. If no specification gives them, leave them empty.
- **{{param goal_D_max_mm}}** and **{{param goal_L_max_mm}}.** These come from the free space inside the nacelle. Look at the drawing of the aircraft manufacturer.

Do not enter a condition you do not need. Every condition rules out some of the good designs.

## Step by step

1. Calculate the lightest design first and note its mass.
2. Open this page, go down to the heading {{ui goalpage_other_goal}} and choose your goal.
3. Press the button {{ui goalpage_search}}. The search takes 3 to 6 minutes for most engines. If you stop it, the best designs found by then stay.
4. Read the cards from left to right. The card that says {{ui goalpage_role_lightest}} is the basis of the comparison.
5. Look at the table under {{ui goalpage_head_steps}} Find where the gain becomes small as the mass grows.
6. Press the button {{ui goalpage_choose}} on the card you like. All pages, drawings and reports change to that design.
7. Open the page {{tool design.audit}} and check the design you have chosen.

{{shot design_goals_page}}

## Reading the result

The title of a card says why the design is in the list. The card that says {{ui goalpage_role_best}} is the best of the designs that meet your conditions. Other cards show how far you get with less mass or with another arrangement.

Before the app offers a design as the answer to your goal, it calculates the design with its running temperatures. A design that does not hold when it is warm is left out, and you find the reason under {{ui goalpage_head_dropped}} The lightest design stays in the list for comparison even if it does not hold. Its card then says so.

The shafts and bearings are chosen last, for the temperatures of the design itself. A shaft whose bearing would not last long enough gets the next larger size. So the mass of the design can differ from that of the search by about 10 %. The result page gives both masses.

Every card has two headings: {{ui goalpage_gain}} and {{ui goalpage_lose}} Read both together. A design with a large gain alone may not be a good choice.

**{{ui goalpage_head_steps}}.** Every row of the table allows a slightly heavier design. Where the line in the drawing becomes flat, extra mass no longer brings anything. The best choice often lies near that turning point.

**{{ui goalpage_head_dropped}}.** This names the designs that looked better in the quick estimate, and what ruled them out. If the same limit rules out all of them, that limit decides your design.

**{{ui goalpage_head_space}}.** This says what has been tried and what has not. A better design may be found by changing a size that was not tried.

If you have searched for several goals one after the other, the table {{ui goalpage_head_tried}} shows the best design of each side by side.

## Example

The lightest design of the example gearbox has a mass of {{value study.mass}}. Let us search for the goal {{ui choice_objective_efficiency}} with the same inputs. The mass of the design found is {{value efficient.mass}}.

Read on the cards in the picture what this extra mass gives in return. A small rise of the efficiency may look unimportant. But all the power lost in the teeth turns into heat, and the oil carries that heat away. A smaller loss means a smaller oil cooler. Decide with these two masses in mind.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| {{ui goalpage_none}} | Your conditions cannot be met together. | Press the button {{ui goalpage_none_conditions}} and remove the condition you need least. |
| All cards look the same | The lightest design is already good for this goal. | Stay with the lightest design. |
| It says that the time for the search ran out | There are many designs to try. | Fix a single arrangement or make the conditions tighter, then search again. |
| It says that the designs belong to old inputs | An input changed after the search. | Press the button {{ui goalpage_search_again}}. |

- Your old design is not lost after a search. You find it on the page {{tool design.history}}.
- The values found for cost and noise serve to compare designs with each other. They do not replace a quotation or a measurement.
- The card that says {{ui goalpage_now}} is the design that is open now.
