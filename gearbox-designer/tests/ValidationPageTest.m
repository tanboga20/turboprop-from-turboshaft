classdef ValidationPageTest < matlab.unittest.TestCase
%VALIDATIONPAGETEST The Validation page: the labels of the architectures and the rows of the validation table.
%   The page is built in a hidden figure with a StubContext on a validation table the
%   class writes into a temporary folder, in the columns of data/validation.csv
%   (example;arch;run;stage;quantity;published;app;unit;deviation_pct;pass;source;
%   source_en): rows of a free, a forced and a stage-level run, scored and unscored,
%   three that do not pass, quantities whose ids have underscores. The labels come from
%   data/labels.csv. One test checks that every key of the table and of
%   data/validation.csv has its dictionary rows; one opens the page of the window
%   (toolPage) and checks that it shows the rows of data/validation.csv.

    properties
        Ctx         % StubContext of the page
        Page        % the page on the test table
        File        % the test table
        Figure      % its hidden figure
    end

    methods (TestClassSetup)
        function buildThePage(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tc.File = fullfile(folder, 'validation.csv');
            writelines([ ...
                "example;arch;run;stage;quantity;published;app;unit;deviation_pct;pass;source;source_en"
                "t56_a1;M1;free;;rank;;1;–;;1;serbest koşu;free run"
                "t56_a1;M1;free;;n_ranked;;3;–;;;serbest koşu;free run"
                "t56_a1;M1;forced;1;ratio;3.5;3.6129;–;3.2257;1;SAE 550075, Tablo 1;SAE 550075, Table 1"
                "t56_a1;M1;forced;2;planets;4;5;–;;0;US 2,936,655;US 2,936,655"
                "t56_a1;M1;forced;;verdict;;;–;;0;;"
                "ct7_9;M2;forced;1;ratio;2.5;2.9;–;16;0;TCDS;TCDS"
                "ct7_9;M2;forced;1;module;2;2.5;mm;;;TCDS;TCDS"
                "ct7_9;M2;free;;rank;;2;–;;1;serbest koşu;free run"
                "pt6_ts1;M4;partial;1;z_s;27;30;–;11.111;;SAE 710433;SAE 710433"], ...
                tc.File, 'Encoding', 'UTF-8');
            tc.Figure = uifigure('Visible', 'off');
            tc.addTeardown(@delete, tc.Figure);
            tc.Ctx = StubContext();
            tc.Page = gbd.tools.design.ValidationPage(uipanel(tc.Figure), tc.Ctx, tc.File);
        end
    end

    methods (TestMethodSetup)
        function allInTurkish(tc)
            tc.Ctx.Lang = 'tr';
            P = tc.Page;
            P.ExampleDropDown.Value = '';
            relabel(P);
        end
    end

    methods (Test)
        function testRowsOfTheValidationData(tc)
            % one row per row of the file, in its order; the numbers in the format of the
            % language (the deviation with two decimals); a row that does not pass in red;
            % no underscore in the quantity column (nor anywhere)
            P = tc.Page;
            V = gbd.lib.readLibrary(tc.File, {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            t = rows(P);
            tc.assertEqual(height(t), height(V));
            tc.verifyEqual(t.Properties.VariableNames, {'example', 'arch', 'run', 'stage', 'quantity', ...
                'published', 'app', 'unit', 'deviation', 'pass', 'source'});
            tc.verifyEqual(t.deviation', ["" "" "3,23" "" "" "16,00" "" "" "11,11"]);
            tc.verifyEqual(t.app(3), "3,6129");
            tc.verifyEqual(t.published(3), "3,5");
            tc.verifyEqual(t.stage', ["" "" "1" "2" "" "1" "1" "" "1"]);
            tc.verifyEqual(t.unit(7), "mm");
            tc.verifyEqual(t.arch', ["M1" "M1" "M1" "M1" "M1" "M2" "M2" "M2" "M4"]);
            tc.verifyEqual(t.quantity(1), string(gbd.ui.str('design_valq_rank', 'tr')));
            tc.verifyEqual(t.quantity(2), string(gbd.ui.str('design_valq_n_ranked', 'tr')));
            tc.verifyEqual(t.quantity(9), string(gbd.ui.str('design_valq_z_s', 'tr')));
            tc.verifyFalse(any(contains(t.quantity, '_')));
            tc.verifyFalse(any(contains(t{:, :}, '_'), 'all'), 'no underscore on the page');
            tc.verifyEqual(t.run([1 3 9])', string({gbd.ui.str('design_valrun_free', 'tr'), ...
                gbd.ui.str('design_valrun_forced', 'tr'), gbd.ui.str('design_valrun_partial', 'tr')}));
            tc.verifyEqual(t.pass([1 4 7])', string({gbd.ui.stateWord('pass', 'tr'), ...
                gbd.ui.stateWord('finding', 'tr'), gbd.ui.str('design_val_pass_none', 'tr')}));
            tc.verifyEqual(t.source(3), "SAE 550075, Tablo 1");
            tc.verifyEqual(t.example(1), "T56-A-1 (SAE 550075)");
            tc.verifyEqual(t.example(9), string(gbd.ui.str('design_valex_pt6_ts1', 'tr')));
            tc.verifyEqual(redRows(P.DeviationTable), [4 5 6]);
            tc.verifyEqual(P.DeviationTable.ColumnName{9}, gbd.ui.str('design_val_col_deviation', 'tr'));
            tc.verifyEqual(P.Intro.Text, gbd.ui.str('design_val_intro', 'tr'));
        end

        function testSummaryAboveTheRows(tc)
            % the summary of the rows shown, one line per example and quantity: the values
            % compared, the largest deviation, the band in words and how many passed; a line
            % with a value that does not pass in red; the filter and the language apply
            P = tc.Page;
            d = P.SummaryTable.Data;
            tc.verifyEqual(d(:, 2)', cellfun(@(q) gbd.ui.str(['design_valq_' q], 'tr'), ...
                {'ratio', 'planets', 'ratio', 'module', 'z_s'}, 'UniformOutput', false));
            tc.verifyEqual(d(:, 3)', {'1', '1', '1', '1', '1'});
            tc.verifyEqual(d(:, 4)', {'3,23', '', '16,00', '', '11,11'});
            tc.verifyEqual(d(:, 5)', {'±%10', 'birebir', '±%10', 'sonuca katılmaz', 'sonuca katılmaz'});
            tc.verifyEqual(d(:, 6)', {'1 / 1', '0 / 1', '0 / 1', '', ''});
            tc.verifyEqual(redRows(P.SummaryTable), [2 3]);
            tc.verifyEqual(P.SummaryTable.ColumnName{4}, gbd.ui.str('design_val_col_worst', 'tr'));
            choose(P.ExampleDropDown, 'ct7_9');
            tc.verifyEqual(P.SummaryTable.Data(:, 5)', {'±%10', 'sonuca katılmaz'});
            tc.Ctx.Lang = 'en';
            relabel(P);
            tc.verifyEqual(P.SummaryTable.Data(:, 4:6), {'16.00', '±10%', '0 / 1'; '', 'not counted', ''});
        end

        function testMassBoundIsShownAsABound(tc)
            % an upper bound stands after "≤", without a deviation, a verdict or red; in the
            % summary it is called an upper bound. A run without a design says so there
            file = [tc.File '.bound.csv'];
            writelines([ ...
                "example;arch;run;stage;quantity;published;app;unit;deviation_pct;pass;source;source_en"
                "ct7_9;M3;forced;;mass_bound;170.5;101.2;kg;;;TCDS;TCDS"
                "pt6a_1971;M2;forced;;design;;;–;;0;yok;none"], file, 'Encoding', 'UTF-8');
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            P = gbd.tools.design.ValidationPage(uipanel(fig), tc.Ctx, file);
            t = rows(P);
            tc.verifyEqual(t.published(1), "≤ 170,5");
            tc.verifyEqual(t.deviation(1), "");
            tc.verifyEqual(t.pass(1), string(gbd.ui.str('design_val_pass_none', 'tr')));
            tc.verifyEqual(redRows(P.DeviationTable), 2);
            tc.verifyEqual(P.SummaryTable.Data(:, 4:6), ...
                {'', 'yalnız üst sınır', ''; '', 'tasarım yok', '0 / 1'});
        end

        function testFilterByExample(tc)
            % the filter 'ct7_9': only its rows (the red one in its place); all again
            P = tc.Page;
            dd = P.ExampleDropDown;
            tc.verifyEqual(dd.ItemsData, {'', 't56_a1', 'ct7_9', 'pt6_ts1'});
            tc.verifyEqual(dd.Items{1}, gbd.ui.str('design_val_all', 'tr'));
            tc.verifyEqual(dd.Items{3}, 'CT7-9B/-9C (TCDS)');
            choose(dd, 'ct7_9');
            t = rows(P);
            tc.verifyEqual(height(t), 3);
            tc.verifyEqual(unique(t.example), "CT7-9B/-9C (TCDS)");
            tc.verifyEqual(t.deviation(1), "16,00");
            tc.verifyEqual(redRows(P.DeviationTable), 1);
            choose(dd, '');
            tc.verifyEqual(height(rows(P)), 9);
            tc.verifyEqual(redRows(P.DeviationTable), [4 5 6]);
        end

        function testLabelsTableAndLanguage(tc)
            % every architecture of labels.csv with its label word and basis; in English
            % the headings, the words, the numbers, the sources and the filter in English,
            % the filter kept
            P = tc.Page;
            L = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', ...
                'labels.csv'), {});
            d = P.LabelTable.Data;
            tc.assertSize(d, [height(L), 3]);
            for k = 1:height(L)
                code = char(L.arch(k));
                tc.verifyEqual(d{k, 1}, gbd.ui.str(['arch_' code '_name'], 'tr'));
                tc.verifyEqual(d{k, 2}, gbd.ui.str(['arch_label_' char(L.label(k))], 'tr'));
                tc.verifyEqual(d{k, 3}, char(L.basis_tr(k)));
            end
            choose(P.ExampleDropDown, 't56_a1');
            tc.Ctx.Lang = 'en';
            relabel(P);
            d = P.LabelTable.Data;
            for k = 1:height(L)
                tc.verifyEqual(d{k, 1}, gbd.ui.str(['arch_' char(L.arch(k)) '_name'], 'en'));
                tc.verifyEqual(d{k, 2}, gbd.ui.str(['arch_label_' char(L.label(k))], 'en'));
                tc.verifyEqual(d{k, 3}, char(L.basis_en(k)));
            end
            tc.verifyEqual(P.LabelTable.ColumnName, cellfun(@(c) gbd.ui.str(c, 'en'), ...
                {'design_val_col_arch', 'design_val_col_label', 'design_val_col_basis'}, 'UniformOutput', false));
            tc.verifyEqual(P.DeviationTable.ColumnName{5}, gbd.ui.str('design_val_col_quantity', 'en'));
            tc.verifyEqual(P.ExampleDropDown.Value, 't56_a1');
            tc.verifyEqual(P.ExampleDropDown.Items{1}, gbd.ui.str('design_val_all', 'en'));
            t = rows(P);
            tc.verifyEqual(height(t), 5);
            tc.verifyEqual(t.deviation(3), "3.23");
            tc.verifyEqual(t.run(3), string(gbd.ui.str('design_valrun_forced', 'en')));
            tc.verifyEqual(t.pass(4), string(gbd.ui.stateWord('finding', 'en')));
            tc.verifyEqual(t.source(3), "SAE 550075, Table 1");
            tc.verifyEqual(t.quantity(2), string(gbd.ui.str('design_valq_n_ranked', 'en')));
            tc.verifyEqual(P.Intro.Text, gbd.ui.str('design_val_intro', 'en'));
        end

        function testTemperaturesAgainstTheMeasurement(tc)
            % the largest difference of each part with its limit and state; the parts outside
            % the limit named above the table with their difference; what the difference does to
            % each result; all of it in both languages, and the same rows in the report
            P = tc.Page;
            [~, W] = gbd.therm.benchmark();
            for lang = {'tr', 'en'}
                tc.Ctx.Lang = lang{1};
                relabel(P);
                d = P.HeatTable.Data;
                tc.assertSize(d, [height(W), 8]);
                for k = 1:height(W)
                    tc.verifyEqual(d{k, 1}, gbd.ui.str("design_val_heat_" + W.part(k), lang{1}));
                    tc.verifyEqual(d{k, 6}, gbd.ui.fmt(round(W.difference(k)), lang{1}));
                    state = {'finding', 'pass'};
                    state = state{1 + W.inside(k)};
                    tc.verifyEqual(P.HeatTable.Classes{k}, state);
                    tc.verifyEqual(d{k, 8}, gbd.ui.str(['design_val_heat_' state], lang{1}));
                    named = contains(P.HeatText.Text, sprintf('%s K', gbd.ui.fmt(round(abs(W.difference(k))), lang{1}))) && ...
                        contains(P.HeatText.Text, d{k, 1});
                    tc.verifyEqual(named, ~W.inside(k), W.part(k));
                end
                E = P.EffectTable.Data;
                word = gbd.ui.str('design_val_heat_milder', lang{1});
                tc.verifyEqual(reshape(find(strcmp(E(:, 2), word)), 1, []), 1:4);
                tc.verifyFalse(any(cellfun(@isempty, E), 'all'));
                tc.verifySubstring(E{1, 3}, sprintf('%s K', gbd.ui.fmt(gbd.therm.bias().gear, lang{1})));
            end
            [~, D] = gbd.report.pages.validation(gbd.lib.readLibrary(tc.File, ...
                {'stage', 'published', 'app', 'deviation_pct', 'pass'}));
            ids = {D.id};
            tc.assertTrue(all(ismember({'validation_temperatures', 'validation_temperature_effects'}, ids)));
            tc.verifyEqual(height(D(strcmp(ids, 'validation_temperatures')).T), height(W));
        end

        function testScuffingOfRealGearsIsShown(tc)
            % a row per gear of the table, with the numbers the check gives and its answer; the
            % report has the same table
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            P = gbd.tools.design.ValidationPage(uipanel(fig), tc.Ctx, tc.File);
            T = gbd.therm.provenGears();
            tc.verifyTrue(any(T.scuffed) && any(~T.scuffed));
            for lang = {'tr', 'en'}
                tc.Ctx.Lang = lang{1};
                relabel(P);
                d = P.ScuffTable.Data;
                tc.assertSize(d, [height(T), 8]);
                for k = 1:height(T)
                    tc.verifyEqual(d{k, 1}, char(T.("name_" + lang{1})(k)));
                    tc.verifyEqual(d{k, 3}, gbd.ui.fmt(round(T.contact(k)), lang{1}));
                    right = (T.contact(k) > T.limit(k)) == T.scuffed(k);
                    answer = {'design_val_scuff_wrong', 'design_val_scuff_right'};
                    tc.verifyEqual(d{k, 6}, gbd.ui.str(answer{1 + right}, lang{1}), T.id(k));
                end
                tc.verifyFalse(any(cellfun(@isempty, d), 'all'));
            end
            [~, D] = gbd.report.pages.validation(gbd.lib.readLibrary(tc.File, ...
                {'stage', 'published', 'app', 'deviation_pct', 'pass'}));
            tc.verifyEqual(height(D(strcmp({D.id}, 'validation_scuffing')).T), height(T));
        end

        function testDirectionsFollowFromTheNetwork(tc)
            % The page says which results the too hot gears make milder. The network of a design
            % must say the same when its gears are as much colder as they came out too hot: a
            % smaller clearance, backlash or interference is worse, a smaller looseness better.
            in = withSet(gbd.calc.thermal.spec(), gbd.calc.thermal.designSets(designCase('M1')));
            M = gbd.calc.thermal.readTables(in);
            N = gbd.calc.thermal.network(M, struct('flows', struct('oil', char(in.thermal_oil)), ...
                'T_ref', in.Tref_C, 'T_feed', in.Tin_C, 'T_air', in.Tair_C, 'T_engine', in.Teng_C, ...
                'flow', 1, 'f_T', 1, 'f_n', 1), struct());
            own = gbd.therm.solve(N);
            [~, W] = gbd.therm.benchmark();
            for part = {'sun', 'ring', 'planet'}
                like = strrep(part{1}, 'planet', 'sun');        % calculated like the sun
                k = startsWith(M.part, part{1}) & ismember(M.group, {'gear', 'ring'});
                tc.assertTrue(any(k), part{1});
                N.T(k) = own.T(k) - W.difference(W.part == like);
            end
            real = gbd.therm.solve(N);
            most = struct();                                    % the largest change of each result
            for e = gbd.calc.thermal.expansions(M, struct('class', char(in.brg_class), 'liner', in.liner_mm, ...
                    'liner_pm', in.liner_pm, 'held', strcmp(char(in.ring_held), 'yes'), 'room', in.room_mm))
                id = e.kind;
                if strcmp(id, 'backlash') && contains(e.name{2}, 'ring')
                    id = 'ring_backlash';
                elseif strcmp(id, 'backlash') && contains(e.name{2}, 'sun')
                    id = 'sun_backlash';
                elseif strcmp(id, 'play') && startsWith(e.name{2}, 'Planet')
                    id = 'planet_play';
                end
                v = @(r) gbd.therm.verdict(e.kind, e.at(r.T(:).', 1), e.name, e.limit).value;
                d = v(real) - v(own);
                if ~isfield(most, id) || abs(d) > abs(most.(id))
                    most.(id) = d;
                end
            end
            effects = gbd.validate.temperatures().effects;
            words = {'design_val_heat_stricter', 'design_val_heat_milder'};
            for id = {'ring_backlash', 'planet_play', 'play', 'inner_fit', 'sun_backlash', 'outer_fit'}
                k = cellfun(@(x) strcmp(x{2}, gbd.ui.str(['design_val_heat_on_' id{1}], 'en')), effects(:, 1));
                milder = most.(id{1}) < 0;
                if strcmp(id{1}, 'outer_fit')
                    milder = ~milder;
                end
                tc.verifyEqual(effects{k, 2}{2}, gbd.ui.str(words{1 + milder}, 'en'), id{1});
            end
            tc.verifyLessThan(abs(most.play), 2);               % the sizes that the page names [um]
            tc.verifyLessThan(abs(most.inner_fit), 0.3);
        end

        function testMissingDataSaysSo(tc)
            % a missing table: no rows and a sentence under the description
            fig = uifigure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            P = gbd.tools.design.ValidationPage(uipanel(fig), tc.Ctx, [tc.File '.none']);
            tc.verifyEqual(height(rows(P)), 0);
            tc.verifyEmpty(P.SummaryTable.Data);
            tc.verifyEqual(P.ExampleDropDown.ItemsData, {''});
            tc.verifySubstring(P.Intro.Text, gbd.ui.str('design_val_missing', 'tr'));
        end

        function testEveryKeyHasItsDictionaryRows(tc)
            % every run and quantity of the test table and of data/validation.csv (when
            % the checkout has it) has its dictionary row (design_valrun_, design_valq_)
            % in both languages, and every example a name: its name rows in
            % data/examples.csv or its row design_valex_ in both languages. The page
            % writes a key without a row as words, so its table alone would not show one
            % missing
            files = {tc.File};
            real = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'validation.csv');
            if isfile(real)
                files{end + 1} = real;
            end
            E = gbd.lib.examples();
            for f = files
                V = gbd.lib.readLibrary(f{1}, {});
                for lang = {'tr', 'en'}
                    L = lang{1};
                    T = gbd.ui.str(L);
                    has = @(prefix, key) isfield(T, char(prefix + key));
                    for q = unique(V.quantity)'
                        tc.verifyTrue(has("design_valq_", q), sprintf('%s: design_valq_%s (%s)', f{1}, q, L));
                    end
                    for r = unique(V.run)'
                        tc.verifyTrue(has("design_valrun_", r), sprintf('%s: design_valrun_%s (%s)', f{1}, r, L));
                    end
                    for x = unique(V.example)'
                        named = any(E.example == x & E.param == "name_" + L);
                        tc.verifyTrue(named || has("design_valex_", x), ...
                            sprintf('%s: a name of example %s (%s)', f{1}, x, L));
                    end
                end
            end
        end

        function testWindowShowsTheValidationData(tc)
            % the window's page reads data/validation.csv: one row for each of its rows,
            % its failing rows red (the dictionary rows of its keys:
            % testEveryKeyHasItsDictionaryRows)
            file = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'validation.csv');
            tc.assumeTrue(isfile(file), 'data/validation.csv is not in this checkout yet');
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            openTool(app, 'design.validation');
            P = toolPage(app, 'design.validation');
            tc.verifyEqual(P.File, file);
            V = gbd.lib.readLibrary(file, {});
            t = rows(P);
            tc.verifyEqual(height(t), height(V));
            tc.verifyEqual(redRows(P.DeviationTable), reshape(find(V.pass == "0"), 1, []));
            tc.verifyEqual(toolTitle(app, 'design.validation'), gbd.ui.str('tool_design_validation_title', 'tr'));
        end
    end
end

% ---------------------------------------------------------------- helpers

function choose(dd, value)
% value chosen in the drop-down dd, as a user does.
dd.Value = value;
dd.ValueChangedFcn(dd, []);
end

function r = redRows(t)
% The rows of the uitable t styled red, in order.
S = t.StyleConfigurations;
r = [];
for k = 1:height(S)
    if S.Target(k) == "row" && isequal(S.Style(k).FontColor, gbd.tools.Page.RED)
        r = [r, reshape(S.TargetIndex{k}, 1, [])]; %#ok<AGROW>
    end
end
r = sort(r);
end
