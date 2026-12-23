# Reading the calculation steps

The page {{tool design.trace}} shows where the result comes from. Here you find every number of the chosen design with its formula, its inputs and its source. The same steps are also in the report that the page {{tool reports.report}} writes.

You cannot change a value on this page. To change an input, go back to the page {{tool design.engine}}.

{{shot method_trace_page}}

## The list of the steps

The steps of the calculation stand on the left in their order. The mark in front of each step sums up its checks:

| Mark | Meaning |
| --- | --- |
| ✓ | All checks passed. |
| ✗ | At least one check failed. |
| – | A check was not evaluated. |
| · | This step has no checks. |

If the calculation found no design, the page opens at the first step that did not pass. Look there to see what is missing.

## The parts of a step

The step you chose is shown on the right. The formula is at the top, its explanation below:

| Part | What does it tell you? |
| --- | --- |
| {{ui html_guide_purpose}} | It explains what the step finds and why this is needed. |
| {{ui html_guide_method}} | It gives the formulas used, the meaning of the symbols and their source. |
| {{ui html_guide_design}} | It writes the same formulas with the numbers of this design. |
| {{ui html_guide_meaning}} | It gives the margin of every check and names the one closest to its limit. It also explains what would change this margin. |
| {{ui html_guide_next}} | It lists the steps that use the result of this step. |
| {{ui html_guide_assumptions}} | It lists the assumptions the step rests on. |

If you have little time, two parts are enough: {{ui html_guide_meaning}} and {{ui html_guide_assumptions}}.

Below the explanation there are three tables: {{ui html_inputs}}, {{ui html_outputs}} and {{ui html_checks}}. The source of the method is at the bottom.

## Where does a value come from?

The column {{ui html_source}} in the table of inputs tells you where each number comes from:

| How the source begins | Meaning |
| --- | --- |
| {{ui prefix_parameter}} | It is an input that you entered or left at its default. |
| {{ui prefix_trace}} | It is the result of an earlier step. |
| {{ui prefix_app}} | It is a value chosen by the app and does not come from a document. The reason stands beside it. |
| {{ui prefix_earlier}} | It is an assumption taken from a gearbox designed earlier for the T700. |
| the name of a document | It was taken from a table, an equation or a page of that document. |

If a result seems wrong to you, look at this column first. If you know a better value than one marked as an assumption, change that one first.

## What does the margin mean?

The table of checks compares every value with its limit. The margin tells you by how many per cent the value is away from its limit. In the first stage of the T700 example the pitting safety factor is {{value study.stage1.S_H}}. The smallest value required is {{value study.stage1.S_H,min}}, so the margin is small. In this stage it is the check closest to its limit.

Be careful when you compare margins with each other. A margin of 50 per cent in the life of a bearing means a margin of only about 13 per cent in its load. The reason is that the life changes with the load to the power of 10/3.

## The numbers

The tables round the numbers to six significant digits. The calculation itself does not round. If you calculate by hand with the numbers of a table, you may see small differences in the last digit.
