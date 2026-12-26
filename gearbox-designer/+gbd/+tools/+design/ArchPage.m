classdef ArchPage < gbd.tools.Page
%ARCHPAGE The page of the tool Architecture comparison (Mimari karşılaştırma), design.arch.
%   P = gbd.tools.design.ArchPage(parent, ctx) is the page of design.arch in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner). The shell builds it
%   at its first opening or at the first design result it shows, whichever comes first,
%   then shows every result with render.
%
%   The comparison of the architectures of the result shown (gbd.ui.architectureView):
%   one row per candidate of the run in catalog order, its axis, rotation, state, rank,
%   mass, Δm against the selected design, label and reason, the row of the selected
%   design highlighted, a forced run's architecture alone; the whole state of a row the
%   user selects under the table. Under it stand the designs that are practically as light as the
%   lightest one, side by side (gbd.goal.nearEqual), each with a button that shows it
%   (chooseDesign of the shell). The calculation of the design has worked them out (gbd.goal.withNear). For
%   a result without them the page does it once it is open: it first says so in a line.
%
%   Besides the methods of gbd.tools.Page:
%     render(P, res, stale)   the comparison of res ([] for none), no row selected
%     relabel(P)              the comparison in the language of the interface, the row
%                             the user selected kept with its state under the table
%     t = architectureTable(P)    the data of the table, one row per candidate of the
%                             result (gbd.ui.architectureRows)

    properties (SetAccess = private)
        ArchView                % gbd.ui.architectureView: its components and update
        ArchitectureTable       % one row per candidate of the run (gbd.ui.architectureRows)
        ArchitectureDetail      % the whole state of the row selected in it
        Near                    % the designs of nearly equal mass (gbd.tools.HtmlPart)
    end

    properties (Access = private)
        Res = []                % the result shown, [] for none
        Stale = false           % the inputs changed after it
        IsShown = false         % the page is open
    end

    methods
        function P = ArchPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.arch');
            P.ArchView = gbd.ui.architectureView(parent);
            P.ArchitectureTable = P.ArchView.table;
            P.ArchitectureDetail = P.ArchView.detail;
            P.Near = gbd.tools.HtmlPart(P.ArchView.grid, @(name) press(P, name));
            P.Near.Component.Layout.Row = 5;
            render(P, [], false);
        end

        function render(P, res, stale)
            [P.Res, P.Stale] = deal(sameTable(res, P.Res), stale);
            P.ArchView.update(res, language(P.Ctx));
            showNear(P);
        end

        function shown(P, isShown)
            P.IsShown = isShown;
            showNear(P);
        end

        function press(P, name)
            % The design of a row of the near ones becomes the one shown.
            N = gbd.goal.nearEqual(P.Res);
            k = str2double(extractAfter(name, 'choose:'));
            if k >= 1 && k <= numel(N.rows)
                chooseDesign(P.Ctx, N.rows(k).choice);
            end
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            t = P.ArchitectureTable;
            selected = t.Selection;                 % the row the user selected
            P.ArchView.update(P.Res, language(P.Ctx));  % stays, with its state
            if ~isempty(selected) && selected(1) <= height(t.Data)
                t.Selection = selected(1);
                t.SelectionChangedFcn(t, []);
            end
            showNear(P);
        end

        function t = architectureTable(P)
            t = P.ArchitectureTable.Data;
        end
    end

    methods
        function B = document(P)
            % The report of the comparison.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.architectures(designResult(P.Ctx));
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.architectures(designResult(P.Ctx));
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = designWhy(P, false);
            if isempty(id) && isempty(designResult(P.Ctx).candidates)
                id = 'page_export_no_design';
            end
        end
    end

    methods (Access = private)
        function showNear(P)
            % The designs of nearly equal mass; nothing without a design or while the page is closed.
            if ~P.IsShown
                return
            end
            if ~gbd.goal.hasNear(P.Res)
                write(P, sprintf('<h3>%s</h3><p>%s</p>', gbd.ui.esc(gbd.ui.str('near_title', language(P.Ctx))), ...
                    gbd.ui.esc(gbd.ui.str('near_wait', language(P.Ctx)))));
                drawnow
                if ~isvalid(P) || ~P.IsShown        % closed meanwhile
                    return
                end
                P.Res = gbd.goal.withNear(P.Res);
            end
            body = '';
            if ~isempty(P.Res) && P.Res.ok
                body = nearHtml(gbd.goal.nearEqual(P.Res), language(P.Ctx), ~P.Stale);
            end
            write(P, body);
        end

        function write(P, body)
            show(P.Near, body, nearCss(), @(width) numel(regexprep(body, '<[^>]*>', '')) * 7 * 20 / width + 260 * contains(body, '<table'));
        end
    end
end

function res = sameTable(res, old)
% The result res with the table that the page worked out for the result old before. It counts for the same
% design only (gbd.goal.hasNear).
has = @(r) ~isempty(r) && isfield(r, 'near') && ~isempty(r.near);
if has(res) && has(old) && isfield(old.near, 'table') && (~isfield(res.near, 'table') || isempty(res.near.table))
    res.near.table = old.near.table;
end
end

function s = nearHtml(N, lang, open)
% The heading, the table and its notes; open: the buttons are there.
esc = @gbd.ui.esc;
T = gbd.ui.str(lang);
W = gbd.goal.nearText(N);
of = @(t) esc(gbd.ui.byLang(lang, t{:}));
typeset = @(t) gbd.ui.prose(gbd.ui.byLang(lang, t{:}), 'html');
s = ['<h3>' esc(T.near_title) '</h3><p>' of(W.lead) '</p>'];
if W.table
    ids = {'ui_arch_col_name', 'near_col_teeth', 'ui_arch_col_mass', 'near_col_pct', 'ui_arch_col_eta', 'near_col_life', ...
        'near_col_parts', 'near_col_margin'};
    heads = cellfun(@(id) ['<th>' esc(T.(id)) '</th>'], ids, 'UniformOutput', false);
    body = '';
    s = [s '<p><b>' of(W.asked) '</b></p>'];
    for k = 1:numel(N.rows)
        r = N.rows(k);
        last = '';
        if r.is_shown
            last = ['<span class="now">' esc(T.near_shown) '</span>'];
        elseif open
            last = sprintf('<button data-click="choose:%d">%s</button>', k, esc(T.near_choose));
        end
        name = sprintf('<b>%s</b><i>%s</i>', esc(r.arch), of(r.name));
        teeth = sprintf('%s<i>%s</i>', typeset(r.teeth), typeset(r.modules));
        mass = number(r.mass, lang, 1);
        if r.is_shown && ~isnan(N.settled)
            mass = [mass '<i>' esc(sprintf(T.near_hot_mass, number(N.settled, lang, 1))) '</i>'];
        end
        cells = {name, teeth, mass, number(r.pct, lang, 1), valued(r.efficiency, 2), valued(r.life, [], W.marks{k}), ...
            valued(r.parts, 0), valued(r.margin, 2)};
        style = '';
        if r.is_shown
            style = ' class="shown"';
        end
        body = [body '<tr' style '>' sprintf('<td>%s</td>', cells{:}) '<td>' last '</td></tr>']; %#ok<AGROW>
    end
    s = [s '<table><thead><tr>' heads{:} '<th></th></tr></thead><tbody>' body '</tbody></table>'];
    if open
        W.notes{end + 1} = {gbd.ui.str('near_choose_note', 'tr'), gbd.ui.str('near_choose_note', 'en')};
    end
end
for t = [W.notes, W.gaps]
    s = [s '<p class="muted">' typeset(t{1}) '</p>']; %#ok<AGROW>
end

    function c = valued(v, decimals, mark)
        % A value and, small below it, what is to be said of it and what it belongs to; a dash when it is
        % not there.
        c = '–';
        if isnan(v.value)
            return
        end
        c = number(v.value, lang, decimals);
        if nargin > 2 && ~isempty(mark{1})
            c = [c '<i class="mark">' of(mark) '</i>'];
        end
        if ~isempty(v.of{1})
            c = [c '<i>' typeset(v.of) '</i>'];
        end
    end
end

function s = number(x, lang, decimals)
if isempty(decimals)
    s = gbd.ui.fmtShort(x, lang, []);
else
    s = gbd.ui.fmt(x, lang, 'Decimals', decimals);
end
end

function s = nearCss()
s = ['h3{margin:6px 0 3px;font-size:14.5px;font-weight:650}p{margin:0 0 8px}p.muted{font-size:12px;margin:5px 0 0}' ...
    'table{border-collapse:collapse;width:100%;background:#fff;border:1px solid #dfe4ea}' ...
    'th{text-align:left;font-weight:600;color:#5b6675;border-bottom:1px solid #d5dae1;padding:6px 8px;font-size:12px}' ...
    'td{padding:5px 8px;border-bottom:1px solid #eef0f3;color:#1d2733;font-size:12.5px;vertical-align:top}' ...
    'td i{display:block;font-style:normal;color:#5b6675;font-size:11.5px}td i.mark{color:#8a5a00;font-weight:600}tr.shown td{background:#e3f6ea}' ...
    '.now{color:#16794a;font-weight:600}button{font:600 12px "Segoe UI",Arial,sans-serif;color:#1b5ca8;background:#fff;' ...
    'border:1px solid #1b5ca8;border-radius:6px;cursor:pointer;padding:3px 10px}button:hover{background:#164d8d;color:#fff}'];
end
