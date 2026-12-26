classdef GoalsPage < gbd.tools.Page
%GOALSPAGE The page of the tool Goals (Hedefler), design.goals.
%   P = gbd.tools.design.GoalsPage(parent, ctx) is the page of design.goals in parent, the panel
%   the shell gives it, with ctx the shell (or a stand-in).
%
%   From the top: what the page shows; the goal and the conditions the design was searched for,
%   with whether a better one can exist, or why there is no design; the designs found as cards,
%   each with what it gains and loses against the lightest one (gbd.tools.design.FoundDesigns),
%   and "Bu tasarımı seç"; what more mass buys, as a table and a drawing; the goals tried with the
%   same inputs side by side; why no better design was chosen (the log of the search); where the
%   app searched and where not. Last the goal itself (the input objective, as pictures) with the
%   button that searches for it: the inputs are those of the page Engine and mission.
%
%   The designs come from the result the shell shows: res.goal of gbd.run (gbd.goal.search), or
%   what the shell keeps beside it for the lightest design (goalOf). Nothing is made up: without
%   a search the page says what is missing.
%
%   Besides the methods of gbd.tools.Page:
%     press(P, name)      a press on a card: 'choose:<k>' the design of that number goes through
%                         the whole app, 'conditions' the conditions on the engine's page
%     search(P)           the search for the goal of the inputs, as the button does it

    properties (SetAccess = private)
        Lead                    % gbd.tools.HtmlPart: what was searched for and how it ended
        Found                   % gbd.tools.design.FoundDesigns
        StepsLabel
        Axes                    % the measure of the goal against the mass
        Tried                   % gbd.tools.TextTable: the goals tried
        Dropped                 % gbd.tools.TextTable
        DroppedLabel
        SpaceLabel
        GoalChoice              % gbd.tools.PictureChoice of the input objective
        SearchButton
    end

    properties (Access = private)
        Grid
        Parts = struct()        % the grid rows of each part, shown when there is something
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
    end

    methods
        function P = GoalsPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.goals');
            build(P);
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
            if startsWith(name, 'choose:')
                F = goalOf(P.Ctx);
                chooseDesign(P.Ctx, F.designs(str2double(name(8:end))).choice);
            elseif strcmp(name, 'conditions')
                goToInput(P.Ctx, 'objective');
            end
        end

        function search(P)
            % The search for the chosen goal; for the lightest design that is shown already, the rest
            % of its proof. When the user stops that, the design and its input stay as they were.
            if ~toProve(P)
                compute(P.Ctx);
                return
            end
            shown_ = designResult(P.Ctx).R;
            chooseInput(P.Ctx, 'goal_proof', 'complete');
            compute(P.Ctx);
            res = designResult(P.Ctx);
            if isequaln(res.R, shown_)
                chooseInput(P.Ctx, 'goal_proof', 'part');
            end
        end

        function tf = toProve(P)
            % Whether the shown design is the lightest one found for these inputs, but not proven so.
            res = designResult(P.Ctx);
            tf = strcmp(goalInput(P.Ctx), 'min_mass') && ~isempty(res) && ~designStale(P.Ctx);
            if tf
                proof = gbd.arch.select.proofOf(res);
                tf = ~isempty(proof) && ~proof.proven;
            end
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.goals(designResult(P.Ctx), goalOf(P.Ctx), @(d) designCheck(P.Ctx, d));
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.goals(designResult(P.Ctx), goalOf(P.Ctx), @(d) designCheck(P.Ctx, d));
            end
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
            if isempty(id) && isempty(goalOf(P.Ctx))
                id = 'goalpage_export_none';
            end
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [21 1], 'RowHeight', repmat({'fit'}, 1, 21), 'Padding', [14 12 14 14], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            note(P, g, 'goalpage_intro');
            P.Lead = gbd.tools.HtmlPart(g, @(name) press(P, name));
            t = heading(P, g, 'goalpage_head_designs');
            P.Found = gbd.tools.design.FoundDesigns(g, @(name) press(P, name));
            [P.Found.Cards.Component.Layout.Row, P.Found.Steps.Component.Layout.Row] = deal(4, 7);
            P.Parts.designs = [t, P.Found.Cards.Component];
            t = at(heading(P, g, 'goalpage_head_steps'), 5);
            P.StepsLabel = at(uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'Text', ''), 6);
            holder = at(uigridlayout(g, [1 2], 'ColumnWidth', {'1x', 0}, 'RowHeight', {250}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', P.WHITE), 8);
            P.Axes = uiaxes(holder, 'BackgroundColor', P.WHITE);
            P.Axes.Toolbar.Visible = 'off';
            disableDefaultInteractivity(P.Axes);
            n = at(note(P, g, 'goalpage_chart_text'), 9);
            P.Parts.steps = [t, P.StepsLabel, P.Found.Steps.Component, holder, n];
            t = at(heading(P, g, 'goalpage_head_tried'), 10);
            n = at(note(P, g, 'goalpage_tried_text'), 11);
            P.Tried = gbd.tools.TextTable(g, [{'main', 'text'}, repmat({'number'}, 1, 7)]);
            at(P.Tried.Component, 12);
            P.Parts.tried = [t, n, P.Tried.Component];
            t = at(heading(P, g, 'goalpage_head_dropped'), 13);
            P.DroppedLabel = at(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', ''), 14);
            P.Dropped = gbd.tools.TextTable(g, {'main', 'number', 'text', 'number', 'number'});
            at(P.Dropped.Component, 15);
            P.Parts.dropped = [t, P.DroppedLabel, P.Dropped.Component];
            t = at(heading(P, g, 'goalpage_head_space'), 16);
            P.SpaceLabel = at(uilabel(g, 'WordWrap', 'on', 'FontColor', P.MUTED, 'Text', ''), 17);
            P.Parts.space = [t, P.SpaceLabel];
            at(heading(P, g, 'goalpage_other_goal'), 18);
            at(note(P, g, 'goalpage_other_goal_text'), 19);
            P.GoalChoice = gbd.tools.PictureChoice(g, 'objective', @(v) chooseInput(P.Ctx, 'objective', v));
            at(P.GoalChoice.Component, 20);
            r = at(uigridlayout(g, [1 2], 'ColumnWidth', {'fit', '1x'}, 'RowHeight', {34}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', P.BG), 21);
            P.SearchButton = uibutton(r, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE, ...
                'ButtonPushedFcn', @(~, ~) search(P));
            bindText(P, P.SearchButton, 'Tooltip', 'goalpage_search_tip');
        end

        function h = heading(P, g, key)
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, h, 'Text', key);
        end

        function h = note(P, g, key)
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', key);
        end

        function refresh(P)
            lang = language(P.Ctx);
            res = designResult(P.Ctx);
            F = goalOf(P.Ctx);
            has = ~isempty(F) && ~isempty(F.designs);
            [html, tone] = leadHtml(res, F, designStale(P.Ctx), lang);
            show(P.Lead, ['<div class="box ' tone '">' html '</div>'], leadCss(), @(w) 60 + 20 * ceil(numel(html) * 6.5 / w));
            show(P.Found, F, res, @(d) designCheck(P.Ctx, d), lang);
            rowsOn(P, P.Parts.designs, has);
            P.Grid.RowSpacing = 2 + 6 * has;                % the empty rows keep their spacing
            steps = has && ~isempty(F.steps);
            rowsOn(P, P.Parts.steps, steps);
            if steps
                [~, ~, ~, P.StepsLabel.Text] = gbd.tools.design.stepRows(F, lang);
                gbd.goal.drawSteps(P.Axes, F, lang);
            end
            G = goalsTried(P.Ctx);
            rowsOn(P, P.Parts.tried, numel(G) > 1);
            if numel(G) > 1
                [heads, data] = gbd.tools.design.triedRows(G, lang);
                show(P.Tried, heads, data);
            end
            searched = ~isempty(F) && ~isempty(F.counts);
            rowsOn(P, P.Parts.dropped, searched);
            if searched
                [heads, data, P.DroppedLabel.Text] = gbd.tools.design.droppedRows(F, lang, 12);
                show(P.Dropped, heads, data);
            end
            rowsOn(P, P.Parts.space, ~isempty(F));
            P.SpaceLabel.Text = [gbd.ui.str('goalpage_space_mass', lang) ' ' gbd.ui.str('goalpage_space_not', lang)];
            if searched
                P.SpaceLabel.Text = [sprintf(gbd.ui.str('goalpage_space_text', lang), gbd.ui.fmt(F.counts.variants, lang), ...
                    gbd.ui.fmt(F.counts.measured, lang)) ' ' gbd.ui.str('goalpage_space_not', lang)];
            end
            v = goalInput(P.Ctx);
            show(P.GoalChoice, v, lang);
            [out, why] = gbd.tools.design.missingGoals(lang);
            rule(P.GoalChoice, out, why);
            key = 'goalpage_search';
            if has && strcmp(v, F.goal.id) || has && strcmp(v, 'min_mass') && strcmp(F.goal.id, 'mass')
                key = 'goalpage_search_again';
            end
            if toProve(P)
                key = 'proof_button';
            end
            P.SearchButton.Text = gbd.ui.str(key, lang);
            P.SearchButton.Enable = onOff(isComputeEnabled(P.Ctx) && ~any(strcmp(out, v)));
        end

        function rowsOn(P, handles, on)
            % The grid rows of the components taken out or put back.
            for h = reshape(num2cell(handles), 1, [])
                part = h{1};
                r = part.Layout.Row;
                part.Visible = onOff(on);
                if ~on
                    P.Grid.RowHeight{r} = 0;
                elseif isequal(P.Grid.RowHeight{r}, 0)
                    P.Grid.RowHeight{r} = 'fit';
                end
            end
        end
    end
end

% ================================================================ local functions

function h = at(h, row)
h.Layout.Row = row;
h.Layout.Column = 1;
end

function s = onOff(tf)
s = 'off';
if tf
    s = 'on';
end
end

function [s, tone] = leadHtml(res, F, stale, lang)
% What was searched for and how it ended, or why there is nothing to show.
T = @(key) gbd.ui.str(key, lang);
esc = @gbd.ui.esc;
tone = '';
p = @(class, text) ['<p class="' class '">' text '</p>'];
if isempty(res)
    s = p('big', esc(T('goalpage_why_no_design')));
    return
end
s = '';
if stale
    tone = 'warn';
    s = p('warn', esc(T('goalpage_why_stale')));
end
if ~isequal(res.ok, true)
    tone = 'fail';
    message = res.message;
    if strcmp(lang, 'en')
        message = res.message_en;
    end
    if gbd.tools.design.stoppedByError(res)
        s = [s p('big', esc(T('goalpage_error'))) p('', gbd.ui.prose(sprintf(T('goalpage_error_why'), message), 'html'))];
        return
    end
    s = [s p('big', esc(T('goalpage_none'))) p('', strrep(gbd.ui.prose(sprintf(T('goalpage_none_why'), message), 'html'), newline, '<br>')) ...
        p('', ['<a class="go" data-click="conditions" tabindex="0">' esc(T('goalpage_none_conditions')) '</a>'])];
    return
end
if isempty(F)
    key = 'goalpage_why_project';
    if isempty(which('gbd.goal.search'))
        key = 'goalpage_why_engine';
    end
    s = [s p('big', esc(T(key)))];
    return
end
s = [s p('big', esc(sprintf(T('goalpage_shown'), F.goal.(['name_' lang]))) ) p('', esc([gbd.tools.design.conditionText(F.q, lang) '.']))];
proof = gbd.arch.select.proofOf(res);
if ~isempty(proof) && isempty(F.counts)
    s = [s p('muted', esc(proofText(proof, lang)))];
end
if F.stopped
    s = [s p('warn', esc(T('goalpage_why_stopped')))];
elseif ~isempty(F.counts)
    [longer, minutes] = deal('', gbd.goal.seconds());
    if gbd.goal.asked(res.params)           % else the app searched by itself (gbd.size.otherTeeth)
        [longer, minutes] = deal([' ' T('goalpage_longer')], gbd.goal.seconds(res.params));
    end
    minutes = gbd.ui.fmt(minutes / 60, lang);
    if F.proven
        s = [s p('muted', esc(T('goalpage_proven')))];
    elseif isfinite(F.bound_left)
        s = [s p('muted', esc([sprintf(T('goalpage_not_proven'), minutes, ...
            gbd.ui.amountText(F.bound_left, F.goal.unit, lang, 3)) longer]))];
    else
        s = [s p('muted', esc([sprintf(T('goalpage_not_proven_short'), minutes) longer]))];
    end
end
if ~isempty(F.unchecked)
    s = [s p('warn', esc(T('goalpage_unchecked')))];
end
end

function s = proofText(P, lang)
% Whether a lighter design can be left, in one line.
if P.proven
    s = gbd.ui.str('proof_page_done', lang);
else
    end_ = 'open';                          % the work was used up
    if P.left >= (1 - gbd.calc.shared.leastGain()) * P.kg * (1 - 1e-9)
        end_ = 'within';                    % nothing left is worth the search
    end
    s = sprintf(gbd.ui.str(['proof_page_' end_], lang), gbd.ui.fmt(P.kg - P.left, lang, 'Decimals', 2));
end
s = [s ' ' gbd.ui.str('proof_housing', lang)];
if P.grown
    s = [s ' ' gbd.ui.str('proof_page_grown', lang)];
end
if P.warm
    s = [s ' ' gbd.ui.str('proof_warm', lang)];
end
end

function s = leadCss()
s = ['p{margin:0 0 3px}.box{background:#fff;border:1px solid #dfe4ea;border-left:6px solid #1b5ca8;border-radius:9px;padding:10px 16px 8px}' ...
    '.box.warn{border-left-color:#c98a00}.box.fail{border-left-color:#b42318}.big{font-size:17px;font-weight:650}.fail .big{color:#b42318}p.warn{color:#7a5200;font-weight:600}' ...
    'a.go{color:#1b5ca8;font-weight:600;cursor:pointer}a.go:hover{text-decoration:underline}a.go:after{content:" \203A"}'];
end
