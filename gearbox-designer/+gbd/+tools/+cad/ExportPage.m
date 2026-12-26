classdef ExportPage < gbd.tools.cad.CatiaPage
%EXPORTPAGE The page of the tool Export (Aktarım), cad.export.
%   P = gbd.tools.cad.ExportPage(parent, ctx)
%   P = gbd.tools.cad.ExportPage(parent, ctx, opts)   opts of gbd.tools.cad.CatiaPage
%
%   The parts and the assembly in formats other programs open: STEP, IGES, STL and DXF
%   (gbd.cad.runExport). One button does it all: parts that are not built yet are built
%   first. For DXF alone CATIA need not be open. Its tabs:
%     Write      the formats with what each is good for, how much CATIA reads back, the output
%                folder, the buttons, whether CATIA answers
%     Files      one row per file with its size and what its check found; the row chosen
%                shows all its checks (gbd.cad.checkExports)
%     How to use it
%   Inputs in the project file: formats, the ones that are ticked with a space between them;
%   reopen, 'all' when the STEP file of every part is to be opened again.
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     tick(P, format, tf)   a format ('stp', 'igs', 'stl', 'dxf') ticked or not
%     runInCatia(P)         writes and reads back what is ticked
%     showFile(P, k)        the checks of the k-th file, [] for one row per file

    properties (SetAccess = private)
        Formats = struct()      % the check box of each format
        ReopenBox
        FileTable
        FilesLabel
        Checks                  % gbd.tools.CheckTable
        CheckLabel
    end

    properties (Constant, Access = private)
        KINDS = {'stp', 'igs', 'stl', 'dxf'}
    end

    properties (Access = private)
        Chosen = []
    end

    methods
        function P = ExportPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.export', 'cadrun_export_intro', opts);
            build(P);
            readPlan(P);
        end

        function tick(P, format, tf)
            list = ticked(P);
            list = P.KINDS(ismember(P.KINDS, setdiff(list, {format})) | (strcmp(P.KINDS, format) & tf));
            in = inputsOf(P);
            in.formats = strjoin(list, ' ');
            keep(P, in);
            refresh(P);
        end

        function runInCatia(P)
            S = state(P);
            formats = ticked(P);
            if isempty(formats)
                say(P, 'error', 'cadrun_export_none');
                return
            end
            if ~hasJob(P)
                return
            end
            working(P, @() run());
            if ~isvalid(P)
                return
            end
            C = S.Exports;
            bad = 0;
            if ~isempty(C)
                bad = nnz(~strcmp({C.state}, 'pass'));
            end
            if ~isempty(S.Stopped{1})
                say(P, 'warning', 'cadpages_as_given', S.Stopped);
            elseif ~isempty(S.ExportFailed)
                f = S.ExportFailed(1);
                say(P, 'warning', 'cadrun_export_failed', numel(S.ExportFailed), {f.reason_tr, f.reason_en});
            elseif bad == 0
                say(P, 'ok', 'cadpages_as_given', withUndrawn('cadrun_export_done', numel(C), fullfile(S.Job.user, 'Aktarım')));
            else
                say(P, 'warning', 'cadpages_as_given', withUndrawn('cadrun_export_mixed', numel(C) - bad, bad));
            end
            P.Chosen = [];
            refresh(P);
            P.Tabs.SelectedTab = P.Tabs.Children(2);

            function text = withUndrawn(varargin)
                % The message, and how many parts have no DXF drawing where that format was asked for.
                text = gbd.calc.shared.say(varargin{:});
                n = nnz(~arrayfun(@gbd.cad.hasSection, S.Plan.parts));
                if n > 0 && any(strcmp(formats, 'dxf'))
                    text = strcat(text, {' '}, gbd.calc.shared.say('cadrun_export_no_dxf', n));
                end
            end

            function run()
                lost = {'', ''};
                if any(~strcmp(formats, 'dxf')) && ~isBuilt(S)
                    runJob(S, jobOptions(P, struct()), P.Opts.run);        % the parts and the assembly first
                    if ~isvalid(P) || S.Ended
                        return
                    end
                    lost = S.Stopped;                                      % a script that is gone: the others go on
                end
                o = jobOptions(P, struct('formats', {formats}, 'before', {lost}));
                if strcmp(reopen(P), 'all')
                    o.reopen = 'all';
                end
                exportJob(S, o, P.Opts.export);
            end
        end

        function showFile(P, k)
            P.Chosen = k;
            showChecks(P);
        end
    end

    methods (Access = protected)
        function refresh(P)
            list = ticked(P);
            for f = P.KINDS
                P.Formats.(f{1}).Value = any(strcmp(list, f{1}));
            end
            P.ReopenBox.Value = strcmp(reopen(P), 'all');
            showFiles(P);
            showChecks(P);
            showButtons(P);
        end

        function key = runTip(~)
            key = 'cadrun_export_run_tip';
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            on = @(tf) matlab.lang.OnOffSwitchState(tf);
            S = state(P);
            list = ticked(P);
            alone = isequal(list, {'dxf'});                  % the app draws them itself
            some = ~isempty(S.Plan) && ~isempty(S.Plan.parts) && ~P.Busy;
            P.Buttons.run.Enable = on(some && ~isempty(list) && (alone || answers(P)));
            if alone
                P.Buttons.run.Tooltip = gbd.ui.str('cadrun_export_dxf_tip', language(P.Ctx));
            end
            for f = P.KINDS
                P.Formats.(f{1}).Enable = on(~P.Busy);
            end
            P.ReopenBox.Enable = on(~P.Busy && any(strcmp(list, 'stp')));
        end
    end

    methods (Access = private)
        function build(P)
            [~, g] = tab(P, P.Tabs, 'cadrun_tab_write', {'fit', 'fit', 'fit', 'fit', 'fit', 'fit', '1x'});
            t = uigridlayout(g, [4 2], 'ColumnWidth', {'fit', '1x'}, 'RowHeight', repmat({'fit'}, 1, 4), ...
                'Padding', [0 0 0 0], 'BackgroundColor', P.BG);
            for f = P.KINDS
                P.Formats.(f{1}) = uicheckbox(t, 'FontWeight', 'bold', ...
                    'ValueChangedFcn', @(~, e) safely(P, @() tick(P, f{1}, e.Value)));
                bindText(P, P.Formats.(f{1}), 'Text', ['cadrun_format_' f{1}]);
                label(P, t, ['cadrun_format_' f{1} '_what']);
            end
            P.ReopenBox = uicheckbox(g, 'WordWrap', 'on', 'ValueChangedFcn', @(~, e) safely(P, @() setReopen(P, e.Value)));
            bindText(P, P.ReopenBox, 'Text', 'cadrun_reopen');
            h = label(P, g, 'cadrun_reopen_what');
            h.FontColor = P.MUTED;
            folderRow(P, g);
            linkRow(P, g);
            r = row(P, g, {'fit', 'fit', '1x'});
            P.Buttons.run = mainButton(P, r, 'cadrun_export_run', @() runInCatia(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'cadpages_stop_tip', @() stopRun(P));
            uilabel(g, 'Text', '');                     % an empty last row would spread the others

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_files', {'fit', '1x', 'fit', '1x'});
            P.FilesLabel = label(P, g);
            P.FileTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'SelectionChangedFcn', @(~, e) safely(P, @() showFile(P, e.Selection)));
            headings(P, P.FileTable, 'cadrun_col_', {'export', 'part', 'format', 'size', 'state'});
            fitColumns(P, P.FileTable, P.Tabs, {230, '1x', 200, 100, 150}, {200, 190, 170, 90, 140}, 790);
            P.CheckLabel = label(P, g);
            P.Checks = gbd.tools.CheckTable(g);
            guide(P, P.Tabs, 'cadrun_export_guide_');
        end

        function setReopen(P, tf)
            in = inputsOf(P);
            in.reopen = 'all';
            if ~tf
                in = rmfield(in, 'reopen');
            end
            keep(P, in);
            refresh(P);
        end

        function in = inputsOf(P)
            in = toolInputs(P.Ctx, 'cad.export');
            if ~isstruct(in)
                in = struct();
            end
        end

        function keep(P, in)
            % What is as the app has it is not kept, so that the project counts as unchanged.
            if isfield(in, 'formats') && strcmp(in.formats, strjoin(P.KINDS, ' '))
                in = rmfield(in, 'formats');
            end
            if isempty(fieldnames(in))
                in = [];
            end
            setToolInputs(P.Ctx, 'cad.export', in);
        end

        function list = ticked(P)
            in = inputsOf(P);
            list = P.KINDS;
            if isfield(in, 'formats') && ischar(in.formats)
                list = P.KINDS(ismember(P.KINDS, strsplit(in.formats, ' ')));
            end
        end

        function what = reopen(P)
            in = inputsOf(P);
            what = 'assembly';
            if isfield(in, 'reopen') && strcmp(in.reopen, 'all')
                what = 'all';
            end
        end

        function showFiles(P)
            S = state(P);
            lang = language(P.Ctx);
            C = shownFiles(S);
            removeStyle(P.FileTable);
            data = cell(numel(C), 5);
            names = containers.Map({S.All.parts.id}, {S.All.parts.(['name_' lang])});
            names('assembly') = gbd.ui.str('cadrun_file_normal', lang);
            colors = struct('pass', P.GREEN, 'finding', P.RED, 'not_evaluated', P.AMBER);
            for k = 1:numel(C)
                d = dir(C(k).file);
                bytes = '—';
                if isscalar(d)
                    bytes = gbd.ui.fmt(d.bytes / 1024, lang, 'Significant', 3);
                end
                [~, ~, ext] = fileparts(C(k).name);
                part = '—';
                if isKey(names, C(k).partId)
                    part = names(C(k).partId);
                end
                data(k, :) = {C(k).name, part, gbd.ui.str(['cadrun_format_' ext(2:end)], lang), bytes, ...
                    gbd.ui.str(['page_state_' C(k).state], lang)};
                addStyle(P.FileTable, uistyle('FontColor', colors.(C(k).state), 'FontWeight', 'bold'), 'cell', [k 5]);
            end
            P.FileTable.Data = data;
            addStyle(P.FileTable, uistyle('HorizontalAlignment', 'right'), 'column', 4);
            if isempty(S.Exports)
                P.FilesLabel.Text = gbd.ui.str('cadrun_files_none', lang);
            elseif ~isCurrent(S)
                P.FilesLabel.Text = sprintf(gbd.ui.str('cadpages_compare_other', lang), S.Job.name);
            else
                n = [numel(C), nnz(strcmp({C.state}, 'pass'))];
                P.FilesLabel.Text = sprintf(gbd.ui.str('cadrun_files_sum', lang), gbd.ui.fmt(n(1), lang), ...
                    gbd.ui.fmt(n(2), lang));
            end
        end

        function showChecks(P)
            lang = language(P.Ctx);
            C = shownFiles(state(P));
            checks = gbd.calc.check();
            text = '';
            if ~isempty(C)
                text = gbd.ui.str('cadrun_files_click', lang);
                if ~isempty(P.Chosen) && P.Chosen(1) <= numel(C)
                    checks = C(P.Chosen(1)).rows;
                    text = sprintf(gbd.ui.str('cadrun_files_of', lang), C(P.Chosen(1)).name);
                end
            end
            P.CheckLabel.Text = text;
            update(P.Checks, checks, lang);
        end
    end
end

% ================================================================ local functions

function C = shownFiles(S)
% The files of the job when it is that of the present parts.
C = [];
if ~isempty(S.Exports) && isCurrent(S)
    C = S.Exports;
end
end
