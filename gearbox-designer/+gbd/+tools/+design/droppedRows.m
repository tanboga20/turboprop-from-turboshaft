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
units = struct('mass', 'kg', 'D_max', 'mm', 'L_max', 'mm', 'eta_min', '%', 'life_min', 'h', 'value', F.goal.unit, 'layout', '–', ...
    'case_depth', 'mm', 'planet_life', 'h', 'gap', 'mm', 'L10', 'h', 'pressure', 'MPa', 'temperature', '°C', 'dry_min', 'min');
D = gbd.ui.str(lang);
for x = reshape(X(1:min(end, most)), 1, [])
    [cause, unit, in] = deal(x.cause, '–', regexp(x.cause, '^stage(\d*)_(\w+)$', 'tokens', 'once'));
    if ~isempty(in)                         % a check of one planetary stage
        cause = in{2};
    end
    if isfield(units, cause)
        unit = units.(cause);
    end
    if isfield(D, ['goalpage_cause_' cause])
        why = D.(['goalpage_cause_' cause]);
    else
        why = sprintf(T('goalpage_cause_other'), causeName(x.cause, lang));
    end
    if ~isempty(in) && ~isempty(in{1})
        why = sprintf('%s (%s)', why, gbd.arch.entries.stageName(in{1}, lang, 'loc'));
    end
    data(end + 1, :) = {[x.arch ': ' teethText(x.teeth)], gbd.ui.amountText(x.bound, F.goal.unit, lang), why, ...
        gbd.ui.amountText(x.value, unit, lang), gbd.ui.amountText(x.limit, unit, lang)}; %#ok<AGROW>
end
end

function s = teethText(teeth)
% The tooth counts z and the number of planets N in one line, without the other fields of the set;
% of an arrangement with planetary stages one after the other, stage by stage.
z = struct2cell(teeth);
if all(cellfun(@isstruct, z))
    s = strjoin(cellfun(@teethText, z(:).', 'UniformOutput', false), ' | ');
    return
end
names = fieldnames(teeth);
at = ~cellfun(@isempty, regexp(names, '^z_?\w$'));
s = sprintf('%s = %s', strjoin(names(at), '/'), strjoin(compose('%d', vertcat(z{at})), '/'));
if isfield(teeth, 'N')
    s = sprintf('%s · N = %d', s, teeth.N);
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
