# Reading the calculation trace

The calculation trace shows where the result comes from. Every number of the selected design can be found in the {{tool design.trace}} tool with its formula, its inputs and its source. The same trace is in the report that the {{tool reports.report}} tool writes. The trace is read-only: to change a value, go back to the {{tool design.engine}} tool.

{{shot method_trace_page}}

## The list of steps

The steps of the run stand on the left in their order. The mark in front of each step sums up its checks:

| Mark | Meaning |
| --- | --- |
| ✓ | Every check of the step passed. |
| ✗ | At least one check failed. The step is written in red. |
| · | This step has no checks. |

If the run did not reach a design, the page opens at the first step that failed. Look there for what is missing.

## The parts of a step

The chosen step is shown on the right. At the top is the formula itself, and under it the explanation:

| Part | What it tells |
| --- | --- |
| {{ui html_guide_purpose}} | What the step finds and why it is needed |
| {{ui html_guide_method}} | The relations used, the meaning of the symbols and the source |
| {{ui html_guide_design}} | The same relations with the numbers of this design |
| {{ui html_guide_meaning}} | The margin of each check, which one governs and what would change it |
| {{ui html_guide_next}} | The later steps that use the result of this one |
| {{ui html_guide_assumptions}} | The assumptions the step rests on |

If you have little time, read only two parts: {{ui html_guide_meaning}} and {{ui html_guide_assumptions}}.

Under the explanation are three tables: {{ui html_inputs}}, {{ui html_outputs}} and {{ui html_checks}}. At the very bottom is the source of the method.

## The source of a value

The column {{ui html_source}} of the table of inputs says where each number comes from:

| How the source begins | Meaning |
| --- | --- |
| {{ui prefix_parameter}} | An input you entered or left at its default |
| {{ui prefix_trace}} | The result of an earlier step |
| {{ui prefix_app}} | A value that comes from no document but was chosen by the app; the reason stands beside it |
| {{ui prefix_earlier}} | A value assumed in the earlier T700 study |
| the name of a document | The table, equation or page of that document |

If you doubt a result, look at this column first. A value marked as an assumption is the first one you would want to replace with your own knowledge.

## What a margin means

The table of checks compares a value with its limit. The margin is how many per cent the value is away from the limit. In the first stage of the T700 study the contact safety is {{value study.stage1.S_H}} and the least value asked for {{value study.stage1.S_H,min}}, so the margin is small. In this stage it is the check nearest to its limit.

Be careful when you compare margins with each other. A margin of 50 per cent in the life of a bearing is only about 13 per cent in the load, because the life changes with the load to the power of 10/3.

## The numbers

The numbers in the tables are rounded to six significant digits, but the calculation does not round. If you calculate by hand with the numbers of a table, you may see small differences in the last digit.
