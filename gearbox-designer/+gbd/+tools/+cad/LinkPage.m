classdef LinkPage < gbd.tools.cad.CatiaPage
%LINKPAGE The page of the tool Connection and check (Bağlantı ve doğrulama), cad.link.
%   P = gbd.tools.cad.LinkPage(parent, ctx)
%   P = gbd.tools.cad.LinkPage(parent, ctx, opts)   opts of gbd.tools.cad.CatiaPage
%
%   Whether CATIA answers and what to do when it does not, and all of the last job in one
%   place. Its tabs:
%     Connection   the answer of CATIA (gbd.cad.probe) and what to do, the button that reads the
%                  results of a job that ran on another computer
%     Last job     its folders, and one row per part, product and exported file with what the
%                  comparison found
%     Runs         the scripts in the order they ran, when, for how long and how they ended
%     How to use it
%   Without a design the connection can be checked all the same.
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     compareJob(P)   the results of a job.json the user picks

    properties (SetAccess = private)
        JobLabel
        Checks                  % gbd.tools.CheckTable
        LogTable
        LogLabel
    end

    methods
        function P = LinkPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.link', 'cadrun_link_intro', opts);
            build(P);
            readPlan(P);
        end

        function compareJob(P)
            file = askOpenFile(P.Ctx, '.json');
            if isempty(file)
                return
            end
            S = state(P);
            try
                openJob(S, file);
            catch err
                if ~strcmp(err.identifier, 'gbd:cad:notJob')
                    rethrow(err);
                end
                say(P, 'error', 'cadpages_not_job');
                return
            end
            tone = 'warning';
            if strcmp(S.Compare.summary.state, 'pass')
                tone = 'ok';
            end
            say(P, tone, 'cadpages_compared', S.Job.name, {S.Compare.summary.text_tr, S.Compare.summary.text_en});
            refresh(P);
            P.Tabs.SelectedTab = P.Tabs.Children(2);
        end
    end

    methods (Access = protected)
        function refresh(P)
            showJob(P);
            showButtons(P);
        end

        function tf = needsPlan(~)
            tf = false;
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            P.Buttons.compare.Enable = matlab.lang.OnOffSwitchState(~P.Busy);
        end
    end

    methods (Access = private)
        function build(P)
            [~, g] = tab(P, P.Tabs, 'cadrun_tab_link', {'fit', 'fit', 'fit', '1x'});
            linkRow(P, g);
            h = label(P, g, 'cadrun_compare_what');
            h.FontColor = P.MUTED;
            r = row(P, g, {'fit', '1x'});
            P.Buttons.compare = button(P, r, 'cadpages_compare', 'cadpages_compare_tip', @() compareJob(P));
            uilabel(g, 'Text', '');                     % an empty last row would spread the others

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_job', {'fit', 'fit', '1x'});
            r = row(P, g, {'fit', '1x'});
            P.Buttons.open = button(P, r, 'cadpages_open_folder', '', @() winopen(state(P).Job.user));
            P.JobLabel = label(P, g);
            P.Checks = gbd.tools.CheckTable(g);

            [~, g] = tab(P, P.Tabs, 'cadrun_tab_runs', {'fit', '1x'});
            P.LogLabel = label(P, g);
            P.LogTable = uitable(g, 'RowName', {}, 'FontSize', 12);
            headings(P, P.LogTable, 'cadrun_col_', {'when', 'script', 'result', 'seconds', 'step'});
            fitColumns(P, P.LogTable, P.Tabs, {150, '1x', 170, 90, '1x'}, {140, 220, 150, 80, 170}, 760);
            guide(P, P.Tabs, 'cadrun_link_guide_');
        end

        function showJob(P)
            S = state(P);
            lang = language(P.Ctx);
            if isempty(S.Job)
                P.JobLabel.Text = gbd.ui.str('cadrun_job_none', lang);
                P.LogLabel.Text = P.JobLabel.Text;
                P.LogTable.Data = cell(0, 5);
                update(P.Checks, gbd.calc.check(), lang);
                return
            end
            P.JobLabel.Text = sprintf(gbd.ui.str('cadrun_job_where', lang), S.Job.name, S.Job.user, S.Job.stage);
            update(P.Checks, summary(S), lang);
            T = logOf(S.Job);
            data = cell(size(T, 1), 5);
            for k = 1:size(T, 1)
                data(k, :) = {strrep(T{k, 1}, 'T', ' '), T{k, 2}, gbd.ui.str(['cadrun_run_' T{k, 3}], lang), ...
                    gbd.ui.fmt(T{k, 4}, lang), T{k, 5}};
            end
            P.LogTable.Data = data;
            removeStyle(P.LogTable);
            addStyle(P.LogTable, uistyle('HorizontalAlignment', 'right'), 'column', 4);
            bad = find(~strcmp(T(:, 3), 'ok'));
            if ~isempty(bad)
                addStyle(P.LogTable, uistyle('FontColor', P.RED, 'FontWeight', 'bold'), 'cell', ...
                    [bad, 3 * ones(numel(bad), 1)]);
            end
            P.LogLabel.Text = sprintf(gbd.ui.str('cadrun_runs_sum', lang), gbd.ui.fmt(size(T, 1), lang), ...
                gbd.ui.fmt(round(sum([T{:, 4}])), lang), gbd.ui.fmt(numel(bad), lang));
        end
    end
end

% ================================================================ local functions

function T = logOf(J)
% The rows of run.log, newest last: time, script, status, seconds, step.
T = cell(0, 5);
for folder = {J.stage, J.user}
    file = fullfile(folder{1}, 'GeriOkuma', 'run.log');
    if isfile(file)
        lines = readlines(file, 'Encoding', 'UTF-8', 'EmptyLineRule', 'skip');
        for k = 1:numel(lines)
            f = strsplit(char(lines(k)), ';', 'CollapseDelimiters', false);
            if numel(f) >= 5 && any(strcmp(f{3}, {'ok', 'script_error', 'timeout', 'no_catia', 'no_cscript'}))
                T(end + 1, :) = {f{1}, f{2}, f{3}, str2double(f{4}), strjoin(f(5:end), ';')}; %#ok<AGROW>
            end
        end
        return
    end
end
end

function rows = summary(S)
% One check per part, product and exported file of the job, the whole of it in one table.
rows = gbd.calc.check();
parts = S.Job.plan.parts;
if ~iscell(parts)
    parts = num2cell(parts);
end
for k = 1:numel(S.Compare.parts)
    c = S.Compare.parts(k);
    p = parts{cellfun(@(q) strcmp(q.id, c.id), parts)};
    add(c.id, {[p.partNo ' ' p.name_tr], [p.partNo ' ' p.name_en]}, c.state, c.created, c.planned, c.rows);
end
for c = reshape(S.Products, 1, [])
    add(c.id, gbd.calc.shared.say(['cadassembly_name_' c.id]), c.state, c.created, c.planned, c.rows);
end
for k = 1:numel(S.Exports)
    c = S.Exports(k);
    add(sprintf('export_%d', k), {c.name, c.name}, c.state, NaN, NaN, c.rows);
end

    function add(id, label, state, value, limit, checks)
        why = {'', ''};
        for r = reshape(checks(~strcmp({checks.state}, 'pass')), 1, [])
            why = strcat(why, {[r.label_tr ': ' r.reason_tr ' '], [r.label_en ': ' r.reason_en ' ']});
        end
        if strcmp(state, 'not_evaluated')
            value = NaN;
        end
        rows(end + 1) = gbd.calc.check(id, label, state, value, limit, '', strtrim(why));
    end
end
