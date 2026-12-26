# {{tool reports.excel}}

## What it does

This page gathers the results of the design and of the calculation pages in one Excel file.

## When to use it

Use it after a calculation, to study the results in a sheet or to pass them on.

## Inputs

| Field or button | What it does |
| --- | --- |
| {{ui ui_out_folder}} | Shows the folder the outputs are written to. |
| {{ui ui_out_choose}} | Lets you choose the folder. |
| {{ui export_wb_write}} | Writes the workbook to the folder. |

## Step by step

1. Press {{ui ui_out_choose}} and choose a folder.
2. Press {{ui export_wb_write}}. The path of the file written appears below.

## Reading the result

The file holds the sheets of the design and one sheet for each calculation that has a result.

## Example

Compute on the {{tool calc.bolt}} page, then write the workbook. It has a sheet with the name of that calculation.

## Limits and common problems

The file cannot be written while it is open in Excel. Close it first.
