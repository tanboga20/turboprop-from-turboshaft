# Drawing the parts and the assembly

Up to now the design consisted of numbers. At this stage the numbers become parts. The app builds the parts in CATIA V5, then measures each part it built and compares it with the design.

## If you do not have CATIA

This stage is useful without CATIA too. The app writes a script for every part. A script is a small program that makes CATIA draw the part step by step. You can run it on a computer that has CATIA.

The DXF files, the parts list, the assembly stages and {{tool cad.sketch}} need no CATIA either.

## Which pages?

| Order | Page | What do you do? |
| --: | --- | --- |
| 1 | {{tool cad.numbering}} | You set the form of the part numbers. |
| 2 | {{tool cad.parts}} | You choose the bearings and build the parts. |
| 3 | {{tool cad.partedit}} | You change a part yourself. |
| 4 | {{tool cad.assembly}} | You put the parts in their places. |
| 5 | {{tool cad.stages}} | You see step by step that the gearbox can be put together. |
| 6 | {{tool cad.export}} | You write STEP, IGES, STL and DXF files for other programs. |
| 7 | {{tool cad.bom}} | You get the list of all parts. |

The page {{tool cad.link}} shows whether CATIA answers. If a job stops halfway, look there first.

## In which order?

### 1. Set the numbers at the start

The part number is written into file names, lists and production documents. If you change it later, old and new files no longer match. So first enter the name of the project on the page {{tool cad.numbering}}.

### 2. Choose the bearings

{{shot flow_cad_parts}}

On the page {{tool cad.parts}} some bearings can be marked {{ui cad_representative}}. Such a bearing has not been chosen yet, and its sizes come from a rough rule. The button {{ui cadpages_select_bearings}} (1) finds a catalogue bearing that can carry the load at every place. The sizes of the shafts and seats are renewed to match.

### 3. Read the warnings

Before you build the parts, look at the tab of the warnings. It names parts that touch, stay too thin or do not fit in their place. It is easier to correct them now than in a finished model.

### 4. Change a part if needed

On the page {{tool cad.partedit}} you can add a keyway to a shaft or make the middle section of a gear lighter. Every change is drawn and checked at once. If a section becomes weaker, the page takes you to the page that calculates its strength.

The design itself does not change. The app only keeps your list of changes.

### 5. Build and compare the parts

1. Open CATIA. The app does not start it.
2. See that it answers with the button {{ui cadpages_check}}.
3. Press {{ui cadpages_run}}. Do not touch CATIA until the job is finished, because a selection with your mouse can confuse the script.
4. Look at the comparison table. The value measured in CATIA must agree with the value the design asks for.

### 6. Build the assembly

The page {{tool cad.assembly}} writes three files: the assembly, the exploded view and the assembly whose gears turn. In the exploded view the parts are moved apart along the axis. This way you can see each of them.

### 7. See that it can be put together

The page {{tool cad.stages}} puts every part in its place in order. Each step says how the part is fitted and which tool is needed. A design that cannot be assembled cannot be produced, however strong it is.

## The decisions you make

| Decision | What do you look at? |
| --- | --- |
| Will you take the bearing from a catalogue or order it? | The kind of the chosen row and whether it can be bought. |
| Will you make a part lighter? | The mass you save and the section that becomes weaker. |
| Which file format will you give? | The program of the person who receives it. STEP carries the solid model, STL only describes the surface with triangles. |

## Before you go on

- No bearing may stay marked {{ui cad_representative}}.
- The comparison of every part must be met.
- No part may be impossible to fit in the assembly stages.
- If the design has changed, you have to build the parts again. The old files are not deleted, the new job is written into a new folder.

> Caution: This model is a model of a preliminary design. The tab {{ui cadpages_tab_coverage}} says what is drawn and what is missing.

## What goes to the next stage?

The production pages take the parts from here. Your numbers, the bearings you chose and your changes in the part editor go there by themselves. The next chapter: {{ref flow_production}}.
