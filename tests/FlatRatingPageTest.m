classdef FlatRatingPageTest < matlab.unittest.TestCase
%FLATRATINGPAGETEST The flat rating on the engine's page: the banner that says when the
%   engine needs a flat rating for the aircraft, "Önerileni uygula", the links to the
%   inputs when the engine falls short, the panel "Flat rating nedir?" (its table of real
%   engines and the typical range from it, the calculation for this engine), the texts
%   without raw ids, and the rating in the trace, the report, the script and the history.
%   Each page is built in a hidden figure with an EngineStubContext on the study's
%   registry with the CT7-9B engine of the library (P_TO 1305 kW, corner 34 °C: EASA
%   TCDS IM.E.010 PDF p. 13 and 24; data/engines.csv); one test drives the window
%   itself (GearboxDesigner) from the banner to the outputs of a run.

    properties (Constant)
        P_ct7 = 1305      % CT7-9B normal take-off power [kW], EASA TCDS IM.E.010 PDF p. 13
        Tc_ct7 = 34       % its corner temperature [°C] (data/engines.csv)
        P_req = 895       % the power the aircraft needs, the visual check of the plan [kW]
        dT = 20           % its hottest day, ISA+20 °C (the visual check of the plan)
    end

    methods (Test)
        function testBannerRecommended(tc)
            [P, ctx] = ct7Page(tc, tc.P_req, tc.dT);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            tc.assertEqual(R.status, 'recommended');
            tc.verifyEqual(char(P.FlatBanner.Visible), 'on');
            tc.verifyEqual(P.FlatBanner.Parent.RowHeight{1}, 'fit');
            txt = bannerText(P);
            tc.verifySubstring(txt, '%');
            tc.verifySubstring(txt, 'önerilen');
            tc.verifySubstring(txt, ['%' gbd.ui.fmt(R.pct_rec, 'tr', 'Significant', 3)]);
            tc.verifySubstring(txt, ['%' gbd.ui.fmt(R.pct_min, 'tr', 'Significant', 3)]);
            tc.verifySubstring(txt, '895 kW');                              % the flat-rated power
            rec = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, R.pct_rec);
            tc.verifySubstring(txt, sprintf('ISA+%s °C', gbd.ui.fmt(rec.T_corner_new_dT, 'tr', 'Significant', 3)));
            tc.verifyEqual(char(P.FlatApplyButton.Visible), 'on');
            tc.verifyEqual(char(P.FlatApplyButton.Enable), 'on');
            % in English
            ctx.Lang = 'en';
            relabel(P);
            refresh(ctx);
            tc.verifySubstring(bannerText(P), 'recommended');
            tc.verifySubstring(bannerText(P), [gbd.ui.fmt(R.pct_rec, 'en', 'Significant', 3) ' %']);
        end

        function testBannerHiddenWithoutRequest(tc)
            P = ct7Page(tc, NaN, tc.dT);
            tc.verifyEqual(char(P.FlatBanner.Visible), 'off');
            tc.verifyEqual(P.FlatBanner.Parent.RowHeight{1}, 0);
            % no banner either when no rating is needed: 1300 of 1305 kW is 0.4 %, below
            % the threshold of data/flat_rating_lapse.csv, on an ISA+10 °C day below the corner
            [P, ctx] = ct7Page(tc, 1300, 10);
            tc.assertEqual(gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 1300, 10, 0, NaN).status, 'not_needed');
            tc.verifyEqual(char(P.FlatBanner.Visible), 'off');
            % and back once the request needs one
            ctx.Reg.set('P_req_kW', tc.P_req);
            refresh(ctx);
            tc.verifyEqual(char(P.FlatBanner.Visible), 'on');
        end

        function testApplyWritesPct(tc)
            [P, ctx] = ct7Page(tc, tc.P_req, tc.dT);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            press(P.FlatApplyButton);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(ctx.Entered, {{'flat_pct', R.pct_rec}});
            tc.verifyEqual(ctx.Reg.value('flat_pct'), R.pct_rec);
            tc.verifyEqual(ctx.Reg.source('flat_pct'), 'öneri');
            tc.verifyEqual(ctx.Reg.value('P_rated_kW'), tc.P_req, 'RelTol', 1e-12);
            tc.verifyEmpty(ctx.Reg.conflicts());
            % the field shows it, its source in the tooltip; the button has done its work
            tc.verifyEqual(P.Fields.flat_pct.Value, gbd.ui.fmt(R.pct_rec, 'tr', 'Significant', 10));
            tc.verifySubstring(strjoin(P.Fields.flat_pct.Tooltip, ' '), 'öneri');
            tc.verifyEqual(char(P.FlatApplyButton.Enable), 'off');
            tc.verifySubstring(bannerText(P), 'Seçilen oran');
            % a rating of the user's own replaces it, and the button offers the recommended again
            enterInput(ctx, 'flat_pct', '10');
            tc.verifyEqual(ctx.Reg.value('flat_pct'), 10);
            tc.verifyEqual(ctx.Reg.source('flat_pct'), 'kullanıcı');
            tc.verifyEqual(char(P.FlatApplyButton.Enable), 'on');
            tc.verifySubstring(bannerText(P), '%10');
        end

        function testInsufficientLinks(tc)
            % ISA+40 °C: the CT7 gives 1305 (1 − 0.011839·21) = 980.6 kW, short of 1000 kW
            [P, ctx] = ct7Page(tc, 1000, 40);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 1000, 40, 0, NaN);
            tc.assertEqual(R.status, 'insufficient');
            tc.verifyEqual(char(P.FlatBanner.Visible), 'on');
            tc.verifyEqual(char(P.FlatApplyButton.Visible), 'off');
            txt = bannerText(P);
            tc.verifySubstring(txt, gbd.ui.fmt(R.P_avail_hot, 'tr'));
            tc.verifySubstring(txt, 'yetmez');
            html = P.FlatBannerText.HTMLSource;
            for id = {'P_req_kW', 'dT_hot_C', 'engine_id'}
                tc.verifySubstring(html, sprintf('<a data-id="%s">', id{1}));
            end
            tc.verifyFalse(contains(html, 'data-id="h_TO_m"'));            % at sea level
            % a click on a link shows the field of its input
            view = P.FlatBannerText;
            view.HTMLEventReceivedFcn(view, struct('HTMLEventName', 'input', 'HTMLEventData', 'P_req_kW'));
            tc.verifyEqual(ctx.GoneTo, 'P_req_kW');
            tc.verifyEqual(P.Highlighted, 'P_req_kW');
            flatLink(P, 'dT_hot_C');
            tc.verifyEqual(P.Highlighted, 'dT_hot_C');
            tc.verifyEmpty(ctx.Errors);
            % an airfield above sea level is named and can be changed too
            ctx.Reg.set('h_TO_m', 500);
            refresh(ctx);
            tc.verifySubstring(P.FlatBannerText.HTMLSource, '<a data-id="h_TO_m">');
            tc.verifySubstring(bannerText(P), '500 m pist irtifasında');
        end

        function testPanelTableFromCsv(tc)
            P = ct7Page(tc, tc.P_req, tc.dT);
            tc.verifyEqual(char(P.FlatPanel.Root.Visible), 'off');           % closed at the start
            press(P.FlatWhatButtons(1));
            tc.verifyEqual(char(P.FlatPanel.Root.Visible), 'on');
            E = gbd.lib.readLibrary(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', ...
                'flat_rating_examples.csv'), {'P_TO_kW', 'T_corner_C', 'derating_pct'});
            FP = P.FlatPanel;
            tc.verifyEqual(size(FP.Table.Data, 1), height(E));
            tc.verifyEqual(FP.Table.Data(:, 1), cellstr(E.engine));
            tc.verifyEqual(FP.Table.Data(:, 5), cellstr(E.source));
            % the typical range comes from the file: the derated engines and every corner
            derated = E.derating_pct(E.derating_pct > 0);
            f = @(x) gbd.ui.fmt(x, 'tr');
            tc.verifySubstring(FP.Typical.Text, sprintf('%%%s–%%%s', f(min(derated)), f(max(derated))));
            tc.verifySubstring(FP.Typical.Text, sprintf('%s–%s °C', f(min(E.T_corner_C)), f(max(E.T_corner_C))));
            % a selected row shows its whole source
            FP.Table.CellSelectionCallback(FP.Table, struct('Indices', [3 2]));
            tc.verifySubstring(FP.SourceLabel.Text, E.source(3));
            % the calculation for this engine
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            lines = strjoin(FP.Summary.Text, newline);
            tc.verifySubstring(lines, gbd.ui.str('flat_status_recommended', 'tr'));
            tc.verifySubstring(lines, ['%' gbd.ui.fmt(R.pct_max, 'tr', 'Significant', 3)]);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_chosen', 'tr') ': seçilmedi']);
            % the plot: the line of the engine, its rating, the corner and the power needed
            tc.verifyEqual(numel(findobj(FP.Axes, 'Type', 'line')), 5);
            tc.verifyEqual(numel(FP.Axes.Legend.String), 5);
            % the second button closes it again
            press(P.FlatWhatButtons(2));
            tc.verifyEqual(char(P.FlatPanel.Root.Visible), 'off');
        end

        function testNoRawUnderscore(tc)
            % neither the banner nor the panel shows an underscore, an id or Inf, in every
            % state of the banner and in both languages
            cases = {tc.P_req, tc.dT, NaN; 1000, 40, NaN; tc.P_req, tc.dT, 50; tc.P_req, tc.dT, 31};
            for j = 1:size(cases, 1)
                [P, ctx] = ct7Page(tc, cases{j, 1}, cases{j, 2});
                ctx.Reg.set('flat_pct', cases{j, 3});
                refresh(ctx);
                showFlatPanel(P, true);
                for lang = {'tr', 'en'}
                    ctx.Lang = lang{1};
                    relabel(P);
                    refresh(ctx);
                    FP = P.FlatPanel;
                    texts = [{bannerText(P), FP.Root.Title, FP.Intro.Text, FP.ModelLabel.Text, ...
                        FP.Typical.Text, FP.SourceLabel.Text, FP.ExamplesTitle.Text, FP.SummaryTitle.Text, ...
                        FP.Axes.Title.String, FP.Axes.XLabel.String, FP.Axes.YLabel.String, FP.Tabs.Title, ...
                        P.FlatApplyButton.Text, P.FlatWhatButtons(1).Text}, row(FP.Summary.Text), ...
                        row(FP.Notes.Text), row(FP.Axes.Legend.String), row(FP.Table.ColumnName), ...
                        row(FP.Table.Data)];
                    for t = texts
                        what = sprintf('case %d %s: %s', j, lang{1}, t{1});
                        tc.verifyFalse(contains(t{1}, '_'), what);
                        tc.verifyEmpty(regexp(t{1}, '\<(Inf|NaN)\>', 'match'), what);
                        tc.verifyEmpty(rawIds(t{1}, lang{1}), what);
                    end
                end
            end
        end

        function testWaitingValuesSayNotGiven(tc)
            % the flat-rated torque limit and the largest rating wait for an input: "girilmedi"
            reg = studyRegistry();                      % no torque limit, no power needed
            [P, ctx] = page(tc, reg);
            tc.verifyEqual(P.Fields.T_lim_rated_Nm.Value, 'girilmedi');
            tc.verifyEqual(P.Fields.flat_pct_max.Value, 'girilmedi');
            ctx.Lang = 'en';
            refresh(ctx);
            tc.verifyEqual(P.Fields.flat_pct_max.Value, 'not given');
            reg.set('P_req_kW', 800);
            refresh(ctx);
            tc.verifyEqual(P.Fields.flat_pct_max.Value, gbd.ui.fmt(100 * (1 - 800 / 895), 'en'));
        end

        function testCornerAssumedAndOutsideFit(tc)
            % the study engine gives no corner: 15 °C is taken, and the banner says so
            reg = studyRegistry();
            reg.set('P_req_kW', 800);
            P = page(tc, reg);
            tc.verifySubstring(bannerText(P), gbd.ui.str('flat_corner_assumed', 'tr'));
            % at an airfield of 4000 m the line is used below the corner, outside its
            % data: the note shows only when the verdict that stops the user rests on it
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('h_TO_m', 4000);
            reg.set('P_req_kW', tc.P_req);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.verifyTrue(ismember('flat_outside_fit', F.R.notes));
            tc.verifyFalse(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            note = gbd.ui.str('flat_outside_fit', 'tr');
            tc.verifyFalse(contains(bannerText(P), note));
            reg.set('P_req_kW', 0.99 * tc.P_ct7);                   % above the 4000 m power
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'insufficient');
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            tc.verifySubstring(bannerText(P), note);
        end

        function testTraceEntryOfTheRating(tc)
            % derived.flat before derived.torque, with the rating and with the request only
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('P_req_kW', tc.P_req);
            reg.set('dT_hot_C', tc.dT);
            S = reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            tc.verifyEqual({E.id}, {'derived.flat', 'derived.torque', 'derived.ratio', 'derived.tip'});
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            tc.verifyEqual(valueOf(E(1).outputs, 'r_flat,rec'), R.pct_rec);
            tc.verifyFalse(any(strcmp(E(1).outputs.name, 'P_rated')));
            reg.set('flat_pct', R.pct_rec);
            S = reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            e = E(1);
            tc.verifyEqual(valueOf(e.outputs, 'P_rated'), tc.P_req, 'RelTol', 1e-12);
            tc.verifyEqual(valueOf(e.outputs, 'r_flat,min'), R.pct_min, 'RelTol', 1e-12);
            tc.verifyTrue(all([e.checks.pass]));
            tc.verifyEqual(numel(e.checks), 3);
            tc.verifySubstring(e.note_tr, gbd.ui.str('flat_status_recommended', 'tr'));
            tc.verifySubstring(e.reference_en, 'EASA TCDS IM.E.008');
            tc.verifySubstring(e.reference_en, 'NDARC');
            verifyTraceTexts(tc, e);
            % the torque entry's reference names the rated values
            t = entryOf(E, 'derived.torque');
            tc.verifySubstring(t.reference_tr, 'max(P_rated/ω, T_lim,rated)');
            tc.verifySubstring(t.reference_en, 'max(P_rated/ω, T_lim,rated)');
        end

        function testWindowFromBannerToOutputs(tc)
            % the window: the study with the CT7, the request, the recommended rating
            % from the banner, a run; its trace, history, report and script hold it
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            loadInitialValues(app);
            chooseInput(app, 'engine_id', 'ct7_9');
            enterInput(app, 'P_req_kW', '895');
            enterInput(app, 'dT_hot_C', '20');
            P = toolPage(app, 'design.engine');
            tc.verifyEqual(char(P.FlatBanner.Visible), 'on');
            press(P.FlatApplyButton);
            S = inputState(app);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            tc.verifyEqual(S.values.flat_pct, R.pct_rec);
            tc.verifyEqual(S.sources.flat_pct, 'öneri');
            tc.assertTrue(isComputeEnabled(app));
            compute(app);
            res = app.Result;
            tc.assertTrue(res.ok, res.message);
            tc.verifyEqual(res.trace(1).id, 'derived.flat');
            t = historyTable(app);
            tc.verifySubstring(char(t.inputs(1)), sprintf('895 kW (flat rating %%%s)', ...
                gbd.ui.fmt(R.pct_rec, 'tr', 'Significant', 3)));
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            for lang = {'tr', 'en'}
                html = fileread(gbd.report.writeHtml(res, fullfile(folder, lang{1}), lang{1}), 'Encoding', 'UTF-8');
                tc.verifySubstring(html, '<h3 id="flat-rating">');
                tc.verifySubstring(html, ['<td>' gbd.ui.str('flat_row_rated', lang{1}) '</td><td class="num">895</td>']);
                tc.verifySubstring(html, ['<td class="src">' gbd.ui.str('src_recommended', lang{1}) '</td>']);
            end
            file = fullfile(folder, 'flat_case.m');
            gbd.report.writeScript(res, file);
            txt = fileread(file, 'Encoding', 'UTF-8');
            tc.verifySubstring(txt, 'S.P_req_kW = 895;');
            v = regexp(txt, 'S.flat_pct = ([^;]+);', 'tokens', 'once');
            tc.assertNotEmpty(v);
            tc.verifyEqual(str2double(v{1}), R.pct_rec, 'RelTol', 1e-9);
            tc.verifySubstring(txt, 'kaynak: öneri');
        end
    end
end

% ---------------------------------------------------------------- helpers

function [P, ctx] = ct7Page(tc, P_req, dT)
% The engine's page on the study's registry with the CT7-9B engine, the power the
% aircraft needs P_req [kW] (NaN: not given) and the hottest day ISA + dT [°C].
reg = studyRegistry();
gbd.lib.applyEngine(reg, 'ct7_9');
tc.assertEqual(reg.value('P_TO_kW'), tc.P_ct7);
tc.assertEqual(reg.value('T_corner_C'), tc.Tc_ct7);
reg.set('P_req_kW', P_req);
reg.set('dT_hot_C', dT);
[P, ctx] = page(tc, reg);
end

function [P, ctx] = page(tc, reg)
% The engine's page in a hidden figure on the registry reg, refreshed from it.
fig = uifigure('Visible', 'off', 'Position', [100 100 1180 760]);
tc.addTeardown(@delete, fig);
ctx = EngineStubContext(reg);
P = gbd.tools.design.EnginePage(uipanel(fig, 'Position', [0 0 1180 760]), ctx);
ctx.Page = P;
refresh(ctx);
end

function s = bannerText(P)
% The text the banner shows: no script, style or markup, references decoded.
s = regexprep(P.FlatBannerText.HTMLSource, '<(script|style)[^>]*>.*?</\1>', '');
s = textOf(s);
end

function press(b)
% A press of the button b, as a user does (its callback).
b.ButtonPushedFcn(b, []);
end

function c = row(x)
% The texts x (a text or a cell of texts of any shape) as a row cell.
c = reshape(cellstr(x), 1, []);
end
