classdef StatusPage < gbd.tools.Page
%STATUSPAGE The page of the tool Status of the parts (Parçaların durumu), design.status.
%   P = gbd.tools.design.StatusPage(parent, ctx) is the page of design.status in parent, with ctx the
%   shell. It shows how far the design is: a table with a row per part and a column per step (size,
%   strength, finite element analysis, material, tolerances and drawing, CATIA), each cell a state in a
%   word and a color, and below it what is still to do, by what to press.
%
%   The app fills the table from its own records (gbd.status.facts, gbd.status.table), and the page
%   calculates nothing. A step whose results are those of something that has changed since reads "verify
%   again" and names the change. The finite element analyses are looked up last, once per design: that
%   takes a few seconds, and the rest of the table is there before.
%
%   Besides the methods of gbd.tools.Page:
%     press(P, name)      a click on a cell or a button: the id of the page to open
%     T = table(P)        the cells shown, those of gbd.status.table

    properties (SetAccess = private)
        Lead                    % gbd.tools.HtmlPart: how many steps are done
        Matrix                  % gbd.tools.HtmlPart: the table
        Title
        Todo                    % gbd.tools.HtmlPart: what comes next
    end

    properties (Access = private)
        Cells = []
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
        STATES = {'again', 'finding', 'uncertain', 'todo'}
        ACTIONS = {'calc', 'housing', 'fast', 'final', 'fea', 'conditions', 'materials', 'heat', 'dfm', 'edit', ...
            'box', 'draw', 'catia', ''}
    end

    methods
        function P = StatusPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.status');
            g = uigridlayout(parent, [5 1], 'RowHeight', {60, 200, 'fit', 200, '1x'}, 'Padding', [14 12 14 14], ...
                'RowSpacing', 10, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Lead = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.Matrix = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.Title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, P.Title, 'Text', 'statuspage_next');
            P.Todo = gbd.tools.HtmlPart(g, @(name) press(P, name));
            parts = {P.Lead.Component, P.Matrix.Component, P.Title, P.Todo.Component};
            for k = 1:4
                parts{k}.Layout.Row = k;
            end
            show(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            show(P);
        end

        function designChanged(P)
            if strcmp(currentTool(P.Ctx), P.Id)
                refresh(P);
            end
            notify(P, 'ExportsChanged');
        end

        function shown(P, isShown)
            if isShown
                refresh(P);
            end
        end

        function press(P, name)
            openTool(P.Ctx, name);
        end

        function T = table(P)
            T = P.Cells;
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                refresh(P);
                B = gbd.report.pages.status(designResult(P.Ctx), P.Cells);
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                refresh(P);
                [~, D] = gbd.report.pages.status(designResult(P.Ctx), P.Cells);
            end
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
        end
    end

    methods (Access = private)
        function refresh(P)
            % The table from the records of the app, first without the analyses that have to be looked up.
            L = statusLog(P.Ctx);
            F = gbd.status.facts(P.Ctx, L, true);
            if isempty(F.res)
                P.Cells = [];
            else
                if isempty(F.fea) || ~isempty(L.Left)
                    P.Cells = gbd.status.table(F, L);
                    show(P);
                    drawnow
                    catchUp(L);
                    F.fea = gbd.status.feaOf(F.res, F.store, F.snap.sized);
                end
                P.Cells = gbd.status.table(F, L);
            end
            show(P);
        end

        function show(P)
            lang = language(P.Ctx);
            has = ~isempty(P.Cells);
            P.Title.Visible = has;
            show(P.Lead, leadHtml(P.Cells, lang, P.STATES), css(), @(w) 40 + 21 * ceil(900 / w));
            show(P.Matrix, matrixHtml(P.Cells, lang), css(), @(w) 60 + has * 340);
            [html, n] = todoHtml(P, lang);
            show(P.Todo, html, css(), @(w) 30 + n * 60 * ceil(700 / w));
        end

        function [html, n] = todoHtml(P, lang)
            % What comes next: a block per thing to press, with the steps it brings up to date and why.
            [html, n] = deal('', 0);
            if isempty(P.Cells)
                return
            end
            T = P.Cells(:).';
            open = T(ismember({T.state}, P.STATES));
            if isempty(open)
                html = ['<p class="line">' gbd.ui.esc(gbd.ui.str('statuspage_next_none', lang)) '</p>'];
                return
            end
            for act = P.ACTIONS
                x = open(strcmp({open.act}, act{1}));
                if isempty(x)
                    continue
                end
                n = n + 1;
                html = [html, blockHtml(x, lang)]; %#ok<AGROW>
            end
        end
    end
end

% ---------------------------------------------------------------- the texts

function s = leadHtml(T, lang, states)
% How many steps are done and how many are not.
of = @(t) t{1 + strcmp(lang, 'en')};
T_ = @(key, varargin) gbd.ui.esc(of(gbd.calc.shared.say(['statuspage_' key], varargin{:})));
if isempty(T)
    s = ['<p class="lead">' T_('empty') '</p><button data-click="design.engine">' T_('open_engine') '</button>'];
    return
end
state = {T.state};
all_ = nnz(~ismember(state, {'none', 'wait'}));
done = nnz(strcmp(state, 'done'));
if done == all_
    t = T_('sum_all');
else
    t = T_('sum_done', all_, done);
end
for k = 1:numel(states)
    n = nnz(strcmp(state, states{k}));
    if n > 0
        t = [t ' ' T_(['sum_' states{k}], n)]; %#ok<AGROW>
    end
end
s = ['<p class="lead">' t '</p><p class="line">' T_('lead_click') '</p>'];
end

function s = matrixHtml(T, lang)
% The table: each cell with a step is a button that opens its page.
s = '';
if isempty(T)
    return
end
[rows, columns] = gbd.status.steps();
name = @(x) gbd.ui.esc(x.(['name_' lang]));
s = ['<table><thead><tr><th>' gbd.ui.esc(gbd.ui.str('statuspage_col_part', lang)) '</th>'];
for c = columns
    s = [s '<th>' name(c) '</th>']; %#ok<AGROW>
end
s = [s '</tr></thead><tbody>'];
for r = 1:size(T, 1)
    s = [s '<tr><th scope="row">' name(rows(r)) '</th>']; %#ok<AGROW>
    for c = 1:size(T, 2)
        t = T(r, c);
        word = gbd.ui.esc(gbd.ui.str(['statuspage_state_' t.state], lang));
        tip = gbd.ui.esc(strtrim([t.(['why_' lang]) ' ' t.(['do_' lang])]));
        if isempty(t.page) || strcmp(t.state, 'none')
            s = [s '<td><span class="none" title="' tip '">' word '</span></td>']; %#ok<AGROW>
        else
            s = [s '<td><a class="chip ' t.state '" data-click="' t.page '" tabindex="0" title="' tip '">' word ...
                '</a></td>']; %#ok<AGROW>
        end
    end
    s = [s '</tr>']; %#ok<AGROW>
end
s = [s '</tbody></table>'];
end

function s = blockHtml(x, lang)
% The steps x with the same thing to press: what to press, the button to its page, and a line per
% reason with the parts it holds for.
esc = @gbd.ui.esc;
s = '<div class="block"><div class="head">';
page = x(1).page;
if isempty(x(1).act)
    s = [s '<b>' esc(gbd.ui.str('statuspage_state_uncertain', lang)) '</b>'];
else
    s = [s '<b>' esc(x(1).(['do_' lang])) '</b>'];
    go = sprintf(gbd.ui.str('statuspage_go', lang), pageTitle(page, lang));
    s = [s '<button data-click="' page '">' esc(go) '</button>'];
end
s = [s '</div>'];
[rows, columns] = gbd.status.steps();
key = arrayfun(@(t) [t.step '|' t.state '|' t.(['why_' lang])], x, 'UniformOutput', false);
[~, first, of] = unique(key, 'stable');
for k = 1:numel(first)
    t = x(first(k));
    parts = rows(ismember({rows.id}, {x(of == k).row}));
    step = columns(strcmp({columns.id}, t.step));
    s = [s '<div class="reason"><span class="mark ' t.state '">' esc(gbd.ui.str(['statuspage_state_' t.state], lang)) ...
        '</span><span><b>' esc(step.(['name_' lang])) '</b> <span class="muted">' ...
        esc(strjoin({parts.(['name_' lang])}, ', ')) '</span><br>' esc(t.(['why_' lang])) '</span></div>']; %#ok<AGROW>
end
s = [s '</div>'];
end

function t = pageTitle(id, lang)
t = gbd.ui.str(['tool_' strrep(id, '.', '_') '_title'], lang);
end

function s = css()
s = ['p{margin:0 0 5px}.lead{font-size:15px;font-weight:600}.line{color:#5b6675}' ...
    'table{border-collapse:collapse;width:100%;background:#fff;border:1px solid #e1e6ed;border-radius:6px}' ...
    'thead th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1px solid #d5dae1;padding:7px 9px;font-size:12px}' ...
    'tbody th{text-align:left;font-weight:600;padding:5px 9px;white-space:nowrap}td{padding:5px 9px}' ...
    'tbody tr+tr>*{border-top:1px solid #eef0f3}' ...
    '.chip,.mark{display:inline-block;font-weight:600;font-size:12px;border-radius:9px;padding:2px 9px;white-space:nowrap}' ...
    '.chip{cursor:pointer;min-width:66px;text-align:center}.chip:hover{box-shadow:inset 0 0 0 1px currentColor}' ...
    '.chip:focus-visible{outline:2px solid #1b5ca8;outline-offset:1px}' ...
    '.done{color:#16794a;background:#e3f6ea}.uncertain{color:#9a6700;background:#fff4d9}' ...
    '.todo{color:#5b6675;background:#eef0f3}.again{color:#1b5ca8;background:#e3edf9}.wait{color:#5b6675;background:#f7f9fc}' ...
    '.none{color:#8b95a3;padding:2px 9px}' ...
    '.block{background:#fff;border:1px solid #e1e6ed;border-radius:6px;padding:9px 12px;margin-bottom:8px}' ...
    '.head{display:flex;justify-content:space-between;align-items:center;gap:14px;margin-bottom:3px}' ...
    '.reason{display:grid;grid-template-columns:128px 1fr;gap:10px;padding:6px 0;border-top:1px solid #eef0f3;align-items:start}' ...
    '.reason .mark{justify-self:start}.reason .muted{margin-left:8px}button{font:600 12.5px "Segoe UI",Arial,sans-serif;border-radius:5px;padding:4px 10px;' ...
    'cursor:pointer;border:1px solid #1b5ca8;background:#1b5ca8;color:#fff;white-space:nowrap}' ...
    '@media(max-width:760px){thead th,tbody th,td{padding:5px 4px}tbody th{white-space:normal}.chip,.mark{white-space:normal;padding:2px 6px}' ...
    '.chip{min-width:0}.head{flex-wrap:wrap}.reason{grid-template-columns:1fr;gap:4px}}'];
end
