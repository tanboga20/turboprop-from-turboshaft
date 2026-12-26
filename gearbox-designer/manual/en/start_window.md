# The window, the menu and the help

This chapter explains the parts of the window and how the app helps you.

## The parts of the window

{{shot start_window_overview}}

- **At the top** is the title bar. It holds the menu button (1), the search (2), {{ui project_about_button}} (3) and the language list.
- **On the left** is the menu. It shows the {{value app.tools}} pages of the app in groups.
- **In the middle** is the open page. Below its name you can read what it does.
- **At the bottom** the status bar (5) says what the app is doing. The button at its right checks the CATIA connection.

## The menu

The order in the menu is the usual order of a design:

| Group | What do you do there? |
| --- | --- |
| {{ui group_design}} | You enter the engine and the mission, and the app designs the gearbox. The result is here. |
| {{ui group_calc}} | You calculate one part by itself: a gear pair, a shaft, a bolt. |
| {{ui group_advanced}} | You study the chosen design with more detailed methods. |
| {{ui group_cad}} | You prepare the parts and the assembly for CATIA. |
| {{ui group_production}} | You get the data for production, cost and maintenance. |
| {{ui group_reports}} | You save the report, the Excel file and the project. |
| {{ui group_help}} | You look up the meaning of words and symbols. |

When you click the name of a group, it opens or closes. The menu button (1) or the keys Ctrl+B make the menu narrow. This leaves more room for the page.

## Searching for a page

{{shot start_window_search}}

1. Open the search with its button or with the keys Ctrl+K.
2. Type the job you are looking for. The app searches the names, summaries and keywords of the pages.
3. Click a row. The arrow keys and Enter do the same.

The Esc key closes the search.

## The language

The app opens in Turkish. When you choose English in the language list, all pages change at once. Your inputs and results stay. Reports are written in the language chosen at that moment.

## The status bar and the mark of an old result

| What does it say? | Meaning |
| --- | --- |
| {{ui shell_status_ready}} | The app is idle. |
| {{ui shell_status_computing}} | A calculation is running. |
| {{ui shell_status_last}} | The last calculation is finished. The time it finished is given beside it. |
| {{ui shell_status_failed}} | The calculation did not finish. The message on the page gives the reason. |
| {{ui shell_status_printing}} | The app is making a PDF file from the report. |

When you change an input, the result on screen no longer belongs to your inputs. The app does not hide this: It shows the result in a faint colour and writes {{ui ui_stale_mark}} beside it. For the pages that show the result of the design, the mark also appears in the menu. It goes away when you calculate again.

## A calculation page

{{shot start_window_calc}}

All calculation pages have the same layout. When you have learned one, you can use the others too.

- The inputs are on the left. The unit of each input is beside it. Under an input with options you see a drawing of the option you chose.
- {{ui page_from_design}} (2) brings the values from the last design. You do not have to type the same number twice.
- {{ui page_compute}} (1) does the calculation.
- The main result (3) is at the top right of the page. If it is green, the checks are met. If it is red, at least one check is not met. If it is orange, the result could not be evaluated.
- {{ui page_reset}} returns every input to its default value.

Below the result there are four headings. The first is open, the others are closed. When you click a heading, it opens or closes:

- {{ui page_panel_howto}} gives the steps of the page.
- {{ui page_panel_sources}} gives the source of every value.
- {{ui page_panel_formulas}} shows the formulas that are used.
- {{ui page_panel_scope}} says what the calculation takes into account and what it leaves out.

## When you see a word you do not know

- **A word with a dotted line:** Click it. A box gives the meaning of the word. If a page calculates that value, the button in the box opens it.
- **The “?” beside an input:** Click it. The explanation of the input opens below. It closes when you click again.
- The button {{ui terms_button}} (4): It lists all abbreviations, symbols and terms of the page. The F1 key opens the same list.
- The page {{tool help.glossary}}: It shows the whole glossary. You can search for a word there.

## Warnings

If an input stops the calculation or a limit is exceeded, a message appears on the page. The message first says what is wrong, then why, then what you can do. When you click the message, the app marks the field it is about.

On the page {{tool design.engine}}, values that conflict appear in red. A conflict is two values that cannot both be true. When you click the name of an input in the text, you go to that field. The button {{ui ui_compute}} stays off until the conflict is gone, because the result would be wrong.

The list of the messages is in {{ref app_messages}}.

## Taking the result into a file

There are three buttons at the top right of the page. {{ui page_export_pdf}} writes the report of the page. {{ui page_export_excel}} and {{ui page_export_csv}} write the tables. When the file is written, you can open it or its folder from there.

The report of the whole design is in the group {{ui group_reports}}.

## If an unexpected error happens

1. Click {{ui project_about_button}}.
2. Write a ZIP file with the button {{ui project_about_report}}.

The file holds the record of the last error and the version data. Your user name is hidden in it. The file is not sent anywhere by itself, because the app only writes it to your computer.
