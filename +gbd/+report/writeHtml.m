function file = writeHtml(res, folder, lang)
%WRITEHTML HTML report of a gbd.run result: the read-only calculation trace.
%   gbd.report.writeHtml(res, folder)
%   gbd.report.writeHtml(res, folder, lang)     lang 'tr' (default) or 'en'
%   file = gbd.report.writeHtml(...)            the index.html written
%
%   Writes folder/index.html (UTF-8) and one formula image per trace entry,
%   folder/img/NN_<id>.png (gbd.report.texImage; folders made when missing). An earlier
%   report in the folder is removed first, index.html and img/*.png only, so no image
%   of an earlier run stays next to the new page. The page gives the outcome of the run
%   with its summary (gbd.report.summaryText), the list of steps with their checks'
%   verdict and one section per trace entry, in trace order: the title, the formula
%   image, the note (symbol definitions and caveats), the inputs (quantity, value,
%   unit, source) and outputs (quantity, value, unit), the checks (value, condition,
%   limit, unit, pass or fail) and the reference of the method. A run that did not
%   pass (res.ok false) gets its message and the entries it reached; none when it
%   stopped before M1.
%
%   Titles and notes are the entry's title_tr/note_tr or title_en/note_en; the fixed
%   texts come from the texts table of gbd.report (html_*). References and sources are
%   citations and stay as written, except that the English page translates the Turkish
%   source prefixes and design labels of gbd.arch.m1.run (label_*, prefix_*).
%   Every inserted text is HTML-escaped. Numbers have a decimal point and six
%   significant digits (whole numbers in full; below 0.001 as a power of ten) and each
%   one stands next to its unit: the unit column of the entry's tables, or for a check
%   the unit of its quantity in those tables (unitOf).

if nargin < 3
    lang = 'tr';
end
lang = checkLang(lang);
T = texts(lang);
E = reshape(res.trace, 1, []);
file = fullfile(folder, 'index.html');
if ~isfolder(folder)
    mkdir(folder);
end
removeFiles(file, fullfile(folder, 'img', '*.png'));
if ~isempty(E) && ~isfolder(fullfile(folder, 'img'))
    mkdir(fullfile(folder, 'img'));
end

body = {header(res, T), summary(res, lang, T), contents(E, lang, T)};
for k = 1:numel(E)
    body{end + 1} = section(E(k), k, folder, lang, T); %#ok<AGROW>
end
body{end + 1} = sprintf('<footer>%s</footer>\n', esc(T.html_footer));
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' ...
    '<meta name="viewport" content="width=device-width, initial-scale=1">\n' ...
    '<title>%s</title>\n<style>\n%s</style>\n</head>\n<body>\n<main>\n'], ...
    lang, esc(T.html_title), css()), [body{:}], sprintf('</main>\n</body>\n</html>\n')];

fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:report:file', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s', html);
end

% ---------------------------------------------------------------- page parts

function s = header(res, T)
if res.ok
    status = sprintf('<p class="status pass">%s</p>', esc(T.html_status_ok));
else
    status = sprintf('<p class="status fail">%s</p>', esc(T.html_status_fail));
end
s = sprintf('<header>\n<p class="kicker">%s</p>\n<h1>%s</h1>\n%s\n</header>\n', ...
    esc(T.html_kicker), esc(T.html_title), status);
end

function s = summary(res, lang, T)
s = sprintf('<section class="card">\n<h2>%s</h2>\n<pre class="summary">%s</pre>\n</section>\n', ...
    esc(T.html_summary), esc(gbd.report.summaryText(res, lang)));
end

function s = contents(E, lang, T)
if isempty(E)
    s = sprintf('<section class="card">\n<p class="muted">%s</p>\n</section>\n', esc(T.html_no_trace));
    return
end
items = cell(1, numel(E));
for k = 1:numel(E)
    items{k} = sprintf('<li><a href="#%s">%s</a> <code>%s</code> %s</li>\n', esc(E(k).id), ...
        esc(E(k).(['title_' lang])), esc(E(k).id), verdict(E(k).checks, T));
end
s = sprintf('<nav class="card">\n<h2>%s</h2>\n<ol>\n%s</ol>\n</nav>\n', esc(T.html_steps), [items{:}]);
end

function s = section(e, k, folder, lang, T)
parts = {sprintf('<section class="card entry" id="%s">\n<h2><span class="step">%d</span> %s <code>%s</code></h2>\n', ...
    esc(e.id), k, esc(e.(['title_' lang])), esc(e.id))};
if ~isempty(strtrim(e.formula_tex))
    name = sprintf('%02d_%s.png', k, regexprep(e.id, '\W', '_'));
    png = gbd.report.texImage(e.formula_tex, fullfile(folder, 'img', name));
    info = imfinfo(png);
    parts{end + 1} = sprintf('<div class="formula"><img src="img/%s" width="%d" alt="%s"></div>\n', ...
        name, round(info.Width / 2), esc([T.html_formula ': ' e.(['title_' lang])]));
end
note = e.(['note_' lang]);
if ~isempty(strtrim(note))
    parts{end + 1} = sprintf('<p class="note"><span class="label">%s</span> %s</p>\n', esc(T.html_note), esc(note));
end
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_inputs), ioTable(e.inputs, true, lang, T));
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_outputs), ioTable(e.outputs, false, lang, T));
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_checks), checkTable(e, T));
parts{end + 1} = sprintf('<p class="ref"><span class="label">%s</span> %s</p>\n</section>\n', ...
    esc(T.html_reference), esc(e.reference));
s = [parts{:}];
end

function s = ioTable(t, withSource, lang, T)
head = sprintf('<th>%s</th><th class="num">%s</th><th>%s</th>', esc(T.html_quantity), ...
    esc(T.html_value), esc(T.html_unit));
if withSource
    head = [head sprintf('<th>%s</th>', esc(T.html_source))];
end
rows = cell(1, height(t));
for r = 1:height(t)
    [v, cls] = valueHtml(t.value{r});
    cells = sprintf('<td>%s</td><td class="%s">%s</td><td class="unit">%s</td>', ...
        esc(t.name{r}), cls, v, esc(t.unit{r}));
    if withSource
        cells = [cells sprintf('<td class="src">%s</td>', esc(sourceText(t.source{r}, lang)))]; %#ok<AGROW>
    end
    rows{r} = sprintf('<tr>%s</tr>\n', cells);
end
s = sprintf('<table>\n<thead><tr>%s</tr></thead>\n<tbody>\n%s</tbody>\n</table>\n', head, [rows{:}]);
end

function s = checkTable(e, T)
c = reshape(e.checks, 1, []);
if isempty(c)
    s = sprintf('<p class="muted">%s</p>\n', esc(T.html_no_checks));
    return
end
ops = struct('ge', '≥', 'le', '≤', 'eq', '=');
rows = cell(1, numel(c));
for j = 1:numel(c)
    op = ops.(opKey(c(j).op));
    if c(j).pass
        [cls, word] = deal('pass', T.html_pass);
    else
        [cls, word] = deal('fail', T.html_fail);
    end
    rows{j} = sprintf(['<tr class="%s"><td>%s</td><td class="num">%s</td><td class="op">%s</td>' ...
        '<td class="num">%s</td><td class="unit">%s</td><td><span class="badge %s">%s</span></td></tr>\n'], ...
        cls, esc(c(j).quantity), numHtml(c(j).value), op, numHtml(c(j).limit), ...
        esc(unitOf(e, c(j).quantity)), cls, esc(word));
end
s = sprintf(['<table>\n<thead><tr><th>%s</th><th class="num">%s</th><th>%s</th><th class="num">%s</th>' ...
    '<th>%s</th><th>%s</th></tr></thead>\n<tbody>\n%s</tbody>\n</table>\n'], esc(T.html_check), ...
    esc(T.html_value), esc(T.html_condition), esc(T.html_limit), esc(T.html_unit), ...
    esc(T.html_result), [rows{:}]);
end

function s = verdict(checks, T)
% Badge of an entry in the list of steps.
if isempty(checks)
    s = sprintf('<span class="badge none">%s</span>', esc(T.html_no_checks_short));
elseif all([checks.pass])
    s = sprintf('<span class="badge pass">%s</span>', esc(T.html_pass));
else
    s = sprintf('<span class="badge fail">%s</span>', esc(T.html_fail));
end
end

% ---------------------------------------------------------------- values

function [s, cls] = valueHtml(v)
% A table value as HTML: numbers (scalar, vector, matrix) or text.
if ischar(v) || isstring(v)
    s = esc(char(v));
    cls = 'txt';
    return
end
cls = 'num';
v = double(v);
if isempty(v)
    s = '[]';
elseif isscalar(v)
    s = numHtml(v);
else
    rows = cell(1, size(v, 1));
    for r = 1:size(v, 1)
        rows{r} = strjoin(arrayfun(@numHtml, v(r, :), 'UniformOutput', false), ' ');
    end
    s = ['[' strjoin(rows, '; ') ']'];
end
end

function s = numHtml(x)
% A number with a decimal point and six significant digits; whole numbers in full and
% a power of ten outside [0.001, 1e9).
if isnan(x)
    s = 'NaN';
elseif isinf(x) && x > 0
    s = 'Inf';
elseif isinf(x)
    s = '-Inf';
elseif x == round(x) && abs(x) < 1e15
    s = sprintf('%d', x);
elseif abs(x) >= 1e-3 && abs(x) < 1e9
    s = sprintf('%.*f', max(0, 5 - floor(log10(abs(x)))), x);
    s = regexprep(s, '(\.\d*?)0+$', '$1');
    s = regexprep(s, '\.$', '');
else
    t = regexp(sprintf('%.5e', x), '^(-?[\d.]+)e([+-])(\d+)$', 'tokens', 'once');
    mant = regexprep(regexprep(t{1}, '(\.\d*?)0+$', '$1'), '\.$', '');
    expo = str2double(t{3});
    if t{2} == '-'
        expo = -expo;
    end
    s = sprintf('%s×10<sup>%s</sup>', mant, strrep(sprintf('%d', expo), '-', '−'));
end
end

function key = opKey(op)
switch op
    case '>='
        key = 'ge';
    case '<='
        key = 'le';
    otherwise
        key = 'eq';
end
end

function s = sourceText(s, lang)
% A source as shown: the English page translates the design labels (whole texts) and
% the prefixes of gbd.arch.m1.run (at the start or after '; '); the rest of each
% citation stays as written.
s = char(s);
if ~strcmp(lang, 'en')
    return
end
tr = texts('tr');
en = texts('en');
ids = fieldnames(tr);
for id = reshape(ids(startsWith(ids, 'label_')), 1, [])
    if strcmp(s, tr.(id{1}))
        s = en.(id{1});
        return
    end
end
for id = reshape(ids(startsWith(ids, 'prefix_')), 1, [])
    s = regexprep(s, ['(^|;\s*)' regexptranslate('escape', tr.(id{1}))], ['$1' en.(id{1})]);
end
end

function removeFiles(varargin)
% Deletes the files that match the given names or patterns, if there are any.
for k = 1:numel(varargin)
    if ~isempty(dir(varargin{k}))
        delete(varargin{k});
    end
end
end

function s = esc(s)
% Text made safe for HTML.
s = char(s);
s = strrep(s, '&', '&amp;');
s = strrep(s, '<', '&lt;');
s = strrep(s, '>', '&gt;');
s = strrep(s, '"', '&quot;');
s = strrep(s, '''', '&#39;');
end

function s = css()
s = [ ...
    'body{margin:0;background:#f4f6f9;color:#1d2733;font:15px/1.5 "Segoe UI",Arial,sans-serif}' newline ...
    'main{max-width:1100px;margin:0 auto;padding:24px 20px 40px}' newline ...
    'header{margin-bottom:16px}' newline ...
    '.kicker{margin:0;color:#5b6675;font-size:13px;letter-spacing:.3px}' newline ...
    'h1{margin:2px 0 10px;font-size:26px}' newline ...
    '.status{display:inline-block;margin:0;padding:4px 12px;border-radius:14px;font-weight:600;font-size:14px}' newline ...
    '.status.pass{background:#e3f6ea;color:#16794a}.status.fail{background:#fdecea;color:#b42318}' newline ...
    '.card{background:#fff;border-radius:12px;box-shadow:0 1px 3px rgba(16, 24, 40, .10), ' ...
    '0 4px 14px rgba(16, 24, 40, .05);padding:18px 24px;margin:16px 0}' newline ...
    'h2{font-size:18px;margin:0 0 10px}h3{font-size:14px;margin:18px 0 6px;color:#3b4654;' ...
    'text-transform:uppercase;letter-spacing:.4px}' newline ...
    '.step{display:inline-block;min-width:26px;text-align:center;background:#1b3b63;color:#fff;border-radius:6px;' ...
    'margin-right:6px;font-size:14px;padding:1px 4px}' newline ...
    'code{font-family:Consolas,monospace;font-size:12px;color:#5b6675;background:#f1f3f6;padding:1px 5px;border-radius:4px}' newline ...
    'pre.summary{margin:0;font:13px/1.55 Consolas,monospace;white-space:pre-wrap}' newline ...
    'nav ol{margin:0;padding-left:22px}nav li{margin:3px 0}nav a{color:#1b3b63;text-decoration:none}' newline ...
    '.formula{overflow-x:auto;padding:12px 14px;margin:6px 0 4px;border:1px solid #eef0f3;border-radius:8px;background:#fff}' newline ...
    '.formula img{display:block;height:auto}' newline ...
    '.note{background:#f7f8fa;border-left:3px solid #c9d2de;padding:8px 12px;margin:10px 0;font-size:13.5px;color:#3b4654}' newline ...
    '.label{font-weight:600;color:#1d2733}' newline ...
    'table{border-collapse:collapse;font-size:13px}' newline ...
    'th{text-align:left;background:#f1f3f6;color:#3b4654;font-weight:600;padding:5px 10px}th.num{text-align:right}' newline ...
    'td{padding:4px 10px;border-bottom:1px solid #eef0f3;vertical-align:top}' newline ...
    'td.num{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}' newline ...
    'td.op{text-align:center}td.unit{white-space:nowrap;color:#3b4654}td.src{color:#5b6675}' newline ...
    '.badge{display:inline-block;font-size:11.5px;font-weight:600;padding:1px 9px;border-radius:10px}' newline ...
    '.badge.pass{background:#e3f6ea;color:#16794a}.badge.fail{background:#fdecea;color:#b42318}' newline ...
    '.badge.none{background:#eef0f3;color:#5b6675}' newline ...
    'tr.fail td{background:#fff6f5}' newline ...
    '.muted{color:#5b6675;margin:4px 0}' newline ...
    '.ref{margin:14px 0 0;font-size:13.5px;color:#3b4654}' newline ...
    'footer{color:#5b6675;font-size:12.5px;margin-top:20px}' newline];
end
