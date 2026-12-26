function [b, d] = checkRows(res, id)
%CHECKROWS Every check of a design: the step, the value, its limit and the state.
%   [b, d] = checkRows(res, id) from the trace of the gbd.run result res, as a table of a
%   report and as a data set of that id.

cause = gbd.ui.resultCause(res);
signs = {'>=', '≥'; '<=', '≤'; '==', '='; '<', '<'; '>', '>'};
C = cell(0, 6);
for e = reshape(res.trace, 1, [])
    states = gbd.trace.checkStates(e.checks, cause);
    for j = 1:numel(e.checks)
        c = e.checks(j);
        C(end + 1, :) = {{e.title_tr, e.title_en}, both(@(lang) gbd.report.quantityText(c.quantity, lang)), ...
            double(c.value), signs{strcmp(signs(:, 1), c.op), 2}, double(c.limit), ...
            both(@(lang) gbd.ui.stateWord(states{j}, lang))}; %#ok<AGROW>
    end
end
[b, d] = listed(id, say('checks_title'), say('checks_note'), {say('col_calc'), say('col_quantity'), say('col_value'), ...
    say('col_condition'), say('col_limit'), say('col_state')}, C);
b.title_tr = '';
b.title_en = '';
if ~isempty(C)
    b.W(1).type = 'group';
    widths = {[], 40, 16, 12, 14, 18};
    [b.W.width] = widths{:};
end
end
