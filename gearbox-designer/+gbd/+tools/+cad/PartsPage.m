classdef PartsPage < gbd.tools.cad.CatiaPage
%PARTSPAGE The page of the tool Part models (Parça modelleri), cad.parts.
%   P = gbd.tools.cad.PartsPage(parent, ctx)
%   P = gbd.tools.cad.PartsPage(parent, ctx, opts)
%
%   Every part of the design shown (gbd.tools.cad.JobState), and the way to build them in
%   CATIA V5. Its tabs:
%     Parts          one row per part: whether it is drawn, number, name, quantity, material,
%                    mass beside that of the mass model, where it comes from and what became
%                    of it in CATIA; below it the sums, whether the oil system is drawn too,
%                    with a drawing of what it adds, and what to do about bearings that are not
%                    selected yet
%     Build          the output folder, the buttons, whether CATIA answers, and the comparison
%                    of what CATIA measured with the plan, for all parts or for one
%     Warnings       of the plan and of its parts; a click leads to the part or to the page
%                    that can change it
%     What is drawn  gbd.cad.coverage
%     How to use it
%   opts, for the tests, as gbd.tools.cad.CatiaPage has them.
%
%   Besides the methods of gbd.tools.cad.CatiaPage:
%     include(P, id, tf)       a part ticked or not
%     showPart(P, id)          the comparison of this part, '' for all of them
%     drawOil(P, tf)           the oil system in the model or not, for every CAD page
%     selectBearings(P)        a catalogue bearing for every position without one
%     runInCatia(P)            the scripts of the parts in CATIA, written first when there are
%                              none; the page Assembly puts the parts together
%     compareJob(P)            the read-back of a job.json the user picks

    properties (SetAccess = private)
        PartTable
        TotalsLabel
        OilBox                  % the box that switches the oil system on and off
        OilChoice               % the same with drawings, gbd.tools.PictureChoice
        BearingNote             % the line and the buttons about representative bearings
        ShownPart               % the drop-down of the comparison
        CompareLabel
        Checks                  % gbd.tools.CheckTable
        Warnings                % gbd.tools.WarningTable
        W                       % the warnings
        Coverage                % gbd.tools.CoverageTable
    end

    properties (Access = private)
        PartsGrid
        WarningTab
    end

    properties (Constant, Access = private)
        COLUMNS = {'take', 'part_no', 'name', 'qty', 'material', 'mass', 'source', 'catia'}
    end

    methods
        function P = PartsPage(parent, ctx, opts)
            if nargin < 3
                opts = struct();
            end
            P@gbd.tools.cad.CatiaPage(parent, ctx, 'cad.parts', 'cadpages_parts_intro', opts);
            P.W = gbd.calc.warn();
            build(P);
            readPlan(P);
        end

        function tf = focusField(P, id)
            % A part's row, or the page 'page.<id>' that changes what a warning is about.
            tf = false;
            if startsWith(id, 'page.')
                openTool(P.Ctx, extractAfter(id, 'page.'));
                tf = true;
            elseif ~isempty(state(P).All)
                k = find(strcmp({state(P).All.parts.id}, id), 1);
                if ~isempty(k)
                    P.Tabs.SelectedTab = P.Tabs.Children(1);
                    P.PartTable.Selection = k;
                    scroll(P.PartTable, 'row', k);
                    tf = true;
                end
            end
        end

        function include(P, id, tf)
            setIncluded(state(P), P.Ctx, id, tf);
            refresh(P);
        end

        function drawOil(P, tf)
            setOil(state(P), P.Ctx, tf);
            readPlan(P);
        end

        function showPart(P, id)
            if any(strcmp(P.ShownPart.ItemsData, id))
                P.ShownPart.Value = id;
            else
                P.ShownPart.Value = 'all';
            end
            showChecks(P);
        end

        function selectBearings(P)
            F = selectBearings(state(P), P.Ctx);
            missing = {strjoin(F.missing(:, 1), ', '), strjoin(F.missing(:, 2), ', ')};
            if isempty(F.missing)
                say(P, 'ok', 'cadpages_bearings_done', F.found);
            elseif F.found == 0
                say(P, 'warning', 'cadpages_bearings_none', missing);
            else
                say(P, 'warning', 'cadpages_bearings_some', F.found, missing);
            end
            refresh(P);
        end

        function runInCatia(P)
            if ~hasJob(P)
                return
            end
            S = state(P);
            working(P, @() runJob(S, jobOptions(P, struct('kinds', {{'part'}})), P.Opts.run));
            if ~isvalid(P)
                return
            end
            n = S.Report.counts;
            if ~isempty(S.Stopped{1})
                say(P, 'warning', 'cadpages_as_given', S.Stopped);
            elseif n.partial + n.error + n.skipped == 0
                say(P, 'ok', 'cadpages_run_done', n.done, S.Job.user);
            elseif n.partial + n.error == 0 && strcmp(S.Compare.summary.state, 'pass')
                say(P, 'ok', 'cadpages_run_again', n.skipped);
            else
                say(P, 'warning', 'cadpages_run_mixed', n.done, n.partial, n.skipped, n.error);
            end
            refresh(P);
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
        end
    end

    methods (Access = protected)
        function refresh(P)
            S = state(P);
            lang = language(P.Ctx);
            showParts(P, S, lang);
            parts = S.All.parts;
            chosen = P.ShownPart.Value;
            P.ShownPart.Items = [{gbd.ui.str('cadpages_all_parts', lang)}, {parts.(['name_' lang])}];
            P.ShownPart.ItemsData = [{'all'}, {parts.id}];
            if ischar(chosen) && any(strcmp(P.ShownPart.ItemsData, chosen))
                P.ShownPart.Value = chosen;
            end
            showChecks(P);
            P.W = warningsOf(S);
            update(P.Warnings, P.W, lang, @(id) placeOf(P, id, lang));
            P.WarningTab.Title = sprintf(gbd.ui.str('cadpages_tab_warnings', lang), gbd.ui.fmt(numel(P.W), lang));
            update(P.Coverage, gbd.cad.coverage(), lang);
            showButtons(P);
        end

        function showButtons(P)
            showButtons@gbd.tools.cad.CatiaPage(P);
            for b = {'compare', 'bearings'}
                P.Buttons.(b{1}).Enable = matlab.lang.OnOffSwitchState(~P.Busy);
            end
        end
    end

    methods (Access = private)
        function build(P)
            % ---- the parts
            [~, g] = tab(P, P.Tabs, 'cadpages_tab_parts', {'1x', 'fit', 'fit', 'fit'});
            P.PartsGrid = g;
            P.PartTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'SelectionType', 'row', 'Multiselect', 'off', ...
                'ColumnEditable', [true, false(1, 7)], ...
                'CellEditCallback', @(~, e) safely(P, @() include(P, state(P).All.parts(e.Indices(1)).id, e.NewData)), ...
                'SelectionChangedFcn', @(~, e) safely(P, @() rowChosen(P, e.Selection)));
            headings(P, P.PartTable, 'cadpages_col_', P.COLUMNS);
            fitColumns(P, P.PartTable, P.Tabs, {46, 96, '4x', 48, '2x', 80, '2x', 122}, ...
                {46, 92, 190, 48, 140, 76, 130, 122}, 850);
            P.TotalsLabel = label(P, g);
            r = row(P, g, {'fit', '1x'});
            P.OilBox = uicheckbox(r, 'FontColor', P.INK, ...
                'ValueChangedFcn', @(~, e) safely(P, @() drawOil(P, e.Value)));
            bindText(P, P.OilBox, 'Text', 'cadpages_oil_switch');
            bindText(P, P.OilBox, 'Tooltip', 'cadpages_oil_switch_tip');
            P.OilChoice = gbd.tools.PictureChoice(r, 'cad_oil', ...
                @(v) safely(P, @() drawOil(P, strcmp(v, 'on'))));
            P.BearingNote = uigridlayout(g, [2 1], 'RowHeight', {'fit', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 6, 'BackgroundColor', P.BG);
            h = label(P, P.BearingNote, 'cadpages_bearing_note');
            h.FontColor = P.AMBER;
            r = row(P, P.BearingNote, {'fit', 'fit', '1x'});
            P.Buttons.bearings = button(P, r, 'cadpages_select_bearings', 'cadpages_select_bearings_tip', ...
                @() selectBearings(P));
            P.Buttons.selector = button(P, r, 'tool_calc_bearing_title', 'cadpages_selector_tip', ...
                @() openTool(P.Ctx, 'calc.bearing'));
            % ---- building them
            [~, g] = tab(P, P.Tabs, 'cadpages_tab_build', {'fit', 'fit', 'fit', 'fit', '1x'});
            folderRow(P, g);
            linkRow(P, g);
            r = row(P, g, {'fit', 'fit', 'fit', 'fit', '1x'});
            P.Buttons.write = button(P, r, 'cadpages_write', 'cadpages_write_tip', @() writeScripts(P));
            P.Buttons.run = mainButton(P, r, 'cadpages_run', @() runInCatia(P));
            P.Buttons.stop = button(P, r, 'cadpages_stop', 'cadpages_stop_tip', @() stopRun(P));
            P.Buttons.compare = button(P, r, 'cadpages_compare', 'cadpages_compare_tip', @() compareJob(P));
            r = row(P, g, {230, '1x'});
            P.ShownPart = uidropdown(r, 'Items', {'—'}, 'ItemsData', {'all'}, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() showChecks(P)));
            P.CompareLabel = label(P, r);
            P.Checks = gbd.tools.CheckTable(g);
            % ---- the other tabs
            [P.WarningTab, g] = tab(P, P.Tabs, '', {'1x'});
            P.Warnings = gbd.tools.WarningTable(g, @(id) focusField(P, id));
            [~, g] = tab(P, P.Tabs, 'cadpages_tab_coverage', {'fit', '1x'});
            label(P, g, 'cadpages_coverage_intro');
            P.Coverage = gbd.tools.CoverageTable(g);
            guide(P, P.Tabs, 'cadpages_parts_guide_');
        end

        % ------------------------------------------------------------ the parts

        function showParts(P, S, lang)
            parts = S.All.parts;
            ticked = ismember({parts.id}, {S.Plan.parts.id});
            data = cell(numel(parts), 8);
            [states, soft] = deal(repmat({''}, 1, numel(parts)), false(1, numel(parts)));
            for k = 1:numel(parts)
                p = parts(k);
                states{k} = partState(S, p.id);
                [from, soft(k)] = sourceOf(p, lang);
                data(k, :) = {ticked(k), p.partNo, p.(['name_' lang]), gbd.ui.fmt(p.qty, lang), ...
                    gbd.cad.materialName(p, lang), kilograms(p.mass_kg, lang), ...
                    from, stateWord(states{k}, lang)};
            end
            P.PartTable.Data = data;
            removeStyle(P.PartTable);
            addStyle(P.PartTable, uistyle('HorizontalAlignment', 'right'), 'column', [4 6]);
            paint(P, find(soft), 7, P.AMBER);
            colors = {'pass', P.GREEN; 'finding', P.RED; 'not_evaluated', P.AMBER};
            for c = 1:3
                paint(P, find(strcmp(states, colors{c, 1})), 8, colors{c, 2});
            end
            if any(~ticked)
                addStyle(P.PartTable, uistyle('FontColor', P.FAINT), 'row', find(~ticked));
            end
            Q = S.Plan;
            text = sprintf(gbd.ui.str('cadpages_totals', lang), gbd.ui.fmt(numel(Q.parts), lang), ...
                gbd.ui.fmt(sum([Q.parts.qty]), lang), kilograms(Q.mass.cad_kg, lang));
            if isfield(Q.mass, 'agb_kg') && isfield(Q.layout, 'agb')
                x = Q.layout.agb.mass;              % its total is that of gbd.agb.drawn
                text = [text ' ' sprintf(gbd.ui.str('cadpages_totals_agb', lang), ...
                    kilograms(Q.mass.agb_kg + x.hardware_kg + x.longer_kg, lang), kilograms(x.hardware_kg, lang), ...
                    kilograms(x.longer_kg, lang), kilograms(x.model_kg, lang))];
            end
            M = state(P).Mass;
            whole = numel(Q.parts) == numel(state(P).All.parts);
            if isfield(Q.mass, 'oil_kg') && ~(whole && ~isnan(M.with_oil))   % else the last sentence names it
                text = [text ' ' sprintf(gbd.ui.str('cadpages_totals_oil', lang), kilograms(Q.mass.oil_kg, lang))];
            end
            if whole
                text = [text ' ' sprintf(gbd.ui.str('cadpages_totals_design', lang), kilograms(M.drawn, lang), ...
                    kilograms(M.estimate, lang))];
                if abs(M.drawn - M.shown) >= 0.05   % bearings or parts of the user's own
                    text = [text ' ' sprintf(gbd.ui.str('cadpages_totals_own', lang), kilograms(M.shown, lang))];
                end
                if ~isnan(M.with_oil)
                    text = [text ' ' sprintf(gbd.ui.str('cadpages_totals_with_oil', lang), kilograms(M.with_oil, lang), ...
                        kilograms(M.with_oil - M.drawn - Q.mass.oil_kg, lang), kilograms(Q.mass.oil_kg, lang))];
                end
            end
            P.TotalsLabel.Text = text;
            wanted = S.drawsOil(P.Ctx);
            P.OilBox.Value = wanted;
            words = {'off', 'on'};
            show(P.OilChoice, words{1 + wanted}, lang);
            soft = startsWith({parts.id}, 'brg_') & [parts.representative];
            P.BearingNote.Visible = matlab.lang.OnOffSwitchState(any(soft));
            heights = {0, 'fit'};
            P.PartsGrid.RowHeight{4} = heights{1 + any(soft)};
        end

        function paint(P, rows, column, color)
            if ~isempty(rows)
                addStyle(P.PartTable, uistyle('FontColor', color, 'FontWeight', 'bold'), 'cell', ...
                    [rows(:), column * ones(numel(rows), 1)]);
            end
        end

        function rowChosen(P, r)
            if ~isempty(r)
                showPart(P, state(P).All.parts(r(1)).id);
            end
        end

        % ------------------------------------------------------------ the comparison

        function showChecks(P)
            S = state(P);
            lang = language(P.Ctx);
            C = S.Compare;
            checks = gbd.calc.check();
            built = ~isempty(C) && ~all(arrayfun(@gbd.tools.cad.JobState.notBuilt, C.parts));
            if isempty(C)
                text = gbd.ui.str('cadpages_compare_none', lang);
            elseif ~isCurrent(S)
                text = sprintf(gbd.ui.str('cadpages_compare_other', lang), S.Job.name);
            elseif ~built
                text = sprintf(gbd.ui.str('cadpages_compare_empty', lang), S.Job.name);
            else
                text = [gbd.ui.upperFirst(C.summary.(['text_' lang]), lang) '. ' gbd.ui.str('cadpages_compare_how', lang)];
            end
            P.CompareLabel.Text = text;
            if built
                k = find(strcmp({C.parts.id}, P.ShownPart.Value), 1);
                if isempty(k)
                    checks = overview(C, S.Job.plan.parts);
                else
                    checks = C.parts(k).rows;
                end
            end
            update(P.Checks, checks, lang);
        end

        % ------------------------------------------------------------ the warnings

        function s = placeOf(P, id, lang)
            % The name of a part or of a page a warning leads to.
            if startsWith(id, 'page.')
                T = gbd.tools.catalog('All');
                s = T(strcmp({T.id}, extractAfter(id, 'page.'))).(['title_' lang]);
            else
                parts = state(P).All.parts;
                s = parts(strcmp({parts.id}, id)).(['name_' lang]);
            end
        end
    end
end

% ================================================================ local functions

function s = kilograms(x, lang)
s = '—';
if ~isnan(x)
    s = gbd.ui.fmt(x, lang, 'Significant', 3);
end
end

function [s, soft] = sourceOf(p, lang)
% Where a part comes from; soft for a representative one and for a bearing that is not on
% the shelf (gbd.cad.plan.orders).
soft = false;
if any(strcmp({p.findings.code}, 'edited_part'))
    s = gbd.ui.str('cadpages_from_you', lang);
elseif ~isempty(p.bearing) && strcmp(p.bearing.source, 'catalog')
    from = 'catalog';
    if ~isempty(p.bearing.order)            % too fast for a standard bearing
        soft = true;
        from = 'ask';
        if startsWith(p.bearing.designation, 'RU')
            from = 'order';
        end
    end
    s = sprintf(gbd.ui.str(['cadpages_from_' from], lang), p.bearing.designation);
elseif p.representative
    s = gbd.ui.str('cad_representative', lang);
    soft = true;
else
    s = gbd.ui.str('cadpages_from_design', lang);
end
end

function s = stateWord(state, lang)
if strcmp(state, 'none')
    s = '—';
elseif strcmp(state, 'not_built')
    s = gbd.ui.str('cadpages_not_built', lang);
else
    s = gbd.ui.str(['page_state_' state], lang);
end
end

function rows = overview(C, parts)
% One check per part: what CATIA has created of its features and references, and why the part
% is not as planned.
if ~iscell(parts)
    parts = num2cell(parts);
end
rows = gbd.calc.check();
for k = 1:numel(C.parts)
    c = C.parts(k);
    p = parts{cellfun(@(q) strcmp(q.id, c.id), parts)};
    why = {'', ''};
    for r = reshape(c.rows(~strcmp({c.rows.state}, 'pass')), 1, [])
        why = strcat(why, {[r.label_tr ': ' r.reason_tr ' '], [r.label_en ': ' r.reason_en ' ']});
    end
    created = c.created;
    if strcmp(c.state, 'not_evaluated')
        created = NaN;
    end
    rows(end + 1) = gbd.calc.check(c.id, {[p.partNo ' ' p.name_tr], [p.partNo ' ' p.name_en]}, c.state, ...
        created, c.planned, '', strtrim(why)); %#ok<AGROW>
end
end

function W = warningsOf(S)
% The findings of the plan and of its parts as warnings, each with the place it leads to.
PLACES = {
    'brg_representative',   'info',    'page.calc.bearing'
    'brg_unknown_position', 'warning', 'page.calc.bearing'
    'span_differs',         'warning', 'page.calc.shaft'
    'gear_overhung',        'warning', 'page.calc.bearing'
    'mesh_overlap',         'error',   'page.design.engine'
    'idler_phase',          'error',   'page.design.engine'
    'thin_rim',             'warning', 'page.design.engine'
    'bearing_tight',        'warning', 'page.calc.bearing'
    'wall_closes_stage',    'warning', 'housing_rear'
    'housing_differs',      'warning', 'housing_rear'
    'liner_held',           'info',    'page.calc.bearing'
    'liner_thrust',         'warning', 'page.calc.bearing'
    'liner_loose',          'warning', 'page.calc.bearing'
    'retainers_meet',       'warning', 'page.calc.bearing'
    'liner_left_out',       'warning', 'page.calc.bearing'
    'planet_crown_open',    'info',    'page.cad.mounts'
    'mount_unproven',       'warning', 'page.cad.mounts'
    'flexpin_fails',        'error',   'page.cad.mounts'
    'disc_fails',           'error',   'page.cad.mounts'
    'prop_flange_unknown',  'info',    'page.design.engine'
    'prop_flange_tight',    'warning', 'page.design.engine'
    'prop_flange_weak',     'warning', 'page.design.engine'
    'prop_flange_taken',    'info',    'page.design.engine'
    'prop_flange_own',      'info',    'page.calc.bolt'
    'joint_weak',           'warning', 'page.calc.bolt'
    'agb_missing',          'info',    'page.design.agb'
    'agb_mount_none',       'error',   'page.calc.bearing'
    'agb_mount_weak',       'warning', 'page.calc.bearing'
    'agb_unit_length',      'info',    'page.design.accessories'
    'agb_pad_stand_in',     'info',    'page.design.accessories'
    'agb_thin_rim',         'warning', 'page.design.agb'
    'agb_spline_short',     'warning', 'page.design.agb'
    'agb_front_order',      'warning', ''
    'agb_together',         'info',    ''
    'default_inputs',       'info',    'page.calc.lube'
    'other_table',          'info',    'page.calc.lube'
    'no_oil',               'error',   'page.calc.lube'
    'dry',                  'error',   'page.calc.lube'
    'no_room_mesh',         'warning', 'page.calc.lube'
    'no_room_bearing',      'warning', 'page.calc.lube'
    'no_room_tube',         'warning', 'page.calc.lube'
    'tube_long',            'warning', 'page.calc.lube'
    'tube_clamp',           'warning', 'page.calc.lube'
    'no_room_unit',         'warning', 'page.design.accessories'
    'no_room_port',         'warning', 'page.calc.lube'
    'no_room_drain',        'warning', 'page.calc.bearing'
    'no_room_bore',         'info',    ''
    'jet_smaller',          'info',    'page.calc.lube'
    'pump_short',           'error',   'page.calc.lube'
    'no_room_sleeve',       'warning', 'page.design.engine'
    'no_room_carrier',      'warning', 'page.design.engine'
    'no_post',              'warning', 'page.design.engine'
    'post_room',            'warning', 'page.design.engine'
    'window_none',          'warning', 'page.design.engine'
    'pin_stress',           'error',   'page.design.engine'
    'shaft_stress',         'error',   ''
    'thin_wall',            'warning', 'page.calc.lube'
    'weak_bore',            'info',    ''
    'slotted_ring',         'info',    'page.calc.bearing'
    'special_ring',         'info',    'page.calc.bearing'
    'edit_left_out',        'warning', 'page.cad.partedit'
    'edit_outdated',        'info',    'page.cad.partedit'
    'edited_part',          'info',    'page.cad.partedit'};
DO = {'housing_differs', 'agb_front_order', 'agb_together', 'no_room_bore'};    % what to do beside looking at the place
W = gbd.calc.warn();
for w = reshape(S.Numbering, 1, [])
    w.field = 'page.cad.numbering';
    W(end + 1) = w; %#ok<AGROW>
end
if ~isempty(S.Lost)
    W(end + 1) = gbd.calc.warn('bearing_lost', 'page.calc.bearing', 'warning', ...
        gbd.calc.shared.say('cadpages_bearing_lost', {strjoin(S.Lost(:, 1), ', '), strjoin(S.Lost(:, 2), ', ')}), ...
        gbd.calc.shared.say('cadpages_bearing_lost_action'));
end
if S.OtherBearings
    W(end + 1) = gbd.calc.warn('housing_other_bearings', 'page.cad.mounts', 'warning', ...
        gbd.calc.shared.say('cadpages_other_bearings'), gbd.calc.shared.say('cadpages_other_bearings_action'));
end
if ~isempty(S.NoOil{1})
    W(end + 1) = gbd.calc.warn('oil_failed', 'page.calc.lube', 'warning', S.NoOil, ...
        gbd.calc.shared.say('cadpages_click_page', gbd.calc.shared.say('tool_calc_lube_title')));
end
for f = reshape(S.Plan.findings, 1, [])
    add(f, '');
end
for p = reshape(S.Plan.parts, 1, [])
    for f = reshape(p.findings, 1, [])
        add(f, p.id);
    end
end
order = {'error', 'warning', 'info'};
[~, k] = sort(cellfun(@(s) find(strcmp(order, s)), {W.severity}));
W = reshape(W(k), 1, []);

    function add(f, id)
        [severity, place] = deal('warning', id);
        k = find(strcmp(PLACES(:, 1), f.code), 1);
        if ~isempty(k)
            [severity, place] = PLACES{k, 2:3};
        end
        action = {'', ''};
        if startsWith(place, 'page.')
            action = gbd.calc.shared.say('cadpages_click_page', ...
                gbd.calc.shared.say(['tool_' strrep(extractAfter(place, 'page.'), '.', '_') '_title']));
        elseif any(strcmp({S.All.parts.id}, place))
            action = gbd.calc.shared.say('cadpages_click_part');
        else
            place = '';
        end
        if any(strcmp(DO, f.code))
            action = strtrim(strcat(gbd.calc.shared.say(['cadpages_do_' f.code]), {' '}, action));
        end
        W(end + 1) = gbd.calc.warn(f.code, place, severity, {f.msg_tr, f.msg_en}, action);
    end
end
