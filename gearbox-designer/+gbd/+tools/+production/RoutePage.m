classdef RoutePage < gbd.tools.production.PartPage
%ROUTEPAGE The page of the tool Manufacturing route (Üretim rotası), production.route.
%   P = gbd.tools.production.RoutePage(parent, ctx)
%
%   What a part goes through, step by step (gbd.prod.route). Its tabs:
%     Steps          every operation in its order with its machine, the reason, when it is
%                    accepted and about how long it takes; a step that stands in the wrong place
%                    says so in red. Under them the operations left out, with the reason. A
%                    click chooses a step, which the buttons move or take out; the list beside
%                    them adds one after it. For a planet the helix correction of its teeth
%     Blank          the picture of the blank with the part in it (gbd.report.blankSvg), why it
%                    is forged, cut from bar, cast or bought, and how much becomes chips
%   and the common ones.
%
%   Besides the methods of gbd.tools.production.PartPage:
%     chooseStep(P, k)       the step the buttons work on, 0 for none
%     addStep(P, op)         operation op (gbd.prod.data('operations')) after it
%     removeStep(P)
%     moveStep(P, by)        -1 up, 1 down
%     restoreRoute(P)        the route of the rules for this part
%     setHelix(P, text)      the helix correction of the planet shown [µm]
%     takeHelix(P)           that of the last result of the page Planet carrier (FEA)

    properties (SetAccess = private)
        Steps                   % gbd.tools.HtmlPart of the route
        StepRows = cell(0, 5)   % number, name, machine, reason, gate of each step shown
        SkippedRows = cell(0, 2)    % name and reason of the operations left out
        Chosen = 0              % the step chosen
        AddList                 % the drop-down of the operations
        HelixField
        HelixNote
        BlankView               % gbd.tools.HtmlPart of the blank
        BlankText = {}          % the sentences under the picture
    end

    properties (Access = private)
        StepGrid
        ChosenFor = ''          % the part the step belongs to
    end

    methods
        function P = RoutePage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.route');
            P.TableName = 'route';
            P.OWN = {'edits', 'helix'};
            build(P);
            readPlan(P);
        end

        function chooseStep(P, k)
            P.Chosen = k;
            showPlan(P);
        end

        function addStep(P, op)
            it = shownItem(P);
            after = 10 * P.Chosen;
            if P.Chosen == 0
                after = 10 * numel(it.route.ops);
            end
            P.Chosen = after / 10 + 1;
            change(P, @(S) addStep(S, P.Ctx, it.part.id, op, after));
            say(P, 'ok', 'prodviews_route_added');
        end

        function removeStep(P)
            it = shownItem(P);
            k = P.Chosen;
            if k < 1 || k > numel(it.route.ops)
                say(P, 'info', 'prodviews_route_choose');
                return
            end
            P.Chosen = 0;
            change(P, @(S) removeStep(S, P.Ctx, it.part.id, k));
            say(P, 'ok', 'prodviews_route_removed');
        end

        function moveStep(P, by)
            it = shownItem(P);
            k = P.Chosen;
            if k < 1 || k > numel(it.route.ops)
                say(P, 'info', 'prodviews_route_choose');
                return
            elseif k + by < 1 || k + by > numel(it.route.ops)
                return
            end
            P.Chosen = k + by;
            change(P, @(S) moveStep(S, P.Ctx, it.part.id, k, by));
            broken = brokenSteps(shownItem(P));
            if any([broken.no] == 10 * P.Chosen)
                say(P, 'warning', 'prodviews_route_moved_wrong');
            else
                say(P, 'ok', 'prodviews_route_moved');
            end
        end

        function restoreRoute(P)
            P.Chosen = 0;
            id = shownItem(P).part.id;
            change(P, @(S) resetRoute(S, P.Ctx, id));
            say(P, 'ok', 'prodviews_route_restored');
        end

        function setHelix(P, text)
            x = gbd.ui.parseNum(text, language(P.Ctx));
            if ~isempty(x) && (~isscalar(x) || ~isfinite(x) || x < 0 || x > 500)
                P.HelixField.BackgroundColor = P.HIGHLIGHT_COLOR;
                say(P, 'error', 'prodviews_route_helix_bad');
                return
            elseif isempty(x)
                x = NaN;
            end
            id = shownItem(P).part.id;
            change(P, @(S) setHelix(S, P.Ctx, id, x));
        end

        function takeHelix(P)
            out = toolResult(P.Ctx, 'advanced.carrierfea');
            x = [];
            if isstruct(out) && isfield(out, 'rows') && ~isempty(out.rows)
                x = out.rows(strcmp({out.rows.id}, 'fm'));
            end
            if isempty(x) || ~isfinite(x.value)
                say(P, 'warning', 'prodviews_route_helix_none');
                return
            end
            x = round(x.value, 2);
            id = shownItem(P).part.id;
            change(P, @(S) setHelix(S, P.Ctx, id, x));
            say(P, 'ok', 'prodviews_route_helix_taken', x);
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(~, it, lang)
            n = numel(it.route.ops);
            broken = brokenSteps(it);
            state = 'pass';
            if n == 0
                state = 'not_evaluated';
                head = gbd.ui.str('prodviews_route_head_none', lang);
                text = it.route.checks(1).(['reason_' lang]);
                return
            elseif ~isempty(broken)
                state = 'finding';
                head = sprintf(gbd.ui.str('prodviews_route_head_bad', lang), gbd.ui.fmt(n, lang), ...
                    gbd.ui.fmt(numel(broken), lang));
            else
                head = sprintf(gbd.ui.str('prodviews_route_head', lang), gbd.ui.fmt(n, lang));
            end
            if strcmp(it.mfg, 'bought')
                text = gbd.ui.str('prodviews_route_text_bought', lang);
                return
            end
            O = gbd.prod.data('operations');
            first = it.route.ops(1);
            last = it.route.ops(end);
            text = sprintf(gbd.ui.str('prodviews_route_text', lang), gbd.ui.upperFirst(first.(['name_' lang]), lang), ...
                gbd.ui.upperFirst(last.(['name_' lang]), lang));
            t = it.cost.time_min;
            if ~isnan(t)
                [~, k] = ismember(string({it.route.ops.op}), O.op);
                minutes = gbd.prod.stepTimes(it);
                inFurnace = sum(minutes(O.stage(k) == "heat"), 'omitnan');
                text = [text ' ' sprintf(gbd.ui.str('prodviews_route_time', lang), gbd.tools.production.PartPage.duration(t, lang), ...
                    gbd.tools.production.PartPage.duration(inFurnace, lang))];
            end
        end

        function showPart(P, it, lang)
            if ~strcmp(P.ChosenFor, it.part.id)
                P.Chosen = 0;
                P.ChosenFor = it.part.id;
            end
            showSteps(P, it, lang);
            O = gbd.prod.data('operations');
            O = O(O.op ~= "buy" & O.op ~= "incoming", :);
            [names, order] = sort(O.(['name_' lang]));
            set(P.AddList, 'Items', cellstr(names), 'ItemsData', cellstr(O.op(order)));
            made = ~strcmp(it.mfg, 'bought') && ~isempty(it.route.ops);
            on = matlab.lang.OnOffSwitchState(made);
            for b = {'addStep', 'removeStep', 'up', 'down'}
                P.Buttons.(b{1}).Enable = on;
            end
            S = state(P);
            P.Buttons.restore.Enable = matlab.lang.OnOffSwitchState(any(S.Settings.edits.part == it.part.id));
            planet = any(strcmp({it.part.surfaces.type}, 'raceway')) && ~isempty(it.part.gear);
            heights = {0, 'fit'};
            P.StepGrid.RowHeight{3} = heights{1 + planet};
            P.HelixField.Parent.Visible = matlab.lang.OnOffSwitchState(planet);
            P.HelixField.BackgroundColor = P.WHITE;
            x = S.Settings.helix.um(S.Settings.helix.part == it.part.id);
            P.HelixField.Value = '';
            if ~isempty(x)
                P.HelixField.Value = gbd.ui.fmt(x, lang);
            end
            showBlank(P, it, lang);
        end
    end

    methods (Access = private)
        function build(P)
            g = tab(P, 'prodviews_tab_steps', {'fit', 'fit', 0, '1x'});
            P.StepGrid = g;
            r = row(P, g, {'fit', 'fit', 'fit', '1x', 'fit'});
            P.Buttons.up = button(P, r, 'prodviews_route_up', 'prodviews_route_up_tip', @() moveStep(P, -1));
            P.Buttons.down = button(P, r, 'prodviews_route_down', 'prodviews_route_down_tip', @() moveStep(P, 1));
            P.Buttons.removeStep = button(P, r, 'prodviews_route_remove', 'prodviews_route_remove_tip', ...
                @() removeStep(P));
            uilabel(r, 'Text', '');
            P.Buttons.restore = button(P, r, 'prodviews_route_restore', 'prodviews_route_restore_tip', ...
                @() restoreRoute(P));
            r = row(P, g, {'fit', '1x', 'fit'});
            h = label(P, r, 'prodviews_route_add_list');
            h.WordWrap = 'off';
            P.AddList = uidropdown(r, 'Items', {});
            P.Buttons.addStep = button(P, r, 'prodviews_route_add', 'prodviews_route_add_tip', ...
                @() addStep(P, P.AddList.Value));
            r = row(P, g, {'fit', 70, 'fit', '1x'});
            h = label(P, r, 'prodviews_route_helix');
            h.WordWrap = 'off';
            P.HelixField = uieditfield(r, 'text', 'HorizontalAlignment', 'right', ...
                'ValueChangedFcn', @(~, e) safely(P, @() setHelix(P, e.Value)));
            bindText(P, P.HelixField, 'Tooltip', 'prodviews_route_helix_tip');
            P.Buttons.helix = button(P, r, 'prodviews_route_helix_take', 'prodviews_route_helix_take_tip', ...
                @() takeHelix(P));
            P.HelixNote = label(P, r, 'prodviews_route_helix_note');
            P.HelixNote.FontColor = P.MUTED;
            P.Steps = gbd.tools.HtmlPart(g, @(k) safely(P, @() chooseStep(P, str2double(k))));
            g = tab(P, 'prodviews_tab_blank', {'1x'});
            P.BlankView = gbd.tools.HtmlPart(g);
            commonTabs(P, 'prodviews_route', {'supported', 'supported', 'partial', 'partial', 'unsupported'});
        end

        function showSteps(P, it, lang)
            O = gbd.prod.data('operations');
            M = gbd.prod.data('machines');
            ops = it.route.ops;
            [minutes, outside] = gbd.prod.stepTimes(it);
            broken = brokenSteps(it);
            P.StepRows = cell(numel(ops), 5);
            cards = cell(1, numel(ops));
            before = "";
            for k = 1:numel(ops)
                o = ops(k);
                name = gbd.ui.upperFirst(o.(['name_' lang]), lang);
                machine = char(M.(['name_' lang])(M.id == o.machine));
                [why, gate] = deal(o.(['why_' lang]), o.(['gate_' lang]));
                P.StepRows(k, :) = {o.no, name, machine, why, gate};
                stage = O.stage(O.op == o.op);
                head = '';
                if stage ~= before                      % the phases of the work, named once
                    head = sprintf('<p class="phase">%s</p>', gbd.ui.esc(gbd.ui.str("prodviews_stage_" + stage, lang)));
                end
                before = stage;
                if outside(k)
                    time = gbd.ui.str('prodviews_route_outside', lang);
                elseif isnan(minutes(k))
                    time = gbd.ui.str('prodviews_route_no_time', lang);
                else
                    time = sprintf(gbd.ui.str('prodviews_about', lang), gbd.tools.production.PartPage.duration(minutes(k), lang));
                end
                tags = '';
                if strcmp(o.origin, 'kullanıcı')
                    tags = sprintf('<span class="tag">%s</span>', gbd.ui.esc(gbd.ui.str('prodviews_route_yours', lang)));
                end
                more = '';
                if ~isempty(gate)
                    more = sprintf('<p><span>%s</span> %s</p>', gbd.ui.esc(gbd.ui.str('prodviews_route_gate', lang)), ...
                        gbd.ui.prose(gate, 'html'));
                end
                if ~isempty(o.spec)
                    more = [more, sprintf('<p><span>%s</span> %s</p>', gbd.ui.esc(gbd.ui.str('prodviews_route_spec', lang)), ...
                        gbd.ui.esc(o.spec))]; %#ok<AGROW>
                end
                class = '';
                for b = broken([broken.no] == o.no)
                    class = ' wrong';
                    more = [more, sprintf('<p class="error">%s</p>', gbd.ui.prose(b.(['why_' lang]), 'html'))]; %#ok<AGROW>
                end
                if k == P.Chosen
                    class = [class ' on']; %#ok<AGROW>
                end
                cards{k} = sprintf(['%s<div class="step%s" data-click="%d" tabindex="0"><p class="no">%d</p><div>' ...
                    '<p class="name">%s%s</p><p class="muted">%s · %s</p><p>%s</p>%s</div></div>'], head, class, k, o.no, ...
                    gbd.ui.esc(name), tags, gbd.ui.esc(machine), gbd.ui.esc(time), gbd.ui.prose(why, 'html'), more);
            end
            gone = '';
            q = it.route.skipped;
            P.SkippedRows = cell(numel(q), 2);
            for k = 1:numel(q)
                name = gbd.ui.upperFirst(char(O.(['name_' lang])(O.op == q(k).op)), lang);
                P.SkippedRows(k, :) = {name, q(k).(['why_' lang])};
                gone = [gone, sprintf('<div class="step left"><p class="no">–</p><div><p class="name">%s</p><p>%s</p></div></div>', ...
                    gbd.ui.esc(name), gbd.ui.prose(q(k).(['why_' lang]), 'html'))]; %#ok<AGROW>
            end
            if ~isempty(gone)
                gone = [sprintf('<p class="phase">%s</p>', gbd.ui.esc(gbd.ui.str('prodviews_route_left', lang))), gone];
            end
            if any(~cellfun(@isempty, {ops.spec}))
                gone = [gone, sprintf('<p class="muted">%s</p>', gbd.ui.esc(gbd.ui.str('prodviews_route_spec_note', lang)))];
            end
            if isempty(ops)
                cards = {sprintf('<p class="none">%s</p>', gbd.ui.prose(it.route.checks(1).(['reason_' lang]), 'html'))};
            end
            loose = broken(isnan([broken.no]));             % a change that could not be made
            loose = arrayfun(@(b) ['<p class="error">' gbd.ui.prose(b.(['why_' lang]), 'html') '</p>'], loose, ...
                'UniformOutput', false);
            show(P.Steps, [loose{:}, cards{:}, gone, gbd.tools.production.PartPage.keepInView('.step.on')], ...
                stepCss(), @(~) 300);
        end

        function showBlank(P, it, lang)
            % The picture and what it means in numbers.
            B = it.blank;
            kg = @(m) gbd.ui.fmt(m, lang, 'Significant', 3);
            text = {};
            try
                [~, why] = gbd.prod.blankType(it.part);
                form = it.mfg;
                if any(strcmp(B.shape, {'pipe', 'plate'}))
                    form = B.shape;        % ready tube or plate, no round bar
                end
                text = {gbd.ui.str(['prodviews_blank_' form], lang), why{1 + strcmp(lang, 'en')}};
            catch err
                if ~startsWith(err.identifier, 'gbd:')
                    rethrow(err);
                end
            end
            legend = '';
            if ~isnan(B.mass_kg)
                done = B.mass_kg * B.V_part / B.V_blank;
                share = 100 * (1 - B.V_part / B.V_blank);
                text{end + 1} = sprintf(gbd.ui.str('prodviews_blank_mass', lang), kg(B.mass_kg), kg(done), ...
                    kg(B.mass_kg - done), gbd.ui.fmt(round(share), lang));
                ratio = B.V_blank / B.V_part;
                text{end + 1} = sprintf(gbd.ui.str('prodviews_blank_ratio', lang), gbd.ui.fmt(round(ratio, 2), lang));
                if strcmp(it.mfg, 'forged') && any(strcmp(it.part.kind, {'gear', 'ring'}))
                    F = gbd.prod.data('facts');
                    limit = @(id) F.limit(F.id == id);
                    text{end} = [text{end} ' ' sprintf(gbd.ui.str('prodviews_blank_published', lang), ...
                        gbd.ui.fmt(limit("blank_ratio_lo"), lang), gbd.ui.fmt(limit("blank_ratio_hi"), lang))];
                    if ratio > limit("blank_ratio_max")
                        text{end} = [text{end} ' ' sprintf(gbd.ui.str('prodviews_blank_heavy', lang), ...
                            gbd.ui.fmt(limit("blank_ratio_max"), lang))];
                    end
                end
                legend = sprintf('<p class="legend"><i class="a"></i>%s <i class="b"></i>%s</p>', ...
                    gbd.ui.esc(gbd.ui.str('prodviews_blank_legend_blank', lang)), ...
                    gbd.ui.esc(gbd.ui.str('prodviews_blank_legend_part', lang)));
            end
            if ~isempty(B.(['source_' lang]))
                text{end + 1} = [gbd.ui.str('prodviews_blank_source', lang) ' ' regexprep(B.(['source_' lang]), '\.$', '') '.'];
            end
            P.BlankText = text;
            svg = gbd.report.blankSvg(it.part, B, lang);
            lines = cellfun(@(t) ['<p>' gbd.ui.prose(t, 'html') '</p>'], text, 'UniformOutput', false);
            show(P.BlankView, [svg, repmat(legend, 1, ~isempty(svg) && ~strcmp(B.shape, 'casting')), lines{:}], ...
                ['p{margin:8px 0}.blankview{display:block;width:100%;max-width:820px;height:auto;background:#fff;' ...
                'border:1px solid #dfe4ea;border-radius:8px}.legend i{display:inline-block;width:14px;height:11px;' ...
                'margin:0 5px 0 10px;border:1px solid #8a94a3}.legend .a{background:#d5dae1}' ...
                '.legend .b{background:#7ea6d8;border-color:#1b3b63}'], @(~) 420);
        end
    end
end

% ================================================================ local functions

function B = brokenSteps(it)
% The checks of the order that failed: the number of the step in the wrong place and why.
B = struct('no', {}, 'why_tr', {}, 'why_en', {});
for c = reshape(it.route.checks, 1, [])
    if strcmp(c.state, 'finding')
        B(end + 1) = struct('no', c.value, 'why_tr', c.reason_tr, 'why_en', c.reason_en); %#ok<AGROW>
    end
end
end

function s = stepCss()
s = ['p{margin:0}.none{color:#9a6700;padding:6px}.phase{font-weight:700;color:#1b3b63;margin:12px 0 5px;font-size:13px}' ...
    '.phase:first-child{margin-top:0}.step{display:grid;grid-template-columns:34px 1fr;column-gap:8px;background:#fff;' ...
    'border:1px solid #dfe4ea;border-radius:8px;padding:7px 12px 8px 8px;margin:0 0 5px;cursor:pointer}' ...
    '.step:hover,.step:focus{border-color:#1b5ca8;outline:none}.step.on{border-color:#1b5ca8;box-shadow:0 0 0 1px #1b5ca8;background:#f2f6fb}' ...
    '.step.wrong{border-color:#b42318;background:#fff7f6}.step.left{cursor:default;background:#fafbfc;color:#5b6675}' ...
    '.no{font-weight:700;color:#1b5ca8;text-align:right}.name{font-weight:600}.muted{font-size:12px}' ...
    '.step p span{color:#5b6675;font-weight:600}.tag{font-size:11px;background:#e6effa;color:#1b5ca8!important;border-radius:8px;' ...
    'padding:1px 8px;margin-left:8px}'];
end
