# {{tool cad.link}}

## What it does

This page checks the connection between the app and CATIA. It also shows in one place what the last job built and what the comparison found.

## When to use it

Use it before you work with CATIA for the first time. If the connection works here, it works on the other CATIA pages too.

Look here first when a job stops halfway as well. It says which script stopped, and where. You can also read a job from here that you ran on another computer.

## Inputs

| Field, button or column | What does it do? |
| --- | --- |
| {{ui cadpages_go_design}} | Appears when there is no up-to-date design and takes you to the page where you calculate it. |
| {{ui cadrun_tab_link}} | The tab that shows the state of the connection. |
| {{ui cadpages_check}} | Looks whether CATIA is open and answers. |
| {{ui cadpages_compare}} | Reads a job built on another computer and compares it with the design. |
| {{ui cadpages_folder}} | The place where new jobs will be written. |
| {{ui ui_out_choose}} | Lets you choose this place. |
| {{ui cadpages_open_folder}} | Opens the folder of the last job. |
| {{ui cadrun_tab_job}} | Puts the results of the parts, the assembly and the files written in one table. |
| {{ui cadrun_tab_runs}} | Shows every script that ran in this job in a row. |
| {{ui cadrun_col_when}} | Says when the script ran. |
| {{ui cadrun_col_script}} | The name of the script. |
| {{ui cadrun_col_result}} | Says whether the script ended properly. |
| {{ui cadrun_col_seconds}} | Shows how many seconds the script took. |
| {{ui cadrun_col_step}} | Says at which step an unfinished script stopped. |
| {{ui cadpages_tab_guide}} | The tab with the short instructions for this page. |

{{shot cad_link_page}}

## Step by step

1. Open CATIA V5 as a normal user. The app does not start it, it connects to the one that is open.
2. Press the button {{ui cadpages_check}} (1). The CATIA button at the bottom of the window does the same.
3. Read the text beside the button. If there is no connection, it says what to do.
4. Build the parts on the page {{tool cad.parts}} and the whole gearbox on the page {{tool cad.assembly}}.
5. Go to the tab {{ui cadrun_tab_job}} and see whether a row is red.

### Read a job from another computer

1. Copy the whole job folder in which you ran the scripts to this computer.
2. Press the button {{ui cadpages_compare}} (2).
3. Choose the file `job.json` in the folder.

## Reading the result

The check ends in one of four states:

| State | Meaning | What should you do? |
| --- | --- | --- |
| Connected | CATIA is open and answers. | Go to the other CATIA pages. |
| Not open | CATIA is not running. | Open CATIA and check again. |
| Does not answer | CATIA is busy, or one of its windows was left open. | Close the window and wait for the running command to end. |
| Scripts do not run | Windows does not allow scripts on this computer. | Ask the administrator of the computer to turn on Windows Script Host. |

The results on the tab {{ui cadrun_tab_runs}} read like this:

| Result | Meaning |
| --- | --- |
| {{ui cadrun_run_ok}} | The script finished its work. |
| {{ui cadrun_run_script_error}} | CATIA could not do a step. The last column shows the step. |
| {{ui cadrun_run_timeout}} | The script did not finish in the time it was given. Most often a window is waiting for an answer. |
| {{ui cadrun_run_no_catia}} | CATIA was not open at that moment. |
| {{ui cadrun_run_no_cscript}} | Windows could not start the script. |

## Example

Calculate the CT7-9 design as in the chapter {{ref start_first}}. Close CATIA, open this page and press the button {{ui cadpages_check}}. The page says that CATIA is not open. Now open CATIA and press the button again. The text changes and shows the release of CATIA.

If you have not started a job yet, the tab {{ui cadrun_tab_job}} is empty. It fills when the first parts are built.

## Limits and common problems

- Do not open CATIA as administrator. Windows then does not let the app reach it.
- The app was tried with CATIA V5 R19. With another release, build a single part first and look at its result.
- CATIA does not answer for a while when it is starting. Check again when it has finished starting.
- During a job CATIA works in a temporary folder, because it does not accept every folder path. The files are copied to your folder when the job is finished.
- If you close the app, the tab {{ui cadrun_tab_job}} becomes empty. Your files stay in their folder.
