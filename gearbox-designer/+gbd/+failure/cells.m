function C = cells(F, lang, form)
%CELLS The failures as a table of texts, for the workbook and the report of a design.
%   C = gbd.failure.cells(F, lang) for F of gbd.failure.analysis is a cell of texts: the headings, then a
%   row for every failure of every part, an answer in each column. The last column holds what the full
%   check found.
%   C = gbd.failure.cells(F, lang, 'short') has five columns for a printed page: the part, the failure,
%   what follows, how it is noticed and how the design prevents it.

if nargin < 3
    form = 'full';
end
t = @(key) gbd.ui.str(['failure_' key], lang);
n = numel(F.modes);
C = cell(n, 11);
for k = 1:n
    m = F.modes(k);
    alone = t('alone_yes');
    if ~m.alone
        alone = m.(['also_' lang]);
    end
    C(k, :) = {m.(['part_' lang]), m.(['name_' lang]), m.(['how_' lang]), m.(['then_' lang]), m.(['notice_' lang]), ...
        m.usual.(['name_' lang]), m.worst.(['name_' lang]), m.worst.(['level_' lang]), alone, m.(['prevent_' lang]), ...
        checks(m.checks, lang)};
end
heads = {'part', 'mode', 'how', 'then', 'notice', 'usual', 'worst', 'class', 'alone', 'prevent', 'checks'};
if strcmp(form, 'short')
    worst = arrayfun(@(k) sprintf('%s: %s (%s). %s', t('col_worst'), C{k, 7}, C{k, 8}, C{k, 9}), (1:n).', 'UniformOutput', false);
    C = [C(:, 1), strcat(C(:, 2), {'. '}, C(:, 3)), strcat(C(:, 4), {newline}, worst), C(:, 5), strcat(C(:, 10), {newline}, C(:, 11))];
    heads = {'part', 'mode', 'then', 'notice', 'prevent'};
end
C = [cellfun(@(h) t(['col_' h]), heads, 'UniformOutput', false); C];
end

function s = checks(c, lang)
if isempty(c)
    s = gbd.ui.str('failure_no_check', lang);
    return
end
t = cell(1, numel(c));
for k = 1:numel(c)
    [state, text] = gbd.failure.checkText(c(k), lang);
    t{k} = sprintf('%s: %s. %s', c(k).(['name_' lang]), state, text);
end
s = strjoin(t, newline);
end
