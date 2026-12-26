classdef TracePage < gbd.tools.Page
%TRACEPAGE The page of the tool Calculation trace (Hesap izi), design.trace.
%   P = gbd.tools.design.TracePage(parent, ctx) is the page of design.trace in parent,
%   the panel the shell gives it, with ctx the shell (GearboxDesigner). The shell builds
%   it at its first opening or at the first design result it shows, whichever comes
%   first, then shows every result with render.
%
%   On the left a tree of the steps of the result shown, one node per trace entry, its
%   number in NodeData and as its text the verdict of its checks (✓ all passed, ✗ one
%   failed, · none), its number and the head of its title (up to the first ':', '(' or
%   ','); the nodes of failed entries in red. On the right the entry selected, rendered
%   as in the HTML report (gbd.report.entryHtml) with its formula drawn by
%   gbd.report.texImage in the decimals of the language (gbd.ui.texLocal), at most
%   FORMULA_WIDTH pixels wide. While the page is not open, the formula of a new result
%   waits until it is (shown, settle): the first one takes the interpreter several
%   seconds. A formula image is drawn once per language and kept while
%   the result that holds its formula is shown, so a result that cannot be shown leaves
%   the images of the one shown before it. Without a result, a sentence on what the
%   trace will show.
%
%   Besides the methods of gbd.tools.Page:
%     render(P, res, stale)   the trace of res ([] for none), the first failed entry
%                             shown, else the first; raises when its formula cannot be
%                             drawn (the shell then shows its last result again)
%     relabel(P)              the nodes and the entry shown in the language of the
%                             interface; raises as render does
%     settle(P)               the formula that waits is drawn now, for whoever reads the detail
%     n = traceNodeCount(P)   the nodes of the tree, one per trace entry
%     showTraceStep(P, k)     trace entry k shown, its node selected; nothing when no
%                             node stands for k
%   A click on a node shows its entry through the shell (pageCallback), so that an error
%   while showing it (a formula that cannot be drawn) is the red status line under
%   Compute until the next callback goes through.
%   The static pageHtml(section, lang) is the page of the detail around a section of
%   gbd.report.entryHtml, placeholderHtml(text, color) a card of one muted line; the
%   shell's FEA page shows its items with them too.

    properties (Constant)
        FORMULA_WIDTH = 480     % widest formula line of the detail, pixels (texImage)
    end

    properties (SetAccess = private)
        TraceTree               % uitree: a node per trace entry
        TraceDetail             % uihtml: the selected trace entry
    end

    properties (Access = private)
        Res = []                % the result shown, [] for none
        Images                  % '<lang>|<formula>' -> its image: data URI and width
        Waiting = false         % the entry selected still needs its formula drawn (settle)
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = TracePage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.trace');
            P.Images = containers.Map('KeyType', 'char', 'ValueType', 'any');
            g = uigridlayout(parent, [1 2], 'ColumnWidth', {250, '1x'}, ...
                'Padding', [10 10 10 10], 'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.TraceTree = uitree(g, 'FontSize', 12.5, ...
                'SelectionChangedFcn', @(~, e) onSelected(P, e));
            P.TraceDetail = uihtml(g);
            render(P, [], false);
        end

        function render(P, res, ~)
            % One tree node per trace entry of res, its number in NodeData, failed ones in
            % red; the first failed entry (or the first one) shown. Once it is shown, the
            % formula images of any other result go.
            P.Res = res;
            P.Waiting = false;
            delete(P.TraceTree.Children);
            removeStyle(P.TraceTree);
            lang = language(P.Ctx);
            if isempty(res) || isempty(res.trace)
                P.TraceDetail.HTMLSource = P.pageHtml(P.placeholderHtml(gbd.ui.str('ui_trace_none', lang)), lang);
                keepImages(P);
                return
            end
            E = res.trace;
            nodes = gobjects(1, numel(E));
            for k = 1:numel(E)
                nodes(k) = uitreenode(P.TraceTree, 'Text', nodeText(E(k), k, lang), 'NodeData', k);
            end
            failed = arrayfun(@(e) strcmp(verdictOf(e), 'fail'), E);
            if any(failed)
                addStyle(P.TraceTree, uistyle('FontColor', P.RED), 'node', nodes(failed));
            end
            first = find(failed, 1);
            if isempty(first)
                first = 1;
            end
            if strcmp(P.Root.Visible, 'on')
                showTraceStep(P, first);
            else
                P.TraceTree.SelectedNodes = nodes(first);
                P.Waiting = true;
                writeStep(P, false);
            end
            keepImages(P);
        end

        function shown(P, isShown)
            % The page opened: its text is there at once, the formula that waited follows.
            if isShown && P.Waiting
                drawnow;
                if P.Waiting && strcmp(P.Root.Visible, 'on')    % (the user may have gone on meanwhile)
                    pageCallback(P.Ctx, @() settle(P));
                end
            end
        end

        function settle(P)
            % The formula of the entry selected, when it still waits for the page to be opened.
            if P.Waiting
                writeStep(P, true);
            end
        end

        function relabel(P)
            % Each node written again from its trace entry (NodeData), the entry selected
            % shown again (the first when none is); the sentence without a result.
            relabel@gbd.tools.Page(P);
            lang = language(P.Ctx);
            nodes = P.TraceTree.Children;
            for node = reshape(nodes, 1, [])
                node.Text = nodeText(P.Res.trace(node.NodeData), node.NodeData, lang);
            end
            if isempty(nodes)
                P.TraceDetail.HTMLSource = P.pageHtml(P.placeholderHtml(gbd.ui.str('ui_trace_none', lang)), lang);
            elseif P.Waiting
                writeStep(P, false);
            elseif isempty(P.TraceTree.SelectedNodes)
                showTraceStep(P, nodes(1).NodeData);
            else
                showTraceStep(P, P.TraceTree.SelectedNodes(1).NodeData);
            end
        end

        function n = traceNodeCount(P)
            n = numel(findall(P.TraceTree, 'Type', 'uitreenode'));
        end

        function showTraceStep(P, k)
            % Trace entry k of the result shown in the detail, its node (NodeData k)
            % selected; nothing when no node stands for it.
            nodes = P.TraceTree.Children;
            if isempty(nodes)                       % (an empty list has no NodeData)
                return
            end
            node = nodes([nodes.NodeData] == k);
            if isempty(node)
                return
            end
            P.TraceTree.SelectedNodes = node;
            writeStep(P, true);
        end
    end

    methods (Static)
        function html = pageHtml(section, lang)
            % The page of the detail: the sections' style sheet (gbd.report.entryHtml),
            % with the card padding of the narrower panel. lang, 'tr' or 'en', is the
            % language of the page: the browser writes the capitals of a heading by it
            % (Girdiler: GİRDİLER in Turkish, GIRDILER in any other language).
            html = ['<!DOCTYPE html><html lang="' lang '"><head><meta charset="utf-8"><style>' ...
                'body{margin:0;padding:2px 4px 10px;background:#f4f6f9;color:#1d2733;' ...
                'font:14px/1.5 "Segoe UI",Arial,sans-serif}' gbd.report.entryHtml('css') ...
                '.card{margin:0;padding:14px 16px}</style></head><body>' section '</body></html>'];
        end

        function s = placeholderHtml(text, color)
            % A card of one muted line; in color (RGB) when given.
            style = '';
            if nargin > 1
                style = sprintf(' style="color:#%02x%02x%02x"', round(255 * color));
            end
            s = ['<section class="card"><p class="muted"' style '>' gbd.ui.esc(text) '</p></section>'];
        end
    end

    methods (Access = private)
        function writeStep(P, drawn)
            % The entry selected in the detail; without its formula when not drawn: the first
            % formula takes the interpreter several seconds, which a result shown on another
            % page does not wait for.
            k = P.TraceTree.SelectedNodes(1).NodeData;
            e = P.Res.trace(k);
            lang = language(P.Ctx);
            img = [];
            if drawn
                P.Waiting = false;      % (a formula that cannot be drawn is said once)
                img = formulaImage(P, e, lang);
            end
            section = gbd.report.entryHtml(e, k, lang, img, 'lang', ...
                'Steps', {P.Res.trace.id}, 'Cause', gbd.ui.resultCause(P.Res));
            P.TraceDetail.HTMLSource = P.pageHtml(section, lang);
        end

        function onSelected(P, event)
            % A step chosen in the tree, shown through the shell: an error while showing
            % it is the red status line, not an error of the callback.
            if isempty(event.SelectedNodes)
                return
            end
            k = event.SelectedNodes(1).NodeData;
            pageCallback(P.Ctx, @() showTraceStep(P, k));
        end

        function img = formulaImage(P, e, lang)
            % The formula image of trace entry e in lang as a data URI: gbd.report.texImage
            % of the formula with the language's decimals (gbd.ui.texLocal), drawn once
            % per language and formula; [] when the entry has no formula.
            img = [];
            tex = char(e.formula_tex);
            if isempty(strtrim(tex))
                return
            end
            key = [lang '|' tex];
            if isKey(P.Images, key)
                img = P.Images(key);
                return
            end
            file = [tempname '.png'];
            cleaner = onCleanup(@() deleteIfThere(file));
            gbd.report.texImage(gbd.ui.texLocal(tex, lang), file, P.FORMULA_WIDTH);
            fid = fopen(file, 'r');
            bytes = fread(fid, Inf, '*uint8');
            fclose(fid);
            info = imfinfo(file);
            img = struct('src', ['data:image/png;base64,' matlab.net.base64encode(bytes)], ...
                'width', round(info.Width / 2));
            P.Images(key) = img;
        end

        function keepImages(P)
            % The formula images of the result shown kept, those of any other dropped.
            keep = {};
            if ~isempty(P.Res) && ~isempty(P.Res.trace)
                keep = cellfun(@char, {P.Res.trace.formula_tex}, 'UniformOutput', false);
            end
            for key = reshape(keys(P.Images), 1, [])
                if ~ismember(extractAfter(key{1}, '|'), keep)
                    remove(P.Images, key{1});
                end
            end
        end
    end

    methods
        function B = document(P)
            % The report of the calculation steps.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.trace(designResult(P.Ctx));
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.trace(designResult(P.Ctx));
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = designWhy(P, false);
        end
    end
end

% ================================================================ local functions

function s = nodeText(e, k, lang)
% A node of the tree: the verdict of its checks (gbd.trace.checkStates: ✓ passed, ✗
% failed, – not evaluated, · none), its number and the head of its title (up to the
% first ':', '(' or ','); the detail shows the whole title.
marks = struct('none', '·', 'pass', '✓', 'fail', '✗', 'not_evaluated', '–');
mark = marks.(verdictOf(e));
s = sprintf('%s  %d. %s', mark, k, gbd.ui.prose(regexprep(e.(['title_' lang]), '\s*[:(,].*$', ''), 'plain'));
end

function v = verdictOf(e)
% The verdict of an entry's checks (gbd.trace.checkStates); a design run has no zero load.
[~, ~, v] = gbd.trace.checkStates(e.checks);
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
