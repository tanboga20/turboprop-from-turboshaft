# Taking reports and keeping your work

A design is only useful when somebody else can check it. In this stage you turn your results into documents. You also save your project, so that you can go on from the same place a month later.

## Which pages?

| Page | What does it write? | Who is it for? |
| --- | --- | --- |
| {{tool reports.project}} | The project file that keeps your inputs | You and those who work with you |
| {{tool reports.report}} | The calculation steps and figures (HTML, PDF) | Those who read and judge the design |
| {{tool reports.excel}} | The tables of the results, in one Excel file | Those who work with the numbers |
| {{tool reports.script}} | A script that repeats the design in MATLAB | Those who repeat the calculation |
| {{tool reports.package}} | All outputs, in one folder | Your teacher, and the workshop after an engineer has checked it |

You do not have to come to this group for the result of a single page. The button {{ui page_export_pdf}} at the top right of a page with a result writes the report of that page.

## In which order?

### 1. Save the project from the start

Save the project after the first calculation, and again after every important decision. The project file keeps your inputs and their sources. It does not keep the results. When you open the file, the app calculates the design again.

{{shot flow_reports_project}}

### 2. See that the result is up to date

Before you write the report, make sure that the result does not carry the mark {{ui ui_stale_mark}}. The app writes no file from an old result, because the inputs and the results in the report would not match. In that case calculate the design again.

### 3. Take the report and read it

Read the report yourself before you give it to anybody. Ask these three questions:

- Are the inputs my inputs, and are their sources given?
- Is there a check that failed or could not be evaluated? If so, can I explain why?
- Does the result look like the gearbox of an engine I know?

### 4. Take the tables

The Excel file gives every number with its unit. You use it for your own diagram or comparison. A number you change in the file does not go back to the app.

### 5. Create the package last

The production package takes the last state of all pages. So finish your work on the other pages first. When the package is ready, the app reads the files again and checks them.

## The decisions you make

| Decision | How should you think about it? |
| --- | --- |
| Which document? | Somebody who questions your calculation wants the report. Somebody who works with numbers wants Excel. The workshop that will make the part wants the production package, but an engineer has to check the drawings first. |
| Which language? | Reports are written in the language the app shows at that moment. Choose the language of your reader in the language list before you write them. |
| Which folder? | Open a separate folder for every design. This keeps old and new files apart. |

## Before you finish

- Open the page {{tool design.audit}}. Tell the reader of the report which conditions fail and which could not be judged.
- Save the project file in its last state.
- See the same mass and the same ratio in the report and in the Excel file. If they differ, one of them is left from an old calculation.
- Add a note to a document you give to others. This is a preliminary design. Airworthiness needs detailed analysis, tests and approval.

## If the design changes

Change the input, calculate again and write the documents again. The page {{tool design.compare}} explains what changed between two calculations and why. On the page {{tool design.history}} you find your earlier calculations.
