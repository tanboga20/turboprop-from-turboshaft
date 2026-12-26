# {{tool production.route}}

## What it does

A part goes from raw material to its finished state in many steps. The order of these steps is called the route. This page makes the route of every part and gives the reason of every step.

You can change the route. The app checks at once whether the new order can be made.

## When to use it

Use it when the dimensions of the parts are settled. The other production pages are based on this route. So start the production pages here.

## Inputs

The tab {{ui prodviews_tab_steps}} has these:

| Field or button | What does it do? |
| --- | --- |
| {{ui prodviews_route_up}}, {{ui prodviews_route_down}} | Moves the chosen step one place forward or back. |
| {{ui prodviews_route_remove}} | Takes the chosen step out of the route. |
| {{ui prodviews_route_restore}} | Returns the route to the one the app made. |
| {{ui prodviews_route_add_list}} | You choose the operation to add from this list. |
| {{ui prodviews_route_add}} | Puts the operation of the list behind the chosen step. |
| {{ui prodviews_route_helix}} | How much the tooth is ground at a slant. It appears only for a planet gear. |
| {{ui prodviews_route_helix_take}} | Takes this value from the last calculation on the page {{tool advanced.carrierfea}}. |

The planet carrier twists a little under load and tilts the planets. The helix correction means grinding the tooth at a slant that makes up for this tilt. If you do not know the value, leave the field empty.

The tab {{ui prodviews_tab_blank}} shows the piece machining starts from. In the picture the blank and the finished part lie on each other.

{{shot production_route_page}}

### The buttons all production pages share

These fields are the same on most production pages. The part you choose and the changes you make on one page go to the others too.

| Field, button or tab | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui prodpage_parts}} | The list of the parts. The details of the part you click open beside it. |
| {{ui prodpage_form_open}} | Opens a form for a part the design does not have. |
| {{ui prodpage_form_kind}}, {{ui prodpage_form_name}}, {{ui prodpage_form_qty}} | The kind, name and number of the part you add. |
| {{ui prodpage_size_z}}, {{ui prodpage_size_mn}} (mm), {{ui prodpage_size_b}} (mm), {{ui prodpage_size_bore}} (mm) | The sizes a gear needs. These fields change when you choose another kind. |
| {{ui prodpage_size_alpha_n}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_beta}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_x}}, {{ui prodpage_form_optional}} · {{ui prodpage_size_da}} (mm), {{ui prodpage_form_optional}} | When you leave them empty, the app takes a spur gear with the standard pressure angle. It calculates the tip diameter itself. |
| {{ui prodpage_form_add}}, {{ui ui_cancel}} | Adds the part to the list or closes the form. |
| {{ui prodpage_form_remove}} | Deletes a part you added by hand. The parts of the design are not deleted. |
| {{ui prodpage_reset}} | Deletes only your changes on this page. |
| {{ui prodpage_copy}} | Copies the table to the clipboard. You can paste it into Excel. |
| {{ui prodpage_excel}} | Writes the plan of all parts to one Excel file. |
| {{ui prodpage_pdf}} | Makes a PDF of the production sheet of the chosen part. |
| {{ui prodpage_tab_sources}} | Shows where the numbers of the plan come from. |
| {{ui prodpage_tab_coverage}} | Lists what the app does not calculate. |
| {{ui cadpages_tab_guide}} | Shows the short instructions for this page. |

## Step by step

1. Choose a part from the list (1).
2. Read the steps (2) beside it in order. A step you click is chosen.
3. Look at the line “{{ui prodviews_route_gate}}” in each step. It says what has to be right before you go on to the next step.
4. Read the section {{ui prodviews_route_left}} at the bottom. If an operation you expect is missing, you find the reason there.
5. To move a step, choose it and press the buttons (3).
6. Go to the tab {{ui prodviews_tab_blank}} and see how much is cut away as chips.

## Reading the result

The steps are divided into six phases:

| Phase | What happens? |
| --- | --- |
| {{ui prodviews_stage_raw}} | The part is forged, cast or cut from a bar. |
| {{ui prodviews_stage_soft}} | The rough shape and the teeth are cut, because soft metal is easy to cut. |
| {{ui prodviews_stage_heat}} | The metal is made ready for cutting in a furnace, or its surface is hardened. This stage can come more than once in the route. |
| {{ui prodviews_stage_hard}} | The small changes of shape from the furnace are ground away. |
| {{ui prodviews_stage_check}} | The dimensions are checked, and cracks are looked for. |
| {{ui prodviews_stage_finish}} | The part is cleaned, protected and marked. |

Not every part has all six phases. A part that is not hardened, for example, has no heat treatment phase.

The ring that holds a bearing liner has a route of its own too. The hole for the bearing gets its final size after the liner is fitted into the housing.

A red text says that this order cannot be made. The reason stands in the same place. The app does not prevent a wrong order, it leaves the decision to you.

The share of chips in the blank section shows how much of the piece is cut off and thrown away. If this share is high, think of a blank closer to the finished shape.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Choose a gear. You see that the teeth are cut first, then the surface is hardened, and the teeth are ground last.

Now choose the step of grinding the teeth. Move it in front of the heat treatment by pressing the button {{ui prodviews_route_up}} again and again. The app writes in red why this order cannot be made, because teeth that change shape in the furnace can no longer be corrected. The button {{ui prodviews_route_restore}} brings back the right order.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The route gives a red warning | A step is in the wrong place or missing. | Move the step in the warning or press the button {{ui prodviews_route_restore}}. |
| There is no route for a bearing | This part is bought. | You need not do anything, the part is only checked when it arrives. |
| The helix correction cannot be taken | The carrier has not been calculated yet. | Calculate on the page {{tool advanced.carrierfea}} first. |

- The times are rough estimates. You enter the workshop’s own times on the page {{tool production.cost}}.
- The forge decides the real shape of a forged blank.
- The workshop prepares the cutting data and the machine program.
