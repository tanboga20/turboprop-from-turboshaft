function page = html(B, lang)
%HTML A report document as one HTML page, made to be printed on A4.
%   page = gbd.report.doc.html(B, lang) is the document B (gbd.report.doc.new) in lang,
%   'tr' or 'en': a whole UTF-8 page that needs no other file, its drawings PNG images
%   inside it, its formulas typeset text (MathML). In this order:
%     - the kicker, the title and the lead, the short answer;
%     - with joined documents a list of contents whose lines lead to the chapters;
%     - the nine sections, numbered; one without a block says why it is empty. A document
%       with chapters leaves out its own empty sections;
%     - the appendix, when it has a block;
%     - the chapters, each with its lead and its nine sections;
%     - the glossary: the abbreviations, symbols, standards and terms of these pages with their
%       explanations (gbd.terms.section), as paper has no word to click.
%   On paper the head of a table comes again on every page it runs over, no row, formula,
%   drawing or check is cut in two, and every page has the foot of the document and its
%   number. The headings give the PDF its bookmarks (gbd.report.printPdf, 'Bookmarks').
%   A drawing or a formula that fails is a line that names it and says why.
%   The page holds no date, so the same document gives the same page.
%   Errors: gbd:report:lang for another language; gbd:report:doc for an unknown block.

if ~any(strcmp(lang, {'tr', 'en'}))
    error('gbd:report:lang', 'lang must be ''tr'' or ''en''.');
end
lang = char(lang);
T = gbd.ui.str(lang);
title = B.(['title_' lang]);
body = {sprintf('<header>\n<p class="kicker">%s</p>\n<h1>%s</h1>\n</header>\n', esc(B.(['kicker_' lang])), ...
    esc(title)), leadHtml(B, lang, T)};
if isempty(B.parts)
    body{end + 1} = [sectionsHtml(B, '', lang, T, false), appendixHtml(B, '', lang, T)];
else
    body{end + 1} = contentsHtml(B, lang, T);
    body{end + 1} = sectionsHtml(B, '', lang, T, true);
    for k = 1:numel(B.parts)
        p = B.parts{k};
        body{end + 1} = sprintf('<header class="chapter" id="part%d">\n<h1>%s</h1>\n</header>\n%s%s', k, ...
            esc(p.(['title_' lang])), leadHtml(p, lang, T), ...
            [sectionsHtml(p, sprintf('part%d-', k), lang, T, false), ...
            appendixHtml(p, sprintf('part%d-', k), lang, T)]); %#ok<AGROW>
    end
end
body{end + 1} = gbd.terms.section([body{:}], lang);
page = [sprintf('<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n', lang), ...
    sprintf('<meta name="viewport" content="width=device-width, initial-scale=1">\n<title>%s</title>\n', esc(title)), ...
    '<style>', newline, styles(B, lang, T), gbd.terms.html('css'), newline, '</style>', newline, '</head>', newline, '<body>', newline, ...
    '<main>', newline, body{:}, '</main>', newline, '</body>', newline, '</html>', newline];
end

% ---------------------------------------------------------------- the parts of the page

function s = leadHtml(B, lang, T)
% The short answer in a box of its own; nothing without one.
s = '';
if ~isempty(B.lead)
    s = sprintf('<section class="lead">\n%s</section>\n', blocksHtml(B.lead, 0, lang, T));
end
end

function s = appendixHtml(B, prefix, lang, T)
% The details after the last section; nothing without one.
s = '';
if ~isempty(B.appendix)
    s = sprintf('<section class="card appendix" id="%sappendix">\n<h2>%s</h2>\n%s</section>\n', prefix, ...
        esc(T.doc_appendix), blocksHtml(B.appendix, 0, lang, T));
end
end

function s = contentsHtml(B, lang, T)
% The chapters, each a line that leads to it.
items = cell(1, numel(B.parts));
for k = 1:numel(B.parts)
    items{k} = sprintf('<li><a href="#part%d">%s</a></li>\n', k, esc(B.parts{k}.(['title_' lang])));
end
s = sprintf('<nav class="card">\n<h2>%s</h2>\n<ol>\n%s</ol>\n</nav>\n', esc(T.doc_contents), [items{:}]);
end

function s = sectionsHtml(B, prefix, lang, T, filledOnly)
% The nine sections; with filledOnly those that have a block.
parts = cell(1, numel(B.sections));
drawn = 0;                                          % the drawings are numbered through
for k = 1:numel(B.sections)
    c = B.sections(k);
    if isempty(c.blocks)
        if filledOnly
            continue
        end
        inner = sprintf('<p class="empty">%s</p>\n', prose(c.(['why_' lang])));
    else
        [inner, drawn] = blocksHtml(c.blocks, drawn, lang, T);
    end
    parts{k} = sprintf('<section class="card" id="%s%s">\n<h2>%d. %s</h2>\n%s</section>\n', prefix, c.id, k, ...
        esc(c.(['title_' lang])), inner);
end
s = [parts{:}];
end

function [s, drawn] = blocksHtml(blocks, drawn, lang, T)
% The blocks one after the other; drawn counts the drawings of the document so far.
parts = cell(1, numel(blocks));
bare = cellfun(@(b) strcmp(b.kind, 'formula') && isempty(b.(['text_' lang])) && isempty(b.(['tex_' lang])), blocks);
second = false(1, numel(blocks));                   % the second of two formulas side by side
for k = 2:numel(blocks)
    second(k) = bare(k) && bare(k - 1) && ~second(k - 1);
end
for k = 1:numel(blocks)
    b = blocks{k};
    switch b.kind
        case 'text'
            parts{k} = textHtml(b, lang);
        case 'list'
            items = cellfun(@(t) sprintf('<li>%s</li>\n', prose(t)), b.(['items_' lang]), 'UniformOutput', false);
            parts{k} = sprintf('<ul class="%s">\n%s</ul>\n', b.style, [items{:}]);
        case 'table'
            parts{k} = tableHtml(b, lang, T);
        case 'formula'
            parts{k} = formulaHtml(b, lang, T);
        case 'figure'
            drawn = drawn + 1;
            parts{k} = figureHtml(b, drawn, lang, T);
        case 'check'
            parts{k} = checkHtml(b, lang, T);
        otherwise
            error('gbd:report:doc', 'A report has no block of the kind ''%s''.', b.kind);
    end
    if second(k)
        parts{k} = [parts{k} '</div>' newline];
    elseif k < numel(blocks) && second(k + 1)
        parts{k} = ['<div class="pair">' newline parts{k}];
    end
end
s = [parts{:}];
end

% ---------------------------------------------------------------- the blocks

function s = textHtml(b, lang)
t = prose(b.(['text_' lang]));
color = strrep(b.state, '_', '');
switch b.style
    case 'heading'
        s = sprintf('<h3>%s</h3>\n', t);
    otherwise
        s = sprintf('<p class="%s">%s</p>\n', strtrim([b.style ' ' color]), t);
end
end

function s = tableHtml(b, lang, T)
% The head repeats on each page (thead); a 'group' column gives heading rows and a 'note'
% column a small line under its row.
W = b.W;
C = b.data;
if isa(C, 'function_handle')
    C = C(lang);
end
types = {W.type};
group = find(strcmp(types, 'group'), 1);
notes = find(strcmp(types, 'note'));
shown = find(~ismember(types, {'group', 'note'}));
head = cell(1, numel(shown));
for j = 1:numel(shown)
    w = W(shown(j));
    wide = '';
    if ~isempty(w.width)
        wide = sprintf(' style="width:%g%%"', w.width);
    end
    head{j} = sprintf('<th%s%s>%s</th>', classOf(w.type), wide, prose(w.(['label_' lang])));
end
rows = cell(1, size(C, 1));
last = '';
for i = 1:size(C, 1)
    lead = '';
    if ~isempty(group)
        name = byLang(C{i, group}, lang);
        if i == 1 || ~strcmp(name, last)
            lead = sprintf('<tbody class="keep"><tr class="group"><td colspan="%d">%s</td></tr>\n', numel(shown), prose(name));
        end
        last = name;
    end
    cells = cell(1, numel(shown));
    for j = 1:numel(shown)
        cells{j} = cellHtml(C{i, shown(j)}, W(shown(j)).type, b.cause, lang, T);
    end
    small = cellfun(@(x) byLang(x, lang), C(i, notes), 'UniformOutput', false);
    small = small(~cellfun(@isempty, small));
    if isempty(small)
        line = ['<tr>' cells{:} '</tr>' newline];
    else
        line = sprintf('<tr class="top">%s</tr>\n<tr class="under"><td colspan="%d">%s</td></tr>\n', [cells{:}], ...
            numel(shown), strjoin(cellfun(@prose, small, 'UniformOutput', false), ' '));
    end
    if isempty(lead)
        lead = '<tbody class="keep">';
    end
    rows{i} = [lead line '</tbody>' newline];
end
if isempty(rows)
    rows = {sprintf('<tbody><tr><td colspan="%d" class="muted">—</td></tr></tbody>\n', numel(shown))};
end
s = sprintf('<table>\n<thead><tr>%s</tr></thead>\n%s</table>\n', [head{:}], [rows{:}]);
if ~isempty(b.(['title_' lang]))
    s = [sprintf('<h3>%s</h3>\n', prose(b.(['title_' lang]))) s];
end
if ~isempty(b.(['note_' lang]))
    s = [s sprintf('<p class="note">%s</p>\n', prose(b.(['note_' lang])))];
end
end

function s = cellHtml(x, type, cause, lang, T)
% A cell by the type of its column. A cell of text in a column of numbers is written as it is.
extra = '';
x = byLang(x, lang);
if strcmp(type, 'number') && (isnumeric(x) || islogical(x))
    s = numberText(double(x), cause, lang);
elseif strcmp(type, 'number')
    s = prose(x);
    extra = 'words';
elseif strcmp(type, 'symbol')
    s = symbolOf(x, lang, 'html');
elseif strcmp(type, 'state')
    s = esc(stateWord(x, T));
    extra = strrep(char(x), '_', '');
elseif isnumeric(x)
    s = numberText(double(x), cause, lang);
else
    s = prose(x);
end
s = sprintf('<td%s>%s</td>', classOf(type, extra), s);
end

function s = formulaHtml(b, lang, T)
% The sentence, the line in symbols, the line with the numbers, what each symbol is, the
% source.
s = '';
if ~isempty(b.(['text_' lang]))
    s = sprintf('<p>%s</p>\n', prose(b.(['text_' lang])));
end
try
    if ~isempty(b.(['tex_' lang]))
        s = [s texHtml(b.(['tex_' lang]), lang)];
        return
    end
    F = gbd.report.doc.fill(b.tpl, b.values, lang, 'Symbol', b.symbol, 'Unit', b.unit, 'Result', b.result);
    s = [s sprintf('<div class="formula">\n%s\n%s\n', F.symbols_html, F.numbers_html)];
    where = {};
    for name = F.used
        v = b.values(strcmp(b.values(:, 1), name{1}), :);
        label = v{1, 4 + strcmp(lang, 'en')};
        if ~isempty(label)
            where{end + 1} = sprintf('<span class="value">%s = %s</span>: %s', symbolOf(name{1}, lang, 'html'), ...
                withUnit(numberText(v{1, 2}, 'unbounded', lang), v{1, 3}), prose(label)); %#ok<AGROW>
        end
    end
    line = strjoin(where, '; ');
    if ~isempty(b.(['source_' lang]))
        line = regexprep([line ' &nbsp; ' prose(sprintf(T.doc_source, b.(['source_' lang])))], '^ &nbsp; ', '');
    end
    if ~isempty(line)
        s = [s sprintf('<p class="where">%s</p>\n', line)];
    end
    s = [s, '</div>', newline];
catch err
    s = [s sprintf('<p class="error">%s</p>\n', esc(sprintf(T.page_formula_error, err.message))), ...
        sourceHtml(b, lang, T)];
end
end

function s = sourceHtml(b, lang, T)
% The line that says where a formula comes from; nothing without a source.
s = '';
if ~isempty(b.(['source_' lang]))
    s = sprintf('<p class="where">%s</p>\n', prose(sprintf(T.doc_source, b.(['source_' lang]))));
end
end

function s = texHtml(tex, lang)
% A LaTeX line as an image (gbd.report.texImage).
file = [tempname '.png'];
remover = onCleanup(@() deleteIfThere(file));
gbd.report.texImage(gbd.ui.texLocal(tex, lang), file, 900);
info = imfinfo(file);
s = sprintf('<div class="formula"><img src="%s" width="%d" height="%d" alt=""></div>\n', gbd.report.pngUri(file), ...
    round(info.Width / 2), round(info.Height / 2));
end

function s = figureHtml(b, no, lang, T)
% The drawing with its number and title; one that fails is a line that names it.
title = b.(['title_' lang]);
try
    [src, wide, drawn] = imageOf(b.source, lang);
    if isempty(title)
        title = drawn;
    end
    s = sprintf('<img src="%s" width="%d" alt="%s">\n', src, wide, esc(title));
catch err
    name = sprintf(T.doc_figure, no, title);
    s = sprintf('<p class="error">%s</p>\n', esc(sprintf(T.doc_figure_error, strtrim(regexprep(name, ':\s*$', '')), err.message)));
    title = '';
end
if ~isempty(title)
    s = [s sprintf('<figcaption>%s</figcaption>\n', prose(sprintf(T.doc_figure, no, title)))];
end
if ~isempty(b.(['note_' lang]))
    s = [s sprintf('<p class="note">%s</p>\n', prose(b.(['note_' lang])))];
end
s = sprintf('<figure>\n%s</figure>\n', s);
end

function [src, wide, title] = imageOf(source, lang)
% A drawing function drawn on a hidden figure, an image file, or a function of the language
% alone that writes an image file and gives its path: its data URI, its width
% on the page [px] and the title the function gives.
title = '';
own = isa(source, 'function_handle') && nargin(source) == 1;
if own
    source = source(lang);                          % it writes its own file, read once
    remover = onCleanup(@() deleteIfThere(source));
end
if ~isa(source, 'function_handle')
    file = char(source);
    if ~isfile(file)
        error('gbd:report:doc', '%s', file);
    end
    info = imfinfo(file);
    wide = info(1).Width;
    src = gbd.report.pngUri(file);
    return                                          % remover then deletes a file of its own
end
fig = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 900 500], 'Color', 'w', ...
    'HandleVisibility', 'off');
closer = onCleanup(@() close(fig));
file = [tempname '.png'];
remover = onCleanup(@() deleteIfThere(file));
ax = axes('Parent', fig, 'FontSize', 11);
if nargout(source) == 0
    source(ax, lang);
else
    title = source(ax, lang);
    if ~(ischar(title) || isstring(title))
        title = '';
    end
end
if strcmp(lang, 'tr')                               % the numbers at the axes with a comma
    drawnow
    for a = reshape(findobj(fig, 'Type', 'axes'), 1, [])
        for r = {'XTick', 'YTick', 'ZTick'}
            words = a.([r{1} 'Label']);
            if strcmp(a.([r{1} 'LabelMode']), 'auto') && any(contains(cellstr(words), '.'))
                a.([r{1} 'Mode']) = 'manual';
                a.([r{1} 'Label']) = strrep(cellstr(words), '.', ',');
            end
        end
    end
end
exportgraphics(fig, file, 'Resolution', 150);
info = imfinfo(file);
wide = round(info.Width * 96 / 150);
src = gbd.report.pngUri(file);
end

function s = checkHtml(b, lang, T)
% The state and the label, the value against the limit, the reason, what it means and what
% to do.
c = b.check;
color = strrep(c.state, '_', '');
value = numberText(c.value, b.cause, lang);
limit = numberText(c.limit, 'unbounded', lang);
numbers = '';
if ~strcmp(value, '—') && ~strcmp(limit, '—')
    numbers = sprintf(esc(T.doc_check_numbers), withUnit(value, c.unit), withUnit(limit, c.unit));
elseif ~strcmp(value, '—')
    numbers = sprintf(esc(T.doc_check_value), withUnit(value, c.unit));
elseif ~strcmp(limit, '—')
    numbers = sprintf(esc(T.doc_check_limit), withUnit(limit, c.unit));
end
if ~isempty(numbers)
    numbers = sprintf(' <span class="numbers">%s</span>', numbers);
end
lines = {sprintf('<p class="head"><span class="state %s">%s</span> <strong>%s</strong>%s</p>\n', color, ...
    esc(T.(['page_state_' c.state])), prose(c.(['label_' lang])), numbers)};
for t = {c.(['reason_' lang]), b.(['meaning_' lang])}
    if ~isempty(t{1})
        lines{end + 1} = sprintf('<p>%s</p>\n', prose(t{1})); %#ok<AGROW>
    end
end
if ~isempty(b.(['next_' lang]))
    lines{end + 1} = sprintf('<p><strong>%s</strong> %s</p>\n', esc(T.doc_check_next), prose(b.(['next_' lang])));
end
s = sprintf('<div class="check %s">\n%s</div>\n', color, [lines{:}]);
end

% ---------------------------------------------------------------- helpers

function s = numberText(x, cause, lang)
% A number as the pages of the app write it; a dash for an unknown one.
if isempty(x) || all(isnan(double(x(:))))
    s = '—';
else
    s = esc(gbd.ui.valueText(double(x(:).'), lang, 'Cause', cause));
end
end

function s = withUnit(s, unit)
% A written number with its unit; a pure number has none, and degrees stand at the number.
if strcmp(unit, '°')
    s = [s unit];
elseif ~isempty(unit) && ~any(strcmp(unit, {'–', '-'}))
    s = [s ' ' esc(unit)];
end
end

function w = stateWord(id, T)
% The word of a state id: of a check, of a coverage item or of a production step.
w = '—';
for prefix = {'page_state_', 'page_coverage_', 'production_state_'}
    if ~isempty(id) && isfield(T, [prefix{1} char(id)])
        w = T.([prefix{1} char(id)]);
        return
    end
end
end

function c = classOf(type, extra)
% The class of a cell or heading: its type and the color of its state.
if nargin < 2
    extra = '';
end
names = struct('number', 'num', 'symbol', 'sym', 'state', 'state');
c = '';
if isfield(names, type)
    c = names.(type);
end
c = strtrim([c ' ' extra]);
if ~isempty(c)
    c = [' class="' c '"'];
end
end

function x = byLang(x, lang)
% A cell in the language: a pair {tr, en} gives one of the two.
if iscell(x)
    x = x{1 + strcmp(lang, 'en')};
end
if isstring(x)
    x = char(x);
end
end

function s = prose(t)
% A text with its symbols typeset and its lines kept; a web address stays as it is.
[links, words] = regexp(char(t), 'https?://[^\s,;)]+', 'match', 'split');
words = cellfun(@(w) strrep(gbd.ui.prose(w, 'html'), newline, '<br>'), words, 'UniformOutput', false);
s = words{1};
for k = 1:numel(links)
    s = [s '<span class="link">' esc(links{k}) '</span>' words{k + 1}]; %#ok<AGROW>
end
end

function s = esc(t)
s = gbd.ui.esc(t);
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end

function s = styles(B, lang, T)
% The style of the page: on the screen as the other pages of the app, on paper A4 with the
% foot and the page number at the bottom.
foot = @(t) regexprep(char(t), {'\\', '"', '<', '\s+'}, {'\\\\', '\\"', '\\3c ', ' '});
s = strjoin({
    '@page{size:A4;margin:16mm 16mm 18mm;'
    ['@bottom-left{content:"' foot(B.(['foot_' lang])) '";font:7.5pt "Segoe UI",Arial,sans-serif;color:#5b6675;text-align:left;width:80%}']
    ['@bottom-right{content:"' foot(T.doc_page) ' " counter(page) " / " counter(pages);font:7.5pt "Segoe UI",Arial,sans-serif;color:#5b6675}}']
    'body{margin:0;background:#f4f6f9;color:#1d2733;font:14px/1.5 "Segoe UI",Arial,sans-serif}'
    'main{max-width:900px;margin:0 auto;padding:24px 20px 40px}'
    '.kicker{margin:0;color:#5b6675;font-size:12.5px}'
    'h1{margin:2px 0 8px;font-size:24px;line-height:1.25}h2{margin:0 0 10px;font-size:17px}'
    'h3{margin:18px 0 6px;font-size:14.5px}h1,h2,h3{break-after:avoid}'
    'p{margin:6px 0;orphans:3;widows:3}p:has(+table),p:has(+.formula),p:has(+.pair),p:has(+ul){break-after:avoid}'
    '.card,.lead{background:#fff;border:1px solid #e3e7ed;border-radius:10px;padding:14px 18px;margin:14px 0}'
    '.lead{border-left:5px solid #1b5ca8}.big{font-size:20px;font-weight:600;margin:0 0 4px}'
    '.note,.where,.muted{color:#5b6675;font-size:12.5px}.empty{color:#5b6675}'
    'ul,ol{margin:4px 0;padding-left:22px}li{margin:3px 0}ul.note{color:#5b6675;font-size:12.5px}'
    'table{border-collapse:collapse;width:100%;margin:4px 0 10px}thead{display:table-header-group}'
    'tr,tbody.keep{break-inside:avoid}'
    'th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1.5px solid #c5ccd6;padding:4px 8px;vertical-align:bottom}'
    'td{padding:4px 8px;border-bottom:1px solid #e6e9ee;vertical-align:top}'
    'tr.top td{border-bottom:none;padding-bottom:0}tr.under td{color:#5b6675;font-size:12px;padding-top:0}'
    'tr.group td{font-weight:600;background:#eef2f7;break-after:avoid}'
    '.num{text-align:right;white-space:nowrap}.words{white-space:normal}.sym,td.state{white-space:nowrap}'
    '.formula{margin:8px 0 12px;padding:6px 12px;background:#f7f9fc;border-left:3px solid #c5ccd6;break-inside:avoid}'
    '.pair{display:flex;flex-wrap:wrap;gap:0 12px;break-inside:avoid}.pair .formula{flex:1 1 45%;margin:8px 0 10px}'
    '.head .numbers{color:#5b6675;margin-left:6px}'
    'mtd{text-align:left;padding:2px 0}.link{overflow-wrap:anywhere}'
    'math{font-size:16px;margin:8px 0;width:max-content;display:block math}math .result{font-weight:700}'
    '.value{white-space:nowrap}sub,sup{font-size:75%;line-height:0}.where{margin:4px 0 2px}'
    'figure{margin:10px 0 16px;break-inside:avoid}figcaption{color:#3b4654;font-size:13px;font-weight:600;margin-top:4px}'
    'img{max-width:100%;height:auto}'
    '.check{border-left:4px solid #c5ccd6;padding:4px 12px;margin:10px 0;break-inside:avoid}.check p{margin:3px 0}'
    '.check.pass{border-color:#16794a}.check.finding{border-color:#b42318}.check.notevaluated{border-color:#9a6700}'
    '.state{font-weight:600}.pass{color:#16794a}.finding,.error{color:#b42318}.notevaluated{color:#9a6700}'
    '.check.pass,.check.finding,.check.notevaluated{color:#1d2733}'
    '.appendix table,.appendix li{font-size:12.5px}'
    '.supported{color:#16794a}.partial{color:#9a6700}.unsupported{color:#b42318}'
    'nav a{color:#1b5ca8;text-decoration:none}'
    '@media print{body{background:#fff;font-size:9.5pt;line-height:1.42}main{max-width:none;padding:0}'
    '.card{border:none;border-radius:0;padding:0;margin:0 0 16px}.lead{border-radius:0;padding:8px 12px}'
    'h1{font-size:18pt}h2{font-size:13pt;border-bottom:1.5px solid #1b5ca8;padding-bottom:3px;margin-top:14px}h3{font-size:10.5pt}'
    '.big{font-size:14pt}.note,.where,.muted,tr.under td,ul.note{font-size:8.5pt}math{font-size:11pt}'
    '.appendix{break-before:page}.appendix table,.appendix li{font-size:8.5pt}'
    'header.chapter{break-before:page}}'}, newline);
s = [s newline];
end
