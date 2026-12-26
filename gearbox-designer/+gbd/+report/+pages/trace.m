function [B, D] = trace(res)
%TRACE The report and the data of the calculation steps of a design.
%   [B, D] = gbd.report.pages.trace(res) for a gbd.run result res: every step with its guide
%   (gbd.trace.guide, its texts as they are written), its formula, what goes in, what comes
%   out and its source; the checks of all of them; as a document and as data sets.

E = reshape(res.trace, 1, []);
ids = {E.id};
bad = nnz(arrayfun(@(e) ~isempty(e.checks) && ~all([e.checks.pass]), E));
lead = say('trace_lead_good', numel(E));
state = 'pass';
if bad > 0
    [lead, state] = deal(say('trace_lead_finding', numel(E), bad), 'finding');
end
B = start('design.trace', lead, state, {say('trace_purpose_1'), say('trace_purpose_2')});
D = repmat(gbd.report.dataset('x', {'', ''}, {'', ''}, table()), 1, 0);
if ~isempty(fieldnames(res.params))
    [b, D, rest] = inputRows(res.params, res.sources, 'trace_inputs', true);
    B = gbd.report.doc.add(B, 'inputs', b);
    B = gbd.report.doc.add(B, 'appendix', rest);
end
C = cell(0, 6);
for k = 1:numel(E)
    B = gbd.report.doc.add(B, 'method', stepBlocks(E(k), k, ids));
    for side = {'inputs', 'outputs'}
        T = E(k).(side{1});
        for i = 1:height(T)
            v = T.value{i};
            [number, text] = deal([], {'', ''});
            if (isnumeric(v) || islogical(v)) && isscalar(v)
                number = double(v);
            elseif isnumeric(v) || islogical(v)
                text = both(@(lang) gbd.ui.fmt(double(v(:).'), lang, 'Significant', 10));
            else
                text = {char(v), char(v)};
            end
            C(end + 1, :) = {{E(k).title_tr, E(k).title_en}, say(['col_' side{1}]), nameOf(T.name{i}), ...
                number, text, T.unit{i}}; %#ok<AGROW>
        end
    end
end
[~, d] = listed('trace_values', say('values_title'), say('values_note'), {say('col_calc'), say('col_side'), ...
    say('col_quantity'), say('col_value'), say('col_text'), say('col_unit')}, C);
D(end + 1) = d;
B = gbd.report.doc.add(B, 'results', paragraph('trace_results'));
[b, d] = checkRows(res, 'trace_checks');
D(end + 1) = d;
B = gbd.report.doc.add(B, 'checks', {paragraph('checks_text'), b});
B = gbd.report.doc.add(B, 'limits', paragraph('trace_limits'));
B = gbd.report.doc.add(B, 'sources', referenceList(E));
end
