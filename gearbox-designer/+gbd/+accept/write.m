function F = write(folder, M, lang)
%WRITE The summary of a library run as an Excel workbook and a web page.
%   F = gbd.accept.write(folder, M, lang) writes M (gbd.accept.run) in lang, 'tr' or 'en',
%   to folder (made when missing) and returns the paths F.xlsx and F.html:
%     ozet.xlsx   the sheets Özet / Summary (one row per design, one column per step, the
%                 word of the state in each cell) and Ayrıntılar / Details (one row per step
%                 and per entry of a step with its reason), the tables of gbd.accept.table
%     ozet.html   for a reader who has not seen the app: what was done, what the words mean,
%                 the steps against the designs, then per design its mass, every step that is
%                 not done with its reason and its entries, and the steps the app does not
%                 have yet
%   Files of these names are replaced. The page needs no other file.
%   Errors: gbd:ui:lang for another language, gbd:io:write when folder takes no file.

if ~isfolder(folder)
    mkdir(folder);
end
[T, D] = gbd.accept.table(M, lang);
sheets = {gbd.ui.str('accept_sheet_overview', lang), gbd.ui.str('accept_sheet_details', lang)};
F = struct('xlsx', fullfile(char(folder), 'ozet.xlsx'), 'html', fullfile(char(folder), 'ozet.html'));
gbd.io.writeAtomic(F.xlsx, @(tmp) writeBook(tmp, sheets, {cellsOf(T), cellsOf(D)}));
gbd.io.writeAtomic(F.html, page(M, lang));
end

function writeBook(file, sheets, cells)
for k = 1:numel(sheets)
    writecell(cells{k}, file, 'Sheet', sheets{k}, 'UseExcel', false);
end
end

function C = cellsOf(T)
% A table with its headings in the first row; an unknown number is an empty cell.
C = [T.Properties.VariableDescriptions; table2cell(T)];
for k = 1:numel(C)
    if isstring(C{k})
        C{k} = char(C{k});
    elseif isnumeric(C{k}) && isnan(C{k})
        C{k} = [];
    end
end
end

% ---------------------------------------------------------------- the page

function h = page(M, lang)
t = @(key) gbd.ui.esc(gbd.ui.str(['accept_' key], lang));
S = M.steps;
R = M.rows;
p = {'<!DOCTYPE html>', sprintf('<html lang="%s">', lang), '<head>', '<meta charset="utf-8">', ...
    sprintf('<title>%s</title>', t('title')), ['<style>' style() '</style>'], '</head>', '<body>', ...
    sprintf('<h1>%s</h1>', t('title')), sprintf('<p>%s</p>', t('lead')), ...
    sprintf('<p class="muted">%s</p>', gbd.ui.esc(sprintf(gbd.ui.str('accept_when', lang), M.started, ...
    gbd.ui.fmt(M.seconds / 60, lang, 'Decimals', 1))))};
if M.cancelled
    p{end + 1} = sprintf('<p><strong>%s</strong></p>', t('was_cancelled'));
end
p = [p, {sprintf('<h2>%s</h2>', t('h_words')), '<table>', sprintf('<tr><th>%s</th><th>%s</th><th></th></tr>', ...
    t('col_state'), t('col_count'))}];
states = cell(1, 0);
for r = R
    states = [states, {r.results.state}]; %#ok<AGROW>
end
for s = gbd.accept.states()
    p{end + 1} = sprintf('<tr><td class="%s">%s</td><td class="n">%d</td><td>%s</td></tr>', s{1}, ...
        t(['state_' s{1}]), nnz(strcmp(states, s{1})), t(['mean_' s{1}])); %#ok<AGROW>
end
p{end + 1} = '</table>';

% the steps against the designs; a step the app does not have is in the last list
absent = false(1, numel(S));
for k = 1:numel(S)
    absent(k) = ~isempty(R) && all(arrayfun(@(r) strcmp(r.results(k).cause, 'absent'), R));
end
heads = arrayfun(@(r) sprintf('<th>%s<br>%s</th>', gbd.ui.esc(r.(['name_' lang])), ...
    gbd.ui.esc(codeOf(r))), R, 'UniformOutput', false);
p = [p, {sprintf('<h2>%s</h2>', t('h_table')), '<table>', ...
    sprintf('<tr><th>%s</th>%s</tr>', t('col_step'), strjoin(heads, ''))}];
for k = find(~absent)
    cells = cell(1, numel(R));
    for j = 1:numel(R)
        x = R(j).results(k);
        cells{j} = sprintf('<td class="%s">%s</td>', x.state, t(['state_' x.state]));
        if ~strcmp(x.state, 'ok')
            cells{j} = sprintf('<td class="%s"><a href="#r%d-%d">%s</a></td>', x.state, j, k, t(['state_' x.state]));
        end
    end
    p{end + 1} = sprintf('<tr><th class="step">%s</th>%s</tr>', gbd.ui.esc(S(k).(['title_' lang])), ...
        strjoin(cells, '')); %#ok<AGROW>
end
p{end + 1} = '</table>';

% every step that is not done, design by design
p{end + 1} = sprintf('<h2>%s</h2>', t('h_attention'));
for j = 1:numel(R)
    p{end + 1} = sprintf('<h3>%s, %s</h3>', gbd.ui.esc(R(j).(['name_' lang])), gbd.ui.esc(codeOf(R(j)))); %#ok<AGROW>
    p{end + 1} = sprintf('<p>%s</p>', results(R(j).results, S, lang)); %#ok<AGROW>
    rows = {};
    for k = find(~absent)
        x = R(j).results(k);
        if ~strcmp(x.state, 'ok')
            rows{end + 1} = sprintf('<tr id="r%d-%d"><td>%s</td><td class="%s">%s</td><td>%s%s</td></tr>', j, k, ...
                gbd.ui.esc(S(k).(['title_' lang])), x.state, t(['state_' x.state]), ...
                gbd.ui.esc(x.(['reason_' lang])), entries(x, lang)); %#ok<AGROW>
        end
    end
    if isempty(rows)
        p{end + 1} = sprintf('<p>%s</p>', t('all_fine')); %#ok<AGROW>
    else
        p = [p, {'<table>', sprintf('<tr><th>%s</th><th>%s</th><th>%s</th></tr>', t('col_step'), ...
            t('col_state'), t('col_reason'))}, rows, {'</table>'}]; %#ok<AGROW>
    end
end
if any(absent)
    p = [p, {sprintf('<h2>%s</h2>', t('h_absent')), '<ul>'}, ...
        arrayfun(@(s) sprintf('<li>%s</li>', gbd.ui.esc(s.(['title_' lang]))), S(absent), 'UniformOutput', false), ...
        {'</ul>'}];
end
h = [strjoin([p, {'</body>', '</html>'}], newline) newline];
end

function h = results(X, S, lang)
% What the steps that are done say of the design, as its mass, one line each.
lines = {};
for k = 1:numel(X)
    why = X(k).(['reason_' lang]);
    if strcmp(X(k).state, 'ok') && ~isempty(why) && (isempty(X(k).items) || strcmp(X(k).step, 'design'))
        lines{end + 1} = gbd.ui.esc([S(k).(['title_' lang]) ': ' why]); %#ok<AGROW>
    end
end
h = strjoin(lines, '<br>');
end

function h = entries(x, lang)
% The entries of a step that need attention, folded away when there is more than one.
h = '';
i = x.items(~ismember({x.items.state}, {'ok', 'skipped'}));
if numel(i) < 2
    return
end
rows = cell(1, numel(i));
for k = 1:numel(i)
    rows{k} = sprintf('<li><strong>%s</strong> (%s) %s</li>', gbd.ui.esc(i(k).(['label_' lang])), ...
        gbd.ui.esc(gbd.ui.str(['accept_state_' i(k).state], lang)), gbd.ui.esc(i(k).(['reason_' lang])));
end
h = sprintf('<details><summary>%s: %d</summary><ul>%s</ul></details>', ...
    gbd.ui.esc(gbd.ui.str('accept_sheet_details', lang)), numel(i), strjoin(rows, ''));
end

function c = codeOf(r)
c = '–';
if ~isempty(r.arch)
    c = r.arch;
end
end

function s = style()
s = ['body{font:15px/1.5 "Segoe UI",Arial,sans-serif;max-width:1200px;margin:2em auto;padding:0 1em;color:#222}' ...
    'table{border-collapse:collapse;margin:1em 0}th,td{border:1px solid #ccc;padding:.35em .6em;text-align:left;' ...
    'vertical-align:top}td,li{white-space:pre-line}th{background:#f3f4f6}th.step{font-weight:normal}' ...
    '.muted{color:#666}.n{text-align:right}' ...
    'td a{color:inherit}.error{background:#f8d0cd}.finding{background:#fde9c4}.not_evaluated{background:#e6e0f3}' ...
    '.ok{background:#d9efd9}.skipped{background:#eee;color:#555}summary{cursor:pointer}'];
end
