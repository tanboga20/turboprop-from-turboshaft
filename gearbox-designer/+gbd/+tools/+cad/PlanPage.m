classdef (Abstract) PlanPage < gbd.tools.Page
%PLANPAGE A CAD page that shows the part plan of the design: what all of them have in common.
%   P@gbd.tools.cad.PlanPage(parent, ctx, id, intro) in the constructor of a page draws the
%   sentences of the dictionary text intro and, below them, the empty grid Work. The page
%   fills Work, then calls readPlan(P). A page gives the method
%     refresh(P)     shows state(P) in the language of the window; called with a plan only
%   The plan is that of the window's gbd.tools.cad.JobState. Without one Work is hidden: a
%   line says why, and a button leads to Engine and mission. A design whose inputs have
%   changed since is shown with a line that says so. While the page is hidden it waits; the
%   plan is brought up to date when the page opens, as another page may have changed it.

    properties (SetAccess = protected)
        Work            % the grid of the page
        StateLabel      % no design, no plan, or inputs changed since
        DesignButton    % to Engine and mission
    end

    properties (Access = private)
        IsShown = true
        Rows            % the grid of the sentences, the line and Work
        Fit = @() []    % gives the columns of the page's table their widths (fitColumns)
    end

    properties (Constant, Access = protected)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods (Abstract, Access = protected)
        refresh(P)
    end

    methods
        function P = PlanPage(parent, ctx, id, intro)
            P@gbd.tools.Page(parent, ctx, id);
            g = uigridlayout(parent, [3 1], 'RowHeight', {'fit', 'fit', '1x'}, 'Padding', [14 12 14 12], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
            P.Rows = g;
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', intro);
            top = row(P, g, {'1x', 'fit'});
            P.StateLabel = uilabel(top, 'WordWrap', 'on', 'FontColor', P.AMBER, 'Text', '');
            P.DesignButton = button(P, top, 'cadpages_go_design', '', @() openTool(P.Ctx, 'design.engine'));
            P.Work = uigridlayout(g, [1 1], 'Padding', [0 0 0 0], 'RowSpacing', 8, 'BackgroundColor', P.BG);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showPlan(P);
        end

        function designChanged(P)
            if P.IsShown
                readPlan(P);
            end
        end

        function shown(P, isShown)
            P.IsShown = isShown;
            if isShown
                readPlan(P);
            end
        end

        function setInputs(P, ~)
            % The inputs of a project: they are in the context already.
            readPlan(P);
        end

        function S = state(P)
            S = gbd.tools.cad.JobState.of(P.Ctx);
        end
    end

    methods (Access = protected)
        function readPlan(P)
            S = state(P);
            designChanged(S, P.Ctx);
            if ~isempty(S.Failure)
                reportError(P.Ctx, S.Failure);
            end
            showPlan(P);
        end

        function g = row(P, parent, widths)
            g = uigridlayout(parent, [1 numel(widths)], 'ColumnWidth', widths, 'RowHeight', {'fit'}, ...
                'Padding', [0 0 0 0], 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
        end

        function b = button(P, parent, key, tip, fcn)
            b = uibutton(parent, 'ButtonPushedFcn', @(~, ~) safely(P, fcn));
            bindText(P, b, 'Text', key);
            if ~isempty(tip)
                bindText(P, b, 'Tooltip', tip);
            end
        end

        function h = label(P, parent, key)
            h = uilabel(parent, 'WordWrap', 'on', 'FontColor', P.INK, 'Text', '');
            if nargin > 2
                bindText(P, h, 'Text', key);
            end
        end

        function [t, g] = tab(P, tabs, key, rows)
            % A tab with a grid of these row heights.
            t = uitab(tabs, 'BackgroundColor', P.BG);
            if ~isempty(key)
                bindText(P, t, 'Title', key);
            end
            g = uigridlayout(t, [numel(rows) 1], 'RowHeight', rows, 'Padding', [10 10 10 10], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG);
        end

        function guide(P, tabs, prefix)
            % The tab of the rows <prefix>1, <prefix>2, ... with a line between them.
            t = uitab(tabs, 'BackgroundColor', P.WHITE);
            bindText(P, t, 'Title', 'cadpages_tab_guide');
            g = uigridlayout(t, [1 1], 'RowHeight', {'fit'}, 'Scrollable', 'on', 'BackgroundColor', P.WHITE);
            h = uilabel(g, 'WordWrap', 'on', 'FontColor', P.INK, 'VerticalAlignment', 'top');
            bind(P, h, 'Text', @(lang) guideLines(prefix, lang));
        end

        function fitColumns(P, table, tabs, wide, narrow, needed)
            % The columns of a table in tabs: wide, which share the width, or narrow, in
            % pixels, where there is less than needed. The table then scrolls sideways. They
            % are fitted when the tabs change their size and when the page shows a plan.
            start = tabs.Position;                      % before the grid has placed the tabs
            table.ColumnWidth = wide;
            set(tabs, 'AutoResizeChildren', 'off', 'SizeChangedFcn', @(~, ~) fit());
            P.Fit = @fit;

            function fit()
                if ~isvalid(P) || ~isvalid(table)
                    return
                end
                want = wide;
                if ~isequal(tabs.Position, start) && tabs.Position(3) < needed
                    want = narrow;
                end
                if ~isequal(table.ColumnWidth, want)
                    table.ColumnWidth = want;
                end
            end
        end

        function tf = needsPlan(~)
            % Whether the page has nothing to show without a design; one that has something
            % says false, and its refresh then finds no plan in state(P).
            tf = true;
        end

        function headings(P, h, prefix, names)
            bind(P, h, 'ColumnName', @(lang) cellfun(@(k) gbd.ui.str([prefix k], lang), names, 'UniformOutput', false));
        end

        function safely(P, fcn)
            % A press or an entry; an unexpected error goes to the shell.
            try
                fcn();
            catch err
                if isvalid(P)
                    reportError(P.Ctx, err);
                end
            end
        end
    end

    methods (Access = private)
        function showPlan(P)
            notify(P, 'ExportsChanged');
            S = state(P);
            has = ~isempty(S.Plan);
            text = S.Why{1 + strcmp(language(P.Ctx), 'en')};
            if has && designStale(P.Ctx)
                text = gbd.ui.str('cadpages_stale', language(P.Ctx));
            end
            P.StateLabel.Text = text;
            P.StateLabel.Parent.Visible = matlab.lang.OnOffSwitchState(~isempty(text));
            P.DesignButton.Visible = P.StateLabel.Parent.Visible;
            if isempty(text)
                P.Rows.RowHeight{2} = 0;
            else
                P.Rows.RowHeight{2} = 'fit';
            end
            P.Work.Visible = matlab.lang.OnOffSwitchState(has || ~needsPlan(P));
            if has || ~needsPlan(P)
                refresh(P);
                P.Fit();
            end
        end
    end

    methods
        function B = document(P)
            % The report of the parts of the design; a page with a report of its own has its
            % own document.
            B = [];
            if isempty(exportWhy(P))
                [plan, compare] = planned(P);
                B = gbd.report.pages.partsList(plan, compare, P.Id);
            end
        end

        function D = datasets(P)
            % The parts of the design as numbers.
            D = [];
            if isempty(exportWhy(P))
                [plan, compare] = planned(P);
                [~, D] = gbd.report.pages.partsList(plan, compare, P.Id);
            end
        end

        function id = exportWhy(P)
            % There is nothing to write without a part plan.
            id = '';
            job = state(P);
            if isempty(job) || isempty(job.Plan)
                id = 'page_export_no_design';
            end
        end
    end

    methods (Access = private)
        function [plan, compare] = planned(P)
            % The part plan and what CATIA has built of it, [] for nothing.
            job = state(P);
            plan = job.Plan;
            compare = [];
            if isCurrent(job)
                compare = job.Compare;
            end
        end
    end
end

function lines = guideLines(prefix, lang)
T = gbd.ui.str(lang);
lines = {};
k = 1;
while isfield(T, sprintf('%s%d', prefix, k))
    lines = [lines, {T.(sprintf('%s%d', prefix, k)), ''}]; %#ok<AGROW>
    k = k + 1;
end
end
