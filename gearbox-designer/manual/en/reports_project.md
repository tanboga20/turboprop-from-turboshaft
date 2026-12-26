# {{tool reports.project}}

## What it does

This page saves your work in a single file. When you open the file, you go on from where you stopped. You can also open the same file on another computer.

## When to use it

Save after the first calculation. Then save again after every important change. Be sure to save the old project before you go to a new engine, because choosing an example changes the inputs.

## Inputs

This page has no numerical input. The place and the state of the file are shown at the top.

| Button | What does it do? |
| --- | --- |
| {{ui project_new}} | Starts an empty project. All inputs go back to their initial value, the results are deleted. |
| {{ui project_open}} | Opens a saved project. |
| {{ui project_save}} | Writes the project to its file. If it has no file, it asks where to save it. |
| {{ui project_save_as}} | Saves the project under another name. From then on you work with the new file. |

{{shot reports_project_page}}

## Step by step

### Saving

1. Press the button {{ui project_save}} (1).
2. The first time, choose a folder and a name. The name of the file ends with `.rgbproj.json`.
3. See in the line {{ui project_state_label}} that the project is saved.

### Opening

1. Press the button {{ui project_open}} (2) and choose the file.
2. Wait until the design has been calculated again.
3. If there is a note in the status bar, read it. The note says which value of the file could not be taken.

### Keeping two states of a design

Before you try a change, use the button {{ui project_save_as}} to save the project under a new name. The old file stays as it is. If the trial is not good, you open the old file.

## Reading the result

The file keeps the following:

- All inputs of the design and the source of each.
- The values you entered on the calculation, CAD and production pages.
- The page that was open last.

The file does not keep the results. When it opens the file, the app calculates them again with the same inputs. If the same calculation is ready on this computer, the app opens that one. So the result you see is always the calculation of the version you have. A new version of the app can give a slightly different result with the same inputs. If you want to keep the old result as it is, take the report as PDF.

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}} and save the project. Close the app, start it again and open the project. When the calculation is finished, the mass must again be {{value ct7.mass}}.

## Limits and common problems

If you leave the project with an unsaved change, the app asks:

| Choice | What happens? |
| --- | --- |
| {{ui project_choice_save}} | It saves first, then goes on. |
| {{ui project_choice_discard}} | It drops the changes and goes on. |
| {{ui project_choice_cancel}} | Nothing changes, you stay with your work. |

While it runs, the app writes a recovery copy every minute. If the app closes unexpectedly, it asks about this copy at the next start:

| Choice | What happens? |
| --- | --- |
| {{ui project_choice_recover}} | The copy is opened. Do not forget to save it. |
| {{ui project_choice_delete}} | The copy is deleted. |
| {{ui project_choice_later}} | The copy stays, and the app asks again at the next start. |

- A project written with a newer version of the app is not opened. Update the app first.
- The file is a text file and can be changed by hand. Do not do this, because a damaged file is not opened.
