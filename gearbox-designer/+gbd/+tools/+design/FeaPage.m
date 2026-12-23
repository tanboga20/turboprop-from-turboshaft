classdef FeaPage < gbd.tools.Page
%FEAPAGE The page of the tool FEA (T700), design.fea.
%   P = gbd.tools.design.FeaPage(parent, ctx) is the page of design.fea in parent, the
%   panel the shell gives it, with ctx the shell (GearboxDesigner). The shell builds it
%   at its first use (its opening, or a hook of the window that reaches it) and gives it
%   the engine of the inputs and the FEA set with update; the page needs no run and is
%   never stale.
%
%   Over both columns the sentences on its source (FeaIntro): what the results belong
%   to, where they come from, how they are reproduced. For the engine study_t700 a tree
%   of the audited finite-element results of the earlier project's T700 example
%   (gbd.fea; its detailed design, not the app's preliminary design), one node per item
%   and a last one for the results not shown with their reasons, NodeData the item's
%   number (0 for the last); beside it the item selected as a card (gbd.fea.itemHtml)
%   with its figure, read or drawn once per language and item and kept for the session.
%   For any other engine a note naming the engine to choose, the sentences and the tree
%   hidden. A set that cannot be read or a figure that cannot be drawn is a red message
%   in the detail, never an error.
%
%   Besides the methods of gbd.tools.Page:
%     update(P, engine, fea)  the page for the engine id engine and the set fea
%                             (gbd.fea.load, or the MException of reading it), built
%                             again only when the engine or the language changed since
%                             it was last drawn; the language alone rewrites the nodes
%                             and shows the selected item again
%     relabel(P)              the sentences, the nodes and the item shown in the
%                             language of the interface
%     n = feaNodeCount(P)     the nodes of the tree: N items and the results not shown
%                             for study_t700 with its set read, else 0
%     showFeaItem(P, k)       FEA item k (1..N) or, for 0, the results not shown, its
%                             node selected; nothing when no node stands for k
%     html = feaDetailHtml(P) the page of the detail

    properties (Constant)
        FEA_TREE_WIDTH = 320    % the tree column, pixels
    end

    properties (SetAccess = private)
        FeaIntro                % the sentences above the tree: frame, source, reproduction
        FeaTree                 % uitree: a node per item, the results not shown last
        FeaDetail               % uihtml: the selected item or the results not shown
    end

    properties (Access = private)
        Fea = []                % the FEA set (gbd.fea.load), or the MException of reading it
        Engine = ''             % the engine id the page is drawn for
        Shown = {}              % the {engine, language} the page was last drawn for
        Figures = struct('tr', {{}}, 'en', {{}})    % the figure of each item, per language
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
    end

    methods
        function P = FeaPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.fea');
            g = uigridlayout(parent, [2 2], 'RowHeight', {'fit', '1x'}, ...
                'ColumnWidth', {P.FEA_TREE_WIDTH, '1x'}, 'Padding', [10 10 10 10], 'RowSpacing', 8, ...
                'ColumnSpacing', 10, 'BackgroundColor', P.BG);
            P.FeaIntro = place(uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED), ...
                1, [1 2]);
            bind(P, P.FeaIntro, 'Text', @(lang) cellfun(@(id) gbd.ui.str(id, lang), ...
                {'ui_fea_frame', 'ui_fea_source', 'ui_fea_repro'}, 'UniformOutput', false));
            P.FeaTree = place(uitree(g, 'FontSize', 12.5, ...
                'SelectionChangedFcn', @(~, e) onSelected(P, e)), 2, 1);
            P.FeaDetail = place(uihtml(g), 2, 2);
        end

        function update(P, engine, fea)
            % The page for the engine and the language of the interface, built again only
            % when one of them changed: for the T700 study its items and the results not
            % shown, item 1 shown; a red message when its set could not be read; a note
            % for any other engine, with the sentences above and the tree hidden. The
            % language alone rewrites the nodes from their NodeData and shows the
            % selected one again. Never raises.
            P.Fea = fea;
            notify(P, 'ExportsChanged');
            P.Engine = char(engine);
            lang = language(P.Ctx);
            if isequal(P.Shown, {P.Engine, lang})
                return
            end
            relabelOnly = ~isempty(P.Shown) && strcmp(P.Shown{1}, P.Engine);
            P.Shown = {P.Engine, lang};
            nodes = P.FeaTree.Children;
            try
                if relabelOnly && ~isempty(nodes)
                    texts = gbd.fea.nodeTexts(P.Fea, lang);
                    for node = reshape(nodes, 1, [])     % NodeData 0, the results not shown, last
                        node.Text = texts{node.NodeData + numel(texts) * (node.NodeData == 0)};
                    end
                    selected = [P.FeaTree.SelectedNodes; nodes(1)];
                    showFeaItem(P, selected(1).NodeData);
                    return
                end
                delete(nodes);
                study = strcmp(P.Engine, 'study_t700');
                loaded = study && isstruct(P.Fea);
                sizes = {0, 0; 'fit', 0; 'fit', P.FEA_TREE_WIDTH};  % other engine, unread, read
                P.FeaTree.Parent.RowHeight{1} = sizes{1 + study + loaded, 1};
                P.FeaTree.Parent.ColumnWidth{1} = sizes{1 + study + loaded, 2};
                if loaded
                    texts = gbd.fea.nodeTexts(P.Fea, lang);
                    for k = [1:numel(texts) - 1, 0]
                        uitreenode(P.FeaTree, 'Text', texts{k + numel(texts) * (k == 0)}, 'NodeData', k);
                    end
                    showFeaItem(P, 1);
                elseif study
                    P.FeaDetail.HTMLSource = errorPage(P.Fea.message, lang, P.RED);
                else                                % the note names the engine to choose
                    E = gbd.lib.engines();
                    name = E.(['name_' lang])(E.id == "study_t700");
                    P.FeaDetail.HTMLSource = notePage(sprintf(gbd.ui.str('ui_fea_other', lang), ...
                        char(name)));
                end
            catch err
                P.FeaDetail.HTMLSource = errorPage(err.message, lang, P.RED);
            end
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            update(P, P.Engine, P.Fea);
        end

        function n = feaNodeCount(P)
            n = numel(findall(P.FeaTree, 'Type', 'uitreenode'));
        end

        function showFeaItem(P, k)
            % FEA item k (1..N) or the results not shown (0) in the detail, its node
            % selected; nothing when no node stands for k. A figure is read or drawn once
            % per language and item; one that fails is a red message, as is any error.
            % Another item chosen while a figure is drawn (a click handled meanwhile) keeps
            % the detail: this call then writes nothing, its figure kept for later.
            nodes = P.FeaTree.Children;
            if isempty(nodes) || ~any([nodes.NodeData] == k)
                return
            end
            node = nodes([nodes.NodeData] == k);
            P.FeaTree.SelectedNodes = node;
            lang = language(P.Ctx);
            try
                if k == 0
                    section = gbd.fea.excludedHtml(P.Fea, lang);
                else
                    if numel(P.Figures.(lang)) < k || isempty(P.Figures.(lang){k})
                        P.Figures.(lang){k} = gbd.fea.figureImage(P.Fea, k, lang);
                    end
                    section = gbd.fea.itemHtml(P.Fea.items(k, :), lang, P.Figures.(lang){k});
                end
                if isequal(P.FeaTree.SelectedNodes, node)
                    P.FeaDetail.HTMLSource = gbd.tools.design.TracePage.pageHtml(section);
                end
            catch err
                if isequal(P.FeaTree.SelectedNodes, node)
                    P.FeaDetail.HTMLSource = errorPage(err.message, lang, P.RED);
                end
            end
        end

        function html = feaDetailHtml(P)
            html = P.FeaDetail.HTMLSource;
        end
    end

    methods (Access = private)
        function onSelected(P, event)
            if ~isempty(event.SelectedNodes)
                showFeaItem(P, event.SelectedNodes(1).NodeData);
            end
        end
    end

    methods
        function B = document(P)
            % The report of the stored results.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.fea(P.Fea);
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.fea(P.Fea);
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = '';
            if ~isstruct(P.Fea) || feaNodeCount(P) == 0
                id = 'page_export_none';
            end
        end
    end
end

% ================================================================ local functions

function h = place(h, row, column)
h.Layout.Row = row;
h.Layout.Column = column;
end

function html = notePage(varargin)
% A page of the detail holding one muted line, in the look of the trace's detail
% (gbd.tools.design.TracePage): notePage(text) or notePage(text, color), color RGB.
html = gbd.tools.design.TracePage.pageHtml(gbd.tools.design.TracePage.placeholderHtml(varargin{:}));
end

function html = errorPage(message, lang, color)
% The detail of an error: its message after ui_fea_error, in color.
html = notePage(sprintf(gbd.ui.str('ui_fea_error', lang), message), color);
end
