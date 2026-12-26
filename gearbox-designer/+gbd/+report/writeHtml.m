function file = writeHtml(res, folder, lang, sensitivity, steps, failures)
%WRITEHTML HTML report of a gbd.run result: the read-only calculation trace.
%   gbd.report.writeHtml(res, folder)
%   gbd.report.writeHtml(res, folder, lang)     lang 'tr' (default) or 'en'
%   gbd.report.writeHtml(res, folder, lang, sensitivity)   with a sensitivity result
%   gbd.report.writeHtml(res, folder, lang, sensitivity, steps)   with the state of its steps
%   gbd.report.writeHtml(res, folder, lang, sensitivity, steps, failures)   and its failure analysis
%   file = gbd.report.writeHtml(...)            the index.html written
%
%   Writes folder/index.html (UTF-8) and one formula image per trace entry,
%   folder/img/NN_<id>.png, and per entry of a candidate the page does not show,
%   folder/img/<code>_NN_<id>.png with the code in lower case (gbd.report.texImage;
%   folders made when missing). An earlier report in the folder is removed first, its
%   index.html and its own images (img/NN_<id>.png or img/<code>_NN_<id>.png: two digits,
%   an underscore and a trace entry id, after a code in lower-case letters and digits
%   and an underscore) only, so no image of an earlier run stays next to the new page
%   and no other file is touched. The page gives the outcome of the run (with the notice
%   of gbd.lib.dataNotice(res, lang): where the values of the engine, the propeller and the
%   layout come from, and the CS 23 sentence when MTOW_kg is above 8,618 kg) with its summary
%   (gbd.report.summaryText), the estimated installed mass of the design (section
%   mass-estimate, gbd.report.massText), in an automatic run the comparison of its architectures,
%   when an architecture is shown its validation (section validation: the word of its
%   label, its basis and its rows of the validation record data/validation.csv, the
%   recorded basis of the label, which make_validation writes; static data, the run is
%   not compared with it), the inputs and constraints of the run (each parameter by input step, from
%   gbd.params.definitions, res.params and res.sources: its label and id, value, unit and
%   source; a derived value is marked computed, with its formula as text; after step 1,
%   when the power the aircraft needs or a flat rating is given, the flat rating of the
%   engine for the aircraft, section flat-rating: a paragraph with its sources, the rows
%   of gbd.ui.flatRatingRows with its numbers as in every other table of the page, a
%   bound rounded inward, and the notes that apply), the list of
%   steps with their checks' verdict and one section per trace entry, in trace order
%   (gbd.report.entryHtml, the rendering the app shows too): the title, the formula
%   image, the note (symbol definitions and caveats), the inputs (quantity, value, unit,
%   source) and outputs (quantity, value, unit), the checks (value, condition, limit,
%   unit, pass or fail) and the reference of the method.
%   The trace is that of the architecture shown (gbd.run): the entries every run starts
%   with and the screening (arch.screen), then the entries of the forced architecture
%   or, in an automatic run, those of the first of the ranking and the selection
%   (arch.select). A run that did not pass (res.ok false) gets its message and the
%   entries it reached: none when it stopped at its inputs; the screening last when it
%   removed the forced architecture or every one; the forced architecture's entries up
%   to its stop; in an automatic run where no candidate gave a design, the selection.
%   An automatic run adds, after the summary, the comparison (section arch-compare):
%   one row per candidate in catalog order with its code, name (its description's,
%   gbd.arch.catalog; for a candidate that gave no design, gbd.arch.genericName: code
%   and short name, no variant), state, rank, mass of its selected design, the mass
%   above the lightest ranked one (html_dm), label (gbd.arch.labelWord) and the reason it
%   was screened out, failed or did not run. Each candidate the run searched but does
%   not show (one ranked below the first, or one whose run failed) gets a section of its
%   own trace after the shown entries (cand-<code>, its code in the comparison a link to
%   it): its state as the summary writes it (gbd.report.candidateText), then its entries rendered the same way, their section ids prefixed
%   'cand-<code>-' (the candidates write the same entry ids), so the steps of a failed
%   candidate stay visible.
%
%   Titles, notes and references are the entry's title_tr/note_tr/reference_tr or
%   title_en/note_en/reference_en; the fixed texts come from the dictionary
%   data/strings (html_*). Sources, notes and references are shown as a reader reads
%   them (gbd.report.sourceText): the English page translates the Turkish source
%   prefixes, design labels, notes and the words of a parameter not given of the trace
%   (label_*, prefix_*, srcnote_*, src_not_given) and the words of the parameter sources
%   (src_*: user, default, script; a library value takes the English source of its row,
%   source_en); a parameter id reads as its label, an engine, propeller or example as its
%   name, a code name of the app as its words and a step of the trace as its number; a
%   file of the folder sizing stays a citation, in code font. Every symbol is typeset
%   (gbd.ui.prose).
%   The page ends with the glossary of the words it uses (section glossary, gbd.terms.section).
%   After the inputs of a design the section production-pages names the pages of the app that
%   show how the parts are made (the tools of the group production, each with its summary).
%   A result of gbd.sens.run made from res (gbd.sens.isCurrent; any other is left out)
%   adds, after the architectures, the section sensitivity: its table and notes
%   (gbd.sens.table).
%   The table steps of what is done for each part (gbd.status.now; [] for none) comes after
%   the warnings, in the section status. The failure analysis failures (gbd.failure.now; [] for none)
%   comes after it, in the section failure, with its picture img/failure_tree.png.
%   Every inserted text is HTML-escaped. Every number of the page is written as the app
%   writes it (gbd.ui.fmt): 1.703,5 in Turkish and 1,703.5 in English, in the tables, the
%   summary, the sentences and the formula images (gbd.ui.texLocal) alike. The tables give
%   six significant digits (whole numbers in full; below 0.001 as a power of ten; a value
%   not given as a dash), and each number stands next to its unit.

if nargin < 3
    lang = 'tr';
end
if nargin < 4
    sensitivity = [];
end
if nargin < 5
    steps = [];
end
if nargin < 6
    failures = [];
end
lang = checkLang(lang);
T = texts(lang);
E = reshape(res.trace, 1, []);
file = fullfile(folder, 'index.html');
if ~isfolder(folder)
    mkdir(folder);
end
removeEarlierReport(folder);
if (~isempty(E) || ~isempty(failures)) && ~isfolder(fullfile(folder, 'img'))
    mkdir(fullfile(folder, 'img'));
end

hidden = hiddenCandidates(res);
body = {header(res, lang, T), summary(res, lang, T), massEstimate(res, lang), accessoryMass(res, lang), ...
    warnings(res, lang, T), stepsOf(steps, lang), failuresOf(failures, lang, folder), ...
    comparison(res, hidden, lang, T), nearEqual(res, lang), sensitivityOf(res, sensitivity, lang), ...
    validation(res, lang, T), parameters(res, lang, T), ...
    productionPages(res, lang), contents(E, lang, T)};
for k = 1:numel(E)
    body{end + 1} = gbd.report.entryHtml(E(k), k, lang, formulaImage(E(k), k, folder, '', lang), 'lang', ...
        'Steps', {E.id}, 'Cause', gbd.ui.resultCause(res)); %#ok<AGROW>
end
for c = hidden
    body{end + 1} = candidateSection(c, res, lang, T, folder); %#ok<AGROW>
end
body{end + 1} = gbd.terms.section([body{:}], lang);     % the words of this report, explained
body{end + 1} = sprintf('<footer>%s</footer>\n', esc(T.html_footer));
html = [sprintf(['<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' ...
    '<meta name="viewport" content="width=device-width, initial-scale=1">\n' ...
    '<title>%s</title>\n<style>\n%s%s</style>\n</head>\n<body>\n<main>\n'], ...
    lang, esc(T.html_title), css(), [gbd.report.entryHtml('css') gbd.terms.html('css')]), [body{:}], ...
    sprintf('</main>\n</body>\n</html>\n')];

gbd.io.writeAtomic(file, html);
end

% ---------------------------------------------------------------- page parts

function s = header(res, lang, T)
% The title, the outcome and the notice of gbd.lib.dataNotice when it has one: where the
% values of the engine, the propeller and the layout come from, and the CS 23 sentence when
% MTOW_kg is above 8,618 kg.
if res.ok
    status = sprintf('<p class="status pass">%s</p>', esc(T.html_status_ok));
else
    status = sprintf('<p class="status fail">%s</p>', esc([gbd.report.noDesign(res, lang).title '.']));
end
notice = '';
if ~isempty(res.trace)
    notice = gbd.lib.dataNotice(res, lang);
end
if ~isempty(notice)
    status = sprintf('%s\n<p class="notice">%s</p>', status, prose(notice));
end
s = sprintf('<header>\n<p class="kicker">%s</p>\n<h1>%s</h1>\n%s\n</header>\n', ...
    esc(T.html_kicker), esc(T.html_title), status);
end

function s = summary(res, lang, T)
s = sprintf('<section class="card">\n<h2>%s</h2>\n<pre class="summary">%s</pre>\n</section>\n', ...
    esc(T.html_summary), prose(gbd.report.summaryText(res, lang)));
end

function s = massEstimate(res, lang)
% The estimated installed mass (section mass-estimate; gbd.report.massText): its line,
% what it rests on, the published relations and the gearboxes of the library. Nothing for
% a result without a design.
M = gbd.report.massText(res, lang);
s = '';
if isempty(M)
    return
end
list = @(c) sprintf('<li>%s</li>\n', strjoin(cellfun(@prose, c, 'UniformOutput', false), ['</li>' newline '<li>']));
lines = splitlines(M.note);                 % a paragraph a line, the parts of the difference too
account = sprintf('%s\n', strjoin(cellfun(@(x) ['<p class="muted">' prose(x) '</p>'], ...
    reshape(lines(~cellfun(@isempty, lines)), 1, []), 'UniformOutput', false), newline));
s = sprintf(['<section class="card" id="mass-estimate">\n<h2>%s</h2>\n<p><strong>%s:</strong> %s</p>\n' ...
    '<p>%s</p>\n%s<h3>%s</h3>\n<ul class="muted">\n%s</ul>\n<h3>%s</h3>\n<ul class="muted">\n%s</ul>\n' ...
    '</section>\n'], esc(gbd.ui.str('mass_heading', lang)), esc(M.row{1}), esc(M.row{2}), prose(M.short), account, ...
    esc(gbd.ui.str('mass_methods', lang)), list(M.methods), esc(gbd.ui.str('mass_anchors', lang)), list(M.anchors));
end

function s = accessoryMass(res, lang)
% The mass of the accessory gearbox (section accessory-mass; gbd.agb.massRows). Nothing for a
% result without one.
s = '';
[C, note] = gbd.agb.massRows(res);
if isempty(C)
    return
end
j = 1 + strcmp(lang, 'en');
rows = cellfun(@(a, b) sprintf('<tr><td>%s</td><td class="num">%s</td></tr>\n', esc(a{j}), esc(b{j})), C(:, 1), C(:, 2), ...
    'UniformOutput', false);
s = sprintf(['<section class="card" id="accessory-mass">\n<h2>%s</h2>\n<table>\n%s</table>\n<p class="muted">%s</p>\n' ...
    '</section>\n'], esc(gbd.ui.str('agb_mass_title', lang)), [rows{:}], prose(note{j}));
end

function s = warnings(res, lang, T)
% The warnings of the design (section design-warnings), in the rows the Design result
% page lists them (gbd.report.designWarnings): severity, message, action and the input
% it concerns (its label and symbol, a dash for none), errors first. Nothing for a
% result without warnings.
W = gbd.report.designWarnings(res);
s = '';
if isempty(W)
    return
end
defs = gbd.params.definitions();
rows = cell(1, numel(W));
for k = 1:numel(W)
    w = W(k);
    field = '—';
    if any(strcmp({defs.id}, w.field))
        field = gbd.ui.symbolHtml(w.field, lang);      % its label and symbol, escaped
    end
    rows{k} = sprintf(['<tr class="%s"><td><span class="badge %s">%s</span></td><td>%s</td>' ...
        '<td>%s</td><td>%s</td></tr>\n'], w.severity, w.severity, ...
        esc(T.(['page_severity_' w.severity])), prose(w.(['msg_' lang])), ...
        prose(w.(['action_' lang])), field);
end
s = sprintf(['<section class="card" id="design-warnings">\n<h2>%s</h2>\n<table>\n<thead><tr>' ...
    '<th>%s</th><th>%s</th><th>%s</th><th>%s</th></tr></thead>\n<tbody>\n%s</tbody>\n</table>\n' ...
    '</section>\n'], esc(T.design_result_warnings), esc(T.page_col_severity), ...
    esc(T.page_col_message), esc(T.page_col_action), esc(T.page_col_field), [rows{:}]);
end

function s = stepsOf(steps, lang)
% What is done for each part of the design (section status, gbd.status.cells); nothing without it.
s = '';
if isempty(steps)
    return
end
C = cellfun(@prose, gbd.status.cells(steps, lang), 'UniformOutput', false);
row = @(c, tag) ['<tr>' sprintf(['<' tag '>%s</' tag '>'], c{:}) '</tr>' newline];
lines = arrayfun(@(k) row(C(k, :), 'td'), 2:size(C, 1), 'UniformOutput', false);
s = sprintf(['<section class="card" id="status">\n<h2>%s</h2>\n<table>\n<thead>%s</thead>\n' ...
    '<tbody>\n%s</tbody>\n</table>\n</section>\n'], esc(gbd.ui.str('statuspage_doc_title', lang)), row(C(1, :), 'th'), [lines{:}]);
end

function s = failuresOf(F, lang, folder)
% How the parts of the design can fail (section failure, gbd.failure.analysis); nothing without it.
s = '';
if isempty(F)
    return
end
t = @(key) gbd.ui.str(['failure_' key], lang);
row = @(c, tag) ['<tr>' sprintf(['<' tag '>%s</' tag '>'], c{:}) '</tr>' newline];
    function h = tableOf(C)
        C = cellfun(@(x) strrep(prose(x), newline, '<br>'), C, 'UniformOutput', false);
        body = arrayfun(@(k) row(C(k, :), 'td'), 2:size(C, 1), 'UniformOutput', false);
        h = sprintf('<table>\n<thead>%s</thead>\n<tbody>\n%s</tbody>\n</table>\n', row(C(1, :), 'th'), [body{:}]);
    end
answer = gbd.failure.answer(F);
gbd.io.writeAtomic(fullfile(folder, 'img', 'failure_tree.png'), @(tmp) gbd.failure.picture(tmp, F.tree, lang));
s = sprintf(['<section class="card" id="failure">\n<h2>%s</h2>\n<p><b>%s</b></p>\n<p>%s</p>\n<h3>%s</h3>\n%s' ...
    '<h3>%s</h3>\n<p>%s</p>\n<img src="img/failure_tree.png" alt="%s" style="width:100%%">\n<h3>%s</h3>\n%s<p class="muted">%s</p>\n</section>\n'], ...
    esc(gbd.ui.str('tool_design_failure_title', lang)), esc(t('doc_note')), esc(answer{strcmp({'tr', 'en'}, lang)}), ...
    esc(t('head_single')), tableOf(gbd.failure.singleCells(F, lang)), esc(t('head_tree')), esc(t('head_tree_text')), esc(t('top')), ...
    esc(t('head_table')), tableOf(gbd.failure.cells(F, lang, 'short')), esc(t('no_probability')));
end

function s = sensitivityOf(res, R, lang)
% The sensitivity R of the design of res (section sensitivity; gbd.sens.table); nothing
% without one or for one of another design.
s = '';
if ~gbd.sens.isCurrent(R, res)
    return
end
S = gbd.sens.table(R, lang);
row = @(c, tag) ['<tr>' sprintf(['<' tag '>%s</' tag '>'], c{:}) '</tr>' newline];
cells = cellfun(@prose, S.cells, 'UniformOutput', false);
lines = arrayfun(@(k) row(cells(k, :), 'td'), 1:size(cells, 1), 'UniformOutput', false);
heads = cellfun(@prose, S.heads, 'UniformOutput', false);
notes = cellfun(@prose, S.notes, 'UniformOutput', false);
s = sprintf(['<section class="card" id="sensitivity">\n<h2>%s</h2>\n<table>\n<thead>%s</thead>\n' ...
    '<tbody>\n%s</tbody>\n</table>\n%s</section>\n'], esc(S.heading), row(heads, 'th'), [lines{:}], ...
    sprintf('<p class="muted">%s</p>\n', notes{:}));
end

function s = numberHtml(x, lang, nf)
% A number of a table of the report (numHtml; written with nf when given, else with six
% significant digits in the format of lang), an infinite one as ∞ with its reason in lang (infReason), never Inf.
if nargin < 3
    nf = tableNumber(lang);
end
s = [numHtml(x, nf) esc(infReason(x, lang, 'unbounded'))];
end

function nf = tableNumber(lang)
% The function that writes a number of a table of the report: six significant digits in
% the format of lang.
nf = @(x) gbd.ui.fmt(x, lang, 'Significant', 6);
end

function s = prose(text)
% A text of the run in HTML: escaped, its symbols typeset, its file citations in code
% font (gbd.ui.prose).
s = gbd.ui.prose(text, 'html');
end

function s = comparison(res, hidden, lang, T)
% The comparison of the candidates of an automatic run, one row each in catalog order:
% code (a link to its section when it is one of hidden, the candidates the page shows
% apart), name, state, rank, mass, the mass above the lightest ranked one, the
% unit of both, its efficiency (gbd.calc.efficiency.candidate; a dash and the reason when
% it has none), label and reason; the shown one in bold. Nothing for a forced run or a
% run that stopped before its screening.
s = '';
if ~strcmp(res.mode, 'auto') || isempty(res.candidates)
    return
end
C = res.candidates(~strcmp({res.candidates.status}, 'not_requested'));
m_min = min([C.mass]);                              % NaN when none is ranked
head = sprintf(['<thead><tr><th>%s</th><th>%s</th><th>%s</th><th class="num">%s</th>' ...
    '<th class="num">%s</th><th class="num">%s</th><th>%s</th><th class="num">%s</th><th>%s</th><th>%s</th></tr></thead>'], ...
    esc(T.html_code), esc(T.html_architecture), esc(T.html_state), esc(T.html_rank), ...
    esc(T.html_mass), esc(T.html_dm), esc(T.html_unit), esc(T.ui_arch_col_eta), esc(T.html_label), esc(T.html_reason));
rows = cell(1, numel(C));
for k = 1:numel(C)
    c = C(k);
    code = esc(c.code);
    if any(strcmp({hidden.code}, c.code))
        code = sprintf('<a href="#cand-%s">%s</a>', code, code);
    end
    shown = '';
    if strcmp(c.code, res.arch)
        shown = ' class="shown"';
    end
    [eta_pct, why] = gbd.calc.efficiency.candidate(res, c);
    eta = '–';
    if ~isnan(eta_pct)
        eta = numberHtml(eta_pct, lang, @(x) gbd.ui.fmt(x, lang, 'Decimals', 2));
    end
    reason = strtrim([gbd.arch.reasonText(c, lang) ' ' gbd.ui.byLang(lang, why{:})]);
    rows{k} = sprintf(['<tr%s><td>%s</td><td>%s</td><td>%s</td><td class="num">%s</td>' ...
        '<td class="num">%s</td><td class="num">%s</td><td class="unit">kg</td><td class="num">%s</td><td>%s</td><td>%s</td></tr>\n'], ...
        shown, code, prose(nameOf(c, res, lang)), esc(T.(['arch_status_' c.status])), ...
        numberHtml(c.rank, lang), numberHtml(c.mass, lang), numberHtml(c.mass - m_min, lang), ...
        eta, esc(gbd.arch.labelWord(c.code, lang)), prose(reason));
end
s = sprintf(['<section class="card" id="arch-compare">\n<h2>%s</h2>\n<table>\n%s\n<tbody>\n%s' ...
    '</tbody>\n</table>\n<p class="muted">%s</p>\n</section>\n'], esc(T.html_compare), head, ...
    [rows{:}], esc([T.html_compare_note ' ' T.ui_arch_eta_note]));
end

function s = nearEqual(res, lang)
% The designs practically as light as the lightest one, side by side (gbd.goal.nearEqual), as the page
% Arrangements shows them; the one of this report in bold. Nothing when the result has no list of them.
s = '';
N = gbd.goal.nearEqual(res);
if isempty(N.rows)
    return
end
W = gbd.goal.nearText(N);
of = @(t) prose(gbd.ui.byLang(lang, t{:}));
heading = @(id) esc(gbd.ui.str(id, lang));
table = '';
if W.table
    ids = {'ui_arch_col_mass', 'near_col_pct', 'ui_arch_col_eta', 'near_col_life', 'near_col_parts', 'near_col_margin'};
    head = [sprintf('<th>%s</th>', heading('ui_arch_col_code'), heading('near_col_teeth')), ...
        sprintf('<th class="num">%s</th>', strjoin(cellfun(heading, ids, 'UniformOutput', false), '</th><th class="num">')), ...
        sprintf('<th>%s</th>', heading('near_col_life_of'), heading('near_col_margin_of'), heading('ui_arch_col_status'))];
    rows = cell(1, numel(N.rows));
    for k = 1:numel(N.rows)
        r = N.rows(k);
        [shown, state] = deal('', {});
        if r.is_shown
            [shown, state] = deal(' class="shown"', {heading('near_shown')});
        end
        if ~isempty(W.marks{k}{1})
            state{end + 1} = of(W.marks{k}); %#ok<AGROW>
        end
        values = {fixed(r.mass, 1), fixed(r.pct, 1), fixed(r.efficiency.value, 2), fixed(round(r.life.value, 3, 'significant'), 0), ...
            fixed(r.parts.value, 0), fixed(r.margin.value, 2)};
        rows{k} = [sprintf('<tr%s><td>%s</td><td>%s</td>', shown, esc(r.arch), of(r.teeth)), sprintf('<td class="num">%s</td>', values{:}), ...
            sprintf('<td>%s</td>', of(r.life.of), of(r.margin.of), strjoin(state, ', ')), '</tr>', newline];
    end
    table = sprintf('<p>%s</p>\n<table>\n<thead><tr>%s</tr></thead>\n<tbody>\n%s</tbody>\n</table>\n', of(W.asked), head, [rows{:}]);
end
notes = cellfun(@(t) sprintf('<p class="muted">%s</p>\n', of(t)), [W.notes, W.gaps], 'UniformOutput', false);
s = sprintf('<section class="card" id="near-equal">\n<h2>%s</h2>\n<p>%s</p>\n%s%s</section>\n', heading('near_title'), ...
    of(W.lead), table, [notes{:}]);

    function t = fixed(x, decimals)
        t = numberHtml(x, lang, @(v) gbd.ui.fmt(v, lang, 'Decimals', decimals));
        if isnan(x)
            t = '–';
        end
    end
end

function s = validation(res, lang, T)
% The validation of the architecture shown (section validation): the word of its label
% and its basis (gbd.arch.label), then its rows of the validation record
% data/validation.csv: example, run, stage, value, published, app, unit, deviation [%],
% result and source (source_en on the English page). The record is static data, the
% recorded basis of the label: this run is not compared with it. Nothing when no
% architecture is shown.
s = '';
if isempty(res.arch)
    return
end
L = gbd.arch.label(res.arch);
head = sprintf(['<section class="card" id="validation">\n<h2>%s</h2>\n<p><strong>%s:</strong> %s</p>\n' ...
    '<p><strong>%s:</strong> %s</p>\n'], esc(T.html_validation), esc(T.html_state), ...
    esc(gbd.arch.labelWord(res.arch, lang)), esc(T.html_label_basis), prose(L.(['basis_' lang])));
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
R = gbd.lib.readLibrary(fullfile(root, 'data', 'validation.csv'), ...
    {'stage', 'published', 'app', 'deviation_pct', 'pass'});
R = R(R.arch == res.arch, :);
if isempty(R)
    s = sprintf('%s<p class="muted">%s</p>\n</section>\n', head, esc(T.html_validation_none));
    return
end
E = gbd.lib.examples();
cols = sprintf(['<thead><tr><th>%s</th><th>%s</th><th class="num">%s</th><th>%s</th><th class="num">%s</th>' ...
    '<th class="num">%s</th><th>%s</th><th class="num">%s</th><th>%s</th><th>%s</th></tr></thead>'], ...
    esc(T.html_example), esc(T.html_run), esc(T.html_stage), esc(T.html_quantity), esc(T.html_published), ...
    esc(T.html_app), esc(T.html_unit), esc([T.html_deviation ' [%]']), esc(T.html_result), esc(T.html_source));
rows = cell(1, height(R));
for k = 1:height(R)
    name = E.value(E.example == R.example(k) & E.param == "name_" + lang);
    if isempty(name)
        name = T.(['val_case_' char(R.example(k))]);   % a stage-level case: its dictionary name
    end
    result = '—';
    if ~isnan(R.pass(k))
        result = gbd.ui.stateWord(R.pass(k) == 1, lang);
    end
    published = numberHtml(R.published(k), lang);
    [~, bound] = gbd.validate.band(R.quantity(k));
    if bound
        published = ['≤ ' published];
    end
    src = R.source(k);
    if strcmp(lang, 'en')
        src = R.source_en(k);
    end
    rows{k} = sprintf(['<tr><td>%s</td><td>%s</td><td class="num">%s</td><td>%s</td><td class="num">%s</td>' ...
        '<td class="num">%s</td><td class="unit">%s</td><td class="num">%s</td><td>%s</td>' ...
        '<td class="src">%s</td></tr>\n'], esc(name), esc(T.(['val_run_' char(R.run(k))])), ...
        numberHtml(R.stage(k), lang), esc(T.(['val_q_' char(R.quantity(k))])), ...
        published, numberHtml(R.app(k), lang), esc(R.unit(k)), ...
        numberHtml(R.deviation_pct(k), lang), esc(result), prose(src));
end
s = sprintf('%s<table>\n%s\n<tbody>\n%s</tbody>\n</table>\n<p class="muted">%s</p>\n</section>\n', ...
    head, cols, [rows{:}], prose(T.html_validation_note));
end

function s = nameOf(c, res, lang)
% The name of candidate c: its description's when it gave a design; else, with no
% design to describe, the name of its code that holds whatever the inputs are
% (gbd.arch.genericName: '<code> · <short>', as the architecture choice of the app
% reads, a dash for a code without that row).
if ~isempty(c.R)
    s = gbd.arch.byCode(res.catalog, c.code).describe(c.R.best, lang).name;
else
    s = gbd.arch.genericName(c.code, lang);
end
end

function C = hiddenCandidates(res)
% The candidates the run searched but does not show: ranked below the first, or failed
% (1xn; a forced run shows its one candidate and requests no other).
C = res.candidates(ismember({res.candidates.status}, {'ranked', 'failed'}) ...
    & ~strcmp({res.candidates.code}, res.arch));
C = reshape(C, 1, []);
end

function s = candidateSection(c, res, lang, T, folder)
% The section of candidate c, which the page does not show: its state as the summary
% writes it, then its own trace entries with the ids of their sections prefixed and its
% own formula images.
E = reshape(c.trace, 1, []);
parts = {sprintf('<section id="cand-%s">\n<div class="card">\n<h2>%s</h2>\n<p class="muted">%s</p>\n</div>\n', ...
    esc(c.code), esc(sprintf(T.html_cand_title, c.code)), prose(gbd.report.candidateText(c, lang)))};
for k = 1:numel(E)
    parts{end + 1} = gbd.report.entryHtml(E(k), k, lang, formulaImage(E(k), k, folder, lower(c.code), lang), ...
        'lang', 'IdPrefix', ['cand-' c.code '-'], 'Steps', {c.trace.id}, ...
        'OtherSteps', {res.trace.id}, 'Cause', gbd.ui.resultCause(res)); %#ok<AGROW>
end
if isempty(E)
    parts{end + 1} = sprintf('<section class="card">\n<p class="muted">%s</p>\n</section>\n', ...
        esc(T.html_cand_no_trace));
end
parts{end + 1} = sprintf('</section>\n');
s = [parts{:}];
end

function s = parameters(res, lang, T)
% The inputs and constraints of the run, by input step: per parameter its label and
% symbol (gbd.ui.symbolHtml; the row's anchor param-<id>), value (a choice by its name),
% unit and source in the language of the page (gbd.report.sourceText); a derived value is
% marked computed, with its formula as text; a blank source reads "not entered". Nothing when the values of the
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
        if ischar(v) && strcmp(d.type, 'choice')
            v = gbd.ui.choiceName(d.id, v, lang);           % a choice by its name
        end
        if isempty(v)
            [value, cls] = deal('—', 'num');                % an input not filled
        else
            [value, cls] = valueHtml(v, tableNumber(lang));
            value = [value esc(infReason(v, lang, 'unbounded'))]; %#ok<AGROW>
        end
        if strcmp(d.kind, 'derived')
            from = [T.src_computed ': ' gbd.ui.texText(d.formula_tex, lang)];
        elseif isfield(src, d.id) && ~isempty(src.(d.id))
            from = gbd.report.sourceText(src.(d.id), lang);
        else
            from = T.src_none;
        end
        rows{j} = sprintf(['<tr id="param-%s"><td>%s</td><td class="%s">%s</td><td class="unit">%s</td>' ...
            '<td class="src">%s</td></tr>\n'], d.id, gbd.ui.symbolHtml(d.id, lang), cls, value, ...
            esc(d.unit), prose(from));
    end
    parts{end + 1} = sprintf('<h3>%s</h3>\n<table>\n%s\n<tbody>\n%s</tbody>\n</table>\n', ...
        esc(T.(sprintf('ui_step%d', k))), head, [rows{:}]); %#ok<AGROW>
    if k == 1
        parts{end + 1} = flatRating(P, lang, T); %#ok<AGROW>
    end
end
parts{end + 1} = sprintf('</section>\n');
s = [parts{:}];
end

function s = productionPages(res, lang)
% The pages that show how the parts of the design are made (section production-pages): the
% tools of the group production in menu order, each with what it shows. Nothing without a
% design, whose parts they need.
s = '';
if ~isequal(res.ok, true)
    return
end
G = gbd.tools.catalog();
G = G(strcmp({G.group}, 'production'));
rows = cell(1, numel(G));
for k = 1:numel(G)
    rows{k} = sprintf('<tr><td>%s</td><td>%s</td></tr>\n', esc(G(k).(['title_' lang])), ...
        prose(G(k).(['summary_' lang])));
end
s = sprintf(['<section class="card" id="production-pages">\n<h2>%s</h2>\n<p>%s</p>\n<table>\n<tbody>\n%s' ...
    '</tbody>\n</table>\n</section>\n'], esc(gbd.ui.str('html_production', lang)), ...
    prose(gbd.ui.str('html_production_text', lang)), [rows{:}]);
end

function s = flatRating(P, lang, T)
% The flat rating of the engine for the aircraft, after the inputs of step 1, when the
% power the aircraft needs or a rating is given: what it is computed from and its
% sources (flat_report_intro), then its rows (gbd.ui.flatRatingRows: label, value, unit;
% a value not known as the row's word) and the notes that apply. A text written from a
% number (the row's number: the hottest day a rating holds, ISA+19.9967 °C, and the power
% the engine gives on the hottest day in the text of an engine that falls short) is
% written again here with six significant digits, as the table's other numbers.
% Every number is rounded as its row says (round), a bound inward: the power typed in as
% shown is one the engine gives, which 1266.38 for 1266.3753 kW would not be.
s = '';
if ~any(cellfun(@(id) isfield(P, id) && isnumeric(P.(id)) && isscalar(P.(id)) && ~isnan(P.(id)), ...
        {'P_req_kW', 'flat_pct'}))
    return
end
F = gbd.phys.flatRatingOf(P);
[R, notes] = gbd.ui.flatRatingRows(F, P, lang);
if isempty(R)
    return
end
rows = cell(1, numel(R));
for j = 1:numel(R)
    r = R(j);
    num = @(x) gbd.ui.fmt(x, lang, 'Significant', 6, 'Round', r.round);
    if ischar(r.value) && ~isnan(r.number)       % ISA+19.9967 °C, ISA−25 °C
        [value, cls] = deal(esc(gbd.ui.isaText(r.number, num)), 'txt');
    elseif ischar(r.value)
        [value, cls] = deal(esc(r.value), 'txt');
    elseif isnan(r.value) && ~isnan(r.number)    % the engine falls short: its power on the day
        [value, cls] = deal(esc(sprintf(T.flat_none_insufficient, num(r.number))), 'txt');
    elseif isnan(r.value)
        [value, cls] = deal(esc(r.none), 'txt');
    else
        [value, cls] = deal(numberHtml(r.value, lang, num), 'num');
    end
    rows{j} = sprintf('<tr><td>%s</td><td class="%s">%s</td><td class="unit">%s</td></tr>\n', ...
        prose(r.label), cls, value, esc(r.unit));
end
notes = cellfun(@(t) sprintf('<p class="notice">%s</p>\n', prose(t)), notes, 'UniformOutput', false);
s = sprintf(['<h3 id="flat-rating">%s</h3>\n<p>%s</p>\n<table>\n<thead><tr><th>%s</th>' ...
    '<th class="num">%s</th><th>%s</th></tr></thead>\n<tbody>\n%s</tbody>\n</table>\n%s'], ...
    esc(T.flat_report_title), esc(T.flat_report_intro), esc(T.html_parameter), esc(T.html_value), ...
    esc(T.html_unit), [rows{:}], [notes{:}]);
end

function s = contents(E, lang, T)
if isempty(E)
    s = sprintf('<section class="card">\n<p class="muted">%s</p>\n</section>\n', esc(T.html_no_trace));
    return
end
items = cell(1, numel(E));
for k = 1:numel(E)
    items{k} = sprintf('<li><a href="#%s">%s</a> %s</li>\n', esc(E(k).id), ...
        prose(E(k).(['title_' lang])), verdict(E(k).checks, T, lang));
end
s = sprintf('<nav class="card">\n<h2>%s</h2>\n<ol>\n%s</ol>\n</nav>\n', esc(T.html_steps), [items{:}]);
end

function img = formulaImage(e, k, folder, code, lang)
% The formula image of entry k, folder/img/NN_<id>.png, or folder/img/<code>_NN_<id>.png
% for an entry of the candidate with that code (in lower case; '' for the shown trace),
% its numbers with the decimal mark of lang (gbd.ui.texLocal),
% shown at half its pixel width (texImage draws at twice the screen resolution); [] for
% an entry without a formula.
img = [];
if isempty(strtrim(e.formula_tex))
    return
end
name = sprintf('%02d_%s.png', k, regexprep(e.id, '\W', '_'));
if ~isempty(code)
    name = [code '_' name];
end
png = fullfile(folder, 'img', name);
gbd.io.writeAtomic(png, @(tmp) gbd.report.texImage(gbd.ui.texLocal(e.formula_tex, lang), tmp));
info = imfinfo(png);
img = struct('src', ['img/' name], 'width', round(info.Width / 2));
end

function s = verdict(checks, T, lang)
% Badge of an entry in the list of steps (gbd.trace.checkStates): a check not evaluated
% (an infinite value) is neither passed nor failed.
[~, ~, v] = gbd.trace.checkStates(checks);
switch v
    case 'none'
        s = sprintf('<span class="badge none">%s</span>', esc(T.html_no_checks_short));
    case 'pass'
        s = sprintf('<span class="badge pass">%s</span>', esc(gbd.ui.stateWord(v, lang)));
    case 'fail'
        s = sprintf('<span class="badge fail">%s</span>', esc(gbd.ui.stateWord(v, lang)));
    otherwise
        s = sprintf('<span class="badge na">%s</span>', esc(gbd.ui.stateWord(v, lang)));
end
end

function removeEarlierReport(folder)
% Deletes the index.html of an earlier report in folder and its own formula images,
% img/NN_<id>.png and img/<code>_NN_<id>.png (formulaImage: two digits, an underscore
% and an entry id written in lower-case letters, digits and underscores, after a code in
% lower-case letters and digits and an underscore), and its picture of the failure analysis;
% any other file stays.
if isfile(fullfile(folder, 'index.html'))
    delete(fullfile(folder, 'index.html'));
end
for f = reshape(dir(fullfile(folder, 'img', '*.png')), 1, [])
    if ~f.isdir && (strcmp(f.name, 'failure_tree.png') || ...
            ~isempty(regexp(f.name, '^([a-z0-9]+_)?\d{2}_[a-z][a-z0-9_]*\.png$', 'once')))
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
    '#arch-compare a{color:#1b3b63}tr.shown td{font-weight:600}' newline ...
    '.badge.none{background:#eef0f3;color:#5b6675}' newline ...
    '.badge.error{background:#fdecea;color:#b42318}.badge.warning{background:#fff4dd;color:#9a6700}' ...
    '.badge.info{background:#e8f0fb;color:#1b3b63}' newline ...
    'footer{color:#5b6675;font-size:12.5px;margin-top:20px}' newline];
end
