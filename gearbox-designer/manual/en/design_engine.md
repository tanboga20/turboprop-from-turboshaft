# {{tool design.engine}}

## What it does

The whole design grows from the values on this page. Here you enter the power of the engine, the speed of the propeller and what the aircraft needs. From these the app finds the torque the gears must carry and the gear ratio.

You also start the design from here. The button {{ui ui_compute}} searches the five gear layouts and shows the gearbox that fits your goal.

## When to use it

- Start a new project here.
- Come back here when the engine, the propeller or the aircraft changes.
- When a result is not sufficient, the input to change is usually on this page.

The chapter {{ref flow_engine}} explains in which order to collect the inputs and how to make the decisions.

## Inputs

The inputs are in three steps. When a step is complete, the next one opens:

| Step | What does it ask? |
| --- | --- |
| {{ui ui_step1}} | What does the engine give, what does the aircraft need, where is the shaft? |
| {{ui ui_step2}} | What are the propeller, the flight and the loads on the teeth like? |
| {{ui ui_step3}} | How safe must the result be, and what decides the choice? |

Beside each field you see its unit and the range allowed at that moment. The range narrows with the values you entered before. A field marked {{ui ui_required}} cannot stay empty. If you leave a field marked {{ui ui_optional}} empty, the app writes what it uses instead.

Three lists save you typing:

- The list {{ui ui_example}} enters all the values of an engine of the library with their sources.
- The list {{ui ui_load_example}} does the same from the bottom of the page.
- The list {{ui ui_propeller}} only fills in the values of the propeller. To enter your own values, choose the row {{ui ui_custom_propeller}}.

The engines and the propellers are divided into classes. With the small box under a list you change the classes: engines by what is published of the real gearbox, by power or by shafts, propellers by power, by blade count or by blade material. The names of the classes, in bold, cannot be chosen.

Once the power of the engine is known, the list of propellers is sorted again:

1. Propellers that can take the power of the engine and the speed of the design by their documents
2. {{ui library_head_ask}}: the power limit is not published, or the torque is above that of the document
3. {{ui library_head_no}}: propellers that cannot take the engine. The same line gives the reason.

The app does not compare efficiency and noise here. You can also use a propeller that is not in the list. Enter its values from the document of its maker.

Under the engine you chose, you see what is published of its real gearbox beside the design the app finds.

### If your engine is a turboshaft

A turboshaft is an engine made for helicopters. It gives its power through a fast shaft and has no gearbox for a propeller. The app designs this gearbox from nothing. Such a conversion has really been made: the CT7 turboprop family was derived from the T700, and the first major change was the addition of a propeller gearbox (ASME 84-GT-257, p. 1 and 2).

Take these from the document of the engine:

- {{param P_TO_kW}} and {{param P_MC_kW}}, at the output shaft
- {{param n_out_rpm}}, the speed of the power turbine at the output shaft
- {{param T_lim_Nm}}, with the short-time limits if there are any
- The moment of inertia of the turbine, if you want to calculate the torsional vibration

You choose the propeller, the aircraft and the mission yourself. The document of the engine does not give them.

The app designs the gearbox. These parts of a conversion remain outside it:

- **Engine mounts:** The thrust of the propeller goes into the mounts of the engine, which must be calculated for this new load.
- **Propeller control:** The control system of the engine must also govern the speed and the blade angle of the propeller.
- **Engine oil:** In its new position the engine must still be able to draw its oil and to collect it again.
- **Certification:** An engine turned into a turboprop needs a new approval of the aviation authority.

The T700 at the end of the list is the example of this way. It has no real gearbox, so it proves nothing about how accurate the app is.

{{inputs design.engine}}

You cannot enter the numbers in the part {{ui ui_derived}}. They are found from your inputs. Read them all the same: if the torque or the ratio is far from what you expect, one of the inputs is wrong.

### The goal

If you choose nothing, the app looks for the lightest design. In the part {{ui goalpage_panel}} you can choose another goal. There you also enter how much heavier than the lightest one the design may be, and conditions if you have any. The chapter {{ref design_goals}} explains what the goals mean.

### Flat rating

The power of an engine falls on a hot day. If the aircraft needs less power, you can reduce the take-off power on purpose. The reduced power is then available on a hot day too, and the gears are sized for a smaller torque.

The banner at the top says whether this is possible. The button {{ui flat_apply}} enters the recommended value in its field. The button {{ui flat_what}} opens an explanation with four tabs:

- The tab {{ui flat_tab_what}} explains the idea.
- The tab {{ui flat_tab_plot}} draws how the power falls with the air temperature.
- The tab {{ui flat_tab_examples}} compares it with published engines.
- The tab {{ui flat_tab_summary}} gives the numbers of your engine.

## Step by step

1. If your engine is in the library, choose it in the list {{ui ui_example}}. If not, open its type certificate and fill in the first step with it.
2. Enter the power the aircraft needs at take-off and the hottest day. Then read the banner at the top.
3. In the second step choose the propeller and describe how the flight goes.
4. In the third step check the safety limits and the bearing life. The first values are suitable for a first try.
5. Choose a goal or leave it at the lightest design.
6. The steps must say {{ui ui_step_ok}} at their top. Only then does the button {{ui ui_compute}} work.
7. Press the button. When the search is finished, the page {{tool design.result}} opens.

{{shot design_engine_page}}

**Ready results.** If you calculated the same inputs on this computer before, the result opens at once. The example designs of the engines in the library also come ready with the app. The housing sizes you found on the page {{tool cad.mounts}} are kept with the result too. At the top of the page {{tool design.result}} you see the date of the calculation. The button {{ui stored_again}} does the same calculation from the start.

**A changed input.** When you change an input and calculate again, the app repeats only the steps that read this input. {{param mission_h_m}} does not touch the gears, so the teeth are not searched again and the calculation is shorter. {{param P_TO_kW}} changes all gears, so everything is calculated again. In both cases the result is the same as that of a calculation from the start.

## Reading the result

This page has no result of its own. Two places tell you whether the inputs are sound.

The first is the list below a step. Inputs that contradict each other stand there in red. Click the name of an input, and its field is found and marked. A contradiction shows that one of the numbers is wrong or that the aircraft asks for more than the engine gives.

The second is the status line at the bottom. If you change an input, the old result is no longer valid and the line says so. The other pages warn you too until you calculate again.

Hold the mouse over the name of a field. You see where the value comes from, what it is for and which layouts use it. Before you put a value without a source in your report, find its document.

## Example

The take-off power of the example engine is {{value study.in.P_TO_kW}}, and its output speed is {{value study.in.n_out_rpm}}. The propeller turns at {{value study.in.n_prop_rpm}}. From these the app finds a gear ratio of {{value study.in.i_total}}.

With the example loaded, lower the speed of the propeller a little. In the part {{ui ui_derived}} you see at once that the ratio and the torque of the propeller shaft grow. When you press the button {{ui ui_compute}}, you should see the mass grow as well. This makes the speed of the propeller one of the most important decisions of the design.

After the try, load the example again or press the button {{ui ui_reset_blank}}. This button returns all fields to the state they had at the start.

## Limits and common problems

| What do you see? | Reason | What to do |
| --- | --- | --- |
| A step is locked | A field of the step before it is empty or in contradiction. | Read the list below the step before it. |
| The number you typed was not accepted | It is outside the allowed range. | Look at the range and check the unit. |
| Your engine is not in the list | An engine only joins the library when its own documents give the numbers it needs. The Turbotech TP-R90 is missing for this reason. No document of its maker was found that gives the speeds of the turbine and the propeller. The speeds a magazine gives were tried. The app found no valid design with them. | Enter the numbers of your engine yourself. |
| It says that the engine is not enough for the aircraft | On the hottest day the power falls below what the aircraft needs. | Change one of the values named in the banner or choose a more powerful engine. |
| No design was found | One of the limits is too tight. | Read the reason for each layout on the page {{tool design.arch}}. |
| A question appeared before an example was loaded | You have changes that are not saved. | Save the project first. |

- Catalogues often give the power in horsepower. The fields need kilowatts, so convert the number first.
- Do not mix up the shaft power and the equivalent power. The equivalent power includes the thrust of the exhaust, which does not pass through the gears.
- If you do not know a value, do not enter that of another engine. An empty field is better than a wrong one.
