classdef AnsysPage < gbd.tools.cad.CatiaPage
%ANSYSPAGE The page of the tool ANSYS package (ANSYS paketi), cad.ansys.
%   P = gbd.tools.cad.AnsysPage(parent, ctx)
%   P = gbd.tools.cad.AnsysPage(parent, ctx, opts)   opts.model in the place of gbd.ansys.model, for the tests
%
%   Writes a folder that solves the housing of the design in ANSYS and compares the result with that of the app
%   (gbd.ansys.write), and shows this comparison once ANSYS is done (gbd.ansys.read). Neither ANSYS nor CATIA is
%   started here. Its tabs:
%     Write      what the package holds, the geometry it takes, the output folder, the button
%     Results    the results of a package folder: app, ANSYS, difference, allowed stress
%     How to use it
%   The project of ANSYS Workbench gets the geometry from CATIA when the job of this design has an assembly
%   in the STEP format, the mesh of the app else.
%
%   Methods:
%     writePackage(P)          the folder, in the output folder; Folder holds it
%     readResults(P, folder)   the results in it, without a folder the user chooses one
%     showLoad(P, route, k)    the k-th load set of the solution number route

    properties (SetAccess = private)
        Folder = ''             % the last package written or read
        GeometryLabel
        ResultLabel
        RouteMenu
        LoadMenu
        ResultTable
        Results = []            % gbd.ansys.read
    end

    properties (Access = private)
        Model
    end

    methods
        function P = AnsysPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.ansys', 'ansyspack_intro', opts);
            P.Model = @gbd.ansys.model;
            if isfield(opts, 'model')
                P.Model = opts.model;
            end
            build(P);
            readPlan(P);
        end

        function writePackage(P)
            S = state(P);
            if isempty(rootOf(S, P.Ctx)) && isempty(chooseFolder(P))
                say(P, 'error', 'ansyspack_no_folder');
                return
            end
            res = designResult(P.Ctx);
            lang = language(P.Ctx);
            [step, parts] = stepOf(P);
            folder = fullfile(rootOf(S, P.Ctx), sprintf('ANSYS_%s_%s', char(res.arch), ...
                char(datetime('now', 'Format', 'yyyyMMdd-HHmmss'))));
            working(P, @() run());

            function run()
                try
                    A = P.Model(res, @progress);
                    gbd.ansys.write(A, folder, lang, step, parts);
                catch err
                    if ~startsWith(err.identifier, {'gbd:ansys:', 'gbd:io:', 'gbd:calc:'}) || ~isvalid(P)
                        rethrow(err);
                    end
                    say(P, 'error', 'ansyspack_failed', err.message);
                    return
                end
                if isvalid(P)
                    P.Folder = folder;
                    say(P, 'ok', 'ansyspack_written', folder);
                end
            end

            function progress(share)
                if isvalid(P)
                    say(P, 'info', 'ansyspack_solving', round(100 * share));
                    drawnow
                end
            end
        end

        function readResults(P, folder)
            if nargin < 2
                folder = uigetdir(P.Folder);
                if isequal(folder, 0)
                    return
                end
            end
            try
                R = gbd.ansys.read(folder);
            catch err
                if ~strcmp(err.identifier, 'gbd:ansys:folder')
                    rethrow(err);
                end
                say(P, 'error', 'ansyspack_not_package', folder);
                return
            end
            P.Folder = folder;
            P.Results = R;
            if isempty(R)
                say(P, 'warning', 'ansyspack_no_results');
            else
                say(P, 'ok', 'ansyspack_read', folder);
            end
            showLoad(P, 1, min(2, numel([R(1:min(1, end)).loads])));
        end

        function showLoad(P, route, k)
            lang = language(P.Ctx);
            R = P.Results;
            if isempty(R)
                P.ResultLabel.Text = gbd.ui.str('ansyspack_none', lang);
                set([P.RouteMenu, P.LoadMenu], 'Items', {}, 'Enable', 'off');
                P.ResultTable.Data = {};
                return
            end
            say2 = @(key, varargin) sprintf(gbd.ui.str(key, lang), varargin{:});
            set(P.RouteMenu, 'Items', arrayfun(@(r) say2(['ansyspack_route_' r.route]), R, 'UniformOutput', false), ...
                'ItemsData', 1:numel(R), 'Value', route, 'Enable', 'on');
            r = R(route);
            set(P.LoadMenu, 'Items', r.loads, 'ItemsData', 1:numel(r.loads), 'Value', k, 'Enable', 'on');
            geometry = {'ansyspack_from_mesh', 'ansyspack_from_cad'};
            P.ResultLabel.Text = say2('ansyspack_solved', r.design, r.version, say2(geometry{1 + r.cad}), ...
                gbd.ui.fmt(r.nodes, lang), gbd.ui.fmt(r.elements, lang));
            rows = r.rows([r.rows.load] == k);
            data = cell(numel(rows), 6);
            number = @(v, varargin) gbd.ui.fmt(v, lang, varargin{:});
            for i = 1:numel(rows)
                q = rows(i);
                [diff, allowed] = deal('—');
                if ~isnan(q.diff)
                    diff = number(q.diff, 'Decimals', 1);
                end
                if ~isnan(q.allowed)
                    allowed = number(q.allowed, 'Decimals', 1);
                end
                data(i, :) = {say2(['ansyspack_kind_' q.kind]), q.name, number(q.app, 'Significant', 4), ...
                    number(q.ansys, 'Significant', 4), diff, allowed};
            end
            removeStyle(P.ResultTable);
            P.ResultTable.Data = data;
            addStyle(P.ResultTable, uistyle('HorizontalAlignment', 'right'), 'column', 3:6);
            over = find([rows.ansys] > [rows.allowed]);
            if ~isempty(over)
                addStyle(P.ResultTable, uistyle('FontColor', P.RED, 'FontWeight', 'bold'), 'cell', [over(:), repmat(4, numel(over), 1)]);
            end
        end
    end

    methods (Access = protected)
        function refresh(P)
            step = stepOf(P);
            if isempty(step)
                P.GeometryLabel.Text = gbd.ui.str('ansyspack_geometry_mesh', language(P.Ctx));
            else
                P.GeometryLabel.Text = sprintf(gbd.ui.str('ansyspack_geometry_step', language(P.Ctx)), step);
            end
            if isempty(P.Results)
                showLoad(P, 1, 1);
            else
                showLoad(P, P.RouteMenu.Value, P.LoadMenu.Value);
            end
            showButtons(P);
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            P.Work.RowHeight{3} = 0;                    % the accessory gearbox has no part in this
            P.BoxNote.Visible = 'off';
            P.Buttons.package.Enable = on(~isempty(state(P).Plan) && ~P.Busy);
            P.Buttons.show.Enable = on(isfolder(P.Folder) && ~P.Busy);
            P.Buttons.results.Enable = on(~P.Busy);
        end
    end

    methods (Access = private)
        function build(P)
            [~, g] = tab(P, P.Tabs, 'ansyspack_tab_write', {'fit', 'fit', 'fit', 'fit', 'fit', '1x'});
            label(P, g, 'ansyspack_what');
            label(P, g, 'ansyspack_covers');
            P.GeometryLabel = label(P, g);
            r = row(P, g, {'fit', '1x', 'fit'});
            h = label(P, r, 'cadpages_folder');
            h.WordWrap = 'off';
            P.FolderField = uieditfield(r, 'text', 'Editable', 'off');
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.Buttons.folder = button(P, r, 'ui_out_choose', 'cadpages_folder_tip', @() chooseFolder(P));
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.package = mainButton(P, r, 'ansyspack_write', @() writePackage(P));
            P.Buttons.show = button(P, r, 'ansyspack_open', 'ansyspack_open_tip', @() winopen(P.Folder));
            uilabel(g, 'Text', '');                     % an empty last row would spread the others

            [~, g] = tab(P, P.Tabs, 'ansyspack_tab_results', {'fit', 'fit', '1x'});
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.results = mainButton(P, r, 'ansyspack_results', @() readResults(P));
            P.RouteMenu = uidropdown(r, 'Items', {}, 'ValueChangedFcn', @(~, ~) safely(P, @() showLoad(P, P.RouteMenu.Value, 1)));
            P.LoadMenu = uidropdown(r, 'Items', {}, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() showLoad(P, P.RouteMenu.Value, P.LoadMenu.Value)));
            P.ResultLabel = label(P, g);
            P.ResultTable = uitable(g, 'RowName', {}, 'FontSize', 12);
            headings(P, P.ResultTable, 'ansyspack_head_', {'what', 'where', 'app', 'ansys', 'diff', 'allowed'});
            fitColumns(P, P.ResultTable, P.Tabs, {200, '1x', 100, 100, 90, 120}, {190, 330, 90, 90, 80, 110}, 890);
            guide(P, P.Tabs, 'ansyspack_guide_');
        end

        function [file, parts] = stepOf(P)
            % The assembly of this design as CATIA wrote it, and the numbers of the parts that make its housing.
            [file, parts] = deal('', {});
            S = state(P);
            if isempty(S.Job) || ~isCurrent(S)
                return
            end
            at = fullfile(S.Job.user, 'Aktarım', [gbd.cad.asciiName(sprintf('%s-montaj', S.Plan.project)) '.stp']);
            p = S.Plan.parts;
            p = p(strcmp({p.kind}, 'housing'));
            if isfile(at) && ~isempty(p)
                [file, parts] = deal(at, {p.partNo});
            end
        end
    end
end
