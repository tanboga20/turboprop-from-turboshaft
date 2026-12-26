# {{tool design.materials}}

## What it does

Here you see what every part of the gearbox is made of. The page does not stop at the name of the material. It also says why that material was taken, what could take its place and how many kilograms that would change.

The heaviest part comes first. If you want to save mass, start with the first rows.

## When to use it

- Use it after a calculation when you wonder why the parts weigh what they weigh.
- Use it when you have another material at hand and want to see whether it would hold.
- Use it when you have to defend a material in your report. The sources stand below the row.

## Inputs

You enter no values on this page. You choose the materials from the cards with pictures on the page {{tool design.engine}}:

| Input | What for? |
| --- | --- |
| {{param mat_gear}} | Pinion, wheel, sun and planets. |
| {{param mat_ring}} | The ring gear of the planetary stage. |
| {{param mat_pin}} | The pins the planets turn on. |
| {{param mat_shaft}} | All shafts. |
| {{param mat_carrier}} | The plates and posts that carry the planets. |
| {{param mat_housing}} | The housing. |
| {{param mat_race}} | The rings and balls of the bearings. |

Every input starts like this: {{ui materials_auto}}. If you choose one yourself, the app does not change your choice. It only tells you when a condition does not hold.

**{{param mat_flown}}.** With yes the app looks first at the materials that a document shows flying. With no it also takes materials that were tested but that no document shows flying. The gearbox may get lighter, but you have to prove the material.

## Step by step

1. Calculate the design and open this page.
2. Read in the box at the top who chose the materials.
3. Go down the table. The last column shows the other material that would make the part lightest.
4. Click a row. Its details open below it.
5. If you want to change a material, press the link below the details. The right input opens.
6. Calculate again. With another material the size of the parts changes too.

{{shot design_materials_page}}

## Reading the result

An open row has these headings:

| Heading | What does it say? |
| --- | --- |
| {{ui matpage_head_decides}} | What decides the material of this part, for example temperature or fatigue. |
| {{ui matpage_head_why}} | Why the app took this material, and where it is weak. |
| {{ui matpage_head_treatment}} | The treatments of the part and what they are good for. |
| {{ui matpage_head_checks}} | The conditions the material has to keep, and the results. |
| {{ui matpage_head_else}} | The other materials, their difference in mass and why they were not taken. |
| {{ui matpage_head_sources}} | The documents the values come from. |

**Difference in mass.** For the main parts the app sizes the part again with the other material. A weak material needs a thick part, so a light material does not always give a light part.

**Unknown value.** If no source gives a value, the condition does not count as kept. The app does not take that material by itself. You can still choose it.

**Planet carrier.** This part is also checked for fatigue. The report gives the stresses and the safety of that check in a table of their own. A titanium carrier mostly lasts only with pin bores that are shot peened and coated.

## Example

In the example gearbox click the row of the carrier and read under {{ui matpage_head_else}}. There you see how much mass titanium would save. The same row also says that titanium is less stiff than steel. Mass is not the only measure.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| The table is empty | There is no design yet. | Calculate first on the page {{tool design.engine}}. |
| It says the materials belong to the last calculation | An input changed after the calculation. | Calculate again. |
| The mass of a part is not known | The design does not draw that part. | Find a mass in the catalogue of the maker. |
| The material you chose breaks a condition | The value is too low, or no source gives it. | Read the condition. Change the material or prove the value yourself. |

- The ranks by price and by corrosion are an assumption of the app. They do not replace a quotation.
- For small parts the difference in mass comes from the density alone. The shape of the part stays the same.
- A material that has flown in another gearbox does not prove your part. It still has to be tested and documented.
