classdef SensitivityTest < matlab.unittest.TestCase
%SENSITIVITYTEST The sensitivity tool: its variables, its sweep (gbd.sens.run), what it
%   shows (gbd.sens.table, gbd.sens.tornado, the page) and what the project, the report and
%   the workbook keep of it.
%   The sweeps run on the design case of M4 (designCase) with a stand-in for the run that
%   gives that design again with a mass in closed form, so every row has a known value; one
%   test runs the real search. A Map notes the registries the stand-in was given.

    properties
        Base        % the design case of M4
        Seen        % containers.Map: 'n' runs made, 'params' the inputs of each
    end

    methods (TestClassSetup)
        function design(tc)
            tc.Base = designCase('M4');
        end
    end

    methods (TestMethodSetup)
        function noRunYet(tc)
            tc.Seen = containers.Map({'n', 'params'}, {0, {}});
        end
    end

    methods (Test)
        function testVariablesComeFromTheDefinitions(tc)
            V = gbd.sens.variables();
            defs = gbd.params.definitions();
            tc.verifyTrue(all(ismember([V.inputs], {defs.id})));
            tc.verifyEqual(V(1).inputs, {'P_TO_kW', 'P_MC_kW'});
            tc.verifyEqual(ismember('planet_bearing', {V.id}), ismember('planet_bearing', {defs.id}));
            for v = V
                d = defs(strcmp({defs.id}, v.id));
                tc.verifyEqual({v.kind, v.unit, v.choices}, {d.type, d.unit, d.choices}, v.id);
            end
            tc.verifyError(@() gbd.sens.run(tc.Base, {'MTOW_kg'}), 'gbd:sens:variable');
        end

        function testRowsAndOrder(tc)
            % two variables, four rows; the one with the larger mass change first; the mass,
            % its change and the value tried those of the closed form; the pair of powers
            % together; the base design's registry values otherwise unchanged
            before = tc.Base;
            R = sweep(tc, {'SH_min', 'P_TO_kW'});
            tc.verifyEqual({R.rows.id}, {'SH_min', 'SH_min', 'P_TO_kW', 'P_TO_kW'});
            tc.verifyEqual({R.rows.side}, {'minus', 'plus', 'minus', 'plus'});
            tc.verifyEqual([R.rows(1:2).value], [1.08 1.32], 'AbsTol', 1e-12);
            p = tc.Base.params;
            tc.verifyEqual(R.rows(4).value, 1.1 * [p.P_TO_kW, p.P_MC_kW], 'RelTol', 1e-12);
            tc.verifyEqual([R.rows.dMass_pct], [-19 21 -10 10], 'AbsTol', 1e-9);
            tc.verifyEqual(R.rows(2).mass, 1.21 * R.base.mass, 'RelTol', 1e-12);
            tc.verifyEqual(R.order, {'SH_min', 'P_TO_kW'});
            R2 = sweep(tc, {'P_TO_kW', 'SH_min'});
            tc.verifyEqual(R2.order, {'SH_min', 'P_TO_kW'});
            tc.verifyEqual({R.rows.status}, repmat({'ok'}, 1, 4));
            tc.verifyEqual({R.rows.changed}, repmat({'size'}, 1, 4));
            % one input at a time: only the varied inputs and those derived from them move
            q = tc.Seen('params');
            tc.verifyEqual(q{1}.P_TO_kW, p.P_TO_kW);
            tc.verifyEqual(q{3}.SH_min, p.SH_min);
            tc.verifyEqual(q{3}.T_TO_Nm, 0.9 * p.T_TO_Nm, 'RelTol', 1e-12);     % derived: follows
            tc.verifyTrue(isequaln(tc.Base, before));
        end

        function testTheUsersRegistryIsNotChanged(tc)
            % a registry as the source is run once for the base and stays as it was
            reg = gbd.params.Registry();
            p = tc.Base.params;
            for d = gbd.params.definitions()
                if ~strcmp(d.kind, 'derived')
                    reg.set(d.id, p.(d.id), 'betik');
                end
            end
            [n, values] = deal(reg.revision(), reg.toStruct());
            R = gbd.sens.run(reg, {'SF_min'}, struct('RunFcn', @(r) fake(tc, r)));
            tc.verifyTrue(R.ok);
            tc.verifyEqual(tc.Seen('n'), 3);
            tc.verifyEqual(reg.revision(), n);
            tc.verifyTrue(isequaln(reg.toStruct(), values));
        end

        function testArchitectureStaysForced(tc)
            % the design of an automatic run: each variant is forced to its architecture
            auto = tc.Base;
            auto.params.architecture = 'auto';
            R = gbd.sens.run(auto, {'SH_min', 'gear_steel'}, struct('RunFcn', @(r) fake(tc, r)));
            tc.verifyEqual(cellfun(@(p) p.architecture, tc.Seen('params'), 'UniformOutput', false), ...
                {'M4', 'M4', 'M4'});
            tc.verifyTrue(gbd.sens.isCurrent(R, auto));
            tc.verifyFalse(gbd.sens.isCurrent(R, tc.Base));             % other inputs
            % a choice: one row with the other value
            r = R.rows(3);
            tc.verifyEqual({r.side, r.value}, {'other', 'carb_1300'});
        end

        function testCancelKeepsTheFinishedRows(tc)
            opt = struct('RunFcn', @(r) fake(tc, r), 'Progress', @(k, varargin) k == 3);
            R = gbd.sens.run(tc.Base, {'SH_min', 'P_TO_kW'}, opt);
            tc.verifyTrue(R.cancelled);
            tc.verifyEqual(tc.Seen('n'), 2);
            tc.verifyEqual({R.rows.status}, {'ok', 'ok', 'cancelled', 'cancelled'});
            tc.verifyEqual([R.rows(1:2).dMass_pct], [-19 21], 'AbsTol', 1e-9);
            tc.verifyTrue(all(isnan([R.rows(3:4).mass])));
            tc.verifyNotEmpty(R.rows(3).reason_tr);
            tc.verifyEqual(R.order, {'SH_min', 'P_TO_kW'});
            % the table: a dash, never 0 kg; the note says the sweep was stopped
            T = gbd.sens.table(R, 'tr');
            tc.verifyEqual(T.cells(4, 3:4), {'–', '–'});
            tc.verifyTrue(any(strcmp(T.notes, gbd.ui.str('sensitivity_state_cancelled', 'tr'))));
        end

        function testVariantWithoutADesignSaysWhy(tc)
            R = sweep(tc, {'L10_req_h', 'SF_min'});             % the stand-in refuses a longer life
            r = R.rows(2);
            tc.verifyEqual(r.status, 'no_design');
            tc.verifyTrue(isnan(r.mass) && isnan(r.dMass_pct) && isnan(r.eta));
            tc.verifyEqual({r.reason_tr, r.reason_en}, {'ömür tutmadı: L_10,mis', 'the life was not met: L_10,mis'});
            tc.verifyEqual(R.rows(1).status, 'ok');
            for lang = {'tr', 'en'}
                T = gbd.sens.table(R, lang{1});
                k = find(contains(T.cells(:, end), r.(['reason_' lang{1}])));
                tc.assertNumElements(k, 1);
                tc.verifyEqual(T.cells(k, 3:5), {'–', '–', '–'});
                % the drawing: a word and no bar
                ax = axesOf(tc);
                gbd.sens.tornado(ax, R, lang{1});
                tc.verifyEmpty(findobj(ax, 'Type', 'bar', 'Tag', 'L10_req_h.plus'));
                h = findobj(ax, 'Type', 'text', 'Tag', 'L10_req_h.plus');
                tc.verifySubstring(h.String, gbd.ui.str('sensitivity_word_no_design', lang{1}));
            end
        end

        function testConflictingVariantIsNotRun(tc)
            % the study's speed of 1500 rpm raised by 15 % passes the tip Mach limit
            R = gbd.sens.run(tc.Base, {'n_prop_rpm'}, struct('delta', 0.15, 'RunFcn', @(r) fake(tc, r)));
            r = R.rows(2);
            tc.verifyEqual(r.status, 'conflict');
            tc.verifyEqual(tc.Seen('n'), 1);
            tc.verifySubstring(r.reason_tr, 'Pervane devri = 1.725 rpm');
            tc.verifySubstring(r.reason_en, 'tip Mach');
            tc.verifyTrue(isnan(r.mass));
            T = gbd.sens.table(R, 'tr');
            tc.verifyTrue(any(startsWith(T.cells(:, end), 'Girdiler çelişiyor')));
        end

        function testTheSameDesignSaysSo(tc)
            % thrust: the stand-in gives the base design again, a zero bar with its label;
            % the steel: another tooth set, named by its teeth
            R = sweep(tc, {'thrust_N', 'gear_steel'});
            tc.verifyEqual({R.rows.changed}, {'same', 'same', 'teeth'});
            tc.verifyEqual([R.rows(1:2).dMass_pct], [0 0]);
            tc.verifyEqual(R.order, {'gear_steel', 'thrust_N'});
            T = gbd.sens.table(R, 'en');
            tc.verifyEqual(T.cells{3, end}, gbd.ui.str('sensitivity_out_same', 'en'));
            tc.verifySubstring(T.cells{2, end}, R.rows(3).teeth);
            tc.verifyNotEqual(R.rows(3).ratios, R.base.ratios);
            ax = axesOf(tc);
            gbd.sens.tornado(ax, R, 'en');
            tc.verifyEmpty(findobj(ax, 'Type', 'bar', 'Tag', 'thrust_N.plus'));
            tc.verifyNumElements(findobj(ax, 'Type', 'text', 'Tag', 'thrust_N.plus'), 1);
            tc.verifySubstring(findobj(ax, 'Type', 'text', 'Tag', 'thrust_N.plus').String, 'same design');
            % nothing but zero bars draws too
            gbd.sens.tornado(ax, sweep(tc, {'thrust_N'}), 'tr');
        end

        function testTornadoOrderAndLabels(tc)
            R = sweep(tc, {'P_TO_kW', 'SH_min'});
            ax = axesOf(tc);
            name = gbd.sens.tornado(ax, R, 'tr');
            tc.verifySubstring(name, 'M4');
            tc.verifyEqual(char(ax.YDir), 'reverse');                   % the first band at the top
            tc.verifyEqual(char(ax.YTickLabel{1}), gbd.ui.str('sensitivity_var_SH_min', 'tr'));
            h = findobj(ax, 'Type', 'text', 'Tag', 'SH_min.plus');
            tc.verifyEqual(h.String, '1,32: +%21,0');
            b = findobj(ax, 'Type', 'bar', 'Tag', 'SH_min.minus');
            tc.verifyEqual(b.YData, -19, 'AbsTol', 1e-9);
            gbd.sens.tornado(ax, R, 'en');
            h = findobj(ax, 'Type', 'text', 'Tag', 'SH_min.minus');
            tc.verifyEqual(h.String, '1.08: −19.0 %');
        end

        function testExampleShowsDeviation(tc)
            % a design whose inputs came from an example with published stage ratios: each
            % row has the deviation of its stage ratios, and the notes say what it is not
            res = designCase('M2');
            R = gbd.sens.run(res, {'SH_min'}, struct('RunFcn', @(r) again(res, r)));
            tc.verifyEmpty(R.example);
            tc.verifyFalse(any(strcmp(gbd.sens.table(R, 'tr').heads, gbd.ui.str('sensitivity_col_deviation', 'tr'))));
            res.sources.engine_id = 'örnek: pt6a_1971 (SAE 710433)';
            R = gbd.sens.run(res, {'SH_min'}, struct('RunFcn', @(r) again(res, r)));
            tc.verifyEqual(R.example, 'pt6a_1971');
            G = gbd.lib.gearboxes();
            G = G(G.example == "pt6a_1971" & G.quantity == "ratio", :);
            want = 100 * (R.base.ratios ./ G.value' - 1);
            tc.verifyEqual(R.base.deviation, want, 'AbsTol', 1e-9);
            tc.verifyEqual(R.rows(2).deviation, want, 'AbsTol', 1e-9);
            T = gbd.sens.table(R, 'tr');
            tc.verifyTrue(any(strcmp(T.heads, gbd.ui.str('sensitivity_col_deviation', 'tr'))));
            tc.verifySubstring(T.notes{end}, 'doğrulama değildir');
            % an example of another architecture, or without stage ratios, shows none
            for id = {'t56_a1', 'ct7_9', 'study_t700'}
                res.sources.engine_id = ['örnek: ' id{1} ' (x)'];
                R = gbd.sens.run(res, {'SH_min'}, struct('RunFcn', @(r) again(res, r)));
                tc.verifyEmpty(R.example, id{1});
            end
        end

        function testRealRunOnce(tc)
            % the search itself: a higher pitting safety never gives a lighter gearbox
            R = gbd.sens.run(tc.Base, {'SH_min'}, struct('Progress', @(k, varargin) false));
            tc.verifyEqual({R.rows.status}, {'ok', 'ok'});
            tc.verifyGreaterThanOrEqual(R.rows(2).mass, R.base.mass);
            tc.verifyLessThanOrEqual(R.rows(1).mass, R.base.mass);
            tc.verifyGreaterThan(R.seconds, 0);
            tc.verifyTrue(R.base.eta > 0.9 && R.base.eta < 1);
        end

        function testPlanetBearingIsAVariable(tc)
            defs = gbd.params.definitions();
            tc.assumeTrue(any(strcmp({defs.id}, 'planet_bearing')), 'the definitions have no planet_bearing yet');
            R = sweep(tc, {'planet_bearing'});
            tc.verifyEqual({R.rows.side, R.rows.value}, {'other', 'plain'});
            q = tc.Seen('params');
            tc.verifyEqual(q{1}.planet_bearing, 'plain');
        end

        function testPageRunsAndMarksAnOutdatedResult(tc)
            [P, ctx] = page(tc);
            tc.verifyEqual(char(P.RunButton.Enable), 'off');
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('sensitivity_state_none', 'tr'));
            ctx.Result = tc.Base;
            designChanged(P);
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
            tc.verifyEqual(P.WayList.Value, 'search');              % the quick estimate is a choice
            tc.verifySubstring(P.StateLabel.Text, afterNumber('sensitivity_state_no_time'));
            choose(P, {'SH_min', 'gear_steel'}, 10, 'teeth');       % nothing measured yet
            tc.verifySubstring(P.StateLabel.Text, afterNumber('sensitivity_state_teeth'));
            choose(P, {'SH_min', 'gear_steel'}, 10, 'search');
            ctx.Seconds = 60;
            designChanged(P);
            verifySays(tc, P.StateLabel.Text, {3, 'dakika'});
            P.RunFcn = @(r) fake(tc, r);
            press(P.RunButton);
            tc.verifyEmpty(ctx.Errors);
            tc.verifySize(P.Table.Data, [4 9]);
            % the reason of a run without a design stands whole under the drawing
            choose(P, {'SH_min', 'L10_req_h'});
            press(P.RunButton);
            tc.verifyTrue(any(contains(P.Notes.Text, 'ömür tutmadı: L10,mis')));
            choose(P, {'SH_min', 'gear_steel'}, 10);
            tc.verifyEqual(char(P.Table.Visible), 'on');
            tc.verifyEmpty(P.ResultLabel.Text);
            R = toolResult(ctx, 'design.sensitivity');
            tc.verifyTrue(gbd.sens.isCurrent(R, tc.Base));
            for lang = {'en', 'tr'}
                ctx.Lang = lang{1};
                relabel(P);
                shownTexts = strjoin([reshape(P.Table.Data, 1, []), P.Table.ColumnName', P.Notes.Text', ...
                    {P.StateLabel.Text}], newline);
                tc.verifyEmpty(notationLeaks(shownTexts), lang{1});
            end
            % the inputs changed: outdated and no run; another design: outdated, may run
            ctx.Stale = true;
            designChanged(P);
            tc.verifyEqual(P.ResultLabel.Text, gbd.ui.str('sensitivity_state_outdated', 'tr'));
            tc.verifyEqual(char(P.RunButton.Enable), 'off');
            ctx.Stale = false;
            ctx.Result.params.SF_min = 1.6;
            designChanged(P);
            tc.verifyEqual(P.ResultLabel.Text, gbd.ui.str('sensitivity_state_outdated', 'tr'));
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
        end

        function testKeptTeethOrANewSearch(tc)
            % With the way 'teeth' a variant has the teeth of the base; where these have no answer it is
            % searched. The table, the report and the files say which it was, in each row.
            T_ = @(base) @(r) unlessLonger(tc, base, r);
            R = gbd.sens.run(tc.Base, {'SH_min', 'thrust_N', 'L10_req_h'}, ...
                struct('way', 'teeth', 'TeethFcn', T_, 'RunFcn', @(r) fake(tc, r)));
            tc.verifyEqual({R.rows.way}, {'teeth', 'teeth', 'teeth', 'teeth', 'teeth', 'search'});
            tc.verifyEqual({R.rows.status}, {'ok', 'ok', 'ok', 'ok', 'ok', 'no_design'});
            tc.verifyEqual(R.way, 'teeth');
            S = sweep(tc, {'SH_min'});                              % the function searches by default
            tc.verifyEqual([{S.way}, {S.rows.way}], {'search', 'search', 'search'});
            tc.verifyError(@() gbd.sens.run(tc.Base, {'SH_min'}, struct('way', 'other')), ...
                'MATLAB:gbd:sens:run:unrecognizedStringChoice');
            for lang = {'tr', 'en'}
                s = @(id) gbd.ui.str(['sensitivity_' id], lang{1});
                T = gbd.sens.table(R, lang{1});
                at = strcmp(T.keys, 'way');
                tc.verifyEqual(T.heads(at), {s('col_way')});
                tc.verifyEqual(T.cells{1, at}, '–');
                tc.verifyEqual(sum(strcmp(T.cells(:, at), s('way_did_teeth'))), 5);
                tc.verifyEqual(sum(strcmp(T.cells(:, at), s('way_did_search'))), 1);
                tc.verifyTrue(any(strcmp(T.notes, s('read_teeth'))));
                tc.verifyFalse(any(strcmp(gbd.sens.table(S, lang{1}).notes, s('read_teeth'))));
            end
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            html = readUtf8(gbd.report.writeHtml(tc.Base, folder, 'en', R));
            tc.verifySubstring(html, ['<td>' gbd.ui.str('sensitivity_way_did_teeth', 'en') '</td>']);
            file = gbd.report.writeWorkbook(fullfile(folder, 'b.xlsx'), tc.Base, [], 'tr', R);
            C = readcell(file, 'Sheet', 'Duyarlılık');
            tc.verifyTrue(any(strcmp(C(cellfun(@ischar, C)), gbd.ui.str('sensitivity_way_did_search', 'tr'))));
            B = gbd.report.pages.sensitivity(R);
            B = B.sections(strcmp({B.sections.id}, 'method')).blocks;
            tc.verifyTrue(contains(jsonencode(B), jsonencode(gbd.ui.str('pagedoc_sens_method_teeth', 'en'))));
            % the page takes the way of its list
            [P, ctx] = page(tc);
            ctx.Result = tc.Base;
            [P.TeethFcn, P.RunFcn] = deal(T_, @(r) fake(tc, r));
            choose(P, {'L10_req_h'}, 10, 'teeth');
            press(P.RunButton);
            tc.verifyEmpty(ctx.Errors);
            R = toolResult(ctx, 'design.sensitivity');
            tc.verifyEqual({R.rows.way}, {'teeth', 'search'});
            choose(P, {'L10_req_h'}, 10, 'search');
            press(P.RunButton);
            R = toolResult(ctx, 'design.sensitivity');
            tc.verifyEqual({R.rows.way}, {'search', 'search'});
        end

        function testPageStopsAndSurvivesAnError(tc)
            [P, ctx] = page(tc);
            ctx.Result = tc.Base;
            choose(P, {'SH_min', 'SF_min'});
            P.RunFcn = @(r) fake(tc, r);
            P.StopFcn = @() tc.Seen('n') >= 1;                  % as the cancel button does
            sweep(P);
            R = toolResult(ctx, 'design.sensitivity');
            tc.verifyEqual({R.rows.status}, {'ok', 'cancelled', 'cancelled', 'cancelled'});
            P.StopFcn = @() false;
            P.RunFcn = @broken;
            sweep(P);
            tc.verifyEqual(ctx.Errors{1}.identifier, 'test:run');
            tc.verifyEqual(char(P.RunButton.Enable), 'on');
            tc.verifyTrue(isequaln(toolResult(ctx, 'design.sensitivity'), R));     % the last result stays
        end

        function testVisibleWindowShowsItsProgress(tc)
            % in a visible window a dialog that can be cancelled names each run and is gone
            % after the sweep
            tc.assumeTrue(logical(feature('ShowFigureWindows')), 'MATLAB cannot show windows here.');
            [P, ctx] = page(tc);
            fig = ancestor(P.Root, 'figure');
            fig.Visible = 'on';
            ctx.Result = tc.Base;
            choose(P, {'SH_min'});
            seen = containers.Map({'text', 'cancelable'}, {{}, {}});
            P.RunFcn = @(r) noteDialog(P, seen, fake(tc, r));
            sweep(P);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(seen('cancelable'), {'on', 'on'});
            tc.verifySubstring(seen('text'), 'Hesap 2/2: ');
            tc.verifyEmpty(P.Dialog);
            tc.verifyEqual(char(P.Table.Visible), 'on');
        end

        function testAtMostSixVariables(tc)
            [P, ctx] = page(tc);
            ctx.Result = tc.Base;
            ids = {P.Boxes.Tag};
            choose(P, ids(1:6));
            enabled = strcmp(arrayfun(@(b) char(b.Enable), P.Boxes, 'UniformOutput', false), 'on');
            tc.verifyEqual(find(enabled), 1:6);
            choose(P, {});
            tc.verifyEqual(P.StateLabel.Text, gbd.ui.str('sensitivity_state_pick', 'tr'));
            % a project with more, unknown or unusable inputs
            setInputs(P, struct('vars', strjoin([{'nothing'}, ids], ','), 'delta_pct', 400));
            tc.verifyEqual(find([P.Boxes.Value]), 1:6);
            tc.verifyEqual(P.DeltaField.Value, 10);
            tc.verifyEqual(P.WayList.Value, 'search');              % a project of an earlier version
            setInputs(P, struct('vars', [], 'delta_pct', 5));
            tc.verifyFalse(any([P.Boxes.Value]));
            tc.verifyEqual(P.DeltaField.Value, 5);
            setInputs(P, []);
            tc.verifyEqual(sort({P.Boxes(logical([P.Boxes.Value])).Tag}), sort(P.DEFAULTS));
        end

        function testProjectKeepsTheChoice(tc)
            % the chosen inputs and the percentage come back from the project file; the
            % result of the sweep is not in it
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            file = fullfile(folder, 'p.rgbproj.json');
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            tc.verifyTrue(isnan(designSeconds(app)));
            openTool(app, 'design.sensitivity');
            tc.verifyFalse(projectChanged(app));                % opening the tool is no work
            choose(toolPage(app, 'design.sensitivity'), {'SH_min', 'thrust_N'}, 7, 'teeth');
            tc.verifyTrue(projectChanged(app));
            setToolResult(app, 'design.sensitivity', sweep(tc, {'SH_min', 'thrust_N'}));
            saveProject(app, file);
            J = fileread(file);
            tc.verifySubstring(J, '"design.sensitivity"');
            tc.verifyFalse(contains(J, 'dMass_pct'));
            for built = [true false]                            % the page built before, or after
                other = GearboxDesigner('Visible', 'off');
                tc.addTeardown(@delete, other);
                if built
                    openTool(other, 'design.sensitivity');
                    openTool(other, 'design.engine');
                end
                openProject(other, file);
                P = toolPage(other, 'design.sensitivity');
                tc.verifyEqual({P.Boxes(logical([P.Boxes.Value])).Tag}, {'SH_min', 'thrust_N'});
                tc.verifyEqual(P.DeltaField.Value, 7);
                tc.verifyEqual(P.WayList.Value, 'teeth');
                tc.verifyEqual(char(P.Table.Visible), 'off');
            end
        end

        function testReportAndWorkbookTakeACurrentResult(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            R = sweep(tc, {'SH_min', 'L10_req_h'});
            html = readUtf8(gbd.report.writeHtml(tc.Base, folder, 'en', R));
            tc.verifySubstring(html, '<section class="card" id="sensitivity">');
            tc.verifySubstring(html, sprintf('%.2f', R.rows(2).mass));
            tc.verifySubstring(html, 'L<sub>10,mis</sub>');
            file = gbd.report.writeWorkbook(fullfile(folder, 'b.xlsx'), tc.Base, [], 'tr', R);
            names = cellstr(sheetnames(file));
            tc.verifyEqual(names{end}, 'Duyarlılık');
            C = readcell(file, 'Sheet', 'Duyarlılık');
            tc.verifyEqual(C{3, 3}, R.base.mass, 'AbsTol', 1e-9);
            % a result of another design is left out
            other = tc.Base;
            other.params.SF_min = 1.6;
            html = readUtf8(gbd.report.writeHtml(other, folder, 'en', R));
            tc.verifyFalse(contains(html, 'id="sensitivity"'));
            file = gbd.report.writeWorkbook(fullfile(folder, 'c.xlsx'), other, [], 'tr', R);
            tc.verifyFalse(any(strcmp(sheetnames(file), 'Duyarlılık')));
        end
    end

    methods (Access = private)
        function testChosenDesignKeepsItsGears(tc)
            % a design chosen with the next module: every variant is that design again, sized
            % for the changed input, and none is a search
            ch = gbd.arch.choice(tc.Base, tc.Base.R.best, 'margin');
            list = tc.Base.R.in.modules;
            for j = 1:numel(ch.stage)
                ch.stage(j).mn = list(find(list > ch.stage(j).mn, 1));
            end
            own = gbd.run(tc.Base.params, 'Choice', ch);
            tc.assertTrue(own.ok, own.message_en);
            seen = containers.Map({'res'}, {{}});
            R = gbd.sens.run(own, {'SH_min', 'P_TO_kW'}, struct('RunFcn', @(varargin) kept(seen, varargin{:})));
            tc.verifyTrue(R.held);
            tc.verifyEqual(R.base.mass, gbd.arch.massOf(own.R.best));
            tc.verifyEqual(gbd.sens.table(R, 'tr').notes{1}, gbd.ui.str('sensitivity_read_held', 'tr'));
            tc.verifyEqual(unique({R.rows.way}), {'gears'});
            tc.verifyFalse(any(strcmp(gbd.sens.table(R, 'tr').keys, 'way')));
            all_ = seen('res');
            tc.verifyNumElements(all_, 4);
            ok = all_(cellfun(@(r) r.ok, all_));
            tc.assertGreaterThanOrEqual(numel(ok), 2);
            for r = ok
                tc.verifyEqual(r{1}.R.best.t, own.R.best.t);
                tc.verifyEqual([r{1}.R.in.stage.mn], [ch.stage.mn]);
                tc.verifyEqual([r{1}.R.in.stage.psi], [ch.stage.psi]);
            end
            tc.verifyEqual(sort({R.rows.status}), sort(cellfun(@(r) stateOf(r), all_, 'UniformOutput', false)));
            P = R.rows(strcmp({R.rows.id}, 'P_TO_kW'));             % the shafts follow the power
            P = P(strcmp({P.status}, 'ok'));
            tc.verifyTrue(any(abs([P.mass] - R.base.mass) > 0.01));
            tc.verifyFalse(gbd.sens.run(tc.Base, {}).held);         % an ordinary run is searched
            % the page says so beside the button
            [P, ctx] = page(tc);
            ctx.Result = own;
            designChanged(P);
            choose(P, {'SH_min'}, 10);
            tc.verifyEqual(P.StateLabel.Text, sprintf(gbd.ui.str('sensitivity_state_held', 'tr'), 2));
            tc.verifyEqual(char(P.WayList.Enable), 'off');
        end

        function R = sweep(tc, ids)
            R = gbd.sens.run(tc.Base, ids, struct('RunFcn', @(r) fake(tc, r)));
        end

        function res = fake(tc, reg)
            % The base design with the mass m_0 (S_H/1.2)² P/P_0; another tooth set, 5 %
            % heavier, for the second steel; no design for a longer bearing life.
            p = reg.toStruct();
            tc.Seen('n') = tc.Seen('n') + 1;
            tc.Seen('params') = [tc.Seen('params'), {p}];
            res = again(tc.Base, reg);
            b = tc.Base.params;
            if p.L10_req_h > b.L10_req_h
                res.ok = false;
                [res.message, res.message_en] = deal('ömür tutmadı: L_10,mis', 'the life was not met: L_10,mis');
                return
            end
            m = gbd.arch.massOf(res.R.best) * (p.SH_min / b.SH_min)^2 * p.P_TO_kW / b.P_TO_kW;
            if ~strcmp(p.gear_steel, b.gear_steel)
                m = 1.05 * m;
                t = res.R.best.t;
                [t.zs, t.zp, t.zr] = deal(t.zs + 3, t.zp + 3, t.zr + 9);
                res.R.best.t = t;
            end
            [res.R.best.mass.total, res.R.best.mass.drawn] = deal(m);
        end

        function res = unlessLonger(tc, base, reg)
            % The stand-in as designs with the teeth of base: none for a longer bearing life.
            tc.verifyTrue(isequaln(base, tc.Base));
            res = [];
            if reg.value('L10_req_h') <= base.params.L10_req_h
                res = fake(tc, reg);
            end
        end

        function [P, ctx] = page(tc)
            fig = uifigure('Visible', 'off', 'Position', [50 50 1200 900]);
            tc.addTeardown(@delete, fig);
            ctx = StubContext();
            P = gbd.tools.design.SensitivityPage(uipanel(fig, 'Position', [1 1 1200 900]), ctx);
            P.TeethFcn = @(~) @(~) [];                              % the teeth of the base never suit
        end

        function ax = axesOf(tc)
            fig = figure('Visible', 'off');
            tc.addTeardown(@delete, fig);
            ax = axes(fig);
        end
    end
end

function res = again(res, reg)
% The result res for the inputs of reg.
res.params = reg.toStruct();
end

function res = kept(seen, varargin)
% The result of gbd.run, noted in seen.
res = gbd.run(varargin{:});
seen('res') = [seen('res'), {res}]; %#ok<NASGU> a handle: the caller reads it
end

function s = afterNumber(id)
% The Turkish text id behind its number.
s = extractAfter(gbd.ui.str(id, 'tr'), '%d');
end

function s = stateOf(res)
s = 'no_design';
if res.ok
    s = 'ok';
end
end

function res = broken(~) %#ok<STOUT>
error('test:run', 'broken run');
end

function res = noteDialog(P, seen, res)
% The state of the progress dialog during a run.
seen('text') = P.Dialog.Message;
seen('cancelable') = [seen('cancelable'), {char(P.Dialog.Cancelable)}]; %#ok<NASGU> a handle
end

function press(b)
b.ButtonPushedFcn(b, []);
end

function s = readUtf8(file)
fid = fopen(file, 'r', 'n', 'UTF-8');
s = fread(fid, '*char')';
fclose(fid);
end
