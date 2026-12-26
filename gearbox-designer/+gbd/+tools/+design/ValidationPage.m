classdef ValidationPage < gbd.tools.Page
%VALIDATIONPAGE The page of the tool Validation (Doğrulama), design.validation.
%   P = gbd.tools.design.ValidationPage(parent, ctx) is the page of design.validation
%   in parent, the panel the shell gives it, with ctx the shell (or a stand-in): the
%   recorded validation of the architectures against published gearboxes, read from
%   data/validation.csv and data/labels.csv when the page is built.
%   P = gbd.tools.design.ValidationPage(parent, ctx, file) reads the validation table
%   from file instead (the tests give one of their own).
%
%   From the top: what "validated" means (the free and the forced run, the criteria, the
%   labels, and that the page shows recorded data, not a run of its own); the example
%   filter (all examples, or one); the label of each architecture of data/labels.csv
%   with its basis (gbd.arch.label); the summary of the rows of the examples chosen
%   (gbd.validate.summary: per example and quantity the values compared, the largest
%   deviation, the band and how many passed, a line with a value that does not pass in
%   red); the rows of the validation table, columns example
%   (its name in examples.csv), architecture, run, stage, quantity (the dictionary row
%   design_valq_<quantity>), published value, the app's value, unit, deviation %, pass
%   and source (source or source_en by language; its symbols in plain form, gbd.ui.prose:
%   L10,mis,1), the numbers in the format of the
%   language (gbd.ui.fmt), a published value that is only an upper bound after "≤", a row
%   that does not pass in red; the temperatures of gbd.therm against those measured in a
%   helicopter's gearbox (gbd.validate.temperatures): the largest difference of each part,
%   whether it stays inside the limit, and what the difference does to each result; the
%   scuffing check on gears whose scuffing is known (gbd.validate.scuffing); last, the checks
%   of the two tooth calculations below and on the flank (gbd.validate.teeth). These
%   are computed when the page is built. The page is static: no
%   stale mark, nothing follows the design result. A missing file leaves the table
%   empty, and the text under the description says so.
%
%   Besides the methods of gbd.tools.Page:
%     relabel(P)      every text and both tables in the language of the interface
%     t = rows(P)     the rows of the validation table shown (a table of strings with
%                     the variables example, arch, run, stage, quantity, published, app,
%                     unit, deviation, pass, source)

    properties (SetAccess = private)
        Intro               % what "validated" means
        ExampleDropDown     % the example filter: '' for all, or an example id
        LabelTable          % the label of each architecture with its basis
        SummaryTable        % the summary of the deviations per example and quantity
        DeviationTable      % the rows of the validation table
        HeatText            % the comparison of the temperatures in words
        HeatTable           % its largest difference per part
        EffectTable         % what that difference does to each result
        ScuffTable          % the scuffing check on gears whose scuffing is known
        TeethTables = struct()  % the checks of the tooth calculations: film and fracture
        File                % the validation table read
    end

    properties (Access = private)
        Data = []           % the validation table (gbd.lib.readLibrary), [] for none
        Heat                % gbd.validate.temperatures
        Scuff               % gbd.validate.scuffing
        Teeth               % gbd.validate.teeth
    end

    properties (Constant, Access = private)
        BG = [0.957 0.965 0.976]    % the background of the window (#f4f6f9)
        COLUMNS = {'example', 'arch', 'run', 'stage', 'quantity', 'published', 'app', ...
            'unit', 'deviation', 'pass', 'source'}
    end

    methods
        function P = ValidationPage(parent, ctx, file)
            P@gbd.tools.Page(parent, ctx, 'design.validation');
            data = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data');
            if nargin < 3
                file = fullfile(data, 'validation.csv');
            end
            P.File = file;
            if isfile(file)
                P.Data = gbd.lib.readLibrary(file, {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            end
            P.Heat = gbd.validate.temperatures();
            P.Scuff = gbd.validate.scuffing();
            g = uigridlayout(parent, [16 1], 'RowHeight', {'fit', 'fit', 'fit', 'fit', 'fit', 150, 'fit', 320, ...
                'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 'fit'}, ...
                'Padding', [14 12 14 14], 'RowSpacing', 8, 'BackgroundColor', P.BG, 'Scrollable', 'on');
            P.Intro = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.MUTED);
            bind(P, P.Intro, 'Text', @(lang) introText(P, lang));
            filter = uigridlayout(g, [1 2], 'ColumnWidth', {'fit', 360}, 'Padding', [0 0 0 0], ...
                'BackgroundColor', P.BG);
            name = uilabel(filter, 'FontColor', P.INK);
            bindText(P, name, 'Text', 'design_val_filter');
            ids = {};
            if ~isempty(P.Data)
                ids = cellstr(unique(P.Data.example, 'stable'))';
            end
            P.ExampleDropDown = uidropdown(filter, 'Items', [{''}, ids], 'ItemsData', [{''}, ids], ...
                'Value', '', 'ValueChangedFcn', @(~, ~) showRows(P));
            bind(P, P.ExampleDropDown, 'Items', @(lang) [{gbd.ui.str('design_val_all', lang)}, ...
                cellfun(@(id) exampleName(id, lang), ids, 'UniformOutput', false)]);
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'design_val_labels_title');
            P.LabelTable = gbd.tools.TextTable(g, {'main', 'word', 'text'});    % its basis whole
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'design_val_summary_title');
            P.SummaryTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnWidth', ...
                {'2x', '1x', 110, 130, 130, 90});
            bind(P, P.SummaryTable, 'ColumnName', @(lang) cellfun(@(c) gbd.ui.str(['design_val_col_' c], lang), ...
                {'example', 'quantity', 'count', 'worst', 'band', 'passed'}, 'UniformOutput', false));
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bindText(P, title, 'Text', 'design_val_rows_title');
            P.DeviationTable = uitable(g, 'RowName', {}, 'FontSize', 12, 'ColumnWidth', ...
                {150, 50, 90, 55, 150, 90, 90, 50, 80, 100, 'auto'});
            bind(P, P.DeviationTable, 'ColumnName', @(lang) cellfun(@(c) gbd.ui.str(['design_val_col_' c], lang), ...
                P.COLUMNS, 'UniformOutput', false));
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bind(P, title, 'Text', @(lang) ofLang(P.Heat.title, lang));
            P.HeatText = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.INK);
            bind(P, P.HeatText, 'Text', @(lang) strjoin(cellfun(@(t) ofLang(t, lang), P.Heat.intro, ...
                'UniformOutput', false), newline));
            P.HeatTable = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'number', 'number', 'number', 'state'});
            title = uilabel(g, 'FontSize', 12.5, 'WordWrap', 'on', 'FontColor', P.INK);
            bind(P, title, 'Text', @(lang) [ofLang(P.Heat.effect_title, lang) newline ofLang(P.Heat.effect_intro, lang)]);
            P.EffectTable = gbd.tools.TextTable(g, {'main', 'word', 'text'});
            title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
            bind(P, title, 'Text', @(lang) ofLang(P.Scuff.title, lang));
            title = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.INK);
            bind(P, title, 'Text', @(lang) ofLang(P.Scuff.intro, lang));
            P.ScuffTable = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'word', 'state', 'number', 'text'});
            showHeat(P);
            showLabels(P);
            showRows(P);
            addTeeth(P, g);
        end

        function relabel(P)
            relabel@gbd.tools.Page(P);
            showHeat(P);
            showLabels(P);
            showRows(P);
            showTeeth(P);
        end

        function t = rows(P)
            t = P.DeviationTable.Data;
        end
    end

    methods (Access = private)
        function s = introText(P, lang)
            % The description, and that the data is missing when it is.
            s = gbd.ui.str('design_val_intro', lang);
            if isempty(P.Data)
                s = [s ' ' gbd.ui.str('design_val_missing', lang)];
            end
        end

        function addTeeth(P, g)
            % The checks of the tooth calculations, below everything else: per calculation its
            % words and its table.
            P.Teeth = gbd.validate.teeth();
            for part = {'film', 'fracture'}
                n = numel(g.RowHeight);
                g.RowHeight(n + (1:3)) = {'fit'};
                title = uilabel(g, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', P.INK);
                title.Layout.Row = n + 1;
                bind(P, title, 'Text', @(lang) ofLang(P.Teeth.(part{1}).title, lang));
                text = uilabel(g, 'WordWrap', 'on', 'FontSize', 12.5, 'FontColor', P.INK);
                text.Layout.Row = n + 2;
                bind(P, text, 'Text', @(lang) strjoin(cellfun(@(t) ofLang(t, lang), P.Teeth.(part{1}).intro, ...
                    'UniformOutput', false), newline));
                T = gbd.tools.TextTable(g, {'main', 'number', 'number', 'number', 'number', 'state'});
                T.Component.Layout.Row = n + 3;
                P.TeethTables.(part{1}) = T;
            end
            showTeeth(P);
        end

        function showTeeth(P)
            % The tables of the checks of the tooth calculations.
            lang = language(P.Ctx);
            cells = @(C) cellfun(@(c) cellText(c, lang), C, 'UniformOutput', false);
            for part = fieldnames(P.TeethTables).'
                h = P.Teeth.(part{1});
                show(P.TeethTables.(part{1}), cells(h.heads), cells(h.rows), h.classes);
            end
        end

        function showHeat(P)
            % The tables of the temperatures and of the scuffing.
            lang = language(P.Ctx);
            cells = @(C) cellfun(@(c) cellText(c, lang), C, 'UniformOutput', false);
            show(P.HeatTable, cells(P.Heat.heads), cells(P.Heat.rows), P.Heat.classes);
            show(P.EffectTable, cells(P.Heat.effect_heads), cells(P.Heat.effects));
            show(P.ScuffTable, cells(P.Scuff.heads), cells(P.Scuff.rows), P.Scuff.classes);
        end

        function showLabels(P)
            % The label of each architecture of data/labels.csv, in its order.
            lang = language(P.Ctx);
            file = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), ...
                'data', 'labels.csv');
            codes = cellstr(gbd.lib.readLibrary(file, {}).arch);
            data = cell(numel(codes), 3);
            for k = 1:numel(codes)
                L = gbd.arch.label(codes{k});
                data(k, :) = {archName(codes{k}, lang), gbd.ui.str(['arch_label_' L.label], lang), ...
                    gbd.ui.prose(L.(['basis_' lang]), 'plain')};
            end
            show(P.LabelTable, cellfun(@(k) gbd.ui.str(k, lang), {'design_val_col_arch', ...
                'design_val_col_label', 'design_val_col_basis'}, 'UniformOutput', false), data);
        end

        function showRows(P)
            % The rows of the example chosen (all for ''), in the language of the
            % interface, those that do not pass in red, and their summary.
            lang = language(P.Ctx);
            t = P.DeviationTable;
            D = P.Data;
            data = table('Size', [0 numel(P.COLUMNS)], 'VariableTypes', repmat({'string'}, 1, ...
                numel(P.COLUMNS)), 'VariableNames', P.COLUMNS);
            failing = [];
            if ~isempty(D)
                id = P.ExampleDropDown.Value;
                if ~isempty(id)
                    D = D(D.example == string(id), :);
                end
                source = 'source';
                if strcmp(lang, 'en')
                    source = 'source_en';
                end
                for k = 1:height(D)
                    r = D(k, :);
                    data(k, :) = {exampleName(char(r.example), lang), text(r.arch), ...
                        word('design_valrun_', r.run, lang), number(r.stage, lang, {}), ...
                        word('design_valq_', r.quantity, lang), publishedText(r, lang), ...
                        number(r.app, lang, {}), text(r.unit), ...
                        number(r.deviation_pct, lang, {'Decimals', 2}), passWord(r.pass, lang), ...
                        gbd.ui.prose(text(r.(source)), 'plain')};
                end
                failing = find(D.pass == 0);
                showSummary(P, gbd.validate.summary(D), lang);
            end
            t.Data = data;
            removeStyle(t);
            if ~isempty(failing)
                addStyle(t, uistyle('FontColor', P.RED), 'row', failing(:)');
            end
        end

        function showSummary(P, T, lang)
            % The summary T (gbd.validate.summary) in lang, a line with a value that does
            % not pass in red.
            data = cell(height(T), 6);
            for k = 1:height(T)
                r = T(k, :);
                passed = '';
                if r.scored
                    passed = sprintf('%d / %d', r.passed, r.n);
                end
                data(k, :) = {exampleName(char(r.example), lang), word('design_valq_', r.quantity, lang), ...
                    sprintf('%d', r.n), number(r.worst_pct, lang, {'Decimals', 2}), bandText(r, lang), passed};
            end
            P.SummaryTable.Data = data;
            removeStyle(P.SummaryTable);
            failing = find(T.passed < T.n);
            if ~isempty(failing)
                addStyle(P.SummaryTable, uistyle('FontColor', P.RED), 'row', failing(:)');
            end
        end
    end

    methods
        function B = document(P)
            % The report of the validation.
            B = [];
            if isempty(exportWhy(P))
                B = gbd.report.pages.validation(P.Data);
            end
        end

        function D = datasets(P)
            % Its numbers.
            D = [];
            if isempty(exportWhy(P))
                [~, D] = gbd.report.pages.validation(P.Data);
            end
        end

        function id = exportWhy(P)
            % Why there is nothing to write now; '' when there is.
            id = '';
            if isempty(P.Data)
                id = 'page_export_none';
            end
        end
    end
end

% ================================================================ local functions

function t = ofLang(pair, lang)
% The text of a pair {tr, en} in lang.
t = pair{1 + strcmp(lang, 'en')};
end

function t = cellText(c, lang)
% A cell of the tables of the temperatures: a number or a pair {tr, en}.
if iscell(c)
    t = ofLang(c, lang);
else
    t = gbd.ui.fmt(c, lang);
end
end

function s = exampleName(id, lang)
% The name of example id in lang: its name row in data/examples.csv, else the dictionary
% row design_valex_<id> (an example without a name of its own, as the stage-level case),
% else the id with spaces for its underscores.
persistent E
if isempty(E)
    E = gbd.lib.examples();
end
v = E.value(E.example == string(id) & E.param == string(['name_' lang]));
if ~isempty(v)
    s = char(v(1));
    return
end
s = word('design_valex_', string(id), lang);
end

function s = word(prefix, v, lang)
% The dictionary row prefix<v> in lang; v itself, its underscores as spaces, without one.
key = [prefix char(v)];
T = gbd.ui.str(lang);
if isvarname(key) && isfield(T, key)
    s = T.(key);
else
    s = strrep(char(v), '_', ' ');
end
end

function s = publishedText(r, lang)
% The published value of row r, after "≤" when it is only an upper bound.
s = number(r.published, lang, {});
[~, bound] = gbd.validate.band(r.quantity);
if bound
    s = ['≤ ' s];
end
end

function s = bandText(r, lang)
% The band of a summary row r in words: the allowed deviation, exact for a count, not
% scored, an upper bound only, or that the run gave no design.
[~, bound] = gbd.validate.band(r.quantity);
if r.quantity == "design"
    s = gbd.ui.str('design_val_band_design', lang);
elseif bound
    s = gbd.ui.str('design_val_band_bound', lang);
elseif ~r.scored
    s = gbd.ui.str('design_val_band_none', lang);
elseif r.band_pct == 0
    s = gbd.ui.str('design_val_band_exact', lang);
else
    s = sprintf(gbd.ui.str('design_val_band_pct', lang), gbd.ui.fmt(r.band_pct, lang));
end
end

function s = number(x, lang, opts)
% x in the format of lang; '' for none.
if isnan(x)
    s = '';
else
    s = gbd.ui.fmt(x, lang, opts{:});
end
end

function s = text(v)
% A text cell of the file; '' for an empty one.
if ismissing(v)
    s = '';
else
    s = char(v);
end
end

function s = passWord(pass, lang)
% Whether a row passes, in words (gbd.ui.stateWord), or that it is not scored (empty).
if isnan(pass)
    s = gbd.ui.str('design_val_pass_none', lang);
else
    s = gbd.ui.stateWord(pass == 1, lang);
end
end

function s = archName(code, lang)
% The name of an architecture (arch_<code>_name, as 'M4, eş eksenli tek planet
% kademesi'); the code for one without it.
T = gbd.ui.str(lang);
key = ['arch_' code '_name'];
s = code;
if isvarname(key) && isfield(T, key)
    s = T.(key);
end
end
