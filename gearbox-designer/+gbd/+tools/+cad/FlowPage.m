classdef FlowPage < gbd.tools.Page
%FLOWPAGE The page of the tool Flow round the propeller (Pervane akışı), cad.flow.
%   P = gbd.tools.cad.FlowPage(parent, ctx)
%   P = gbd.tools.cad.FlowPage(parent, ctx, opts)   for the tests: opts.solve in the place of
%   gbd.calc.blade.solve, opts.write in that of gbd.flow.package
%
%   Writes a folder that solves the flow round one propeller blade in Ansys Fluent, and the strength
%   of the blade in ANSYS Mechanical APDL (gbd.flow.package). The blade is the one of the page Propeller blade (calc.blade): its inputs of
%   the context, those of its example when it was not used. Asked here: one of its flight points,
%   how fine the mesh is, and the output folder. Ansys is not started here.
%
%   Methods:
%     writePackage(P)   the folder, in the output folder; Folder holds it

    properties (SetAccess = private)
        Folder = ''         % the last package written
        BladeLabel
        PointMenu           % the flight points of the blade page: 'to', 'up', 'cr', 'lo'
        MeshMenu            % 'coarse', 'normal', 'fine'
        FolderField
        Buttons = struct()
        Message
    end

    properties (Constant)
        POINTS = {'to', 'takeoff'; 'up', 'climb'; 'cr', 'cruise'; 'lo', 'loiter'}
        MESHES = {'coarse', 'normal', 'fine'}
    end

    properties (Access = private)
        Solve
        Write
        Said = {}           % the message: tone, key, values
        Busy = false
    end

    methods
        function P = FlowPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.Page(parent, ctx, 'cad.flow');
            [P.Solve, P.Write] = deal(@(in) gbd.calc.blade.solve(in), @gbd.flow.package);
            for f = {'solve', 'Solve'; 'write', 'Write'}'
                if isfield(opts, f{1})
                    P.(f{2}) = opts.(f{1});
                end
            end
            build(P);
            showBlade(P);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showBlade(P);
            showMessage(P);
        end

        function shown(P, isShown)
            % The blade and the folder as they are now: other pages change them.
            if isShown && ~P.Busy
                showBlade(P);
            end
        end

        function folder = writePackage(P)
            % The folder; '' when no output folder was chosen or the package failed.
            folder = '';
            root = outputFolder(P.Ctx);
            if isempty(root)
                root = chooseOutputFolder(P.Ctx);
            end
            showFolder(P);
            if isempty(root)
                say(P, 'error', 'flowpack_no_folder');
                return
            end
            P.Busy = true;
            showButtons(P);
            closes = onCleanup(@() rest(P));
            try
                progress(0, 'blade');
                in = blade(P);
                s = P.Solve(in);
                p = s.points(strcmp({s.points.id}, P.POINTS{strcmp(P.POINTS(:, 1), P.PointMenu.Value), 2}));
                at = fullfile(char(root), ['Fluent_' char(datetime('now', 'Format', 'yyyyMMdd-HHmmss'))]);
                [~, A, G] = P.Write(at, s.P.B, struct('V', p.V, 'h', p.h, 'rpm', p.rpm, 'P', p.P), ...
                    language(P.Ctx), P.MeshMenu.Value, in.bl_material, @progress);
            catch err
                if ~startsWith(err.identifier, {'gbd:flow:', 'gbd:io:'}) || ~isvalid(P)
                    rethrow(err);
                end
                say(P, 'error', 'flowpack_failed', err.message);
                return
            end
            if ~isvalid(P)
                return
            end
            [P.Folder, folder] = deal(at);
            if A.found
                say(P, 'ok', 'flowpack_written', at, G.cells);
            else
                say(P, 'warning', 'flowpack_no_angle', at);
            end

            function progress(share, ~)
                if isvalid(P)
                    say(P, 'info', 'flowpack_working', round(100 * share));
                    drawnow limitrate
                end
            end
        end
    end

    methods (Access = private)
        function build(P)
            % The parts stand in a grid of their own inside the one that scrolls: texts that wrap, straight
            % in the grid that scrolls, keep MATLAB measuring and the page never comes to rest.
            around = uigridlayout(P.Root, [2 1], 'RowHeight', {'fit', '1x'}, 'ColumnWidth', {'1x'}, 'Padding', 0, ...
                'BackgroundColor', P.WHITE, 'Scrollable', 'on');
            g = uigridlayout(around, [9 1], 'RowHeight', {'fit', 'fit', 'fit', 30, 30, 30, 36, 'fit', 'fit'}, ...
                'ColumnWidth', {'1x'}, 'Padding', [18 16 18 16], 'RowSpacing', 12, 'BackgroundColor', P.WHITE);
            bindText(P, text(g, P.MUTED), 'Text', 'flowpack_intro');
            bindText(P, text(g, P.INK), 'Text', 'flowpack_what');
            P.BladeLabel = text(g, P.INK);
            P.PointMenu = uidropdown(line('flowpack_point'), 'Items', {}, 'ValueChangedFcn', @(~, ~) []);
            P.MeshMenu = uidropdown(line('flowpack_mesh'), 'Items', {}, 'ValueChangedFcn', @(~, ~) []);
            r = line('ui_out_folder');
            r.ColumnWidth = {200, '1x', 110};
            P.FolderField = uieditfield(r, 'text', 'Editable', 'off');
            bindText(P, P.FolderField, 'Placeholder', 'ui_out_folder_none');
            P.Buttons.folder = press(r, 'ui_out_choose', @() chooseFolder(P));
            r = uigridlayout(g, [1 4], 'RowHeight', {'1x'}, 'ColumnWidth', {'fit', 'fit', 'fit', '1x'}, ...
                'Padding', 0, 'ColumnSpacing', 12, 'BackgroundColor', P.WHITE);
            P.Buttons.write = press(r, 'flowpack_write', @() writePackage(P));
            set(P.Buttons.write, 'FontWeight', 'bold', 'BackgroundColor', P.BLUE, 'FontColor', P.WHITE);
            P.Buttons.show = press(r, 'flowpack_open', @() winopen(P.Folder));
            P.Buttons.blade = press(r, 'flowpack_blade_page', @() openTool(P.Ctx, 'calc.blade'));
            P.Message = text(g, P.INK);
            bindText(P, text(g, P.INK), 'Text', 'flowpack_steps');

            function h = text(parent, color)
                h = uilabel(parent, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top', 'FontColor', color);
            end

            function r = line(key)
                r = uigridlayout(g, [1 2], 'RowHeight', {'1x'}, 'ColumnWidth', {200, 420}, 'Padding', 0, ...
                    'ColumnSpacing', 12, 'BackgroundColor', P.WHITE);
                h = uilabel(r, 'FontWeight', 'bold', 'FontColor', P.INK);
                bindText(P, h, 'Text', key);
            end

            function b = press(parent, key, fcn)
                b = uibutton(parent, 'ButtonPushedFcn', @(~, ~) safely(P, fcn));
                bindText(P, b, 'Text', key);
            end
        end

        function in = blade(P)
            % The inputs of the blade page, those of its example where it holds none.
            in = toolInputs(P.Ctx, 'calc.blade');
            if isempty(in)
                T = gbd.tools.catalog();
                T = T(strcmp({T.id}, 'calc.blade'));
                in = gbd.calc.defaults(T.calc());
            end
        end

        function showBlade(P)
            in = blade(P);
            lang = language(P.Ctx);
            n = @(v, varargin) gbd.ui.fmt(v, lang, varargin{:});
            P.BladeLabel.Text = sprintf(gbd.ui.str('flowpack_blade', lang), n(in.bl_blades), ...
                n(in.bl_D_m, 'Significant', 4), n(in.bl_n_rpm, 'Significant', 5), ...
                gbd.ui.str(['choice_bl_material_' in.bl_material], lang));
            has = cellfun(@(p) ~isempty(in.(['bl_' p '_V'])) && isfinite(in.(['bl_' p '_V'])), P.POINTS(:, 1))';
            ids = P.POINTS(has, 1)';
            words = cellfun(@(p) sprintf(gbd.ui.str(['flowpack_point_' p], lang), n(in.(['bl_' p '_V']), 'Significant', 4), ...
                n(in.(['bl_' p '_h']), 'Significant', 5), n(in.(['bl_' p '_P']), 'Significant', 4)), ids, 'UniformOutput', false);
            keep(P.PointMenu, words, ids, 'cr');
            keep(P.MeshMenu, cellfun(@(m) gbd.ui.str(['flowpack_mesh_' m], lang), P.MESHES, 'UniformOutput', false), ...
                P.MESHES, 'normal');
            showFolder(P);
            showButtons(P);
        end

        function chooseFolder(P)
            chooseOutputFolder(P.Ctx);
            showFolder(P);
        end

        function showFolder(P)
            P.FolderField.Value = char(outputFolder(P.Ctx));
        end

        function showButtons(P)
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            set([P.Buttons.write, P.Buttons.folder, P.PointMenu, P.MeshMenu], 'Enable', on(~P.Busy));
            P.Buttons.show.Enable = on(~P.Busy && isfolder(P.Folder));
        end

        function rest(P)
            if isvalid(P)
                P.Busy = false;
                showButtons(P);
            end
        end

        function say(P, tone, key, varargin)
            P.Said = [{tone, key}, varargin];
            showMessage(P);
        end

        function showMessage(P)
            if isempty(P.Said)
                P.Message.Text = '';
                return
            end
            lang = language(P.Ctx);
            v = P.Said(3:end);
            number = cellfun(@isnumeric, v);
            v(number) = cellfun(@(x) gbd.ui.fmt(x, lang), v(number), 'UniformOutput', false);
            P.Message.Text = sprintf(gbd.ui.str(P.Said{2}, lang), v{:});
            colors = struct('ok', P.GREEN, 'error', P.RED, 'warning', P.RED, 'info', P.INK);
            P.Message.FontColor = colors.(P.Said{1});
        end

        function safely(P, action)
            % A callback: an unexpected error is a red message and goes to reportError.
            try
                action();
            catch err
                if isvalid(P)
                    if strcmp(err.identifier, 'gbd:flow:mesh')
                        say(P, 'error', 'flowpack_poor');
                        return
                    end
                    say(P, 'error', 'flowpack_failed', err.message);
                    reportError(P.Ctx, err);
                end
            end
        end
    end
end

function keep(menu, words, ids, first)
% New words for a menu; what was chosen stays chosen while it is there.
v = menu.Value;
if ~ischar(v) || ~any(strcmp(ids, v))
    v = first;
end
set(menu, 'Items', words, 'ItemsData', ids, 'Value', v);
end
