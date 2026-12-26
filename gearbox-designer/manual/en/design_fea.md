# {{tool design.fea}}

## What it does

The app sizes the gearbox with the formulas of the standards. These formulas are fast, but they do not see the real shape of every part. A finite element analysis divides the part into thousands of small pieces and calculates stress, bending and vibration on the shape itself.

This page shows all such analyses of a gearbox side by side. Each card answers one question and gives the result in a plain sentence.

## When to use it

- Use it after you have chosen the design, to test the result of the formulas with a second method.
- Use it to see whether the housing and the planet carrier are stiff enough.
- Use it when you want to show an analysis with pictures in your report.
- Use it to compare your own design with the gearboxes of the engines in the library.

Do not wait for this page to drop a layout. The calculations take minutes. Make that comparison on the page {{tool design.arch}}.

## Inputs

You enter no numbers on this page. You make two choices.

**{{ui fea_engine}}.** Choose an engine of the library or the row {{ui fea_engine_open}}. The results of the engines in the library come with the app and open at once.

**{{ui fea_layout}}.** Click one of the pictures. Each picture gives the mass of its layout. The marks mean:

- The layout marked {{ui fea_layout_chosen}} gives the lightest valid design.
- The layout marked {{ui fea_layout_compared}} cannot be chosen for this engine. It is only there to show the difference.
- A layout marked {{ui fea_layout_none}} has no gearbox to calculate.
- A layout marked {{ui fea_layout_left}} was left out by one of your choices. Click it. The page says which choice to change.

## Step by step

1. For your own design, first calculate it on the page {{tool design.engine}}.
2. Choose the engine on this page, then the layout.
3. Read the summary above the cards. It says how many analyses passed and in how many something is missing.
4. Go to a card that did not pass or is not complete. It says which check decides the result.
5. If a card lists several cases, click one. The picture changes to that case.
6. On a card without a result, start the calculation. The button gives the approximate time. The button {{ui fea_stop}} ends the calculation, but the finished results stay.
7. To see all the numbers, press the button {{ui fea_open}}. The page of the analysis opens with the values of this gearbox.

{{shot design_fea_page}}

## Reading the result

The five analyses ask different questions:

| Card | The question it answers | Details |
| --- | --- | --- |
| {{ui fea_name_toothfea}} | Is the stress in the tooth root as large as the formula gives? | {{ref advanced_toothfea}} |
| {{ui fea_name_carrierfea}} | Does the part that carries the planets bend and disturb the teeth? | {{ref advanced_carrierfea}} |
| {{ui fea_name_housingfea}} | Does the housing carry the loads from the aircraft? | {{ref advanced_housingfea}} |
| {{ui fea_name_housingtherm}} | How much does a temperature difference bend the housing? | {{ref advanced_housingtherm}} |
| {{ui fea_name_torsion}} | Does the line from the engine to the propeller start to vibrate? | {{ref advanced_torsion}} |

Each card gives one of four results:

| Result | Meaning | What to do |
| --- | --- | --- |
| {{ui fea_state_pass}} | The deciding value is inside its limit. | Look at how close it is to the limit. |
| {{ui fea_state_finding}} | A value exceeds its limit. | Open the page of the analysis. It says what to do. |
| {{ui fea_state_not_evaluated}} | There was not enough information for one of the checks. | Read the reason on the card and find the missing value. |
| {{ui fea_state_no_values}} | The data of the engine that it needs have not been published. | If you know the values, enter them on the page of the analysis. |

A result above its limit does not mean that the calculation is broken. It says that the design has to be improved at that point. Do not hide this in your report.

## Example

Choose an engine of the library in the list {{ui fea_engine}}. The results are ready, so the cards fill at once. The picture above is such a page.

Now click another picture under {{ui fea_layout}}. The same questions are answered for the same engine, this time for the other gearbox. Compare how much of the limit is used on the cards. The housing or the carrier of a light layout can bend more. When you decide on the layout, write this down beside the mass.

## Limits and common problems

- Some analyses need an add-on of MATLAB. If it is missing, the card gives its name. You still see the results that come with the app.
- If you change the inputs, the cards show the last calculated design. First calculate the design again, then the analyses.
- A layout without a planetary stage has no carrier. An empty card there is not a gap.
- If a card says {{ui fea_state_not_evaluated}}, do not say that the analysis passed. Complete the missing check or name it in your report.
- The analyses are for preliminary design. Before a part is made, an expert must repeat them with its real drawing.
