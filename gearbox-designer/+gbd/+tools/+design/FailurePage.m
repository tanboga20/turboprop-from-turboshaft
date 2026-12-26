classdef FailurePage < gbd.tools.Page
%FAILUREPAGE The page "Failure analysis": how the parts of the design shown can fail.
%   gbd.tools.design.FailurePage(parent, ctx) builds the page in parent for the shell ctx.
%
%   For the design on the screen the page answers four questions for every part: how does it fail,
%   what happens then, how is it noticed and how does the design prevent it. The last answer is what
%   the full check has found (designCheck), with a link to the page of that calculation; the page
%   itself calculates nothing (gbd.failure.analysis). Above the table stand what a single failure of
%   each part can do and the chain of causes of a loss of power; below it what critical parts need,
%   failures in service, published removal rates and what the page leaves out.
%
%   Methods (on top of those of gbd.tools.Page):
%     choose(P, part)   the table shows the failures of this part (an id of gbd.failure.data('parts')),
%                       '' for all

    properties (SetAccess = private)
        Answer          % gbd.tools.HtmlPart: the question and its answer
        StateLabel      % why there is no analysis, or that it is out of date
        Single          % gbd.tools.HtmlPart: what a single failure of each part can do
        Axes            % the chain of causes
        Modes           % gbd.tools.HtmlPart: the failures of the part chosen
        Critical        % gbd.tools.HtmlPart: what critical parts need
        Levels          % gbd.tools.HtmlPart: the classes of the effects
        Cases           % gbd.tools.HtmlPart: failures in service
        Rates           % gbd.tools.HtmlPart: published removal rates
        Open            % gbd.tools.HtmlPart: what the page leaves out
        Part = 'teeth'  % the part whose failures are shown, '' for all
        F = []          % the analysis shown (gbd.failure.analysis)
    end

    properties (Access = private)
        Grid
        Drawn = {}      % what the chain of causes was drawn for
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]
        TREE = 520      % [px] height of the chain of causes
    end

    methods
        function P = FailurePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.failure');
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

        function choose(P, part)
            P.Part = part;
            showModes(P);
        end

        function press(P, name)
            [kind, rest] = strtok(name, ':');
            switch kind
                case 'tool'
                    openTool(P.Ctx, rest(2:end));
                case 'part'
                    choose(P, rest(2:end));
            end
        end

        function B = document(P)
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.failure(designResult(P.Ctx), gbd.failure.now(P.Ctx));
            end
        end

        function D = datasets(P)
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.failure(designResult(P.Ctx), gbd.failure.now(P.Ctx));
            end
        end

        function id = exportWhy(P)
            id = designWhy(P, true);
        end
    end

    methods (Access = private)
        function build(P)
            g = uigridlayout(P.Root, [22 1], 'RowHeight', repmat({'fit'}, 1, 22), 'Padding', [14 12 14 14], ...
                'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Grid = g;
            click = @(name) press(P, name);
            P.StateLabel = uilabel(g, 'WordWrap', 'on', 'FontColor', P.AMBER, 'FontWeight', 'bold', 'Text', '');
            P.Answer = gbd.tools.HtmlPart(g, click);
            heading(P, g, 'failure_head_single');
            note(P, g, 'failure_head_single_text');
            P.Single = gbd.tools.HtmlPart(g, click);
            heading(P, g, 'failure_head_tree');
            note(P, g, 'failure_head_tree_text');
            box = uipanel(g, 'BorderType', 'none', 'BackgroundColor', 'w');
            g.RowHeight{box.Layout.Row} = P.TREE;
            P.Axes = axes(box, 'Units', 'pixels', 'Position', [6 6 900 500], 'Visible', 'off');
            set(box, 'AutoResizeChildren', 'off', 'SizeChangedFcn', @(~, ~) sized(P));
            disableDefaultInteractivity(P.Axes);
            P.Axes.Toolbar.Visible = 'off';
            heading(P, g, 'failure_head_table');
            note(P, g, 'failure_head_table_text');
            P.Modes = gbd.tools.HtmlPart(g, click);
            heading(P, g, 'failure_head_critical');
            P.Critical = gbd.tools.HtmlPart(g);
            heading(P, g, 'failure_head_levels');
            note(P, g, 'failure_head_levels_text');
            P.Levels = gbd.tools.HtmlPart(g);
            heading(P, g, 'failure_head_cases');
            P.Cases = gbd.tools.HtmlPart(g);
            heading(P, g, 'failure_head_rates');
            P.Rates = gbd.tools.HtmlPart(g);
            heading(P, g, 'failure_head_open');
            P.Open = gbd.tools.HtmlPart(g);
        end

        function h = heading(P, g, key)
            h = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, h, 'Text', key);
        end

        function h = note(P, g, key)
            h = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bindText(P, h, 'Text', key);
        end

        % ------------------------------------------------------------ what is shown

        function refresh(P)
            lang = language(P.Ctx);
            P.F = gbd.failure.now(P.Ctx);
            why = '';
            if isempty(P.F)
                why = 'failure_why_no_design';
            elseif designStale(P.Ctx)
                why = 'failure_why_stale';
            end
            P.StateLabel.Text = '';
            if ~isempty(why)
                P.StateLabel.Text = gbd.ui.str(why, lang);
            end
            there = ~isempty(P.F);
            for h = {P.Answer.Component, P.Single.Component, P.Axes.Parent, P.Modes.Component}
                rowOn(P, h{1}, there);
            end
            rowOn(P, P.StateLabel, ~isempty(why));
            if there
                show(P.Answer, gbd.tools.design.failureHtml('answer', P.F, lang), css(), @(w) 178 + 60 * (w < 900));
                show(P.Single, gbd.tools.design.failureHtml('single', P.F, lang), css(), @(w) 60 + 34 * numel(P.F.single));
                drawChain(P, lang);
                showModes(P);
            end
            show(P.Critical, gbd.tools.design.failureHtml('critical', P.F, lang), css(), @(w) 190 + 60 * (w < 700));
            show(P.Levels, gbd.tools.design.failureHtml('levels', P.F, lang), css(), @(w) 170 + 60 * (w < 700));
            show(P.Cases, gbd.tools.design.failureHtml('cases', P.F, lang), css(), @(w) 480 + 200 * (w < 700));
            show(P.Rates, gbd.tools.design.failureHtml('rates', P.F, lang), css(), @(w) 260 + 80 * (w < 700));
            show(P.Open, gbd.tools.design.failureHtml('open', P.F, lang), css(), @(w) 120 + 40 * (w < 700));
        end

        function showModes(P)
            if isempty(P.F)
                return
            end
            if ~isempty(P.Part) && ~any(strcmp({P.F.single.part}, P.Part))
                P.Part = P.F.single(1).part;        % the design before had this part, this one has not
            end
            n = nnz(strcmp({P.F.modes.part}, P.Part) | isempty(P.Part));
            show(P.Modes, gbd.tools.design.failureHtml('modes', P.F, language(P.Ctx), P.Part), css(), ...
                @(w) 90 + n * (150 + 190 * (w < 700)));
        end

        function sized(P)
            % The grid gives the picture its room after the page is built, and again with the window.
            if isvalid(P) && ~isempty(P.F) && isgraphics(P.Axes)
                drawChain(P, language(P.Ctx));
            end
        end

        function drawChain(P, lang)
            box = getpixelposition(P.Axes.Parent);
            P.Axes.Position = [6 6 max(box(3:4) - 12, 50)];
            now = {P.F.tree, lang, P.Axes.Position};
            if ~isequaln(now, P.Drawn)
                gbd.failure.drawTree(P.Axes, P.F.tree, lang);
                P.Drawn = now;
            end
        end

        function rowOn(P, h, on)
            % A row of the page taken out or put back; a hidden one takes no room.
            r = h.Layout.Row;
            h.Visible = on;
            if ~on
                P.Grid.RowHeight{r} = 0;
            elseif isequal(P.Grid.RowHeight{r}, 0)
                P.Grid.RowHeight{r} = 'fit';
                if isequal(h, P.Axes.Parent)
                    P.Grid.RowHeight{r} = P.TREE;
                end
            end
        end
    end
end

function s = css()
s = gbd.tools.design.failureHtml('css');
end
