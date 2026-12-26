classdef InspectionPage < gbd.tools.production.PartPage
%INSPECTIONPAGE The page of the tool Inspection plan (Muayene planı), production.inspection.
%   P = gbd.tools.production.InspectionPage(parent, ctx)
%
%   What of a part is measured (gbd.prod.inspection): the allowed values, the method, how many
%   pieces, after which step and why. The tolerance class of the teeth (ISO 1328-1) is an input:
%   that of the drawing rules, or a class of the user, 1 (finest) to 11. The table can show one
%   subject alone: teeth, hardness, cracks, sizes, geometric tolerances or surfaces.
%
%   Besides the methods of gbd.tools.production.PartPage:
%     setAccuracy(P, A)     the class, NaN for that of the drawing
%     filter(P, group)      a group of gbd.prod.inspection, 'all' for every line

    properties (SetAccess = private)
        Lines                   % gbd.tools.TextTable
        AccuracyList
        GroupList
    end

    properties (Constant, Access = private)
        GROUPS = {'teeth', 'hardness', 'ndt', 'size', 'gdt', 'surface'}
    end

    methods
        function P = InspectionPage(parent, ctx)
            P@gbd.tools.production.PartPage(parent, ctx, 'production.inspection');
            P.TableName = 'inspection';
            P.OWN = {'accuracy'};
            g = tab(P, 'prodviews_tab_plan', {'fit', '1x'});
            r = uigridlayout(g, [2 2], 'ColumnWidth', {'1x', '1x'}, 'RowHeight', {'fit', 'fit'}, 'Padding', [0 0 0 0], ...
                'RowSpacing', 3, 'BackgroundColor', P.BG);
            label(P, r, 'prodviews_insp_class');
            label(P, r, 'prodviews_insp_group');
            P.AccuracyList = uidropdown(r, 'Items', {'–'}, 'ItemsData', 0, ...
                'ValueChangedFcn', @(~, e) safely(P, @() setAccuracy(P, classOf(e.Value))));
            bindText(P, P.AccuracyList, 'Tooltip', 'prodviews_insp_class_tip');
            P.GroupList = uidropdown(r, 'Items', {'–'}, 'ItemsData', {'all'}, ...
                'ValueChangedFcn', @(~, ~) safely(P, @() showPlan(P)));
            P.Lines = gbd.tools.TextTable(g, {'main', 'number', 'text', 'text', 'state', 'text'});
            commonTabs(P, 'prodviews_insp', {'supported', 'supported', 'partial', 'unsupported', 'unsupported'});
            readPlan(P);
        end

        function setAccuracy(P, A)
            change(P, @(S) set(S, P.Ctx, 'accuracy', A));
        end

        function filter(P, group)
            P.GroupList.Value = group;
            showPlan(P);
        end
    end

    methods (Access = protected)
        function [state, head, text] = resultOf(~, it, lang)
            states = {it.inspection.state};
            n = [numel(states), nnz(strcmp(states, 'finding')), nnz(strcmp(states, 'not_evaluated'))];
            words = arrayfun(@(x) gbd.ui.fmt(x, lang), n, 'UniformOutput', false);
            state = 'pass';
            head = sprintf(gbd.ui.str('prodviews_insp_head', lang), gbd.ui.fmt(n(1) - n(3), lang));
            text = gbd.ui.str('prodviews_insp_text', lang);
            if n(1) == 0
                [state, head] = deal('not_evaluated', gbd.ui.str('prodviews_insp_none', lang));
                text = gbd.ui.str('prodviews_insp_none_text', lang);
            elseif n(2) > 0
                state = 'finding';
                head = sprintf(gbd.ui.str('prodviews_insp_bad', lang), gbd.ui.fmt(n(1) - n(3), lang), words{2});
            end
            if n(3) > 0
                text = [text ' ' sprintf(gbd.ui.str('prodviews_insp_open', lang), words{3})];
            end
        end

        function showPart(P, it, lang)
            S = state(P);
            drawn = gbd.ui.str('prodviews_insp_class_drawing', lang);
            names = arrayfun(@(a) sprintf(gbd.ui.str('prodviews_insp_class_k', lang), gbd.ui.fmt(a, lang)), 1:11, ...
                'UniformOutput', false);
            set(P.AccuracyList, 'Items', [{drawn}, names], 'ItemsData', 0:11);
            A = S.Settings.accuracy;
            P.AccuracyList.Value = 0;
            if ~isnan(A) && any(A == 1:11)
                P.AccuracyList.Value = A;
            end
            P.AccuracyList.Enable = matlab.lang.OnOffSwitchState(~isempty(it.part.gear));

            I = it.inspection;
            chosen = P.GroupList.Value;
            have = P.GROUPS(ismember(P.GROUPS, {I.group}));
            words = cellfun(@(g) gbd.ui.str(['production_group_' g], lang), have, 'UniformOutput', false);
            set(P.GroupList, 'Items', [{gbd.ui.str('prodviews_insp_all', lang)}, words], 'ItemsData', [{'all'}, have]);
            if ischar(chosen) && any(strcmp(P.GroupList.ItemsData, chosen))
                P.GroupList.Value = chosen;
            end
            if ~strcmp(P.GroupList.Value, 'all')
                I = I(strcmp({I.group}, P.GroupList.Value));
            end
            O = gbd.prod.data('operations');
            data = cell(numel(I), 6);
            for k = 1:numel(I)
                c = I(k);
                name = gbd.ui.upperFirst(gbd.ui.prose(c.(['name_' lang]), 'plain'), lang);
                if ~isempty(c.symbol)
                    name = [name ' (' gbd.ui.symbolText(c.symbol) ')']; %#ok<AGROW>
                end
                after = '';
                at = find(strcmp({it.route.ops.op}, c.after_op), 1, 'last');
                if ~isempty(at)
                    after = sprintf('%d  %s', it.route.ops(at).no, char(O.(['name_' lang])(O.op == c.after_op)));
                end
                how = {c.(['method_' lang]), c.(['sample_' lang]), c.spec};
                how = strjoin(cellfun(@(t) sentence(t, lang), how(~cellfun(@isempty, how)), 'UniformOutput', false), ' ');
                data(k, :) = {name, limits(c, lang), gbd.ui.prose(how, 'plain'), after, ...
                    gbd.ui.str(['production_state_' c.state], lang), gbd.ui.prose(sentence(c.(['reason_' lang]), lang), 'plain')};
            end
            heads = cellfun(@(id) gbd.ui.str(id, lang), {'prodviews_insp_col_what', 'prodviews_insp_col_allowed', ...
                'prodviews_insp_col_how', 'production_col_after_op', 'production_col_state', 'prodviews_insp_col_why'}, ...
                'UniformOutput', false);
            states = {I.state};
            states(strcmp(states, 'planned')) = {'pass'};      % the green of a line that is in the plan
            show(P.Lines, heads, data, reshape(states, 1, []));
        end
    end
end

function A = classOf(value)
A = value;
if value == 0
    A = NaN;
end
end

function s = sentence(t, lang)
% A capital first and a full stop at the end.
s = strtrim(char(t));
if ~isempty(s)
    s = gbd.ui.upperFirst(s, lang);
    if ~any(s(end) == '.?!')
        s = [s '.'];
    end
end
end

function s = limits(c, lang)
% The allowed values with their unit; a test for cracks and flaws has none and must show
% nothing, a dash where the limit is not known.
num = @(x) gbd.ui.fmt(x, lang, 'Significant', 7);
unit = '';
if ~isempty(c.unit) && ~strcmp(c.unit, '–')
    unit = [' ' c.unit];
end
if isnan(c.lo) && isnan(c.hi)
    s = '–';
    if strcmp(c.group, 'ndt') && strcmp(c.state, 'planned')
        s = gbd.ui.str('prodviews_insp_no_trace', lang);
    end
elseif isnan(c.lo)
    s = sprintf(gbd.ui.str('prodviews_at_most', lang), [num(c.hi) unit]);
elseif isnan(c.hi)
    s = sprintf(gbd.ui.str('prodviews_at_least', lang), [num(c.lo) unit]);
elseif abs(c.lo + c.hi) < 1e-12
    s = ['±' num(c.hi) unit];
else
    s = [num(c.lo) ' – ' num(c.hi) unit];
end
end
