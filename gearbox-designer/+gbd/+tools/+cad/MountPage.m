classdef MountPage < gbd.tools.cad.PlanPage
%MOUNTPAGE The page of the tool Housing and planets (Gövde ve planetler), cad.mounts.
%   P = gbd.tools.cad.MountPage(parent, ctx)
%
%   The housing of the design, each zone as thick as it needs to be, and where planets drive the propeller the coupling,
%   the planet pins and the carrier that go with it (gbd.calc.housingfea.sizeDesign). The user leaves coupling and pins to the
%   app or takes one by its card. A press on the button computes, which takes minutes; a visible window shows how much is
%   done and can stop it. Then the best design that holds is kept, or without one what was there before. The first tab shows the
%   zones with their walls and masses before and after, what decides each, and the housing cut open; the second what the
%   housing has to hold; the third the steps of the search for the parts, the fourth their checks. What is found goes
%   into the design: into the part plan, the drawings, the mass and the pages of the analyses.
%   The inputs of the tool hold the choices coupling and mount and what gbd.tools.cad.sizedDesign gives;
%   gbd.tools.cad.withDetail reads them.
%
%   Besides the methods of gbd.tools.cad.PlanPage:
%     choose(P, field, value)    a card: 'coupling' or 'mount'
%     compute(P)                 the sizes for this design
%     clear(P)                   back to the sizes the plan has by itself

    properties (SetAccess = private)
        Cards = struct()        % coupling, mount: the panels of the options
        ComputeButton
        FurtherButton           % goes on from the walls found
        ClearButton
        Progress                % what is being computed, or for which design
        Outcome                 % the step taken and what it changes
        Tabs
        Zones                   % the table of the zones of the housing
        Picture                 % the housing cut open, its zones in the colours of the table
        Limits                  % the table of what the housing has to hold
        Runs                    % how often the housing was solved for it
        Steps                   % the table of the steps
        Checks                  % gbd.tools.CheckTable
        Dialog                  % of the calculation, [] without one
        Note = {}               % that the free memory is short for the calculation, {} where it is not
    end

    properties
        StopFcn = @() false     % stops the calculation besides the dialog (tests replace it)
    end

    properties (Constant)
        OPTIONS = struct('coupling', {{'auto', 'spline', 'diaphragm'}}, 'mount', {{'auto', 'straddle', 'flexpin'}})
        DRAWINGS = struct('spline', 'cpl_type_coupling', 'diaphragm', 'cpl_type_diaphragm', ...
            'straddle', 'pl_mount_straddle', 'flexpin', 'pl_mount_flexpin')
    end

    methods
        function P = MountPage(parent, ctx)
            P@gbd.tools.cad.PlanPage(parent, ctx, 'cad.mounts', 'ladder_intro');
            build(P);
            readPlan(P);
        end

        function choose(P, field, value)
            S = saved(P);
            S.(field) = value;
            setToolInputs(P.Ctx, P.Id, S);
            refresh(P);
        end

        function compute(P)
            calculate(P, false);
        end

        function lighten(P)
            % A longer search for a lighter housing, on from the one that holds.
            calculate(P, true);
        end

        function clear(P)
            S = saved(P);
            setToolInputs(P.Ctx, P.Id, struct('coupling', S.coupling, 'mount', S.mount));
            readPlan(P);
        end
    end

    methods (Access = protected)
        function refresh(P)
            lang = language(P.Ctx);
            S = saved(P);
            for f = {'coupling', 'mount'}
                for c = P.Cards.(f{1})
                    chosen = strcmp(c.UserData, S.(f{1}));
                    c.BackgroundColor = P.WHITE;
                    c.BorderColor = P.MUTED;
                    c.BorderWidth = 1;
                    if chosen
                        c.BorderColor = P.CHOSEN;
                        c.BorderWidth = 3;
                    end
                end
            end
            res = designResult(P.Ctx);
            planets = isstruct(res) && isfield(res, 'arch') && ~any(strcmp(char(res.arch), {'M0', 'M3'}));
            for h = [P.Rows.coupling, P.Rows.mount]          % nothing to choose where no planets drive the propeller
                h.Visible = matlab.lang.OnOffSwitchState(planets);
            end
            P.Work.RowHeight(1:2) = {168 * planets, 168 * planets};
            mark = gbd.tools.cad.designMark(res);
            own = istable(S.walls) && strcmp(S.of, mark);
            [around, other] = deal('', false);                   % the bearings chosen now, and whether it was sized with others
            if own
                [around, other] = gbd.tools.cad.bearingMark(res, S);
            end
            P.ClearButton.Enable = matlab.lang.OnOffSwitchState(own);
            key = {'ladder_not_yet', 'ladder_walls_gone'};       % the second: sized, but the design is another one now
            P.Progress.Text = gbd.ui.str(key{1 + istable(S.walls)}, lang);
            more = S.further(1) == 0 || S.further(2) > 0;        % after a search that found nothing it would find nothing again
            open = own && gbd.tools.cad.carriersOpen(res, S);
            P.FurtherButton.Enable = matlab.lang.OnOffSwitchState(own && S.held && ~open && ~other && more);
            [P.Outcome.Text, P.Runs.Text] = deal('');
            [P.Zones.Data, P.Limits.Data, P.Steps.Data] = deal(cell(0, 7), cell(0, 5), cell(0, 8));
            for h = [P.Zones, P.Limits, P.Steps]
                removeStyle(h);
            end
            update(P.Checks, gbd.calc.check(), lang);
            P.Picture.Visible = matlab.lang.OnOffSwitchState(own);
            if ~own
                cla(P.Picture);
                P.Drawn = '';
                return
            end
            P.Progress.Text = '';
            if other
                P.Progress.Text = gbd.ui.str('ladder_bearings_changed', lang);
            end
            P.Outcome.Text = outcome(S, open, lang);
            P.Zones.Data = shownZones(S, lang);
            for z = reshape(find(S.walls.there), 1, [])
                addStyle(P.Zones, uistyle('BackgroundColor', gbd.calc.housingfea.zoneColors(z)), 'cell', [nnz(S.walls.there(1:z)), 1]);
            end
            P.Runs.Text = sprintf(gbd.ui.str('ladder_runs', lang), height(S.runs), nnz(S.runs.fine));
            P.Limits.Data = shownLimits(S, lang);
            mark = [mark '|' around];
            if ~strcmp(P.Drawn, mark)
                gbd.calc.housingfea.drawZones(P.Picture, gbd.calc.housingfea.designHousing(res));
                P.Drawn = mark;
            end
            if istable(S.steps)
                P.Steps.Data = shownSteps(S, lang);
                if S.steps.ok(S.took)
                    addStyle(P.Steps, uistyle('BackgroundColor', [0.878 0.957 0.89]), 'row', S.took);
                end
                update(P.Checks, shownChecks(S.checks), lang);
            end
        end
    end

    properties (Constant, Access = private)
        CHOSEN = [0.106 0.361 0.659]
        FOLDER = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data', 'choices')
    end

    properties (Access = private)
        Rows = struct()         % the two rows of cards
        Stopped = false         % whether the last calculation was stopped
        Further = false         % whether it goes on from walls that hold
        Drawn = ''              % the design the picture shows
    end

    methods (Access = private)
        function build(P)
            set(P.Work, 'RowHeight', {168, 168, 'fit', 'fit', '1x'}, 'ColumnWidth', {'1x'});
            for f = {'coupling', 'mount'}
                g = uigridlayout(P.Work, [2 3], 'RowHeight', {20, '1x'}, 'ColumnWidth', {'1x', '1x', '1x'}, ...
                    'Padding', [0 0 0 0], 'RowSpacing', 2, 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
                P.Rows.(f{1}) = g;
                h = label(P, g, ['ladder_' f{1}]);
                h.FontWeight = 'bold';
                h.Layout.Column = [1 3];
                for value = P.OPTIONS.(f{1})
                    P.Cards.(f{1})(strcmp(P.OPTIONS.(f{1}), value{1})) = card(P, g, f{1}, value{1});
                end
            end
            r = row(P, P.Work, {'fit', 'fit', 'fit', '1x'});
            P.ComputeButton = button(P, r, 'ladder_compute', 'ladder_compute_tip', @() compute(P));
            P.FurtherButton = button(P, r, 'ladder_further', 'ladder_further_tip', @() lighten(P));
            P.ClearButton = button(P, r, 'ladder_clear', 'ladder_clear_tip', @() clear(P));
            P.Progress = label(P, r);
            P.Outcome = label(P, P.Work);
            P.Outcome.FontWeight = 'bold';
            P.Tabs = uitabgroup(P.Work);
            [~, g] = tab(P, P.Tabs, 'ladder_tab_zones', {'1x', 'fit'});
            g.ColumnWidth = {'1x', 200};
            P.Zones = uitable(g, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 7));
            headings(P, P.Zones, 'ladder_col_', {'number', 'zone', 'before', 'after', 'kg_before', 'kg_after', 'why'});
            P.Zones.ColumnWidth = {32, 158, 86, 86, 78, 78, 'auto'};
            P.Picture = uiaxes(g);
            P.Picture.Layout.Row = 1;
            P.Picture.Layout.Column = 2;
            P.Runs = label(P, g);
            P.Runs.FontColor = P.MUTED;
            P.Runs.Layout.Row = 2;
            P.Runs.Layout.Column = [1 2];
            [~, g] = tab(P, P.Tabs, 'ladder_tab_limits', {'1x'});
            P.Limits = uitable(g, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 5));
            headings(P, P.Limits, 'ladder_col_', {'limit', 'asked', 'was', 'now', 'verdict'});
            P.Limits.ColumnWidth = {400, 130, 110, 110, 'auto'};
            [~, g] = tab(P, P.Tabs, 'ladder_tab_steps', {'1x', 'fit'});
            P.Steps = uitable(g, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 8));
            headings(P, P.Steps, 'ladder_col_', {'step', 'coupling', 'mount', 'SH', 'SF', 'crown', 'mass', 'result'});
            P.Steps.ColumnWidth = {90, 110, 145, 52, 52, 88, 135, 'auto'};
            h = label(P, g, 'ladder_note');
            h.FontColor = P.MUTED;
            [~, g] = tab(P, P.Tabs, 'ladder_tab_checks', {'1x'});
            P.Checks = gbd.tools.CheckTable(g);
            guide(P, P.Tabs, 'ladder_guide_');
        end

        function c = card(P, parent, field, value)
            % One option: its drawing, its name and when to take it; a press on the drawing or the name takes it.
            press = @(~, ~) safely(P, @() choose(P, field, value));
            c = uipanel(parent, 'UserData', value, 'BackgroundColor', P.WHITE, 'Tag', [field '.' value]);
            has = isfield(P.DRAWINGS, value);
            g = uigridlayout(c, [2 2], 'RowHeight', {'fit', '1x'}, 'ColumnWidth', {150 * has, '1x'}, ...
                'Padding', [6 6 6 6], 'RowSpacing', 2, 'BackgroundColor', P.WHITE);
            if has
                h = uiimage(g, 'ImageSource', fullfile(P.FOLDER, [P.DRAWINGS.(value) '.svg']), ...
                    'ImageClickedFcn', press);
            else
                h = uilabel(g, 'Text', '');
            end
            h.Layout.Row = [1 2];
            h.Layout.Column = 1;
            b = button(P, g, ['ladder_' value], '', @() choose(P, field, value));
            b.Layout.Row = 1;
            b.Layout.Column = 2;
            h = label(P, g, ['ladder_' value '_what']);
            h.VerticalAlignment = 'top';
            h.Layout.Row = 2;
            h.Layout.Column = 2;
        end

        function calculate(P, further)
            % The dialog is closed whatever happens. A stop before any housing holds leaves all as it was, and so does one
            % before a lighter one is found.
            P.Note = gbd.ui.memoryNote(language(P.Ctx));
            P.Dialog = progressDialog(P);
            closer = onCleanup(@() finish(P));
            [P.Stopped, P.Further] = deal(false, further);
            key = {'ladder_stopped', 'ladder_further_stopped'};
            try
                S = gbd.tools.cad.sizedDesign(designResult(P.Ctx), saved(P), @(step, k, share) progress(P, step, k, share), further);
            catch err
                if strcmp(err.identifier, 'gbd:calc:housingfea:plan')
                    key = {'ladder_no_plan', 'ladder_no_plan'};
                elseif ~strcmp(err.identifier, 'gbd:stopped')
                    rethrow(err)
                end
                if isvalid(P)
                    P.Progress.Text = gbd.ui.str(key{1 + further}, language(P.Ctx));
                end
                return
            end
            if ~isvalid(P)
                return                              % the window was closed meanwhile
            end
            if further && P.Stopped && S.further(2) == 0
                P.Progress.Text = gbd.ui.str(key{2}, language(P.Ctx));
                return
            end
            setToolInputs(P.Ctx, P.Id, S);
            readPlan(P);
            if P.Stopped
                P.Progress.Text = gbd.ui.str('ladder_stopped_kept', language(P.Ctx));
            end
        end

        function dlg = progressDialog(P)
            % The dialog of the calculation with its stop button; none in a hidden window.
            dlg = [];
            fig = ancestor(P.Root, 'figure');
            if strcmp(fig.Visible, 'on')
                lang = language(P.Ctx);
                dlg = uiprogressdlg(fig, 'Title', gbd.ui.str('ladder_progress_title', lang), 'Cancelable', 'on', ...
                    'CancelText', gbd.ui.str('fea_stop', lang));
            end
        end

        function stop = progress(P, step, k, share)
            % Before each solution: true to stop.
            drawnow;                                % a press of the stop button is taken here
            stop = ~isvalid(P) || P.StopFcn() || (~isempty(P.Dialog) && (~isvalid(P.Dialog) || P.Dialog.CancelRequested));
            if stop
                if isvalid(P)
                    P.Stopped = true;
                end
                return
            end
            lang = language(P.Ctx);
            key = sprintf('ladder_stage_%d', step);
            if P.Further
                key = 'ladder_stage_further';
            end
            s = sprintf(gbd.ui.str('ladder_progress', lang), gbd.ui.str(key, lang), k);
            P.Progress.Text = [gbd.ui.withUnit(gbd.ui.fmt(round(100 * share), lang), '%', lang) ' ' s];
            if ~isempty(P.Dialog)
                P.Dialog.Value = min(max(share, 0), 1);
                P.Dialog.Message = [{P.Progress.Text, gbd.ui.str('ladder_progress_note', lang)}, P.Note];
            end
            drawnow
        end

        function finish(P)
            if isvalid(P) && ~isempty(P.Dialog)
                if isvalid(P.Dialog)
                    close(P.Dialog);
                end
                P.Dialog = [];
            end
        end

        function S = saved(P)
            S = struct('coupling', 'auto', 'mount', 'auto', 'of', '', 'bearings', '', 'held', false, 'mass', [NaN NaN], 'took', 0, 'steps', [], ...
                'checks', [], 'walls', [], 'limits', [], 'runs', [], 'ribs', [], 'helix', [], 'carriers', [], 'ways', [], 'further', [0 0], 'wider', 0);
            in = toolInputs(P.Ctx, P.Id);
            for f = reshape(fieldnames(S), 1, [])
                if isstruct(in) && isfield(in, f{1})
                    S.(f{1}) = in.(f{1});
                end
            end
        end
    end
end

% ================================================================ local functions

function t = outcome(S, open, lang)
% What was found in words, or what falls short and what the search could change. open says that the plates of the
% planet carriers are not sized: the design is not finished then, whatever else holds.
f = @(x, d) gbd.ui.fmt(round(x, d), lang);
if S.held || open && all(S.limits.missed ~= 1) && (~istable(S.steps) || S.steps.ok(S.took) == 1)
    key = {'ladder_found', 'ladder_open'};
    t = sprintf(gbd.ui.str(key{1 + open}, lang), f(S.mass(2), 1), signed(S.mass(2) - S.mass(1), lang));
    if open
        t = [t ' ' carrierHelp(lang)];
    elseif S.further(1) == 0
        t = [t ' ' gbd.ui.str('ladder_further_offer', lang)];
    elseif S.further(2) > 0
        t = [t ' ' sprintf(gbd.ui.str('ladder_further_found', lang), f(S.further(2), 2))];
    else
        t = [t ' ' gbd.ui.str('ladder_further_none', lang)];
    end
    if numel(S.ribs) == 2 && S.ribs(2) ~= S.ribs(1)
        t = [t ' ' sprintf(gbd.ui.str('ladder_ribs', lang), S.ribs(2), S.ribs(1))];
    end
    if S.wider > 0
        t = [t ' ' sprintf(gbd.ui.str('ladder_wider', lang), f(S.wider, 0))];
    end
    if istable(S.steps)
        r = S.steps(S.took, :);
        t = [t ' ' sprintf(gbd.ui.str('ladder_taken', lang), gbd.ui.str(['ladder_' char(r.coupling)], lang), ...
            gbd.ui.str(['ladder_' char(r.mount)], lang), f(r.crown_um, 1))];
    end
    if istable(S.ways)
        w = S.ways(~(strcmp(S.ways.coupling, r.coupling) & strcmp(S.ways.mount, r.mount)) & S.ways.may == 1, :);
        w.kg(~isfinite(w.kg)) = w.hoped(~isfinite(w.kg));
        if ismember('dry', w.Properties.VariableNames)       % a project from before the oil was asked for has none
            dry = w.dry == 1;
            if any(dry) && round(S.mass(2) - min(w.kg(dry)), 1) > 0
                t = [t ' ' sprintf(gbd.ui.str('ladder_dry', lang), f(S.mass(2) - min(w.kg(dry)), 1))];
            end
            w = w(~dry, :);
        end
        if ~isempty(w) && round(min(w.kg) - S.mass(2), 1) > 0
            t = [t ' ' sprintf(gbd.ui.str('ladder_ways', lang), f(min(w.kg) - S.mass(2), 1))];
        end
    end
    for k = 1:height(S.carriers) * istable(S.carriers)
        c = S.carriers(k, :);
        t = [t ' ' sprintf(gbd.ui.str('ladder_carrier', lang), f(c.stage, 0), f(c.t_mm, 2), f(c.corr_um, 0))]; %#ok<AGROW>
    end
    return
end
t = gbd.ui.str('ladder_no_step', lang);
short = S.limits(S.limits.missed == 1, :);
if height(short) > 0
    names = arrayfun(@(k) limitName(short(k, :), lang), 1:height(short), 'UniformOutput', false);
    t = [t ' ' sprintf(gbd.ui.str('ladder_short', lang), strjoin(names, ', '))];
end
if ~istable(S.steps)
    return
end
r = S.steps(S.took, :);
if ~r.teeth
    t = [t ' ' sprintf(gbd.ui.str('ladder_no_teeth', lang), f(r.SH, 3), f(r.SF, 2))];
    if r.width > 0 && isfinite(r.width)
        t = [t ' ' sprintf(gbd.ui.str('ladder_need_width', lang), f(r.width, 1))];
    end
end
if ~r.parts
    t = [t ' ' sprintf(gbd.ui.str('ladder_no_parts', lang), partsOf(r, lang))];
end
end

function t = carrierHelp(lang)
% Why the plates of the planet carriers are not sized, and what to do.
p = gbd.calc.shared.toolbox('pde');
if p.ok
    t = gbd.ui.str('ladder_open_again', lang);
else
    t = [p.(['reason_' lang]) ' ' gbd.ui.str('ladder_open_toolbox', lang)];
end
end

function D = shownZones(S, lang)
% One row for each zone this housing has, and their sum.
names = gbd.calc.housingfea.zoneNames();
f = @(x, d) gbd.ui.fmt(round(x, d), lang);
rows = reshape(find(S.walls.there), 1, []);
D = cell(numel(rows) + 1, 7);
for k = 1:numel(rows)
    r = S.walls(rows(k), :);
    D(k, :) = {gbd.ui.fmt(rows(k), lang), gbd.ui.str(['housingfea_zone_' names{rows(k)}], lang), f(r.before, 1), f(r.after, 1), ...
        f(r.kg_before, 2), f(r.kg_after, 2), decided(r, rows(k), lang)};
end
D(end, :) = {'', gbd.ui.str('ladder_sum', lang), '', '', f(sum(S.walls.kg_before), 2), f(sum(S.walls.kg_after), 2), ''};
end

function t = decided(r, zone, lang)
% What keeps a zone from being thinner. The place of a stress is named where it is not the zone itself.
id = char(r.why);
if strcmp(id, 'teeth')
    t = sprintf(gbd.ui.str('ladder_why_zone_teeth', lang), partName(r.a, lang), partName(r.b, lang));
elseif strcmp(id, 'stress')
    names = gbd.calc.housingfea.zoneNames();
    t = gbd.ui.str(['ladder_why_zone_' char(r.load)], lang);
    if r.place ~= zone
        t = sprintf(gbd.ui.str('ladder_why_zone_at', lang), t, gbd.ui.str(['housingfea_zone_' names{r.place}], lang));
    end
else
    t = gbd.ui.str(['ladder_why_zone_' id], lang);
end
end

function t = partName(id, lang)
t = gbd.ui.str(['housingfea_part_' char(id)], lang);
end

function t = limitName(r, lang)
t = gbd.ui.str(['ladder_limit_' char(r.id)], lang);
if strcmp(char(r.id), 'teeth')
    t = sprintf(t, partName(r.a, lang), partName(r.b, lang));
elseif strcmp(char(r.id), 'carrier')
    t = sprintf(t, char(r.a));
end
end

function D = shownLimits(S, lang)
D = cell(height(S.limits), 5);
for k = 1:height(S.limits)
    r = S.limits(k, :);
    unit = char(r.unit);
    f = @(x) strtrim([gbd.ui.fmtShort(x, lang, r.limit) ' ' unit]);
    was = f(r.before);
    if isnan(r.before)
        was = char(8211);                            % not a condition of the housing of the rules
    end
    D(k, :) = {limitName(r, lang), sprintf(gbd.ui.str(['ladder_asked_' char(r.sense)], lang), strtrim([gbd.ui.fmt(r.limit, lang) ' ' unit])), ...
        was, f(r.after), gbd.ui.str(sprintf('ladder_verdict_%d', r.missed), lang)};
end
end

function s = signed(x, lang)
s = gbd.ui.fmt(round(x, 2), lang);
if x > 0
    s = ['+' s];
end
end

function t = partsOf(r, lang)
names = gbd.calc.housingfea.partNames(strsplit(char(r.why), ' '));
t = names{1 + strcmp(lang, 'en')};
end

function D = shownSteps(S, lang)
T = S.steps;
D = cell(height(T), 8);
for k = 1:height(T)
    r = T(k, :);
    word = 'ladder_result_ok';
    if ~r.teeth && r.parts
        word = 'ladder_result_teeth';
    elseif r.teeth && ~r.parts
        word = 'ladder_result_parts';
    elseif ~r.ok
        word = 'ladder_result_both';
    end
    t = gbd.ui.str(word, lang);
    if ~r.parts
        t = sprintf(t, partsOf(r, lang));
    end
    if ~r.exact
        t = [t ' ' gbd.ui.str('ladder_result_quick', lang)]; %#ok<AGROW>
    end
    step = gbd.ui.fmt(r.step, lang);
    if r.step == 5
        step = gbd.ui.str('ladder_final', lang);
    end
    D(k, :) = {step, gbd.ui.str(['ladder_' char(r.coupling)], lang), gbd.ui.str(['ladder_' char(r.mount)], lang), ...
        gbd.ui.fmt(round(r.SH, 3), lang), gbd.ui.fmt(round(r.SF, 2), lang), gbd.ui.fmt(round(r.crown_um, 1), lang), signed(r.kg, lang), t};
end
end

function rows = shownChecks(C)
% The checks of the parts of every step.
rows = gbd.calc.check();
for k = 1:height(C)
    c = C(k, :);
    id = regexprep(char(c.id), {'_yield$', '^join$'}, {'', 'seat'});
    [name, why] = deal({'', ''});
    for n = 1:2
        lang = {'tr', 'en'};
        name{n} = sprintf(gbd.ui.str('ladder_check', lang{n}), c.step, gbd.ui.str(['ladder_part_' id], lang{n}));
        why{n} = gbd.ui.str(['ladder_why_' char(c.id)], lang{n});
        if ~isnan(c.D)
            why{n} = [why{n} ' ' sprintf(gbd.ui.str('ladder_life_used', lang{n}), gbd.ui.fmt(round(100 * c.D), lang{n}))];
        end
    end
    state = {'finding', 'pass'};
    rows(end + 1) = gbd.calc.check(sprintf('s%d_%s', c.step, char(c.id)), name, state{1 + c.ok}, c.value, c.limit, char(c.unit), why); %#ok<AGROW>
end
end
