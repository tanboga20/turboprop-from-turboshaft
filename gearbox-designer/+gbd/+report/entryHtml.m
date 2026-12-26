function html = entryHtml(e, k, lang, img, numbers, varargin)
%ENTRYHTML One calculation trace entry as an HTML section, for the report and the app.
%   html = gbd.report.entryHtml(e, k, lang, img)
%   html = gbd.report.entryHtml(e, k, lang, img, numbers)
%   html = gbd.report.entryHtml(e, k, lang, img, numbers, 'IdPrefix', prefix)
%   html = gbd.report.entryHtml(..., 'Steps', ids)
%   html = gbd.report.entryHtml(..., 'OtherSteps', ids)
%   html = gbd.report.entryHtml(..., 'Cause', cause)
%   css = gbd.report.entryHtml('css')
%
%   e is a trace entry (gbd.trace.Recorder) and k its step number. The section's id is
%   the id of the entry, after prefix when one is given (default ''): the report gives
%   the entries of a candidate it does not show the prefix 'cand-<code>-', as the
%   candidates of a run hold the same entry ids. It carries its language (lang), by which
%   a browser writes the capitals of its headings (GİRDİLER) in a page of any kind: the
%   report, the page of a step in the app, the steps of the accessory gearbox. It holds the
%   title, the sketch of a step that has one (gbd.report.stepSketch), the formula image,
%   the guide of the step (gbd.trace.guide: its six parts,
%   each under its heading, html_guide_* of the dictionary; an entry with the empty
%   guide has none), the note (symbol definitions and caveats), the inputs
%   (quantity, value, unit, source) and outputs (quantity, value, unit), the checks
%   (value, condition, limit, unit, pass or fail) and the reference of the method. The
%   HTML report (gbd.report.writeHtml) has one section per entry; the app shows the
%   entry selected in its trace tab with the same rendering.
%   img is the formula image: a struct with src (the image address, a file path relative
%   to the page or a data URI) and width (pixels shown), or [] for none. The image carries
%   the TeX of the formula (data-tex), by which the window explains its symbols
%   (gbd.tools.TermHelp).
%   lang, 'tr' or 'en', picks the title, the note and the reference (title_tr, note_tr
%   and reference_tr, or the _en ones), written as the entry holds them, with numbers in
%   the format of their language, the guide (guide_tr or guide_en: its purpose as
%   paragraphs, the other parts as lists; the first line of an item as prose, each further
%   line a relation on its own line; symbols typeset by gbd.ui.prose), and the
%   fixed texts (html_* of the dictionary,
%   gbd.ui.str). The sources, the note and the reference are shown as a reader reads
%   them (gbd.report.sourceText, the one place of that rule): English translates the Turkish
%   source prefixes, design labels, notes and the words of a parameter not given of
%   the trace (label_*, prefix_*, srcnote_*, src_not_given); a parameter id is its
%   label, a code name of the app its words, a step of the trace its number in ids (the
%   entry ids of the trace in order, 'Steps'; {} by default: "another step"; a step of
%   the run's other trace, 'OtherSteps', reads "another step" too), and a
%   value of the sizing calculations names no file of them. A row named after a
%   parameter of the model (architecture) shows its label (gbd.ui.symbolHtml). Every
%   symbol of the title, note, reference, sources, quantity names and check names is
%   typeset (gbd.ui.prose: S<sub>H,min</sub>), so the section shows no underscore. A note keeps
%   its line breaks (the lines "- <code>: <reason>" of arch.select). A check shows its
%   operator as a sign: ≥, ≤, =, < or >.
%   numbers 'lang' (default) writes the numbers of the tables in the format of lang
%   (gbd.ui.fmt) with six significant digits (whole numbers in full; a power of ten outside
%   [0.001, 1e9)), as the report and the app show them; 'point' writes the same digits
%   with a decimal point and no grouping, for a program that reads them. A value not given (NaN: an optional parameter
%   left out, whose source says so) reads as a dash; an infinite value as ∞ (numHtml)
%   with its reason in lang (infReason: gbd.ui.valueText for cause, 'zero_load' or
%   'unbounded' as gbd.ui.resultCause gives it for the run; default 'unbounded'), never
%   as Inf. A check whose value or limit is infinite is not evaluated
%   (gbd.trace.checkStates): its result reads "Değerlendirilemedi" / "Not evaluated", its
%   reason as the badge's tooltip. Each number stands next to its
%   unit: the unit column of the entry's tables, or for a check the unit of its quantity
%   in those tables (unitOf). Every inserted text is HTML-escaped. The formula box keeps
%   within its section; a formula wider than the box scrolls inside it.
%   css is the style sheet of the sections; the report page adds its own rules to it.

if ischar(e) && strcmp(e, 'css')
    html = css();
    return
end
if nargin < 5
    numbers = 'lang';
end
opts = inputParser;
opts.FunctionName = 'gbd.report.entryHtml';
opts.addParameter('IdPrefix', '', @(s) (ischar(s) && (isrow(s) || isempty(s))) || (isstring(s) && isscalar(s)));
opts.addParameter('Steps', {}, @iscellstr);
opts.addParameter('OtherSteps', {}, @iscellstr);
opts.addParameter('Cause', 'unbounded', @(c) any(strcmp(c, {'zero_load', 'unbounded'})));
opts.parse(varargin{:});
steps = opts.Results.Steps;
src = @(t) gbd.report.sourceText(t, lang, steps, opts.Results.OtherSteps);
cause = opts.Results.Cause;
lang = checkLang(lang);
T = texts(lang);
if strcmp(numbers, 'point')
    nf = @pointText;
elseif strcmp(numbers, 'lang')
    nf = @(x) gbd.ui.fmt(x, lang, 'Significant', 6);
else
    error('gbd:report:numbers', 'numbers must be ''point'' or ''lang''.');
end

parts = {sprintf('<section class="card entry" id="%s" lang="%s">\n<h2><span class="step">%d</span> %s</h2>\n', ...
    esc([char(opts.Results.IdPrefix) e.id]), lang, k, typeset(e.(['title_' lang])))};
parts{end + 1} = gbd.report.stepSketch(e, lang);
if ~isempty(img)
    parts{end + 1} = sprintf('<div class="formula"><img src="%s" width="%d" alt="%s" data-tex="%s"></div>\n', ...
        img.src, img.width, esc([T.html_formula ': ' e.(['title_' lang])]), esc(char(e.formula_tex)));
end
% the guide and the note: a file of the folder sizing that a sentence of them names, in
% words (gbd.report.citationWords)
words = @(t) gbd.report.citationWords(src(t), lang);
g = e.(['guide_' lang]);
for p = reshape(fieldnames(g), 1, [])
    g.(p{1}) = cellfun(words, g.(p{1}), 'UniformOutput', false);
end
parts{end + 1} = guideHtml(g, T);
note = e.(['note_' lang]);
if ~isempty(strtrim(note))
    parts{end + 1} = sprintf('<p class="note"><span class="label">%s</span> %s</p>\n', esc(T.html_note), ...
        typeset(words(note)));
end
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_inputs), ioTable(e.inputs, true, lang, T, nf, src, cause));
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_outputs), ioTable(e.outputs, false, lang, T, nf, src, cause));
parts{end + 1} = sprintf('<h3>%s</h3>\n%s', esc(T.html_checks), checkTable(e, T, nf, lang, cause));
parts{end + 1} = sprintf('<p class="ref"><span class="label">%s</span> %s</p>\n</section>\n', ...
    esc(T.html_reference), typeset(src(e.(['reference_' lang]))));
html = [parts{:}];
end

function s = typeset(text)
% A text of the entry in HTML: escaped, its symbols typeset, its file citations in code
% font.
s = gbd.ui.prose(text, 'html');
end

% ---------------------------------------------------------------- tables

function s = ioTable(t, withSource, lang, T, nf, src, cause)
head = sprintf('<th>%s</th><th class="num">%s</th><th>%s</th>', esc(T.html_quantity), ...
    esc(T.html_value), esc(T.html_unit));
if withSource
    head = [head sprintf('<th>%s</th>', esc(T.html_source))];
end
rows = cell(1, height(t));
for r = 1:height(t)
    [v, cls] = valueHtml(choiceOf(t.name{r}, t.value{r}, lang), nf);
    v = [v esc(infReason(t.value{r}, lang, cause))]; %#ok<AGROW>
    cells = sprintf('<td>%s</td><td class="%s">%s</td><td class="unit">%s</td>', ...
        nameHtml(t.name{r}, lang), cls, v, esc(t.unit{r}));
    if withSource
        cells = [cells sprintf('<td class="src">%s</td>', typeset(src(t.source{r})))]; %#ok<AGROW>
    end
    rows{r} = sprintf('<tr>%s</tr>\n', cells);
end
s = sprintf('<table>\n<thead><tr>%s</tr></thead>\n<tbody>\n%s</tbody>\n</table>\n', head, [rows{:}]);
end

function v = choiceOf(name, v, lang)
% The value of a row named after a choice input (axis_layout = offset) by the name of
% that choice, as the drop-down names it (gbd.ui.choiceName); any other value as it is.
persistent choices
if isempty(choices)
    defs = gbd.params.definitions();
    choices = {defs(strcmp({defs.type}, 'choice')).id};
end
if (ischar(v) || isstring(v)) && any(strcmp(name, choices))
    v = gbd.ui.choiceName(name, char(v), lang);
end
end

function s = nameHtml(name, lang)
% The name of an input or output row: a parameter of the model by its label and symbol
% (gbd.ui.symbolHtml: the row architecture as Mimari), any other name a symbol.
persistent ids
if isempty(ids)
    ids = {gbd.params.definitions().id};
end
if any(strcmp(name, ids))
    s = gbd.ui.symbolHtml(name, lang);
else
    s = typeset(name);
end
end

function s = checkTable(e, T, nf, lang, cause)
c = reshape(e.checks, 1, []);
if isempty(c)
    s = sprintf('<p class="muted">%s</p>\n', esc(T.html_no_checks));
    return
end
ops = struct('ge', '≥', 'le', '≤', 'eq', '=', 'lt', '<', 'gt', '>');
rows = cell(1, numel(c));
[states, why] = gbd.trace.checkStates(c, cause);
for j = 1:numel(c)
    op = esc(ops.(opKey(c(j).op)));
    tip = '';
    if strcmp(states{j}, 'not_evaluated')   % an infinite value or limit: nothing to compare
        cls = 'na';
        tip = sprintf(' title="%s"', esc(why{j}{1 + strcmp(lang, 'en')}));
    elseif strcmp(states{j}, 'pass')
        cls = 'pass';
    else
        cls = 'fail';
    end
    word = gbd.ui.stateWord(states{j}, lang);
    limit = [numHtml(c(j).limit, nf) esc(infReason(c(j).limit, lang, 'unbounded'))];
    if isinf(c(j).limit) && isfinite(c(j).value)    % the data of the check is missing: why, in words
        [op, limit] = deal('', '–');
        word = [word '. ' why{j}{1 + strcmp(lang, 'en')}]; %#ok<AGROW>
    end
    rows{j} = sprintf(['<tr class="%s"><td>%s</td><td class="num">%s</td><td class="op">%s</td>' ...
        '<td class="num">%s</td><td class="unit">%s</td><td><span class="badge %s"%s>%s</span></td></tr>\n'], ...
        cls, typeset(gbd.report.quantityText(c(j).quantity, lang)), [numHtml(c(j).value, nf) esc(infReason(c(j).value, lang, cause))], ...
        op, limit, ...
        esc(unitOf(e, c(j).quantity)), cls, tip, esc(word));
end
s = sprintf(['<table>\n<thead><tr><th>%s</th><th class="num">%s</th><th>%s</th><th class="num">%s</th>' ...
    '<th>%s</th><th>%s</th></tr></thead>\n<tbody>\n%s</tbody>\n</table>\n'], esc(T.html_check), ...
    esc(T.html_value), esc(T.html_condition), esc(T.html_limit), esc(T.html_unit), ...
    esc(T.html_result), [rows{:}]);
end

% ---------------------------------------------------------------- values
% valueHtml, numHtml and pointText are private functions of gbd.report: the inputs
% section of the report (gbd.report.writeHtml) writes its numbers with them too.

function key = opKey(op)
% The field of ops for the operator of a check (gbd.trace.check).
switch op
    case '>='
        key = 'ge';
    case '<='
        key = 'le';
    case '=='
        key = 'eq';
    case '<'
        key = 'lt';
    case '>'
        key = 'gt';
    otherwise
        error('gbd:report:op', 'Unknown operator of a check: %s.', op);
end
end

function s = css()
% Rules of the sections, the cards and the badges.
s = [ ...
    '.card{background:#fff;border-radius:12px;box-shadow:0 1px 3px rgba(16, 24, 40, .10), ' ...
    '0 4px 14px rgba(16, 24, 40, .05);padding:18px 24px;margin:16px 0}' newline ...
    'h2{font-size:18px;margin:0 0 10px}h3{font-size:14px;margin:18px 0 6px;color:#3b4654;' ...
    'text-transform:uppercase;letter-spacing:.4px}' newline ...
    '.step{display:inline-block;min-width:26px;text-align:center;background:#1b3b63;color:#fff;border-radius:6px;' ...
    'margin-right:6px;font-size:14px;padding:1px 4px}' newline ...
    'code{font-family:Consolas,monospace;font-size:12px;color:#5b6675;background:#f1f3f6;padding:1px 5px;border-radius:4px}' newline ...
    '.formula{box-sizing:border-box;max-width:100%;overflow-x:auto;padding:12px 14px;margin:6px 0 4px;' ...
    'border:1px solid #eef0f3;border-radius:8px;background:#fff}' newline ...
    '.formula img{display:block;height:auto}' newline ...
    '.sketch{margin:6px 0 10px;max-width:620px}.sketch svg{display:block;width:100%;height:auto}' newline ...
    '.sketch figcaption{font-size:13.5px;color:#3b4654;margin:4px 0 0}' newline ...
    '.sk1{fill:#7ea6d8;fill-opacity:.45;stroke:#1b3b63;stroke-width:1.2}' ...
    '.sk2{fill:#d5dae1;fill-opacity:.6;stroke:#8a94a3;stroke-width:1.2}' newline ...
    '.ska{stroke:#b42318;stroke-width:1.8}.skb{fill:none;stroke:#b42318;stroke-width:1.1;stroke-dasharray:5 3}.skp{fill:#b42318}' ...
    newline '.skl,.skt{font:13px "Segoe UI",Arial,sans-serif;fill:#1d2733;text-anchor:middle;stroke:#fff;stroke-width:3px;' ...
    'paint-order:stroke}.skl{font-size:15px;font-weight:600}' newline ...
    '.note{background:#f7f8fa;border-left:3px solid #c9d2de;padding:8px 12px;margin:10px 0;font-size:13.5px;color:#3b4654;' ...
    'white-space:pre-line}' newline ...
    '.label{font-weight:600;color:#1d2733}' newline ...
    'table{border-collapse:collapse;font-size:13px}' newline ...
    'th{text-align:left;background:#f1f3f6;color:#3b4654;font-weight:600;padding:5px 10px}th.num{text-align:right}' newline ...
    'td{padding:4px 10px;border-bottom:1px solid #eef0f3;vertical-align:top}' newline ...
    'td.num{text-align:right;font-variant-numeric:tabular-nums;white-space:nowrap}' newline ...
    'td.op{text-align:center}td.unit{white-space:nowrap;color:#3b4654}td.src{color:#5b6675}' newline ...
    '.badge{display:inline-block;font-size:11.5px;font-weight:600;padding:1px 9px;border-radius:10px}' newline ...
    '.badge.pass{background:#e3f6ea;color:#16794a}.badge.fail{background:#fdecea;color:#b42318}' ...
    '.badge.na{background:#eef1f5;color:#5b6675}' newline ...
    'tr.fail td{background:#fff6f5}' newline ...
    '.muted{color:#5b6675;margin:4px 0}' newline ...
    '.ref{margin:14px 0 0;font-size:13.5px;color:#3b4654}' newline ...
    '.guide{margin:8px 0 4px;font-size:13.5px}' newline ...
    '.guide h4{font-size:13.5px;margin:12px 0 3px;color:#1b3b63}' newline ...
    '.guide p{margin:3px 0}.guide ul{margin:2px 0 4px;padding-left:20px}.guide li{margin:3px 0}' newline ...
    '.guide .rel{display:block;margin:1px 0 1px 10px;font-family:"Cambria Math","Times New Roman",serif;' ...
    'font-size:14px;color:#1d2733;overflow-wrap:anywhere}' newline ...
    '.guide sub,.guide sup{font-size:72%;line-height:0}' newline];
end
