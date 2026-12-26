function [states, reasons, verdict] = checkStates(checks, cause)
%CHECKSTATES The state of each check of a trace entry as a reader sees it.
%   [states, reasons, verdict] = gbd.trace.checkStates(checks)
%   [states, reasons, verdict] = gbd.trace.checkStates(checks, cause)
%
%   checks are the checks of one entry (gbd.trace.check). states is a 1xN cellstr:
%   'pass' or 'fail' as the check judged it, or 'not_evaluated' when its value or its
%   limit is infinite (gbd.ui.notEvaluated): such a check has nothing to compare and is
%   neither passed nor failed. reasons{j} is the {tr, en} reason of a check not
%   evaluated, {} for the others; one with a value and an infinite limit is a check whose
%   data is missing, and its reason names the data (gbd.trace.openReason). cause is 'unbounded' (default) or 'zero_load', as
%   gbd.ui.resultCause gives it for the run.
%   verdict is the state of the entry: 'none' without checks, 'fail' when any check
%   fails, 'pass' when the others pass (a check not evaluated is left out), and
%   'not_evaluated' when no check could be evaluated.
%   The report (gbd.report.entryHtml, gbd.report.writeHtml), the workbook
%   (gbd.report.writeWorkbook) and the Calculation trace page take the states from here,
%   so they read a check alike.

if nargin < 2
    cause = 'unbounded';
end
checks = reshape(checks, 1, []);
n = numel(checks);
states = cell(1, n);
reasons = cell(1, n);
for j = 1:n
    c = checks(j);
    reasons{j} = gbd.ui.notEvaluated([double(c.value), double(c.limit)], cause);
    if isinf(c.limit) && isfinite(c.value)
        reasons{j} = gbd.trace.openReason(c.quantity);
    end
    if ~isempty(reasons{j})
        states{j} = 'not_evaluated';
    elseif c.pass
        states{j} = 'pass';
    else
        states{j} = 'fail';
    end
end
if n == 0
    verdict = 'none';
elseif any(strcmp(states, 'fail'))
    verdict = 'fail';
elseif any(strcmp(states, 'pass'))
    verdict = 'pass';
else
    verdict = 'not_evaluated';
end
end
