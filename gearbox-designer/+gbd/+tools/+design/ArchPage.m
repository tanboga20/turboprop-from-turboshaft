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
%   user selects under the table.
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
    end

    properties (Access = private)
        Res = []                % the result shown, [] for none
    end

    methods
        function P = ArchPage(parent, ctx)
            P@gbd.tools.Page(parent, ctx, 'design.arch');
            P.ArchView = gbd.ui.architectureView(parent);
            P.ArchitectureTable = P.ArchView.table;
            P.ArchitectureDetail = P.ArchView.detail;
            render(P, [], false);
        end

        function render(P, res, ~)
            P.Res = res;
            P.ArchView.update(res, language(P.Ctx));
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
end
