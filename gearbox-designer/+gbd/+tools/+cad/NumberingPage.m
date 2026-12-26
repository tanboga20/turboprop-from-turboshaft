classdef NumberingPage < gbd.tools.cad.PlanPage
%NUMBERINGPAGE The page of the tool Part numbering (Parça numaralandırma), cad.numbering.
%   P = gbd.tools.cad.NumberingPage(parent, ctx)
%
%   The template of the part numbers and the project name in them (gbd.cad.numbering), what the
%   symbols of a template mean, and the number and file name every part gets. A change shows at
%   once. What cannot be used stays in its field with a warning, and the parts keep the numbers
%   they had; only what can be used goes into the inputs of the tool, template and project.
%
%   Besides the methods of gbd.tools.cad.PlanPage:
%     setField(P, field, text)   'template' or 'project'
%     insertSymbol(P, symbol)    '<proje>', '<grup>' or '<sıra>' at the end of the template
%     reset(P)                   the template and the name the app starts with
%     tf = focusField(P, id)     the field 'template' or 'project' highlighted

    properties (SetAccess = private)
        Fields = struct()       % template, project
        ResetButton
        Symbols = gobjects(0)   % the buttons of the symbols
        Example                 % the number of the first part and how it is made up
        Warnings                % gbd.tools.WarningTable
        W                       % the warnings
        Preview                 % the table of the numbers
    end

    properties (Constant)
        DEFAULT = '<proje>-<grup>-<sıra>'
        PROJECT = 'RGB'
    end

    methods
        function P = NumberingPage(parent, ctx)
            P@gbd.tools.cad.PlanPage(parent, ctx, 'cad.numbering', 'cadpages_num_intro');
            P.W = gbd.calc.warn();
            build(P);
            readFields(P);
            readPlan(P);
        end

        function setInputs(P, S)
            readFields(P);
            setInputs@gbd.tools.cad.PlanPage(P, S);
        end

        function setField(P, field, text)
            P.Fields.(field).Value = char(text);
            P.Fields.(field).BackgroundColor = P.WHITE;
            accept(P);
        end

        function insertSymbol(P, symbol)
            text = P.Fields.template.Value;
            if ~isempty(text) && ~any(text(end) == '-_.')
                text = [text '-'];
            end
            setField(P, 'template', [text symbol]);
        end

        function reset(P)
            P.Fields.template.Value = P.DEFAULT;
            setField(P, 'project', P.PROJECT);
        end

        function tf = focusField(P, id)
            tf = isfield(P.Fields, id);
            if tf
                P.Fields.(id).BackgroundColor = P.HIGHLIGHT_COLOR;
                focus(P.Fields.(id));
            end
        end
    end

    methods (Access = protected)
        function refresh(P)
            lang = language(P.Ctx);
            parts = state(P).All.parts;
            data = cell(numel(parts), 4);
            for k = 1:numel(parts)
                p = parts(k);
                data(k, :) = {p.partNo, p.(['name_' lang]), groupName(p.group, parts, lang), p.file};
            end
            P.Preview.Data = data;
            p = parts(1);
            P.Example.Text = sprintf(gbd.ui.str('cadpages_num_example', lang), p.(['name_' lang]), p.partNo, p.file);
            [~, P.W] = gbd.cad.numbering(state(P).All, P.Fields.template.Value, P.Fields.project.Value);
            update(P.Warnings, P.W, lang, @(id) gbd.ui.str(['cadpages_num_' id], lang));
            P.Work.RowHeight{4} = (30 + 26 * numel(P.W)) * ~isempty(P.W);
            P.Warnings.Table.Visible = matlab.lang.OnOffSwitchState(~isempty(P.W));
        end
    end

    methods (Access = private)
        function build(P)
            set(P.Work, 'RowHeight', {'fit', 'fit', 'fit', 0, '1x', 'fit'}, 'ColumnWidth', {'1x'});
            g = uigridlayout(P.Work, [2 3], 'RowHeight', {28, 28}, 'ColumnWidth', {'fit', '1x', 'fit'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 6, 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
            fields = {'project', 'template'};
            for k = 1:2
                f = fields(k);
                h = label(P, g, ['cadpages_num_' f{1}]);
                h.WordWrap = 'off';
                h.Layout.Row = k;
                h.Layout.Column = 1;
                P.Fields.(f{1}) = uieditfield(g, 'text', ...
                    'ValueChangedFcn', @(~, e) safely(P, @() setField(P, f{1}, e.Value)));
                P.Fields.(f{1}).Layout.Row = k;
                P.Fields.(f{1}).Layout.Column = 2;
                bindText(P, P.Fields.(f{1}), 'Tooltip', ['cadpages_num_' f{1} '_tip']);
            end
            P.ResetButton = button(P, g, 'cadpages_num_reset', 'cadpages_num_reset_tip', @() reset(P));
            P.ResetButton.Layout.Row = 2;
            P.ResetButton.Layout.Column = 3;
            symbols = {'proje', 'grup', 'sira'; '<proje>', '<grup>', '<sıra>'};
            g = uigridlayout(P.Work, [3 2], 'RowHeight', {'fit', 'fit', 'fit'}, 'ColumnWidth', {84, '1x'}, ...
                'Padding', [0 0 0 0], 'RowSpacing', 4, 'ColumnSpacing', 8, 'BackgroundColor', P.BG);
            for k = 1:3
                b = uibutton(g, 'Text', symbols{2, k}, ...
                    'ButtonPushedFcn', @(~, ~) safely(P, @() insertSymbol(P, symbols{2, k})));
                bindText(P, b, 'Tooltip', 'cadpages_num_symbol_tip');
                P.Symbols(k) = b;
                label(P, g, ['cadpages_num_symbol_' symbols{1, k}]);
            end
            P.Example = label(P, P.Work);
            P.Example.FontWeight = 'bold';
            P.Warnings = gbd.tools.WarningTable(P.Work, @(id) focusField(P, id));
            P.Preview = uitable(P.Work, 'RowName', {}, 'FontSize', 12, 'Data', cell(0, 4), ...
                'ColumnWidth', {'2x', '3x', '2x', '2x'});
            headings(P, P.Preview, 'cadpages_num_col_', {'part_no', 'name', 'group', 'file'});
            h = label(P, P.Work, 'cadpages_num_note');
            h.FontColor = P.MUTED;
        end

        function readFields(P)
            % The template and the project name in use.
            in = toolInputs(P.Ctx, P.Id);
            [P.Fields.template.Value, P.Fields.project.Value] = deal(P.DEFAULT, P.PROJECT);
            for f = {'template', 'project'}
                if isstruct(in) && isfield(in, f{1}) && ischar(in.(f{1})) && ~isempty(in.(f{1}))
                    P.Fields.(f{1}).Value = in.(f{1});
                end
                P.Fields.(f{1}).BackgroundColor = P.WHITE;
            end
        end

        function accept(P)
            % The fields into the inputs of the tool when numbers can be made from them; none
            % for those the app starts with.
            in = struct('template', strtrim(P.Fields.template.Value), 'project', strtrim(P.Fields.project.Value));
            [~, W] = gbd.cad.numbering(state(P).All, in.template, in.project);
            if ~any(strcmp({W.severity}, 'error'))
                if strcmp(in.template, P.DEFAULT) && strcmp(in.project, P.PROJECT)
                    in = [];
                end
                setToolInputs(P.Ctx, P.Id, in);
            end
            readPlan(P);
        end
    end
end

function s = groupName(group, parts, lang)
% The group of a part as in the parts list.
key = sprintf('cadbom_group_%d', group);
if group == 1 && ~any([parts.group] == 2)
    key = 'cadbom_group_single';
end
s = sprintf('%02d  %s', group, gbd.ui.str(key, lang));
end
