# {{tool production.maintenance}}

## What it does

This page prepares the maintenance plan of the gearbox you designed. The plan says what is done, when it is done, which tools are needed and the reason of every job.

In an overhaul the gearbox is taken apart and all its parts are looked at. The app calculates after how many hours this is needed.

## When to use it

Use it after you have selected the bearings. The time between overhauls depends mostly on the bearings. If you have not selected them, the app calculates with bearings it chooses itself.

When the design changes, look at the plan again.

## Inputs

| Field or button | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui maintpage_reliability}} | Chooses what per cent of the gearboxes reach the overhaul without a bearing failure. |
| {{ui maintpage_pdf}} | Saves the whole plan as a maintenance handbook. |
| {{ui maintpage_xlsx}} | Writes the tables of the plan to an Excel file. |
| {{ui maintpage_filter_place}} | Shows only the jobs done on the aircraft or in the workshop. |
| {{ui maintpage_filter_wait}} | Filters the jobs by what they wait for. |
| {{ui maintpage_own}} | You type the interval of the chosen job yourself. |
| {{ui maintpage_limit}} | You type a limit of a dimension the app does not calculate yourself. |
| {{ui maintpage_own_keep}}, {{ui maintpage_own_clear}} | Uses the value you typed or deletes it. |

The tabs show these:

| Tab | What does it show? |
| --- | --- |
| {{ui maintpage_tab_jobs}} | All jobs to do. |
| {{ui maintpage_tab_period}} | How the time between overhauls came about, in a graph. |
| {{ui maintpage_tab_events}} | What to do after an event such as an overtorque or a sudden stop. |
| {{ui maintpage_tab_limits}} | The size of a new part and the limit at which it must be changed. |
| {{ui maintpage_tab_settings}} | The tightening torque of the bolts and the frequencies to look for in the vibration. |
| {{ui maintpage_tab_open}} | What the plan does not know and where you can find it out. |
| {{ui cadpages_tab_guide}} | The short instructions for this page. |

{{shot production_maintenance_page}}

## Step by step

1. Choose the reliability (1). If you are not sure, leave the first value.
2. Read the time between overhauls (2).
3. Choose a row in the table of the jobs (3). What to do, the reason and the tools are written below.
4. See in the tab {{ui maintpage_tab_period}} which bearings the time comes from.
5. If you know an interval the manufacturer gives, choose the job and type it in the field {{ui maintpage_own}}.
6. Look into the points in the tab {{ui maintpage_tab_open}} one by one.
7. Save the handbook with the button {{ui maintpage_pdf}}.

## Reading the result

The higher the reliability, the shorter the time between overhauls. To be safer, you have to open the gearbox more often.

Each bearing in the gearbox can last long by itself. But the gearbox is opened when the first bearing fails. The more bearings there are, the more likely it is that one of them fails early. So the time of the gearbox is shorter than that of a single bearing.

The columns {{ui maintpage_col_no}} and {{ui maintpage_col_title}} of the table give the place of the job in the manual and its name. The column {{ui maintpage_col_basis}} says where the interval comes from. Jobs whose interval is not known are written in dark yellow. The app does not write a number that has no source. A value you type is shown as “{{ui maintdoc_basis_input}}” in the table and saved with the project.

In the tab {{ui maintpage_tab_limits}} every row is one dimension. The columns {{ui maintpage_col_kind}} and {{ui maintpage_col_part}} say what to measure. The column {{ui maintpage_col_new}} is the value a new part should have. If the value you measure is past the column {{ui maintpage_col_limit}}, replace the part.

You choose the diagram in the tab {{ui maintpage_tab_period}} from the list above it. The diagram {{ui maintdoc_fig_share}} shows which bearing to make larger. The diagram {{ui maintdoc_fig_chance}} shows why the whole gearbox fails before a single bearing does.

The frequencies in the tab {{ui maintpage_tab_settings}} help to find a fault. If a frequency grows with time in the vibration measurement, its row shows that gear or bearing.

> Caution: This plan is not an approved maintenance document. On a real aircraft, use only the maintenance manual of the manufacturer.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Note the time between overhauls. Then choose a larger per cent in the list {{ui maintpage_reliability}}. The time gets shorter, because you now allow fewer gearboxes to fail early.

Find the row of the overtorque in the tab {{ui maintpage_tab_events}}. Beside it stand the limit from the calculation of this design and the jobs to do.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The time between overhauls is not known | The life of the bearings could not be calculated. | Select the bearings on the page {{tool cad.parts}}. |
| The time is very short | One bearing carries too much. | Find it in the tab {{ui maintpage_tab_period}} and try a larger bearing. |
| A job has no interval | This interval has not been published in an open source. | Ask the manufacturer or the operator and type the value yourself. |
| A web page was written instead of a PDF | Microsoft Edge is not on the computer or the time ran out. | Open the web page in a browser and print it there. |

- You may have to wait a little when the plan of a design is prepared for the first time.
- The bolt torques come from the last calculation on the page {{tool calc.bolt}}. If there is none, default values are used.
- The bolts that carry the gearbox and the propeller are not part of the design. They show “{{ui maintdoc_torque_open}}”.
