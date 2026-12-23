function [heads, data, text] = droppedRows(F, lang, most)
%DROPPEDROWS Why designs that looked better were not chosen, as the rows of a table.
%   [heads, data, text] = gbd.tools.design.droppedRows(F, lang, most) for the result F of
%   gbd.goal.search ([] for none): the headings and at most that many rows of its log, the one
%   that looked best first (arrangement with its tooth counts, its value on paper, the reason,
%   what came out, the limit), and the sentence above the table.

T = @(key) gbd.ui.str(key, lang);
heads = cellfun(T, {'goalpage_col_design', 'goalpage_col_bound', 'goalpage_col_cause', 'goalpage_col_value', ...
    'goalpage_col_limit'}, 'UniformOutput', false);
data = cell(0, 5);
if isempty(F)
    text = T('auditpage_dropped_none');
    return
end
X = F.log;
if isempty(X)
    text = T('goalpage_dropped_none');
    return
end
text = sprintf(T('goalpage_dropped_text'), gbd.ui.fmt(numel(X), lang));
units = struct('mass', 'kg', 'D_max', 'mm', 'L_max', 'mm', 'eta_min', '%', 'life_min', 'h', 'value', F.goal.unit, 'layout', '–');
for x = reshape(X(1:min(end, most)), 1, [])
    teeth = struct2cell(x.teeth);
    names = fieldnames(x.teeth);
    count = strjoin(cellfun(@(n, v) sprintf('%s %d', gbd.ui.symbolText(n), v), names(:).', teeth(:).', 'UniformOutput', false), ' · ');
    unit = '–';
    if isfield(units, x.cause)
        unit = units.(x.cause);
        why = T(['goalpage_cause_' x.cause]);
    else
        why = sprintf(T('goalpage_cause_other'), causeName(x.cause, lang));
    end
    data(end + 1, :) = {[x.arch ': ' count], gbd.ui.amountText(x.bound, F.goal.unit, lang), why, ...
        gbd.ui.amountText(x.value, unit, lang), gbd.ui.amountText(x.limit, unit, lang)}; %#ok<AGROW>
end
end

function s = causeName(cause, lang)
% The words of a check of the full check or of the sizing; the word itself for another one.
s = strrep(cause, '_', ' ');
k = gbd.audit.criteria();
at = strcmp({k.id}, cause);
if any(at)
    s = k(at).(['name_' lang]);
    return
end
D = gbd.ui.str(lang);
row = ['cause_' regexprep(cause, '^stage\d+_', '')];
if isfield(D, row)
    s = D.(row);
end
end
