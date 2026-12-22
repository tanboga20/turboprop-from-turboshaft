classdef MaintenancePage < gbd.tools.cad.PlanPage
%MAINTENANCEPAGE The page of the tool Maintenance plan (Bakım planı), production.maintenance.
%   P = gbd.tools.production.MaintenancePage(parent, ctx)
%
%   What a mechanic does on the gearbox of the design, when, with what and why
%   (gbd.maint.plan). The bearings are those the user selected on the CAD pages or in the
%   calculator, and for the others the lightest of the catalogue that fits; the parts are those
%   of the part editor; the oil, the bolts and the sudden stop come from the calculators, where
%   the user has run them.
%   Above the tabs stand the reliability, from the range of gbd.maint.reliability, and the
%   period of the overhaul that follows from it. The tabs:
%     jobs       every job, filtered by place and by what it waits for; the row chosen shows
%                below what is done and why, and takes an interval of the user's own
%     period     why the box is opened so much earlier than one bearing would need, drawn
%     events     what to do after an overtorque, a sudden stop and the like
%     limits     new sizes and limits; the row chosen shows its reason, and takes a limit of the
%                user's own where the app does not calculate one
%     settings   the tightening torques and the vibration frequencies
%     open       what the plan does not know, and where to find out
%   Two buttons write the handbook as a PDF and the plan as an Excel workbook (gbd.maint.write).
%
%   The inputs of the tool, as the project file holds them: reliability_pct, own_<id of a job>
%   [h] and limit_<id of a limit>. A value of the user's own is marked as such everywhere.
%   The first plan of a design takes some seconds; a change of the inputs of this page only
%   works out again what depends on it.
%
%   Besides the methods of gbd.tools.cad.PlanPage:
%     setReliability(P, pct)      a percentage of the list
%     setFilter(P, place, wait)   'all', 'line' or 'shop'; 'all', 'hours', 'condition', 'none'
%     selectJob(P, id), selectLimit(P, id)   the row of a job or a limit
%     setOwnInterval(P, id, h), setOwnLimit(P, id, x)   [] takes the own value away
%     selectDrawing(P, id)        'chance', 'share', 'period' or 'section'
%     file = save(P, kind)        'pdf' or 'xlsx'; '' when the user gives up or it fails
%     B = document(P)             the handbook (gbd.maint.document), [] without a design
%     D = datasets(P)             its sheets (gbd.maint.datasets), [] without a design

    properties (SetAccess = private)
        M = []                  % gbd.maint.plan of what is shown, [] before one
        Reliability             % the drop-down of the percentages
        Period                  % the period of the overhaul, in large letters
        PeriodNote              % what the percentage means
        Buttons = struct()      % pdf, xlsx, own, own_clear, limit, limit_clear
        Message
        Tabs
        Jobs                    % the table of the jobs
        Filters = struct()      % place, wait
        JobDetail               % the text of the job chosen
        OwnField                % the own interval of the job chosen
        Why                     % the explanation of the period
        Drawing                 % the drop-down of the drawings
        Axes
        DrawingNote
        Events                  % gbd.tools.TextTable
        First                   % the parts in the order they reach their limit, the same
        Limits                  % the table of the sizes and limits
        LimitDetail
        LimitField
        LimitRow                % the grid of the own limit
        Torques                 % gbd.tools.TextTable, as the next two
        Lines                   % the vibration
        Unknowns
        Job = ''                % the id of the job chosen
        Limit = ''              % the id of the limit chosen
    end

    properties (Access = private)
        Shown = {}              % the ids of the jobs in the table
        Seen = {}               % what the slow part of M was made of
        MessageFcn = []
    end

    properties (Constant, Access = private)
        PLACES = {'all', 'line', 'shop'}
        WAITS = {'all', 'hours', 'condition', 'none'}
        DRAWINGS = {'chance', 'share', 'period', 'section'}
        COLUMNS = struct('jobs', {{'no', 'title', 'place', 'when', 'basis'}}, ...
            'events', {{'event', 'range', 'what', 'why'}}, 'first', {{'event', 'part', 'at', 'cause'}}, 'limits', {{'kind', 'part', 'new', 'limit'}}, ...
            'torques', {{'part', 'bolt', 'torque', 'reason'}}, 'lines', {{'line', 'hz', 'mean'}}, ...
            'unknowns', {{'open', 'where'}})
    end

    methods
        function P = MaintenancePage(parent, ctx)
            P@gbd.tools.cad.PlanPage(parent, ctx, 'production.maintenance', 'maintpage_intro');
            build(P);
            readPlan(P);
        end

        function relabel(P)
            relabel@gbd.tools.cad.PlanPage(P);
            showMessage(P);
        end

        function setReliability(P, pct)
            keep(P, 'reliability_pct', pct);
        end

        function setFilter(P, place, wait)
            P.Filters.place.Value = place;
            P.Filters.wait.Value = wait;
            showJobs(P);
        end

        function selectJob(P, id)
            P.Job = id;
            showJob(P);
        end

        function selectLimit(P, id)
            P.Limit = id;
            showLimit(P);
        end

        function setOwnInterval(P, id, h)
            keep(P, ['own_' id], h);
        end

        function setOwnLimit(P, id, x)
            keep(P, ['limit_' id], x);
        end

        function selectDrawing(P, id)
            P.Drawing.Value = id;
            draw(P);
        end

        function B = document(P)
            B = [];
            if hasPlan(P)
                B = gbd.maint.document(P.M);
            end
        end

        function D = datasets(P)
            D = [];
            if hasPlan(P)
                D = gbd.maint.datasets(P.M);
            end
        end

        function file = save(P, kind)
            lang = language(P.Ctx);
            asked = char(askSaveFile(P.Ctx, ['.' kind], [gbd.ui.str('maintdoc_file', lang) '.' kind]));
            file = '';
            if isempty(asked)
                return
            end
            [folder, name] = fileparts(asked);
            pdf = strcmp(kind, 'pdf');
            try
                r = gbd.maint.write(folder, P.M, lang, 'Pdf', pdf, 'Excel', ~pdf, 'Name', name, ...
                    'Print', @(h, p) printPdf(P.Ctx, h, p));
            catch err
                if ~strcmp(err.identifier, 'gbd:io:write')
                    rethrow(err);
                end
                say(P, 'error', 'cadpages_write_failed', folder);
                return
            end
            if ~isempty(r.why)
                file = r.html;
                say(P, 'error', ['maintpage_pdf_' r.why], r.html);
                return
            end
            file = [r.pdf r.xlsx];
            say(P, 'ok', 'maintpage_saved', file);
        end
    end

    methods (Access = protected)
        function refresh(P)
            res = designResult(P.Ctx);
            job = state(P);
            [ctx, seen] = inputsOf(P, res, job.All);
            if isempty(P.M) || ~isequaln(seen, P.Seen)
                P.M = [];
                P.Period.Text = gbd.ui.str('maintpage_working', language(P.Ctx));
                P.PeriodNote.Text = '';
                drawnow;
                P.M = gbd.maint.plan(res, planOf(P, res, ctx), [], ctx);
                P.Seen = seen;
            else
                ctx.before = P.M;
                P.M = gbd.maint.plan(res, P.M.P, [], ctx);
            end
            showAll(P);
        end
    end

    methods (Access = private)
        function tf = hasPlan(P)
            % Whether the page shows a plan: M stays behind when its design has gone.
            tf = ~isempty(P.M) && ~isempty(state(P).Plan);
        end

        function [ctx, seen] = inputsOf(P, res, all)
            % The inputs of gbd.maint.plan from what the window holds, and what the slow part of
            % it depends on.
            in = toolInputs(P.Ctx, P.Id);
            ctx = struct('brg', chosenIn(all), 'reliability_pct', [], 'own', struct(), 'limits', struct());
            if isstruct(in)
                if isfield(in, 'reliability_pct')
                    ctx.reliability_pct = in.reliability_pct;
                end
                for f = reshape(fieldnames(in), 1, [])
                    if startsWith(f{1}, 'own_')
                        ctx.own.(extractAfter(f{1}, 4)) = in.(f{1});
                    elseif startsWith(f{1}, 'limit_')
                        ctx.limits.(extractAfter(f{1}, 6)) = in.(f{1});
                    end
                end
            end
            ctx.lube = [];
            if ~isempty(toolResult(P.Ctx, 'calc.lube'))
                ctx.lube = toolInputs(P.Ctx, 'calc.lube');
            end
            ctx.bolt = [];
            if ~isempty(toolResult(P.Ctx, 'calc.bolt'))
                ctx.bolt = struct('in', toolInputs(P.Ctx, 'calc.bolt'), 'out', toolResult(P.Ctx, 'calc.bolt'));
            end
            ctx.torsion = toolResult(P.Ctx, 'advanced.torsion');
            seen = {res.arch, res.R.best, res.R.in, ctx.brg, ctx.lube, ctx.bolt, checksOf(ctx.torsion), ...
                toolInputs(P.Ctx, 'cad.partedit')};
        end

        function plan = planOf(P, res, ctx)
            % The part plan with a bearing in every place that has one, and the edited parts.
            brg = gbd.maint.bearings(res, ctx.brg);
            plan = gbd.cad.partPlan(res, struct('bearings', rmfield(brg, 'own')));
            plan = gbd.cad.edit.apply(plan, toolInputs(P.Ctx, 'cad.partedit'));
        end

        function keep(P, name, value)
            % An input of this page set or, for [], taken away; then the plan again.
            in = toolInputs(P.Ctx, P.Id);
            if ~isstruct(in)
                in = struct();
            end
            if isempty(value) && isfield(in, name)
                in = rmfield(in, name);
            elseif ~isempty(value)
                in.(name) = value;
            end
            if isempty(fieldnames(in))
                in = [];
            end
            setToolInputs(P.Ctx, P.Id, in);
            readPlan(P);
        end

        % -------------------------------------------------------------- the components

        function build(P)
            set(P.Work, 'RowHeight', {'fit', 0, '1x'}, 'ColumnWidth', {'1x'});
            g = uigridlayout(P.Work, [2 5], 'RowHeight', {'fit', 'fit'}, 'ColumnWidth', {'fit', 90, '1x', 'fit', 'fit'}, ...
                'Padding', [12 10 12 10], 'ColumnSpacing', 10, 'RowSpacing', 4, 'BackgroundColor', P.WHITE);
            h = label(P, g, 'maintpage_reliability');
            h.WordWrap = 'off';
            R = gbd.maint.reliability();
            P.Reliability = uidropdown(g, 'Items', {'93'}, 'ItemsData', 93, ...
                'ValueChangedFcn', @(~, e) safely(P, @() setReliability(P, e.Value)));
            bind(P, P.Reliability, 'Items', @(lang) percents(R.lo:R.hi, lang));
            P.Reliability.ItemsData = R.lo:R.hi;
            P.Reliability.Value = R.proposed;
            bindText(P, P.Reliability, 'Tooltip', 'maintpage_reliability_tip');
            P.Period = label(P, g);
            set(P.Period, 'FontSize', 17, 'FontWeight', 'bold', 'FontColor', P.BLUE);
            P.Buttons.pdf = button(P, g, 'maintpage_pdf', 'maintpage_pdf_tip', @() save(P, 'pdf'));
            P.Buttons.xlsx = button(P, g, 'maintpage_xlsx', 'maintpage_xlsx_tip', @() save(P, 'xlsx'));
            P.PeriodNote = label(P, g);
            P.PeriodNote.Layout.Row = 2;
            P.PeriodNote.Layout.Column = [1 5];
            P.PeriodNote.FontColor = P.MUTED;
            P.Message = label(P, P.Work);
            P.Tabs = uitabgroup(P.Work);
            buildJobs(P);
            buildPeriod(P);
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_events', {'fit', '3x', 'fit', '1x'});
            label(P, g, 'maintpage_events_note');
            P.Events = gbd.tools.TextTable(g, {'main', 'word', 'text', 'text'});
            label(P, g, 'maintpage_first_note');
            P.First = gbd.tools.TextTable(g, {'word', 'main', 'word', 'text'});
            buildLimits(P);
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_settings', {'fit', '2x', 'fit', '3x'});
            label(P, g, 'maintpage_torques_note');
            P.Torques = gbd.tools.TextTable(g, {'main', 'word', 'word', 'text'});
            label(P, g, 'maintpage_lines_note');
            P.Lines = gbd.tools.TextTable(g, {'main', 'number', 'text'});
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_open', {'fit', '1x'});
            label(P, g, 'maintpage_open_note');
            P.Unknowns = gbd.tools.TextTable(g, {'main', 'text'});
            guide(P, P.Tabs, 'maintpage_guide_');
        end

        function buildJobs(P)
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_jobs', {'fit', '1x', 190, 'fit'});
            r = row(P, g, {'fit', 170, 'fit', 210, '1x'});
            for f = {'place', 'wait'}
                h = label(P, r, ['maintpage_filter_' f{1}]);
                h.WordWrap = 'off';
                values = P.([upper(f{1}) 'S']);
                P.Filters.(f{1}) = uidropdown(r, 'Items', values, 'ItemsData', values, 'Value', 'all', ...
                    'ValueChangedFcn', @(~, ~) safely(P, @() showJobs(P)));
                key = ['maintpage_' f{1} '_'];
                bind(P, P.Filters.(f{1}), 'Items', @(lang) cellfun(@(v) gbd.ui.str([key v], lang), values, 'UniformOutput', false));
            end
            P.Jobs = grid4(P, g, 'jobs', {44, '2x', 130, '2x', 120});
            set(P.Jobs, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'SelectionChangedFcn', @(~, e) safely(P, @() jobChosen(P, e.Selection)));
            P.JobDetail = detail(P, g);
            r = row(P, g, {'fit', 90, 'fit', 'fit', '1x'});
            h = label(P, r, 'maintpage_own');
            h.WordWrap = 'off';
            P.OwnField = uieditfield(r, 'text');
            bindText(P, P.OwnField, 'Tooltip', 'maintpage_own_tip');
            P.Buttons.own = button(P, r, 'maintpage_own_keep', '', @() ownTyped(P, 'own'));
            P.Buttons.own_clear = button(P, r, 'maintpage_own_clear', '', @() setOwnInterval(P, P.Job, []));
        end

        function buildPeriod(P)
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_period', {'1x'});
            g.ColumnWidth = {'2x', '3x'};
            P.Why = detail(P, g);
            right = uigridlayout(g, [3 1], 'RowHeight', {'fit', '1x', 'fit'}, 'Padding', [0 0 0 0], 'RowSpacing', 6, ...
                'BackgroundColor', P.BG);
            ids = P.DRAWINGS;
            P.Drawing = uidropdown(right, 'Items', ids, 'ItemsData', ids, 'Value', ids{1}, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() draw(P)));
            bind(P, P.Drawing, 'Items', @(lang) cellfun(@(v) gbd.ui.str(titleKey(v), lang), ids, 'UniformOutput', false));
            box = uipanel(right, 'BorderType', 'none', 'BackgroundColor', P.WHITE);
            P.Axes = axes(box, 'Units', 'normalized', 'OuterPosition', [0 0 1 1]);
            disableDefaultInteractivity(P.Axes);
            P.Axes.Toolbar.Visible = 'off';
            P.DrawingNote = label(P, right);
            P.DrawingNote.FontColor = P.MUTED;
        end

        function buildLimits(P)
            [~, g] = tab(P, P.Tabs, 'maintpage_tab_limits', {'fit', '1x', 130, 0});
            label(P, g, 'maintpage_limits_note');
            P.Limits = grid4(P, g, 'limits', {190, '3x', 190, 170});
            set(P.Limits, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'SelectionChangedFcn', @(~, e) safely(P, @() limitChosen(P, e.Selection)));
            P.LimitDetail = detail(P, g);
            P.LimitRow = row(P, g, {'fit', 90, 'fit', 'fit', '1x'});
            h = label(P, P.LimitRow, 'maintpage_limit');
            h.WordWrap = 'off';
            P.LimitField = uieditfield(P.LimitRow, 'text');
            P.Buttons.limit = button(P, P.LimitRow, 'maintpage_own_keep', '', @() ownTyped(P, 'limit'));
            P.Buttons.limit_clear = button(P, P.LimitRow, 'maintpage_own_clear', '', @() setOwnLimit(P, P.Limit, []));
        end

        function h = grid4(P, parent, name, widths)
            h = uitable(parent, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, numel(P.COLUMNS.(name))), 'ColumnWidth', widths);
            headings(P, h, 'maintpage_col_', P.COLUMNS.(name));
        end

        function h = detail(P, parent)
            % A text that scrolls when it is longer than its place.
            h = uitextarea(parent, 'Editable', 'off', 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.INK, ...
                'BackgroundColor', P.WHITE);
        end

        % -------------------------------------------------------------- what they show

        function showAll(P)
            lang = language(P.Ctx);
            M = P.M;                                    %#ok<*PROPLC>
            if any(P.Reliability.ItemsData == M.pct)
                P.Reliability.Value = M.pct;
            end
            if isnan(M.period.value)
                P.Period.Text = gbd.ui.str('maintpage_period_open', lang);
            else
                P.Period.Text = sprintf(gbd.ui.str(['maintpage_period_' M.period.basis], lang), gbd.ui.fmt(M.period.value, lang));
            end
            P.PeriodNote.Text = M.period.(['reason_' lang]);
            showJobs(P);
            P.Why.Value = spaced([M.why.(['text_' lang]); {M.duty.(['note_' lang])}]);
            draw(P);
            showEvents(P);
            P.Limits.Data = limitCells(M.wear, lang);
            if ~any(strcmp({M.wear.id}, P.Limit))
                P.Limit = '';
            end
            showLimit(P);
            fill(P, 'Torques', 'torques', torqueCells(M.torques, lang));
            fill(P, 'Lines', 'lines', lineCells(M.monitoring, lang));
            U = M.unknowns;
            fill(P, 'Unknowns', 'unknowns', [reshape({U.(['text_' lang])}, [], 1), reshape({U.(['where_' lang])}, [], 1)]);
        end

        function showJobs(P)
            lang = language(P.Ctx);
            J = P.M.jobs;
            place = P.Filters.place.Value;
            wait = P.Filters.wait.Value;
            on = true(1, numel(J));
            if ~strcmp(place, 'all')
                on = strcmp({J.level}, place);
            end
            basis = arrayfun(@(j) j.interval.basis, J, 'UniformOutput', false);
            GROUP = struct('all', {unique(basis)}, 'hours', {{'computed', 'published', 'input'}}, 'condition', {{'condition'}}, ...
                'none', {{'none'}});
            J = J(on & ismember(basis, GROUP.(wait)));
            P.Shown = {J.id};
            data = cell(numel(J), 5);
            for k = 1:numel(J)
                when = gbd.maint.whenText(J(k).interval);
                data(k, :) = {J(k).no, J(k).(['title_' lang]), gbd.ui.str(['maintpage_place_' J(k).level], lang), ...
                    when{1 + strcmp(lang, 'en')}, gbd.ui.str(['maintdoc_basis_' J(k).interval.basis], lang)};
            end
            P.Jobs.Data = data;
            removeStyle(P.Jobs);
            basis = arrayfun(@(j) j.interval.basis, J, 'UniformOutput', false);
            for tone = {'none', P.AMBER; 'input', P.BLUE}.'
                rows = find(strcmp(basis, tone{1}));
                if ~isempty(rows)
                    addStyle(P.Jobs, uistyle('FontColor', tone{2}), 'row', rows);
                end
            end
            if ~any(strcmp(P.Shown, P.Job))
                P.Job = '';
                if ~isempty(P.Shown)
                    P.Job = P.Shown{1};
                end
            end
            showJob(P);
        end

        function showJob(P)
            lang = language(P.Ctx);
            on = matlab.lang.OnOffSwitchState(~isempty(P.Job));
            set([P.OwnField, P.Buttons.own], 'Enable', on);
            in = toolInputs(P.Ctx, P.Id);
            mine = isstruct(in) && ~isempty(P.Job) && isfield(in, ['own_' P.Job]);
            P.Buttons.own_clear.Enable = matlab.lang.OnOffSwitchState(mine);
            P.OwnField.Value = '';
            if isempty(P.Job)
                P.JobDetail.Value = {gbd.ui.str('maintpage_no_job', lang)};
                return
            end
            if mine
                P.OwnField.Value = gbd.ui.fmt(in.(['own_' P.Job]), lang);
            end
            P.JobDetail.Value = jobText(P.M.jobs(strcmp({P.M.jobs.id}, P.Job)), lang);
            k = find(strcmp(P.Shown, P.Job), 1);
            if ~isempty(k) && ~isequal(P.Jobs.Selection, k)
                P.Jobs.Selection = k;
            end
        end

        function showEvents(P)
            lang = language(P.Ctx);
            data = cell(0, 4);
            for e = P.M.events
                for z = e.zones
                    data(end + 1, :) = {e.(['title_' lang]), rangeText(z, lang), z.(['do_' lang]), z.(['why_' lang])}; %#ok<AGROW>
                end
            end
            fill(P, 'Events', 'events', data);
            data = cell(0, 4);
            for e = P.M.events
                for p = e.parts
                    data(end + 1, :) = {e.(['title_' lang]), p.(['label_' lang]), atText(p.ratio, e.zones(1), lang), p.(['cause_' lang])}; %#ok<AGROW>
                end
            end
            fill(P, 'First', 'first', data);
        end

        function fill(P, table, name, data)
            % A table whose cells show their whole text, with its headings.
            lang = language(P.Ctx);
            show(P.(table), cellfun(@(c) gbd.ui.str(['maintpage_col_' c], lang), P.COLUMNS.(name), 'UniformOutput', false), data);
        end

        function showLimit(P)
            lang = language(P.Ctx);
            g = P.LimitRow.Parent;
            g.RowHeight{4} = 0;
            P.LimitRow.Visible = 'off';
            if isempty(P.Limit)
                P.LimitDetail.Value = {gbd.ui.str('maintpage_no_limit', lang)};
                return
            end
            w = P.M.wear(strcmp({P.M.wear.id}, P.Limit));
            P.LimitDetail.Value = {w.(['reason_' lang]), sprintf(gbd.ui.str('maintdoc_limit_how', lang), w.(['what_' lang])), ...
                sprintf(gbd.ui.str('maintdoc_limit_act', lang), w.(['act_' lang]))};
            if any(strcmp(w.basis, {'none', 'input'}))
                g.RowHeight{4} = 'fit';
                P.LimitRow.Visible = 'on';
                P.LimitField.Value = '';
                if strcmp(w.basis, 'input')
                    P.LimitField.Value = gbd.ui.fmt(w.limit, lang);
                end
                P.Buttons.limit_clear.Enable = matlab.lang.OnOffSwitchState(strcmp(w.basis, 'input'));
            end
        end

        function draw(P)
            lang = language(P.Ctx);
            F = gbd.maint.figures(P.M);
            f = F(strcmp({F.id}, P.Drawing.Value));
            cla(P.Axes, 'reset');
            P.Axes.Visible = matlab.lang.OnOffSwitchState(~isempty(f));
            P.DrawingNote.Text = gbd.ui.str('maintdoc_why_unknown', lang);
            if ~isempty(f)
                f.draw(P.Axes, lang);           % its title stands in the drop-down
                P.DrawingNote.Text = f.(['note_' lang]);
            end
            disableDefaultInteractivity(P.Axes);
            P.Axes.Toolbar.Visible = 'off';
        end

        % -------------------------------------------------------------- what the user does

        function jobChosen(P, r)
            if ~isempty(r)
                selectJob(P, P.Shown{r(1)});
            end
        end

        function limitChosen(P, r)
            if ~isempty(r)
                selectLimit(P, P.M.wear(r(1)).id);
            end
        end

        function ownTyped(P, what)
            % The number typed for the row chosen; one that is none is told and not kept.
            lang = language(P.Ctx);
            field = P.OwnField;
            if strcmp(what, 'limit')
                field = P.LimitField;
            end
            x = gbd.ui.parseNum(field.Value, lang);
            if ~(isscalar(x) && isfinite(x) && x > 0)
                say(P, 'error', ['maintpage_' what '_bad']);
                return
            end
            if strcmp(what, 'limit')
                w = P.M.wear(strcmp({P.M.wear.id}, P.Limit));
                if strcmp(w.sense, 'min') && x > w.new_lo || strcmp(w.sense, 'max') && x < w.new_hi
                    say(P, 'error', 'maintlimits_own_bad');
                    return
                end
                setOwnLimit(P, P.Limit, x);
            else
                setOwnInterval(P, P.Job, x);
            end
            say(P, 'ok', 'maintpage_own_kept');
        end

        function say(P, tone, key, varargin)
            text = gbd.calc.shared.say(key, varargin{:});
            colors = struct('ok', P.GREEN, 'error', P.RED);
            P.MessageFcn = @(lang) text{1 + strcmp(lang, 'en')};
            P.Message.FontColor = colors.(tone);
            showMessage(P);
            showOutputMessage(P.Ctx, P.MessageFcn, tone);
        end

        function showMessage(P)
            if ~isempty(P.MessageFcn)
                P.Message.Text = P.MessageFcn(language(P.Ctx));
                P.Work.RowHeight{2} = 'fit';
            end
        end
    end
end

% ================================================================ local functions

function B = chosenIn(plan)
% The bearings the user has chosen, from the parts of the plan the CAD pages share.
B = struct('position', {}, 'designation', {}, 'd', {}, 'D', {}, 'B', {}, 'catalog_ref', {});
for p = plan.parts(startsWith({plan.parts.id}, 'brg_') & ~[plan.parts.representative])
    b = p.bearing;
    B(end + 1) = struct('position', char(extractAfter(p.id, 'brg_')), 'designation', b.designation, 'd', b.d, 'D', b.D, ...
        'B', b.B, 'catalog_ref', b.catalog_ref); %#ok<AGROW>
end
end

function c = checksOf(out)
c = [];
if isstruct(out) && isfield(out, 'checks')
    c = out.checks;
end
end

function s = percents(x, lang)
form = '%d %%';
if strcmp(lang, 'tr')
    form = '%%%d';
end
s = arrayfun(@(p) sprintf(form, p), x, 'UniformOutput', false);
end

function k = titleKey(id)
k = ['maintdoc_fig_' id];
if strcmp(id, 'section')
    k = 'maintdoc_section_title';
end
end

function lines = spaced(texts)
% Paragraphs with an empty line between them.
texts = reshape(texts, 1, []);
lines = reshape([texts; repmat({''}, 1, numel(texts))], 1, []);
lines = lines(1:end - 1);
end

function lines = jobText(j, lang)
% What the mechanic does, why, when, with what and what then: as in the handbook.
T = gbd.ui.str(lang);
f = @(name) j.([name '_' lang]);
i = j.interval;
lines = {sprintf('%d. %s', j.no, f('title')), sprintf(T.maintdoc_item_what, f('what')), sprintf(T.maintdoc_item_why, f('why')), ...
    sprintf(T.maintdoc_item_when, i.(['reason_' lang])), sprintf(T.maintdoc_item_found, f('found')), ...
    sprintf(T.maintdoc_item_tools, strjoin({j.tools.(['name_' lang])}, ', '))};
if ~isempty(j.parts)
    parts = arrayfun(@(p) sprintf('%s (%d)', p.(['label_' lang]), p.count), j.parts, 'UniformOutput', false);
    lines{end + 1} = sprintf(T.maintdoc_item_parts, strjoin(parts, ', '));
end
if ~isnan(j.minutes)
    lines{end + 1} = sprintf(T.maintdoc_item_time, gbd.ui.fmt(5 * round(j.minutes / 5), lang), gbd.ui.fmt(j.people, lang));
end
lines{end + 1} = sprintf(T.maintpage_source, i.(['source_' lang]));
if ~isempty(i.examples)
    lines = [lines, {T.maintdoc_examples}, strcat({'  - '}, {i.examples.(['text_' lang])})];
end
end

function t = atText(ratio, z, lang)
% The torque or speed of a limit, in its unit and over the rated one (z the first range).
f = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
t = sprintf(gbd.ui.str('maintpage_at', lang), f(100 * ratio), f(100 * ratio * z.lo_abs / z.lo), z.abs_unit);
end

function t = rangeText(z, lang)
t = gbd.ui.str('maintpage_always', lang);
if isnan(z.lo)
    return
end
f = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
if isinf(z.hi)
    t = sprintf(gbd.ui.str('maintdoc_range_over', lang), f(z.lo), f(z.lo_abs), z.abs_unit);
else
    t = sprintf(gbd.ui.str('maintdoc_range', lang), f(z.lo), f(z.hi), f(z.lo_abs), f(z.hi_abs), z.abs_unit);
end
end

function data = limitCells(W, lang)
data = cell(numel(W), 4);
for k = 1:numel(W)
    w = W(k);
    [new, limit] = gbd.maint.limitText(w);
    q = 1 + strcmp(lang, 'en');
    data(k, :) = {gbd.ui.str(['maintdoc_kind_' w.kind], lang), w.(['label_' lang]), new{q}, limit{q}};
end
end

function data = torqueCells(T, lang)
data = cell(numel(T), 4);
for k = 1:numel(T)
    t = T(k);
    [bolt, torque] = deal('—', gbd.ui.str('maintdoc_torque_open', lang));
    if ~isempty(t.size)
        bolt = sprintf('%s, %s', t.size, t.class);
    end
    if ~isnan(t.torque_Nm)
        torque = [gbd.ui.fmt(t.torque_Nm, lang, 'Significant', 3) ' N·m'];
    end
    data(k, :) = {t.(['label_' lang]), bolt, torque, t.(['reason_' lang])};
end
end

function data = lineCells(F, lang)
data = cell(numel(F), 3);
for k = 1:numel(F)
    f = F(k);
    hz = '—';
    text = f.(['mean_' lang]);
    if isfinite(f.hz)
        hz = gbd.ui.fmt(f.hz, lang, 'Significant', 4);
    else
        text = f.(['reason_' lang]);
    end
    data(k, :) = {f.(['label_' lang]), hz, text};
end
end
