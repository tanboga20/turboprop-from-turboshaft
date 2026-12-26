classdef ResultPage < gbd.tools.Page
%RESULTPAGE The page of the tool Design result (Tasarım sonucu), design.result.
%   P = gbd.tools.design.ResultPage(parent, ctx) is the page of design.result in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner). The shell builds
%   it at its first opening or at the first design result it shows, whichever comes
%   first, then shows every result with render.
%
%   First what the design was found for and what its check says (Lead): the goal, the state of the
%   full check in words ("Ön sonuç", "Hızlı kontrolden geçti", "Tam denetimden geçti") and what
%   that state means, with the ways to the goals, to the full check and back to the lightest
%   design; under the card the other designs found, each with what it gains and loses, and what
%   more mass buys (Found, gbd.tools.design.FoundDesigns).
%   Then the card of the result shown (gbd.ui.cardHtml), its badge current, stale
%   (the inputs changed after its run) or failed: for a run with a design, the lines of
%   gbd.report.summaryText before its first heading (the selected design), the estimated
%   installed mass on a line of its own (gbd.report.massText) and a note on the
%   teeth of the ring gears (gbd.report.ringText), on the preliminary design and on why the two
%   masses differ, whose whole account a line with a
%   question mark opens; for a run without one, how it ended (gbd.report.noDesign), its
%   message as the run wrote it, its line breaks kept, and what to do next; before any run,
%   what to do. The card shows the notice of
%   gbd.lib.dataNotice(res, lang): where the values of the engine, the propeller and the
%   layout come from (the CS 23 sentence of an MTOW_kg above 8,618 kg stands once, among
%   the warnings). Its height follows an estimate of its
%   content, its rows, notice and note at the width of the card, then the height the card
%   tells, and it scrolls when its content is taller. Above it, while the history holds a run before the one shown, a line
%   with the difference in mass from it and a button that explains it (compareRuns: the page
%   Why did it change?).
%   Under the card, after a line on what a group is, the table of the selected
%   design of each group of the result (such as the planet counts): its tooth counts, modules, ratio and mass, the
%   row of the design selected within the limits highlighted; a group without a design
%   gives the reason in its state (gbd.report.emptyGroupText). A design is described by
%   its architecture in the catalog of the run (res.catalog, gbd.arch.byCode). Under the
%   table the warnings of the result (gbd.report.designWarnings) in a
%   gbd.tools.WarningTable, a card each, naming its field by its label and typeset symbol;
%   a click on a card shows that field on the Engine and mission page (goToInput), a card
%   without a field does nothing. Last the coverage of the design tools
%   (gbd.report.designCoverage) in a gbd.tools.CoverageTable. The page scrolls.
%
%   Besides the methods of gbd.tools.Page:
%     render(P, res, stale)   the card and the table of res ([] for none), the card's
%                             badge stale when stale
%     relabel(P)              both in the language of the interface
%     designChanged(P)        the card's badge follows the staleness of the result
%                             (designStale)
%     showChange(P)           the line on the run before follows the history
%     t = summaryTable(P)     the data of the table, one row per group of the result
%                             (columns group, teeth, modules, i, mass, state; text in
%                             the format of the language)
%     c = warningRows(P)      the texts of the warnings shown (gbd.tools.WarningTable)
%     c = coverageRows(P)     the cells of the coverage shown (gbd.tools.CoverageTable)

    properties (SetAccess = private)
        Lead                    % gbd.tools.HtmlPart: the goal and the state of the check
        Found                   % gbd.tools.design.FoundDesigns: the designs found
        ResultCard              % uihtml: the card of the selected design
        ChangeLabel             % the difference from the run before
        ChangeButton            % why: the page that compares the two
        SummaryTable            % the selected design of each group (planet count)
        WarningTable            % gbd.tools.WarningTable: the warnings of the result
        CoverageTable           % gbd.tools.CoverageTable: the coverage of the design tools
    end

    properties (Access = private)
        Res = []                % the result shown, [] for none
        FoundParts = {}         % the titles and parts of the designs found
        Stale = false           % its inputs changed after its run
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = ResultPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.result');
            g = uigridlayout(parent, [14 1], 'RowHeight', {0, 'fit', 104, 'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 170, 'fit', 'fit', 'fit', 'fit'}, ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, ...
                'Scrollable', 'on');                % showChange sets row 1, showFound, showCard, the warnings
                                                    % and the coverage their own rows
            line = uigridlayout(g, [1 3], 'ColumnWidth', {'fit', 90, '1x'}, 'RowHeight', {28}, 'Padding', [0 0 0 0], ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.ChangeLabel = uilabel(line, 'FontSize', 13, 'FontColor', P.INK, 'Text', '');
            P.ChangeButton = uibutton(line, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) explainChange(P));
            bindText(P, P.ChangeButton, 'Text', 'comparepage_line_button');
            bindText(P, P.ChangeButton, 'Tooltip', 'comparepage_line_tip');
            P.Lead = gbd.tools.HtmlPart(g, @(name) press(P, name));
            P.ResultCard = uihtml(g, 'HTMLEventReceivedFcn', @(~, e) cardResized(P, e));
            a = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, a, 'Text', 'goalpage_head_designs');
            b = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, b, 'Text', 'goalpage_head_steps');
            P.Found = gbd.tools.design.FoundDesigns(g, @(name) press(P, name));
            P.FoundParts = {{a, P.Found.Cards.Component}, {b, P.Found.Steps.Component}};
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'ui_table_title');
            about = uilabel(g, 'FontSize', 12.5, 'WordWrap', 'on', 'FontColor', P.MUTED);
            bindText(P, about, 'Text', 'ui_card_groups');
            P.SummaryTable = uitable(g, 'RowName', {}, 'FontSize', 13, 'Data', summaryRows([], 'tr'), ...
                'ColumnWidth', {100, 'auto', 'auto', 80, 90, 'auto'});
            bind(P, P.SummaryTable, 'ColumnName', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_col_group', 'ui_col_teeth', 'ui_col_modules', 'ui_col_i', 'ui_col_mass', ...
                'ui_col_state'}, 'UniformOutput', false));
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'design_result_warnings');
            P.WarningTable = gbd.tools.WarningTable(g, @(field) warningClicked(P, field));
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'design_result_coverage');
            P.CoverageTable = gbd.tools.CoverageTable(g);
            made = g.Children;                      % the title of the steps under the cards
            for k = [1:4, 6, 5, 7:numel(made); 1:numel(made)]
                made(k(2)).Layout.Row = k(1);
            end
            render(P, [], false);
        end

        function render(P, res, stale)
            P.Res = res;
            P.Stale = stale;
            showCard(P);
            showChange(P);
            showTable(P);
            showNotes(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showTable(P);
            showCard(P);
            showChange(P);
            showNotes(P);
            showFound(P);
        end

        function press(P, name)
            % A press on the lead or on a card of a design: 'goals', 'audit', 'status', 'anew' (a new
            % calculation), 'conditions', 'back' (the lightest design) or 'choose:<k>'.
            switch strtok(name, ':')
                case 'goals'
                    openTool(P.Ctx, 'design.goals');
                case 'audit'
                    openTool(P.Ctx, 'design.audit');
                case 'status'
                    openTool(P.Ctx, 'design.status');
                case 'anew'
                    computeAgain(P.Ctx);
                case 'conditions'
                    goToInput(P.Ctx, 'objective');
                case 'back'
                    F = goalOf(P.Ctx);
                    chooseDesign(P.Ctx, F.reference.choice);
                case 'choose'
                    F = goalOf(P.Ctx);
                    chooseDesign(P.Ctx, F.designs(str2double(name(8:end))).choice);
            end
        end

        function designChanged(P)
            % The result went stale (or came, or went): the badge of the card follows.
            P.Stale = designStale(P.Ctx);
            showCard(P);
            showFound(P);
        end

        function showChange(P)
            % The line above the card: the mass against the run before the one shown; none
            % without such a run.
            [a, b] = shownRuns(P);
            text = '';
            if ~isempty(a) && ~isempty(b) && ~isempty(P.Res)
                text = changeText(a.summary, b.summary, language(P.Ctx));
            end
            P.ChangeLabel.Text = text;
            P.ChangeButton.Enable = matlab.lang.OnOffSwitchState(~isempty(text));
            line = P.ChangeLabel.Parent;
            line.Visible = matlab.lang.OnOffSwitchState(~isempty(text));
            line.Parent.RowHeight{1} = 28 * ~isempty(text);
        end

        function t = summaryTable(P)
            t = P.SummaryTable.Data;
        end

        function c = warningRows(P)
            c = rows(P.WarningTable);
        end

        function c = coverageRows(P)
            c = rows(P.CoverageTable);
        end
    end

    methods (Access = private)
        function [a, b] = shownRuns(P)
            % The run before the one shown and the one shown, entries of the history; [] for
            % none, and in a context without a history.
            [a, b] = deal([]);
            if offers(P.Ctx, 'runsAroundResult')
                [a, b] = runsAroundResult(P.Ctx);
            end
        end

        function explainChange(P)
            [a, b] = shownRuns(P);
            if ~isempty(a) && ~isempty(b)
                keys = gbd.history.keys([a, b]);
                compareRuns(P.Ctx, keys{:});
            end
        end

        function showFound(P)
            % The goal, the state of the check, the designs found and the mass steps.
            lang = language(P.Ctx);
            res = P.Res;
            F = [];
            if ~isempty(res) && res.ok
                F = goalOf(P.Ctx);
            end
            [open, lines] = openHtml(F, ownLimits(P.Ctx), res, lang);
            stored = '';
            if ~isempty(res) && offers(P.Ctx, 'storedResult')
                stored = storedHtml(storedResult(P.Ctx), lang);
            end
            show(P.Lead, [stored leadHtml(res, F, designCheck(P.Ctx), lang) open], leadCss(), ...
                @(w) 30 + 40 * ~isempty(stored) + 75 * (~isempty(res) && res.ok) + (~isempty(lines)) * 38 + 19 * sum(ceil(6.6 * lines / max(200, w - 60))));
            show(P.Found, F, res, @(d) designCheck(P.Ctx, d), lang);
            on = [count(P.Found) > 1, count(P.Found) > 0 && ~isempty(F.steps)];
            grid = P.ResultCard.Parent;
            for k = 1:2
                for h = P.FoundParts{k}
                    part = h{1};
                    r = part.Layout.Row;
                    part.Visible = matlab.lang.OnOffSwitchState(on(k));
                    if ~on(k)
                        grid.RowHeight{r} = 0;
                    elseif isequal(grid.RowHeight{r}, 0)
                        grid.RowHeight{r} = 'fit';
                    end
                end
            end
        end

        function showCard(P)
            % The card of the result shown, its height following its content
            % (cardHeight).
            res = P.Res;
            lang = language(P.Ctx);
            % the notice of gbd.lib.dataNotice: where the values of the engine, the
            % propeller and the layout come from; the CS 23 sentence of an MTOW_kg above
            % 8,618 kg is the warning table's (cs23_mtow), so the page shows it once
            notice = '';
            if ~isempty(res) && res.ok && ~isempty(res.trace)       % without a design only its reason
                notice = gbd.lib.dataNotice(res, lang, false);
            end
            rows = cell(0, 2);
            kind = 'muted';
            more = {};                              % the account behind the question mark
            if isempty(res)
                [title, badge, note] = deal(gbd.ui.str('ui_card_none_title', lang), {}, ...
                    gbd.ui.str('ui_card_none_note', lang));
            else
                badge = {gbd.ui.str('ui_badge_current', lang), 'ok'};
                if P.Stale
                    badge = {gbd.ui.str('ui_badge_stale', lang), 'warn'};
                elseif ~res.ok
                    badge = {gbd.ui.str('ui_badge_failed', lang), 'fail'};
                end
                if res.ok
                    % the lines of the selected design: those before the first heading
                    [~, rows] = gbd.report.summaryText(res, lang);
                    heading = find(cellfun(@isempty, rows(:, 2)), 1);
                    if ~isempty(heading)
                        rows = rows(1:heading - 1, :);
                    end
                    [title, note] = deal(gbd.ui.str('ui_card_title', lang), gbd.ui.str('ui_card_note', lang));
                    ring = gbd.report.ringText(res, lang);
                    if ~isempty(ring)
                        note = [ring newline note];
                    end
                    account = gbd.ui.str('ui_card_mass', lang);     % what each mass holds, said once
                    mass = gbd.report.massText(res, lang);
                    if ~isempty(mass)
                        rows(end + 1, :) = mass.row;
                        account = [account ' ' mass.short];
                        more = {gbd.ui.str('ui_card_more', lang), mass.note};
                    end
                    note = [note newline newline account];
                else
                    N = gbd.report.noDesign(res, lang);     % how it ended and what to do next
                    [title, kind] = deal(N.title, 'fail');
                    note = [res.(messageField(lang)) newline newline sprintf(gbd.ui.str('ui_card_next', lang), N.next)];
                end
            end
            html = gbd.ui.cardHtml('Title', title, 'Badge', badge, 'Rows', rows, 'Notice', notice, ...
                'Note', note, 'NoteKind', kind, 'More', more);
            if strcmp(P.ResultCard.HTMLSource, html)
                return                              % as it is, with its account open or closed
            end
            grid = P.ResultCard.Parent;
            height = cardHeight(P.ResultCard.Position(3), rows, notice, note, strcmp(kind, 'fail')) ...
                + 28 * ~isempty(more);
            if ~isequal(grid.RowHeight{P.ResultCard.Layout.Row}, height)
                grid.RowHeight{P.ResultCard.Layout.Row} = height;
            end
            P.ResultCard.HTMLSource = html;
        end

        function cardResized(P, e)
            % The card tells its height when it is drawn and when its account is opened or
            % closed (gbd.ui.cardHtml, More): its row follows it.
            if strcmp(e.HTMLEventName, 'height') && isnumeric(e.HTMLEventData) && isscalar(e.HTMLEventData)
                P.ResultCard.Parent.RowHeight{P.ResultCard.Layout.Row} = max(60, double(e.HTMLEventData));
            end
        end

        function showNotes(P)
            % The warnings of the result shown and the coverage of the design tools, in
            % the language of the interface.
            lang = language(P.Ctx);
            update(P.WarningTable, gbd.report.designWarnings(P.Res), lang, @(id) fieldLabel(id, lang), ...
                ~isempty(P.Res));
            update(P.CoverageTable, gbd.report.designCoverage(), lang);
        end

        function warningClicked(P, field)
            % A warning's card clicked: its field shown on the Engine and mission page;
            % nothing for a warning without a field.
            if ~isempty(field)
                goToInput(P.Ctx, field);
            end
        end

        function showTable(P)
            % The table of the result shown in the language of the interface, the row of
            % the selected design highlighted.
            lang = language(P.Ctx);
            t = P.SummaryTable;
            t.Data = summaryRows(P.Res, lang);
            removeStyle(t);
            k = find(t.Data.state == string(gbd.ui.str('ui_row_selected', lang)));
            if ~isempty(k)
                addStyle(t, uistyle('BackgroundColor', [0.890 0.965 0.918], 'FontColor', P.GREEN, ...
                    'FontWeight', 'bold'), 'row', k);
            end
        end
    end

    methods
        function B = document(P)
            % The report of the design result.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.result(designResult(P.Ctx));
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.result(designResult(P.Ctx));
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = designWhy(P, true);
        end
    end
end

% ================================================================ local functions

function s = storedHtml(e, lang)
% That the result was calculated before, when and by which version, with the way to a new
% calculation (storedResult of the shell); '' for a result just calculated.
s = '';
if isempty(e)
    return
end
day = gbd.ui.day(e.time, lang);
text = sprintf(gbd.ui.str('stored_own', lang), day);
if strcmp(e.from, 'library')
    text = sprintf(gbd.ui.str('stored_library', lang), e.app, day);
end
if e.sized
    text = [text ' ' gbd.ui.str('stored_sized', lang)];
end
s = sprintf('<p class="stored">%s <a class="again" data-click="anew" tabindex="0" title="%s">%s</a></p>', gbd.ui.esc(text), ...
    gbd.ui.esc(gbd.ui.str('stored_again_tip', lang)), gbd.ui.esc(gbd.ui.str('stored_again', lang)));
end

function s = leadHtml(res, F, A, lang)
% What the design was found for, what its check says and where to go from here; for a run
% without a design that none was found, before any run what to do.
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
go = @(name, key) sprintf('<a class="go" data-click="%s" tabindex="0">%s</a>', name, esc(T(key)));
if isempty(res)
    s = ['<p class="muted">' esc(T('goalpage_why_no_design')) '</p>'];
    return
end
if gbd.tools.design.stoppedByError(res)
    s = ['<div class="box fail"><p class="goal">' esc(T('goalpage_error')) '</p></div>'];
    return
end
if ~res.ok
    s = ['<div class="box fail"><p class="goal">' esc(T('goalpage_none')) '</p><p>' go('conditions', 'goalpage_none_conditions') '</p></div>'];
    return
end
q = gbd.goal.spec(res.params);
g = gbd.goal.catalog(q.goal);
[key, back] = deal('goalpage_shown', '');
if ~isempty(F) && ~isempty(F.designs)
    now = gbd.audit.designKey(res, false);
    isBest = strcmp(now, gbd.audit.designKey(F.designs(1), false));
    if strcmp(now, gbd.audit.designKey(F.reference, false))
        if ~isBest
            key = 'goalpage_shown_lightest';
        end
    else
        back = [' ' go('back', 'goalpage_back')];
        if ~isBest
            key = 'goalpage_shown_picked';
        end
    end
end
v = gbd.audit.verdict(A);
s = sprintf(['<div class="box"><p class="goal">%s</p><p class="muted">%s.</p><p><span class="badge %s">%s</span> %s</p>' ...
    '<p class="links">%s %s %s%s</p></div>'], esc(sprintf(T(key), g.(['name_' lang]))), esc(gbd.tools.design.conditionText(q, lang)), ...
    v.tone, esc(v.(['name_' lang])), esc(v.(['text_' lang])), go('audit', 'goalpage_open_audit'), ...
    go('status', 'statuspage_link'), go('goals', 'goalpage_open_goals'), back);
end

function [s, lines] = openHtml(F, own, res, lang)
% What a goal's design got after its search: its shafts and bearings, and the mass they changed. Then the
% conditions the lightest design does not meet either, so that no design for the goal was
% refused by them (gbd.goal.quickCheck): name, part, value and limit of each; and whether the
% user changed limits after the search. lines: the characters of each line, for the height.
[s, lines] = deal('', []);
if isempty(F) || ~isfield(F, 'open')
    return
end
T = @(key) gbd.ui.str(key, lang);
if ~isequaln(F.limits, own)
    s = ['<p class="note">' gbd.ui.esc(T('goalpage_open_changed')) '</p>'];
    lines = strlength(T('goalpage_open_changed'));
end
if isfield(res.R, 'sized') && isfield(res.R.sized, 'searched')
    m = [res.R.sized.searched, gbd.arch.massOf(res.R.best)];
    if abs(diff(m)) >= 0.05
        t = sprintf(T('goalpage_settled'), gbd.ui.fmt(m(1), lang, 'Decimals', 1), gbd.ui.fmt(m(2), lang, 'Decimals', 1));
        s = [s '<p>' gbd.ui.esc(t) '</p>'];
        lines(end + 1) = strlength(t);
    end
end
if ~isempty(F.open)             % the bearings of the shafts: the design shown has got others (gbd.size.settle)
    F.open = F.open(~ismember({F.open.id}, {'bearing_life', 'bearing_choice'}));
end
if ~isempty(F.open)
    items = cell(1, numel(F.open));
    for k = 1:numel(F.open)
        x = F.open(k);
        t = x.(['name_' lang]);
        if ~isempty(x.(['part_' lang]))
            t = [t ' (' x.(['part_' lang]) ')']; %#ok<AGROW>
        end
        if ~isnan(x.value) && ~isnan(x.limit)
            both = gbd.calc.shared.limitReason(x.value, x.limit, x.unit, x.sense);
            t = [t ': ' both{1 + strcmp(lang, 'en')}]; %#ok<AGROW>
        end
        items{k} = ['<li>' gbd.ui.prose(t, 'html') '</li>'];
        lines(end + 1) = strlength(t); %#ok<AGROW>
    end
    s = [s '<p class="note">' gbd.ui.esc(T('goalpage_open')) '</p><p>' gbd.ui.esc(T('goalpage_open_text')) '</p><ul>' items{:} '</ul>'];
    lines = [lines, strlength(T('goalpage_open')), strlength(T('goalpage_open_text'))];
end
if ~isempty(s)
    s = ['<div class="box open">' s '</div>'];
end
end

function s = leadCss()
s = ['p{margin:0 0 4px}.stored{margin:0 0 8px;color:#5b6675}.again{display:inline-block;margin-left:8px;padding:2px 12px;' ...
    'border:1px solid #1b5ca8;border-radius:6px;color:#1b5ca8;font-weight:600;cursor:pointer;background:#fff}' ...
    '.again:hover{background:#eaf1fa}.box{background:#fff;border:1px solid #dfe4ea;border-left:6px solid #1b5ca8;border-radius:9px;padding:10px 16px 7px}' ...
    '.box.open{border-left-color:#c98a00;margin-top:8px}.note{color:#7a5200;font-weight:600}ul{margin:2px 0 4px;padding-left:20px}' ...
    '.box.fail{border-left-color:#b42318}.fail .goal{color:#b42318}.goal{font-size:17px;font-weight:650}.links a{margin-right:18px}' ...
    '.badge{font-weight:600;font-size:12px;border-radius:9px;padding:2px 9px;background:#eef0f3;color:#5b6675;margin-right:4px}' ...
    '.badge.ok{background:#e3f6ea;color:#16794a}.badge.warn{background:#fff4d9;color:#9a6700}.badge.fail{background:#fdecea;color:#b42318}' ...
    'a.go{color:#1b5ca8;font-weight:600;cursor:pointer;border-radius:3px}a.go:hover{text-decoration:underline}a.go:after{content:" \203A"}'];
end

function t = summaryRows(res, lang)
% The summary table: one row per group of the result (R.groups, such as the planet
% counts), the design selected within the limits (R.best_N) described by its
% architecture (gbd.arch.catalog) in the format of lang, the selected one (R.best)
% marked; a group without one gives the reason in its state (gbd.report.emptyGroupText), one
% whose planets lack room says that this makes it heavy (gbd.report.groupNote).
% Empty without a successful run.
names = {'group', 'teeth', 'modules', 'i', 'mass', 'state'};
t = table('Size', [0 numel(names)], 'VariableTypes', repmat({'string'}, 1, numel(names)), ...
    'VariableNames', names);
if isempty(res) || ~res.ok
    return
end
R = res.R;
a = gbd.arch.byCode(res.catalog, res.arch);
for j = 1:numel(R.groups)
    L = R.best_N{j};
    if isempty(L)
        row = {R.groups(j).label, "", "", "", "", gbd.report.emptyGroupText(R, j, lang)};
    else
        d = a.describe(L, lang);
        if isequaln(L, R.best)
            state = gbd.ui.str('ui_row_selected', lang);
        else
            state = gbd.report.groupNote(res, j, lang);
        end
        row = {R.groups(j).label, d.teeth, d.modules, gbd.ui.fmt(d.ratio, lang, 'Decimals', 3), ...
            gbd.ui.fmt(gbd.arch.massOf(L), lang, 'Decimals', 2), state};
    end
    t(end + 1, :) = cellfun(@(x) string(gbd.ui.prose(x, 'plain')), row, 'UniformOutput', false); %#ok<AGROW>
end
end

function s = changeText(a, b, lang)
% The difference of two runs in one line, from their summaries: b against the run a before it.
t = @(key, varargin) sprintf(gbd.ui.str(['comparepage_line_' key], lang), varargin{:});
kg = @(x) gbd.ui.fmt(x, lang, 'Decimals', 2);
s = '';
if ~a.ok && ~b.ok
    return
elseif ~a.ok
    s = t('found');
elseif ~b.ok
    s = t('lost', kg(a.mass));
elseif ~strcmp(a.arch, b.arch)
    s = t('arch', a.arch, b.arch, kg(a.mass), kg(b.mass));
elseif abs(b.mass - a.mass) < 5e-3
    s = t('same', kg(b.mass));
else
    share = gbd.ui.fmt(100 * abs(b.mass / a.mass - 1), lang, 'Significant', 3);
    if strcmp(lang, 'tr')
        share = ['%' share];
    else
        share = [share '%'];
    end
    way = {'down', 'up'};
    s = t(way{1 + (b.mass > a.mass)}, kg(abs(b.mass - a.mass)), share);
end
end

function h = cardHeight(width, rows, notice, note, fail)
% The height [pixels] of a card of gbd.ui.cardHtml in a component of the given width,
% estimated from its content: the paddings of the page (2 + 8) and the card (2 x 14)
% and the heading (22); each row (13 px text, 17.3 px a line, 7 px of padding above and
% below it and a 1 px border) with the lines its name and value take at about 7 pixels
% a character over the text width of the card, the component's less the paddings of
% the page and the card (2 x (3 + 18)); the notice (12 px text at a line height of 1.45,
% 17.4 px a line, in a box with 8 px of padding above and below and 10 px at each side,
% 10 px of margin above it) and the note (the same text, 10 px of margin above it; in
% the same box when fail, the message of a failed run), each line of them (the note
% keeps its line breaks) at about 6.3 pixels a character; and a few pixels of slack.
% A text longer than its estimate scrolls in the card (gbd.ui.cardHtml).
inner = max(width - 2 * (3 + 18), 200);
h = 2 + 8 + 2 * 14 + 22;
for k = 1:size(rows, 1)
    h = h + 15 + 17.3 * textLines([rows{k, 1} '  ' rows{k, 2}], 7, inner);
end
if ~isempty(notice)
    h = h + 10 + 16 + 17.4 * textLines(notice, 6.3, inner - 20);
end
if ~isempty(note)
    h = h + 10 + 16 * fail + 17.4 * textLines(note, 6.3, inner - 20 * fail);
end
h = ceil(h + 6);
end

function n = textLines(s, perChar, width)
% The lines the text s takes at perChar pixels a character over width pixels: each of
% its own lines (it keeps its line breaks) at least one.
n = sum(max(1, ceil(perChar * strlength(splitlines(string(s))) / width)));
end

function s = fieldLabel(id, lang)
% The label of design input id in lang (gbd.params.definitions) with its symbol in
% parentheses where it has one, as plain text (gbd.ui.symbolText); the id itself for an
% id that is no input.
persistent defs
if isempty(defs)
    defs = gbd.params.definitions();
end
d = defs(strcmp({defs.id}, id));
if isempty(d)
    s = id;
    return
end
s = d.(['label_' lang]);
sym = gbd.ui.symbolText(id);
if ~isempty(sym)
    s = [s ' (' sym ')'];
end
end

function f = messageField(lang)
% The field of a run result that holds its message in lang.
if strcmp(lang, 'tr')
    f = 'message';
else
    f = 'message_en';
end
end

function setIf(h, prop, value)
% Sets a property only when it changes (fewer redraws).
if ~isequal(h.(prop), value)
    h.(prop) = value;
end
end

function tf = offers(ctx, name)
% Whether the context has the method; ismethod does not see the hidden ones of the window.
tf = any(strcmp({metaclass(ctx).MethodList.Name}, name));
end
