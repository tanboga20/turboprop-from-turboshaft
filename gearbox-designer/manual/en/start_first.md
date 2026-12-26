# Your first design

In this chapter you design your first gearbox. Every step is explained in order, from choosing the engine to writing the report. You do not have to calculate anything beforehand.

The engine of the example is the CT7-9 turboprop engine of the library. Its output shaft turns at {{value ct7.in.n_out_rpm}}. The propeller must turn at only {{value ct7.in.n_prop_rpm}}, because the propeller loses efficiency when the blade tips come close to the speed of sound. The gearbox lowers the speed and raises the torque in the same ratio.

## Choose the engine

{{shot start_first_inputs}}

1. Open the app. The page {{tool design.engine}} appears.
2. Choose the row CT7-9 in the list {{ui ui_example}} (1). All fields of the three steps are filled in.
3. Have a look at the values. If you do not know what a field is, click the “?” beside it.

Published values come from the documents of the engine. Values that are not published are assumptions. An assumption is a reasonable choice without proof. The source of the field says which is which.

## Leave the arrangement free

The arrangement is how the gears and shafts are placed in the gearbox. In the example the position of the propeller axis is chosen as in the real engine. This leaves out some arrangements from the start. For your first try, let the app compare all arrangements:

- In the field {{param axis_layout}} choose {{ui choice_axis_layout_any}}.
- Leave the field {{param architecture}} at {{ui choice_architecture_auto}}.

In a real aircraft, this decision is mostly made by the aircraft. If the position of the propeller is known, choose that position, because the other arrangements cannot be fitted to that aircraft.

## Calculate

Press the button {{ui ui_compute}} (2). A window shows which arrangement is being tried. The calculation takes about 1 to 9 minutes. The time depends on the engine, on the arrangements you allow and on your computer. The app tries thousands of designs in each arrangement. Then it adjusts the chosen design to its temperatures.

During this time the app does the following:

1. It takes out the arrangements that do not suit the engine.
2. It tries many tooth counts and sizes for every arrangement that is left.
3. It keeps the designs that meet all strength and size checks. Such a design is called a valid design.
4. It chooses the lightest of the valid designs.

## Read the result

{{shot start_first_result}}

When the calculation is finished, the page {{tool design.result}} opens by itself. Read it from top to bottom:

- **The card:** It gives the arrangement, the tooth counts and the mass of the chosen design. In this example the mass is {{value ct7.mass}}. The app chose it from {{value ct7.designs}} valid designs.
- {{ui ui_table_title}} (1): It puts the best design of each planet count side by side. The green row is the chosen design.
- {{ui design_result_warnings}} (2): It lists the points you have to look at yourself. Read every one of them. When you click a warning, you go to the input it is about.
- The heading {{ui design_result_coverage}} says what the calculation takes into account and what it leaves out.

> Caution: The mass is an estimate. A check that says {{ui page_state_not_evaluated}} does not count as met either. A piece of data is missing for that check.

## Why was this arrangement chosen?

{{shot start_first_arch}}

Open the page {{tool design.arch}}. The arrangements that suit the engine are ranked from light to heavy. For the others, the column {{ui ui_arch_col_reason}} gives the reason.

The lightest arrangement is not always the right one. Ask these two questions as well:

- **Does it fit the aircraft?** In a coaxial arrangement the propeller is on the same axis as the engine. In an offset arrangement it is above or below that axis.
- **Is the difference in mass large?** The app puts the lightest arrangement first. If the difference is small, you can choose the one that has fewer parts or is easier to maintain.

If you want another arrangement, choose it in the field {{param architecture}} and calculate again.

The choice here goes by mass. If efficiency, life or cost matters more to you, the page {{tool design.goals}} proposes other designs.

## Look at the gearbox

{{shot start_first_view}}

The page {{tool design.view}} shows your design in three dimensions. When you press {{ui design_view_play}}, the gears turn in their real ratios. Find the fast input gear and the slow propeller shaft. The difference between them is the work of the gearbox.

## Follow one calculation from start to end

Open the page {{tool design.trace}} and choose a step in the list on the left. On the right you see the formula, the inputs, the result and the source of that step. Before you trust a result, you can see here where it comes from.

## See all conditions

The page {{tool design.audit}} compares your design with the conditions asked for in aviation, one by one. The quick check runs by itself after the calculation. The button {{ui auditpage_run_final}} first sizes the housing walls and the planet carrier and then calculates the stresses and temperatures. This takes 10 to 35 minutes, depending on the engine and the computer. In a first design it is normal that a condition fails. Read the reason and decide which input you will change.

## Change a value

The best way to understand a design is to change a value and look at the result.

1. Go back to the page {{tool design.engine}}.
2. In the third step, raise the value {{param SH_min}} by 0.1. This number is the smallest safety factor you accept for the tooth surface. A safety factor is the strength divided by the load.
3. Press the button {{ui ui_compute}}.
4. On the result page a new line appears above the card. This line gives the difference in mass from the calculation before. Press the button {{ui comparepage_line_button}} beside it.

The page {{tool design.compare}} explains the reason for the difference step by step. Fewer designs meet a higher limit. The gearbox therefore usually becomes heavier.

To go back to your first design, open the page {{tool design.history}}. There you can load the inputs of the first calculation again.

## Write the report and save your work

1. Open the page {{tool reports.report}} and choose a folder.
2. Write the PDF report. It contains the inputs, the chosen design and all calculation steps.
3. Save the project on the page {{tool reports.project}}. When you open the file, all your inputs come back.

## What comes next

Your first design is ready. When you work with your own engine, every stage asks you for a decision. The chapters of the second part explain these decisions. Start with {{ref flow_engine}}.
