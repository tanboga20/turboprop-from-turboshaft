classdef MaterialsPage < gbd.tools.Page
%MATERIALSPAGE The page of the tool Materials (Malzemeler), design.materials.
%   P = gbd.tools.design.MaterialsPage(parent, ctx) is the page of design.materials in parent, the panel
%   the shell gives it, with ctx the shell (or a stand-in).
%
%   One table with a row for every part, the heaviest first (gbd.mat.rows): how many there are and their mass,
%   its material and treatment, why it was taken and what could take its place, with the mass that
%   would save. A click on a row opens everything about it below the row: what decides in this
%   part, the alloy, its treatments, its conditions, every other material with the reason it was not
%   taken, and the sources. A box above the table names the steel of the bearings and what it does to
%   their life (gbd.mat.bearingSteel). The materials of the main parts are inputs: the row leads there.
%
%   Besides the methods of gbd.tools.Page:
%     press(P, name)      a press on the page: 'row:<id>' opens or closes a row, 'input:<id>' goes to
%                         the input, 'inputs' to the first one

    properties (SetAccess = private)
        Lead                    % gbd.tools.HtmlPart: who chose the materials, or why there are none
        Steel                   % gbd.tools.HtmlPart: the steel of the bearings
        Table                   % gbd.tools.HtmlPart: the parts
        Rows = struct([])       % gbd.mat.rows of the design shown
        Open = ''               % the id of the row that is open
    end

    properties (Access = private)
        Notes                   % what the numbers below the table are worth
        Of = ''                 % the design the rows belong to
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
    end

    methods
        function P = MaterialsPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.materials');
            g = uigridlayout(P.Root, [5 1], 'RowHeight', {'fit', 'fit', 'fit', 'fit', 'fit'}, 'Padding', [14 12 14 14], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            t = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, t, 'Text', 'matpage_intro');
            P.Lead = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.Steel = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.Table = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.Notes = uilabel(g, 'WordWrap', 'on', 'FontSize', 12, 'FontColor', P.MUTED, 'Text', '');
            refresh(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            refresh(P);
        end

        function designChanged(P)
            refresh(P);
            notify(P, 'ExportsChanged');
        end

        function shown(P, isShown)
            if isShown
                refresh(P);
            end
        end

        function press(P, name)
            if startsWith(name, 'row:')
                id = name(5:end);
                if strcmp(P.Open, id)
                    id = '';
                end
                P.Open = id;
                refresh(P);
            elseif startsWith(name, 'input:')
                goToInput(P.Ctx, name(7:end));
            elseif strcmp(name, 'inputs')
                first = gbd.mat.inputs();
                goToInput(P.Ctx, first(1).id);
            end
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.materials(designResult(P.Ctx));
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.materials(designResult(P.Ctx));
            end
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
            if isempty(id) && isempty(rowsOf(P))
                id = 'matpage_old';
            end
        end
    end

    methods (Access = private)
        function R = rowsOf(P)
            % The rows of the design shown, worked out once for each design.
            res = designResult(P.Ctx);
            key = 'none';
            if ~isempty(res) && isequal(res.ok, true) && isfield(res, 'materials')
                key = sprintf('%.12g %s', gbd.arch.massOf(res.R.best), ...
                    jsonencode(structfun(@(m) {m.grade, m.user, m.ok}, res.materials, 'UniformOutput', false)));
            end
            if ~strcmp(key, P.Of)
                P.Rows = struct([]);
                if ~strcmp(key, 'none')
                    P.Rows = gbd.mat.rows(res);
                end
                P.Of = key;
            end
            R = P.Rows;
        end

        function refresh(P)
            lang = language(P.Ctx);
            R = rowsOf(P);
            [html, tone] = leadHtml(designResult(P.Ctx), R, designStale(P.Ctx), lang);
            show(P.Lead, ['<div class="box ' tone '">' html '</div>'], css(), @(w) 40 + 20 * ceil(numel(html) * 6 / w));
            P.Steel.Component.Visible = ~isempty(R);
            P.Table.Component.Visible = ~isempty(R);
            P.Notes.Visible = ~isempty(R);
            if isempty(R)
                return
            end
            [html, n] = steelHtml(designResult(P.Ctx), lang);
            show(P.Steel, ['<div class="box">' html '</div>'], css(), @(w) 60 + 40 * n + 20 * ceil(numel(html) * 6 / w));
            body = tableHtml(R, P.Open, lang);
            show(P.Table, body, css(), @(w) 60 * numel(R) + 700 * ~isempty(P.Open) * 900 / w);
            P.Notes.Text = strjoin(cellfun(@(k) gbd.ui.str(['matpage_note_' k], lang), {'open', 'small', 'ranks'}, ...
                'UniformOutput', false), ' ');
        end
    end
end

% ================================================================ local functions

function [s, tone] = leadHtml(res, R, stale, lang)
% Who chose the materials, or why there is nothing to show.
T = @(key, varargin) gbd.ui.esc(sprintf(gbd.ui.str(['matpage_' key], lang), varargin{:}));
tone = '';
if isempty(R)
    key = 'none';
    if ~isempty(res) && isequal(res.ok, true)
        key = 'old';
    end
    s = ['<p class="big">' T(key) '</p>'];
    return
end
s = '';
if stale
    tone = 'warn';
    s = ['<p class="warn">' T('stale') '</p>'];
end
M = R(strcmp({R.kind}, 'main'));
n = nnz([M.user]);
who = T('lead_some', gbd.ui.fmt(n, lang));
if n == 0
    who = T('lead_auto');
elseif n == numel(M)
    who = T('lead_user');
end
s = [s '<p class="big">' who '</p>'];
if n < numel(M)
    flown = isfield(res.params, 'mat_flown') && strcmp(res.params.mat_flown, 'yes');
    keys = {'lead_any', 'lead_flown'};
    s = [s '<p>' T(keys{1 + flown}) '</p>'];
end
bad = M(~[M.ok]);
if ~isempty(bad)
    tone = 'warn';
    s = [s '<p class="warn">' T('lead_bad', strjoin({bad.(['name_' lang])}, ', ')) '</p>'];
end
s = [s '<p><a class="go" data-click="inputs" tabindex="0">' T('to_inputs') '</a></p>'];
end

function [s, n] = steelHtml(res, lang)
% The steel of the bearings, a line for those of the shafts and one for those of the planets.
T = @(key) gbd.ui.esc(gbd.ui.str(['matpage_' key], lang));
B = gbd.mat.bearingSteel(res);
n = numel(B);
s = ['<p class="big">' T('steel_head') '</p>'];
for b = B
    s = [s '<p><b>' gbd.ui.esc([b.(['name_' lang]) ': ' b.(['steel_' lang])]) '</b>. ' gbd.ui.esc(b.(['text_' lang])) ...
        ' <a class="go" data-click="input:' b.input '" tabindex="0">' T('steel_to_input') '</a>' ]; %#ok<AGROW>
    if ~isempty(b.source)
        s = [s '<br><small>' gbd.ui.esc(b.source) '</small>']; %#ok<AGROW>
    end
    s = [s '</p>']; %#ok<AGROW>
end
s = [s '<p>' T('steel_note') '</p>'];
end

function s = tableHtml(R, open, lang)
% The rows of the parts, the open one with everything about it below.
T = @(key, varargin) gbd.ui.esc(sprintf(gbd.ui.str(['matpage_' key], lang), varargin{:}));
kg = @(x) gbd.ui.fmt(x, lang, 'Decimals', 1 + (x < 1) + (x < 0.01));
s = ['<table class="parts"><thead><tr><th>' strjoin(cellfun(@(k) T(k), {'col_part', 'col_kg', 'col_material', 'col_why', ...
    'col_else'}, 'UniformOutput', false), '</th><th>') '</th></tr></thead><tbody>'];
for r = R
    at = @(f) r.([f '_' lang]);
    on = strcmp(r.id, open);
    if r.qty == 1
        many = T('piece');
    elseif isnan(r.qty)
        many = T('open');
    else
        many = T('pieces', gbd.ui.fmt(r.qty, lang));
    end
    mass = '–';
    if ~isnan(r.kg)
        mass = ['<b>' kg(r.kg) '</b> kg'];
    end
    material = ['<b>' gbd.ui.esc(at('material')) '</b>'];
    if ~isempty(at('family'))
        material = [material '<br><small>' gbd.ui.esc(at('family')) '</small>']; %#ok<AGROW>
    end
    if r.user
        material = [material ' <span class="tag">' T('yours') '</span>']; %#ok<AGROW>
    end
    if ~isempty(r.treatment)
        material = [material '<br><small>' gbd.ui.esc(strjoin({r.treatment.(['name_' lang])}, ', ')) '</small>']; %#ok<AGROW>
    end
    s = [s '<tr class="row ' classOf(on, r.ok) '" data-click="row:' r.id '" tabindex="0"><td><span class="turn">' ...
        char(9656 + 6 * on) '</span><b>' gbd.ui.esc(at('name')) '</b><br><small>' many '</small></td><td class="num">' mass ...
        '</td><td>' material '</td><td>' gbd.ui.esc(first(at('why'), lang)) '</td><td>' elseText(r, lang, T, kg) '</td></tr>']; %#ok<AGROW>
    if on
        s = [s '<tr class="more"><td colspan="5">' detail(r, lang, T, kg) '</td></tr>']; %#ok<AGROW>
    end
end
s = [s '</tbody></table>'];
end

function s = classOf(on, ok)
words = {'on', 'bad'};
s = strjoin(words([on, ~ok]), ' ');
end

function s = first(text, lang)
% The first sentence of a reason, without the one that says which materials were looked at.
text = strtrim(strrep(text, gbd.ui.str('materials_reason_flown_only', lang), ''));
s = regexp(text, '^.*?[.!?](?=\s+[A-ZÇĞİÖŞÜ]|$)', 'match', 'once');
if isempty(s)
    s = text;
end
end

function s = elseText(r, lang, T, kg)
% The material that would save most, else the one that costs least mass, and the mass it is about.
if isempty(r.others)
    s = T('no_other');
    return
end
o = r.others(1);
s = [gbd.ui.esc(o.(['name_' lang]))];
if ~isnan(o.saves)
    s = massText(o, lang, T, kg);
end
s = ['<b>' s '</b><br><small>' gbd.ui.esc(first(o.(['why_' lang]), lang)) '</small>'];
end

function s = massText(o, lang, T, kg)
name = o.(['name_' lang]);
if abs(o.saves) < 0.005
    s = T('same', name);
elseif o.saves > 0
    s = T('lighter', name, kg(o.saves));
else
    s = T('heavier', name, kg(-o.saves));
end
end

function s = detail(r, lang, T, kg)
% Everything about a part.
at = @(f) gbd.ui.esc(r.([f '_' lang]));
block = @(key, text) ['<h3>' T(key) '</h3>' text];
s = '';
if ~isempty(at('decides'))
    s = [s block('head_decides', ['<p>' at('decides') '</p>'])];
end
text = ['<p>' strjoin(filled({['<b>' at('material') '</b>'], at('family'), at('condition')}), ', ') '</p>'];
if ~isempty(at('note'))
    text = [text '<p>' at('note') '</p>'];
end
s = [s block('head_material', text)];
if ~isempty(at('why'))
    s = [s block('head_why', ['<p>' at('why') '</p>'])];
end
if ~isempty(at('proof')) && ~r.user
    s = [s '<p>' at('proof') '</p>'];
end
if ~isempty(r.treatment)
    text = arrayfun(@(t) ['<li><b>' gbd.ui.esc(t.(['name_' lang])) '</b>: ' gbd.ui.esc(t.(['effect_' lang])) '</li>'], ...
        r.treatment, 'UniformOutput', false);
    s = [s block('head_treatment', ['<ul>' strjoin(text, '') '</ul>'])];
end
if ~isempty(r.checks)
    text = arrayfun(@(c) checkText(c, lang, T), r.checks, 'UniformOutput', false);
    s = [s block('head_checks', ['<ul class="checks">' strjoin(text, '') '</ul>'])];
end
if ~isempty(r.others)
    text = '';
    for o = r.others
        diff = '–';
        if ~isnan(o.saves)
            diff = ['<b>' signed(-o.saves, kg) '</b> kg'];
        end
        text = [text '<tr><td><b>' gbd.ui.esc(o.(['name_' lang])) '</b></td><td class="num">' diff '</td><td>' ...
            gbd.ui.esc(o.(['why_' lang])) '</td></tr>']; %#ok<AGROW>
    end
    s = [s block('head_else', ['<table class="others"><tr><th>' T('col_material_only') '</th><th>' T('col_diff') '</th><th>' ...
        T('col_not') '</th></tr>' text '</table>'])];
end
if ~isempty(r.sources)
    text = arrayfun(@(q) sourceText(q, lang), r.sources, 'UniformOutput', false);
    s = [s block('head_sources', ['<ul class="sources">' strjoin(text, '') '</ul>'])];
end
if ~isempty(r.input)
    s = [s '<p><a class="go" data-click="input:' r.input '" tabindex="0">' T('change') '</a></p>'];
end
end

function c = filled(c)
c = c(~cellfun(@isempty, c));
end

function s = signed(x, kg)
s = kg(abs(x));
if abs(x) < 0.005
    s = '0';
elseif x > 0
    s = ['+' s];
else
    s = [char(8722) s];
end
end

function s = checkText(c, lang, T)
[mark, word] = deal('ok', 'kept');
if ~c.pass
    [mark, word] = deal('no', 'broken');
elseif ~c.sure
    [mark, word] = deal('unsure', 'unsure');
end
s = ['<li class="' mark '">' gbd.ui.esc(c.(['text_' lang])) ' <small>(' T(word) ')</small></li>'];
end

function s = sourceText(q, lang)
s = gbd.ui.esc(q.(['text_' lang]));
if ~isempty(q.page)
    s = [s ' (' gbd.ui.esc(q.page) ')'];
end
if startsWith(q.url, 'http')
    s = [s '<br><small>' gbd.ui.esc(q.url) '</small>'];
end
s = ['<li>' s '</li>'];
end

function s = css()
s = ['.box{background:#fff;border:1px solid #dbe1ea;border-left:4px solid #2f6fc4;border-radius:6px;padding:10px 14px}' ...
    '.box.warn{border-left-color:#b26a00}.big{font-size:15px;font-weight:600;margin:0 0 4px}.box p{margin:4px 0}.warn{color:#8a4b00}' ...
    '.box.warn .warn{font-weight:600}.go{color:#1f5fae;text-decoration:underline;cursor:pointer}' ...
    'table{border-collapse:collapse;width:100%}.parts{background:#fff;border:1px solid #dbe1ea;table-layout:fixed}' ...
    'th{text-align:left;font-size:12px;font-weight:600;color:#51606f;background:#f1f4f8;padding:6px 8px;border-bottom:1px solid #dbe1ea}' ...
    'td{vertical-align:top;padding:7px 8px;border-bottom:1px solid #e8edf3;font-size:13px;line-height:1.35;overflow-wrap:break-word}' ...
    'small{color:#51606f;font-size:12px}.parts>thead th:nth-child(1){width:19%}.parts>thead th:nth-child(2){width:10%;text-align:right}' ...
    '.parts>thead th:nth-child(3){width:19%}.parts>thead th:nth-child(4){width:25%}.num{text-align:right;white-space:nowrap}' ...
    '.row{cursor:pointer}.row:hover,.row:focus{background:#f3f7fd;outline:none}.row.on{background:#e8f0fb}.row.bad td:first-child{' ...
    'box-shadow:inset 4px 0 0 #b3261e}.turn{display:inline-block;width:14px;color:#1f5fae}.tag{background:#e8f0fb;color:#1f5fae;' ...
    'border-radius:3px;padding:0 5px;font-size:11.5px;white-space:nowrap}.more>td{background:#fafbfd;padding:4px 16px 12px}' ...
    'h3{font-size:13px;margin:12px 0 3px;color:#1f3a5f}.more p{margin:3px 0}ul{margin:3px 0;padding-left:18px}li{margin:2px 0}' ...
    '.checks{list-style:none;padding-left:0}.checks li{padding-left:20px;position:relative}.checks li:before{position:absolute;left:2px;' ...
    'content:"✓";color:#1d7a3a;font-weight:700}.checks li.no:before{content:"✗";color:#b3261e}.checks li.unsure:before{content:"~";' ...
    'color:#b26a00}.others th:nth-child(1){width:22%}.others th:nth-child(2){width:14%;text-align:right}.others{table-layout:fixed}' ...
    '@media(max-width:620px){td,th{padding:6px 5px}td{font-size:12.5px}.parts>thead th:nth-child(2){width:11%}}'];
end
