function file = writeHtml(res, folder, lang)
%WRITEHTML HTML report of a gbd.run result: the read-only calculation trace.
%   gbd.report.writeHtml(res, folder)
%   gbd.report.writeHtml(res, folder, lang)     lang 'tr' (default) or 'en'
%   file = gbd.report.writeHtml(...)            the index.html written
%
%   Writes folder/index.html (UTF-8) and one formula image per trace entry,
%   folder/img/NN_<id>.png (gbd.report.texImage; folders made when missing). An earlier
%   report in the folder is removed first, its index.html and its own images
%   (img/NN_<id>.png: two digits, an underscore and a trace entry id) only, so no image
%   of an earlier run stays next to the new page and no other file is touched. The page
%   gives the outcome of the run (with a notice when the inputs leave the T700 study,
%   whose fixed load and layout assumptions are not scaled: gbd.lib.differsFromStudy,
%   note_study_fixed of the dictionary) with its summary (gbd.report.summaryText), the
%   inputs and constraints of the run (each parameter by input step, from
%   gbd.params.definitions, res.params and res.sources: its label and id, value, unit and
%   source; a derived value is marked computed, with its formula as text), the list of
%   steps with their checks' verdict and one section per trace entry, in trace order
%   (gbd.report.entryHtml, the rendering the app shows too): the title, the formula
%   image, the note (symbol definitions and caveats), the inputs (quantity, value, unit,
%   source) and outputs (quantity, value, unit), the checks (value, condition, limit,
%   unit, pass or fail) and the reference of the method. A run that did not pass
%   (res.ok false) gets its message and the entries it reached; none when it stopped
%   before M1.
%
%   Titles, notes and references are the entry's title_tr/note_tr/reference_tr or
%   title_en/note_en/reference_en; the fixed texts come from the dictionary
%   data/strings.csv (html_*). Sources are citations and stay as written, except that
%   the English page translates the Turkish source prefixes, design labels, notes and the
%   words of a parameter not given of gbd.arch.m1.run (label_*, prefix_*, srcnote_*,
%   src_not_given) and the words of the parameter sources (src_*: user, default, script;
%   a library value takes the English source of its row, source_en).
%   Every inserted text is HTML-escaped. The numbers of the tables have a decimal point
%   and six significant digits (whole numbers in full; below 0.001 as a power of ten; a
%   value not given as a dash), the summary a decimal point too, and each number stands
%   next to its unit. The notes and references are text of their language and write
%   their decimals in its format (Turkish 2,5 m), as does the message of a failed run,
%   quoted as the run wrote it.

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
removeEarlierReport(folder);
if ~isempty(E) && ~isfolder(fullfile(folder, 'img'))
    mkdir(fullfile(folder, 'img'));
end

body = {header(res, T), summary(res, lang, T), parameters(res, lang, T), contents(E, lang, T)};
for k = 1:numel(E)
    body{end + 1} = gbd.report.entryHtml(E(k), k, lang, formulaImage(E(k), k, folder)); %#ok<AGROW>
end
body{end + 1} = sprintf('<footer>%s</footer>\n', esc(T.html_footer));
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' ...
    '<meta name="viewport" content="width=device-width, initial-scale=1">\n' ...
    '<title>%s</title>\n<style>\n%s%s</style>\n</head>\n<body>\n<main>\n'], ...
    lang, esc(T.html_title), css(), gbd.report.entryHtml('css')), [body{:}], ...
    sprintf('</main>\n</body>\n</html>\n')];

fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:report:file', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s', html);
end

% ---------------------------------------------------------------- page parts

function s = header(res, T)
% The title, the outcome and, when the inputs leave the T700 study, the notice that its
% fixed load and layout assumptions are not scaled (gbd.lib.differsFromStudy).
if res.ok
    status = sprintf('<p class="status pass">%s</p>', esc(T.html_status_ok));
else
    status = sprintf('<p class="status fail">%s</p>', esc(T.html_status_fail));
end
if ~isempty(res.trace) && gbd.lib.differsFromStudy(res.params)
    status = sprintf('%s\n<p class="notice">%s</p>', status, esc(T.note_study_fixed));
end
s = sprintf('<header>\n<p class="kicker">%s</p>\n<h1>%s</h1>\n%s\n</header>\n', ...
    esc(T.html_kicker), esc(T.html_title), status);
end

function s = summary(res, lang, T)
s = sprintf('<section class="card">\n<h2>%s</h2>\n<pre class="summary">%s</pre>\n</section>\n', ...
    esc(T.html_summary), esc(gbd.report.summaryText(res, lang, 'point')));
end

function s = parameters(res, lang, T)
% The inputs and constraints of the run, by input step: per parameter its label and id,
% value, unit and source in the language of the page (sourceText); a derived value is
% marked computed, with its formula as text (numbers with a decimal point, as in every
% table of the page); a blank source reads "not entered". Nothing when the values of the
% run are not known (res.params empty).
P = res.params;
s = '';
if ~isstruct(P) || isempty(fieldnames(P))
    return
end
src = struct();
if isfield(res, 'sources') && isstruct(res.sources)
    src = res.sources;
end
defs = gbd.params.definitions();
head = sprintf('<thead><tr><th>%s</th><th class="num">%s</th><th>%s</th><th>%s</th></tr></thead>', ...
    esc(T.html_parameter), esc(T.html_value), esc(T.html_unit), esc(T.html_source));
parts = {sprintf('<section class="card" id="inputs">\n<h2>%s</h2>\n', esc(T.html_params))};
for k = 1:3
    D = defs([defs.step] == k & isfield(P, {defs.id}));
    rows = cell(1, numel(D));
    for j = 1:numel(D)
        d = D(j);
        v = P.(d.id);
        if isempty(v)
            [value, cls] = deal('—', 'num');                % an input not filled
        else
            [value, cls] = valueHtml(v, @pointText);
        end
        if strcmp(d.kind, 'derived')
            from = [T.src_computed ': ' gbd.ui.texText(d.formula_tex, 'en')];
        elseif isfield(src, d.id) && ~isempty(src.(d.id))
            from = sourceText(src.(d.id), lang);
        else
            from = T.src_none;
        end
        rows{j} = sprintf(['<tr><td>%s</td><td class="%s">%s</td><td class="unit">%s</td>' ...
            '<td class="src">%s</td></tr>\n'], esc(sprintf('%s (%s)', d.(['label_' lang]), d.id)), ...
            cls, value, esc(d.unit), esc(from));
    end
    parts{end + 1} = sprintf('<h3>%s</h3>\n<table>\n%s\n<tbody>\n%s</tbody>\n</table>\n', ...
        esc(T.(sprintf('ui_step%d', k))), head, [rows{:}]); %#ok<AGROW>
end
parts{end + 1} = sprintf('</section>\n');
s = [parts{:}];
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

function img = formulaImage(e, k, folder)
% The formula image of entry k, folder/img/NN_<id>.png, shown at half its pixel width
% (texImage draws at twice the screen resolution); [] for an entry without a formula.
img = [];
if isempty(strtrim(e.formula_tex))
    return
end
name = sprintf('%02d_%s.png', k, regexprep(e.id, '\W', '_'));
png = gbd.report.texImage(e.formula_tex, fullfile(folder, 'img', name));
info = imfinfo(png);
img = struct('src', ['img/' name], 'width', round(info.Width / 2));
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

function removeEarlierReport(folder)
% Deletes the index.html of an earlier report in folder and its own formula images,
% img/NN_<id>.png (formulaImage: two digits, an underscore and an entry id written in
% lower-case letters, digits and underscores); any other file stays.
if isfile(fullfile(folder, 'index.html'))
    delete(fullfile(folder, 'index.html'));
end
for f = reshape(dir(fullfile(folder, 'img', '*.png')), 1, [])
    if ~f.isdir && ~isempty(regexp(f.name, '^\d{2}_[a-z][a-z0-9_]*\.png$', 'once'))
        delete(fullfile(f.folder, f.name));
    end
end
end

function s = css()
% Rules of the page; gbd.report.entryHtml('css') adds those of the sections.
s = [ ...
    'body{margin:0;background:#f4f6f9;color:#1d2733;font:15px/1.5 "Segoe UI",Arial,sans-serif}' newline ...
    'main{max-width:1100px;margin:0 auto;padding:24px 20px 40px}' newline ...
    'header{margin-bottom:16px}' newline ...
    '.kicker{margin:0;color:#5b6675;font-size:13px;letter-spacing:.3px}' newline ...
    'h1{margin:2px 0 10px;font-size:26px}' newline ...
    '.status{display:inline-block;margin:0;padding:4px 12px;border-radius:14px;font-weight:600;font-size:14px}' newline ...
    '.status.pass{background:#e3f6ea;color:#16794a}.status.fail{background:#fdecea;color:#b42318}' newline ...
    '.notice{margin:12px 0 0;padding:10px 14px;border-radius:10px;background:#fff4dd;color:#7a5200;' ...
    'font-size:13.5px}' newline ...
    'pre.summary{margin:0;font:13px/1.55 Consolas,monospace;white-space:pre-wrap}' newline ...
    'nav ol{margin:0;padding-left:22px}nav li{margin:3px 0}nav a{color:#1b3b63;text-decoration:none}' newline ...
    '.badge.none{background:#eef0f3;color:#5b6675}' newline ...
    'footer{color:#5b6675;font-size:12.5px;margin-top:20px}' newline];
end
