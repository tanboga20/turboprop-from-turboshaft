# {{tool cad.sketch}}

## What it does

This page is a drawing board. Here you can make a two-dimensional drawing from nothing, or open and change a drawing of the design. You draw with the mouse, with buttons or with typed commands.

You save the finished drawing as a PDF, picture or DXF, print it or send it to CATIA. DXF is the common file format of drawing programs.

## When to use it

Use it for three jobs:

- To make your own change on a sheet.
- To prepare a drawing for your report or presentation.
- To draw the section of a part the app does not build and send it to CATIA as a sketch.

This page opens empty and needs no design.

## Inputs

The buttons stand at the top in groups. If you wait on a button, the app says what it does.

### {{ui sketchpage_group_file}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_new}} | Opens an empty drawing. |
| {{ui sketchpage_tool_open}} | Opens a saved drawing. |
| {{ui sketchpage_tool_save}}, {{ui sketchpage_tool_saveas}} | Writes the drawing to its own file or under another name. |
| {{ui sketchpage_tool_opendxf}} | Opens the DXF file of another program. The file itself does not change. |
| {{ui sketchpage_tool_sheet}} | Opens the drawing of a part of the design. |
| {{ui sketchpage_tool_to_sheet}} | Adds what you have drawn to a sheet of the design. |

### {{ui sketchpage_group_draw}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_line}}, {{ui sketchpage_tool_polyline}} | Draws straight lines one by one or joined to each other. |
| {{ui sketchpage_tool_rectangle}}, {{ui sketchpage_tool_polygon}} | Draws a rectangle or a polygon with equal sides. |
| {{ui sketchpage_tool_circle}}, {{ui sketchpage_tool_arc}} | Draws a circle or an arc. An arc is a piece of a circle. |
| {{ui sketchpage_tool_curve}} | Draws a smooth curve through the points you click. |
| {{ui sketchpage_tool_point}} | Puts a point you can snap to. |
| {{ui sketchpage_tool_hatch}} | Fills a closed area with section lines. |

### {{ui sketchpage_group_edit}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_trim}}, {{ui sketchpage_tool_extend}} | Cuts a line at another line or lengthens it up to that line. |
| {{ui sketchpage_tool_offset}} | Draws a parallel at the distance you give. |
| {{ui sketchpage_tool_fillet}}, {{ui sketchpage_tool_chamfer}} | Rounds the corner or cuts it straight. |
| {{ui sketchpage_tool_split}}, {{ui sketchpage_tool_join}}, {{ui sketchpage_tool_explode}} | Splits an object, joins objects that touch end to end or takes a joined one apart. |
| {{ui sketchpage_tool_move}}, {{ui sketchpage_tool_copy}} | Moves the selected objects or makes copies of them. |
| {{ui sketchpage_tool_rotate}}, {{ui sketchpage_tool_mirror}}, {{ui sketchpage_tool_scale}} | Turns the selected objects, draws their mirror image or changes their size. |
| {{ui sketchpage_tool_array_rect}}, {{ui sketchpage_tool_array_polar}} | Repeats the selected objects in rows or around a centre. |
| {{ui sketchpage_tool_erase}} | Deletes the selected objects. |
| {{ui sketchpage_tool_undo}}, {{ui sketchpage_tool_redo}} | Takes the last change back or makes it again. |

### {{ui sketchpage_group_note}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_dim}} | Chooses the right dimension for the object you click by itself. |
| {{ui sketchpage_tool_dim_linear}}, {{ui sketchpage_tool_dim_aligned}} | Writes the horizontal, vertical or shortest distance between two points. |
| {{ui sketchpage_tool_dim_radius}}, {{ui sketchpage_tool_dim_diameter}}, {{ui sketchpage_tool_dim_angle}} | Writes the radius, the diameter or the angle between two lines. |
| {{ui sketchpage_tool_text}}, {{ui sketchpage_tool_leader}} | Puts a text or a note with an arrow. |
| {{ui sketchpage_tool_gdt}}, {{ui sketchpage_tool_datum}} | Puts the geometric tolerance and the letter of the surface where measuring starts. |
| {{ui sketchpage_tool_surface}} | Puts the symbol of the surface roughness. |

### {{ui sketchpage_group_tie}}

A constraint is a rule a line has to follow. When you change a dimension, the linked lines move and keep their constraints.

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_constrain_horizontal}}, {{ui sketchpage_tool_constrain_vertical}} | Keeps the line horizontal or vertical. |
| {{ui sketchpage_tool_constrain_parallel}}, {{ui sketchpage_tool_constrain_perpendicular}} | Keeps two lines parallel or at a right angle. |
| {{ui sketchpage_tool_constrain_tangent}}, {{ui sketchpage_tool_constrain_concentric}} | Keeps the arc tangent or ties two circles to the same centre. |
| {{ui sketchpage_tool_constrain_equal}} | Keeps two lengths or two radii equal. |
| {{ui sketchpage_tool_constrain_coincident}}, {{ui sketchpage_tool_constrain_on}} | Keeps two ends at the same point or one end on a line. |
| {{ui sketchpage_tool_constrain_fixed}} | Keeps the object where it is. |
| {{ui sketchpage_tool_constrain}} | Finds and adds the constraints the drawing already meets. |
| {{ui sketchpage_tool_unconstrain}} | Removes all constraints of the selected objects. |

### {{ui sketchpage_group_pick}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_select}}, {{ui sketchpage_tool_everything}} | Selects objects one by one or all that can be seen. |
| {{ui sketchpage_tool_info}} | Tells the distance and the angle between two points. |
| {{ui sketchpage_tool_block}}, {{ui sketchpage_tool_insert}} | Gathers the selection in one piece and places this piece again. |

### {{ui sketchpage_group_output}}

| Button | What does it do? |
| --- | --- |
| {{ui sketchpage_tool_pdf}}, {{ui sketchpage_tool_png}} | Writes the paper as a PDF or a PNG picture. |
| {{ui sketchpage_tool_print}} | Prints the drawing at its true scale on the printer you choose. |
| {{ui sketchpage_tool_dxf}} | Writes the drawing in its real size to a DXF file. |
| {{ui sketchpage_tool_catpart}} | Makes the lines the sketch of a part in the open CATIA. |
| {{ui sketchpage_tool_catdrawing}} | Makes the paper a drawing in the open CATIA. |

### Around the board

| Field or button | What does it do? |
| --- | --- |
| {{ui sketchpage_ui_layers}} | Separates the drawing like clear sheets that lie on each other. You can hide or lock each layer. |
| {{ui sketchpage_ui_properties}} | Shows the dimensions of the selected object. You can type a value to change it. |
| {{ui sketchpage_ui_paper_head}} | Sets the size of the paper, its scale and the texts of the title block. |
| {{ui sketchpage_ui_snap}}, {{ui sketchpage_ui_kinds}} | Takes exactly an end or a centre when the cursor comes near it. |
| {{ui sketchpage_ui_ortho}}, {{ui sketchpage_ui_grid}} | Keeps the lines horizontal and vertical or shows the grid. |
| {{ui sketchpage_ui_paper}} | Shows the paper and its frame on the drawing. |
| {{ui sketchpage_ui_auto}} | Ties ends that touch each other by itself while you draw. |
| {{ui sketchpage_ui_pan}}, {{ui sketchpage_ui_fit}} | Moves the drawing or shows the whole of it. |
| {{ui sketchpage_ui_help}} | Explains the commands, the keys and the ways to type a point. |

{{shot cad_sketch_page}}

## Step by step

### Make a drawing

1. Press a button such as {{ui sketchpage_tool_line}}.
2. Read the line below the buttons. It says what the command expects from you.
3. Click the point or type it in the line at the bottom.
4. Press Enter to finish or Esc to give up.
5. Add the dimensions with the button {{ui sketchpage_tool_dim}}. If you double-click a dimension, you can change the size of the object.
6. Press the button {{ui sketchpage_tool_save}}. When you save the project, the drawing is kept with it too.

Points are typed like this:

| What you type | Its meaning |
| --- | --- |
| {{ui sketchpage_ui_help_key1}} | {{ui sketchpage_ui_help_what1}} |
| {{ui sketchpage_ui_help_key2}} | {{ui sketchpage_ui_help_what2}} |
| {{ui sketchpage_ui_help_key3}} | {{ui sketchpage_ui_help_what3}} |
| {{ui sketchpage_ui_help_key4}} | {{ui sketchpage_ui_help_what4}} |

The most useful shortcuts are the keys Ctrl+S, Ctrl+Z, Ctrl+Y, Ctrl+A and Delete. Ctrl+Z goes back 100 steps at most.

### Edit a sheet

1. Choose the sheet on the page {{tool cad.drawings}} and press the button {{ui drawpage_edit_sheet}}.
2. Click a tolerance and change its value in the section {{ui sketchpage_ui_properties}}.
3. Draw the lines and texts you want to add.
4. Press the button {{ui sketchpage_tool_to_sheet}}.

The views of the part and the title block are locked. Their shape comes from the design, so it is changed in the design.

> Caution: A drawing you open with {{ui sketchpage_tool_sheet}} is a copy. A change you make in it does not go into the design.

### Send it to CATIA

1. Open CATIA V5 yourself and close its open question windows.
2. To make a solid model, press the button {{ui sketchpage_tool_catpart}}. For a drawing, use the button {{ui sketchpage_tool_catdrawing}}.
3. Choose the place of the file and do not touch CATIA until the job is finished.

Only lines, circles and arcs go into the sketch. Texts, dimensions and hatches do not.

## Reading the result

The section {{ui sketchpage_ui_paper_head}} says whether the drawing fits on the paper. If it does not, the button {{ui sketchpage_ui_paper_fitscale}} chooses the largest scale that fits. The button {{ui sketchpage_ui_paper_centre}} brings the paper to the middle of the drawing.

After each output you read at the bottom of the page what was written. When you send to CATIA, the app counts the lines there and measures their lengths. If it finds a difference, it says so.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and open this page. Press the button {{ui sketchpage_tool_sheet}} and choose a shaft from the list. The drawing of the shaft comes to the board.

Draw a circle beside it and write its diameter with the button {{ui sketchpage_tool_dim}}. Double-click the diameter and type another number. When you press the button {{ui sketchpage_ui_drive}}, the circle grows or shrinks to the new diameter. Then save the paper with the button {{ui sketchpage_tool_pdf}}.

## Limits and common problems

| What do you see? | Why? | What should you do? |
| --- | --- | --- |
| A line you click is not selected | The layer of the line is locked. | Unlock it in the section {{ui sketchpage_ui_layers}}. |
| A DXF file does not open | The file may have been written in binary form. | Save it again as ASCII DXF in the program that wrote it. |
| Some objects are missing from the DXF | This page cannot draw every type of object. | Look at the types named at the bottom and draw them again here. |
| The scale of the printed drawing is wrong | The PDF was fitted to the paper in printing. | Choose “Actual size” when you print. |
| The drawing does not go to CATIA | CATIA is closed or a question window is open. | Open CATIA, close the window and try again. |

- The drawing is two-dimensional and its unit is mm.
- The app does not calculate the strength of a part you draw.
