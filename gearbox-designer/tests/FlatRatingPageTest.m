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
            tc.verifySubstring(txt, ['%' gbd.ui.fmt(R.pct_rec, 'tr', 'Significant', 3, 'Round', 'down')]);
            tc.verifySubstring(txt, ['%' gbd.ui.fmt(R.pct_min, 'tr', 'Significant', 3, 'Round', 'up')]);
            tc.verifySubstring(txt, '895 kW');                              % the flat-rated power
            tc.verifySubstring(txt, gbd.ui.str('flat_rec_why', 'tr'));      % why the largest
            % the request must hold what the margin is not there for
            verifySays(tc, gbd.ui.str('flat_rec_why', 'tr'), {'montajlı', 'güç'});
            verifySays(tc, gbd.ui.str('flat_rec_why', 'en'), {'installation', 'ageing', 'APR', 'OEI'});
            tc.verifyFalse(contains(txt, gbd.ui.str('flat_outside_fit', 'tr')));   % sea level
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
            % and its panel shows no recommended rating
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_status', 'tr') ': ' ...
                gbd.ui.str('flat_status_not_needed', 'tr')]);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_rec', 'tr') ': ' gbd.ui.str('flat_none', 'tr')]);
            showFlatPanel(P, false);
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
            verifySays(tc, bannerText(P), {'seçilen', 'kısma oranı'});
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
            hot = gbd.ui.fmt(R.P_avail_hot, 'tr', 'Round', 'down');     % as the range shows it
            tc.verifySubstring(txt, hot);
            tc.verifySubstring(P.Ranges.P_req_kW.Text, hot);
            tc.verifySubstring(txt, 'yetmiyor');
            html = P.FlatBannerText.HTMLSource;
            for id = {'P_req_kW', 'dT_hot_C', 'engine_id'}
                tc.verifySubstring(html, sprintf('<a data-id="%s">', id{1}));
            end
            tc.verifyFalse(contains(html, 'data-id="h_TO_m"'));            % at sea level
            % each with its direction and bound, as the conflict of the power needed: the
            % power down to what the engine gives, the hottest day down to where it gives
            % 1000 kW, ISA + (34 + (1 − 1000/1305)/0.011839 − 15) °C
            verifySays(tc, txt, {1000, 'kW', 'azalt', hot});
            dTmax = tc.Tc_ct7 + (1 - 1000 / tc.P_ct7) / 0.011839 - 15;
            tc.verifySubstring(txt, ['şimdi 40 °C. Azalt, en çok ' sprintf('%d', floor(dTmax))]);
            tc.verifySubstring(txt, strrep(gbd.ui.str('flat_fix_engine', 'tr'), '%s', 'Motor'));
            % no empty range: the field of the rating says
            % there is none, and the panel that no rating meets the request, with what
            % resolves it
            tc.assertGreaterThan(R.pct_min, R.pct_max);
            tc.verifyEqual(P.Ranges.flat_pct.Text, gbd.ui.str('ui_range_empty', 'tr'));
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_rec', 'tr') ': ' ...
                sprintf(gbd.ui.str('flat_none_insufficient', 'tr'), hot)]);
            showFlatPanel(P, false);
            % a click on a link shows the field of its input
            view = P.FlatBannerText;
            view.HTMLEventReceivedFcn(view, struct('HTMLEventName', 'input', 'HTMLEventData', 'P_req_kW'));
            tc.verifyEqual(ctx.GoneTo, 'P_req_kW');
            tc.verifyEqual(P.Highlighted, 'P_req_kW');
            flatLink(P, 'dT_hot_C');
            tc.verifyEqual(P.Highlighted, 'dT_hot_C');
            tc.verifyEmpty(ctx.Errors);
            % an airfield above sea level is named, and offered when a lower one is
            % enough: 975 kW falls short at 500 m and not at sea level (980.6 kW)
            ctx.Reg.set('P_req_kW', 975);
            ctx.Reg.set('h_TO_m', 500);
            refresh(ctx);
            tc.assertEqual(gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 975, 40, 500, NaN).status, 'insufficient');
            tc.verifySubstring(P.FlatBannerText.HTMLSource, '<a data-id="h_TO_m">');
            tc.verifySubstring(bannerText(P), '500 m irtifadaki bir pistte');
            tc.verifySubstring(bannerText(P), 'şimdi 500 m. Azalt, en çok');
        end

        function testInsufficientKeepsLibraryData(tc)
            % the CT7 of the library: its take-off power and corner are certified data, so
            % the banner offers the request, the hottest day, the airfield and another
            % engine, not a change of either, though each would resolve the conflict (975 kW
            % at 500 m on an ISA+40 °C day, which the airfield at sea level also resolves)
            [P, ctx] = ct7Page(tc, 975, 40);
            ctx.Reg.set('h_TO_m', 500);
            refresh(ctx);
            fixes = {ctx.Reg.explain('P_req_kW').fixes.id};
            tc.assertTrue(all(ismember({'P_TO_kW', 'T_corner_C'}, fixes)));
            html = P.FlatBannerText.HTMLSource;
            for id = {'P_req_kW', 'dT_hot_C', 'h_TO_m', 'engine_id'}
                tc.verifySubstring(html, sprintf('<a data-id="%s">', id{1}));
            end
            tc.verifyFalse(contains(html, 'data-id="P_TO_kW"'));
            tc.verifyFalse(contains(html, 'data-id="T_corner_C"'));
            tc.verifySubstring(bannerText(P), strrep(gbd.ui.str('flat_fix_engine', 'tr'), '%s', 'Motor'));
            % the same engine typed by the user: its power and corner are offered too
            ctx.Reg.set('P_TO_kW', tc.P_ct7);
            ctx.Reg.set('T_corner_C', tc.Tc_ct7);
            refresh(ctx);
            html = P.FlatBannerText.HTMLSource;
            for id = {'P_req_kW', 'dT_hot_C', 'h_TO_m', 'P_TO_kW', 'T_corner_C', 'engine_id'}
                tc.verifySubstring(html, sprintf('<a data-id="%s">', id{1}));
            end
            verifySays(tc, bannerText(P), {1305, 'kW', 'artır'});
            tc.verifyEmpty(ctx.Errors);
        end

        function testPanelTableFromCsv(tc)
            [P, ctx] = ct7Page(tc, tc.P_req, tc.dT);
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
            tc.verifySubstring(FP.Typical.Text, sprintf('%%%s ile %%%s', f(min(derated)), f(max(derated))));
            tc.verifySubstring(FP.Typical.Text, sprintf('%s ile %s °C', f(min(E.T_corner_C)), f(max(E.T_corner_C))));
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
            tc.verifyEqual(numel(findobj(FP.Axes, 'Type', 'line')), 6);
            tc.verifyEqual(FP.Axes.Legend.String, cellfun(@(id) gbd.ui.str(id, 'tr'), ...
                {'flat_legend_th', 'flat_legend_own', 'flat_legend_corner_now', 'flat_legend_rated', ...
                'flat_legend_corner', 'flat_legend_req'}, 'UniformOutput', false));
            % the power on the hottest day as the allowed range of the power needed shows it
            hot = gbd.ui.fmt(R.P_avail_hot, 'tr', 'Round', 'down');
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_hot_power', 'tr') ': ' hot ' kW']);
            tc.verifySubstring(P.Ranges.P_req_kW.Text, hot);
            tc.verifyEqual(P.Ranges.P_req_kW.Tooltip, gbd.ui.str('ui_tip_range_p_req', 'tr'));
            % a change of the inputs keeps the selected row and the plot
            FP.Table.CellSelectionCallback(FP.Table, struct('Indices', [3 2]));
            axesLines = findobj(FP.Axes, 'Type', 'line');
            ctx.Reg.set('flat_pct', 20);
            refresh(ctx);
            tc.verifySubstring(FP.SourceLabel.Text, E.source(3));
            tc.verifyFalse(any(isvalid(axesLines)));                    % drawn again: the rating
            axesLines = findobj(FP.Axes, 'Type', 'line');
            ctx.Reg.set('n_prop_rpm', ctx.Reg.value('n_prop_rpm') + 10);   % nothing it shows
            refresh(ctx);
            tc.verifyTrue(all(isvalid(axesLines)));
            % the second button closes it again
            press(P.FlatWhatButtons(2));
            tc.verifyEqual(char(P.FlatPanel.Root.Visible), 'off');
        end

        function testNoRawUnderscore(tc)
            % neither the banner nor the panel shows an underscore, an id or Inf, in every
            % state of the banner and in both languages
            % (with case E, a recommendation capped by the rating input, and a smallest
            % rating above that input)
            cases = {tc.P_req, tc.dT, NaN; 1000, 40, NaN; tc.P_req, tc.dT, 50; tc.P_req, tc.dT, 31; ...
                500, tc.dT, NaN; NaN, NaN, NaN};
            for j = 1:size(cases, 1)
                if isnan(cases{j, 2})
                    [P, ctx] = page(tc, aboveInputRegistry());
                    tc.assertEqual(gbd.phys.flatRatingOf(ctx.Reg.toStruct()).R.status, 'above_input');
                else
                    [P, ctx] = ct7Page(tc, cases{j, 1}, cases{j, 2});
                    ctx.Reg.set('flat_pct', cases{j, 3});
                end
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
                        P.FlatApplyButton.Text, P.FlatApplyButton.Tooltip, P.FlatWhatButtons(1).Text}, ...
                        row(FP.Summary.Text), ...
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
            % the panel says so too, in its notes
            showFlatPanel(P, true);
            tc.verifySubstring(strjoin(cellstr(P.FlatPanel.Notes.Text), ' '), ...
                gbd.ui.str('flat_corner_assumed', 'tr'));
            % at an airfield of 4000 m the CT7 gives delta P_TO = 0.608 · 1305 = 794 kW at its
            % corner: 895 kW comes only from the line taken below the corner, outside its
            % data, so the verdict and the hottest day the banner names rest on it
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('h_TO_m', 4000);
            reg.set('P_req_kW', tc.P_req);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertLessThan(F.R.delta * tc.P_ct7, tc.P_req);
            tc.verifyTrue(F.extrapolated);
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            note = gbd.ui.str('flat_outside_fit', 'tr');
            tc.verifySubstring(bannerText(P), note);
            tc.verifySubstring(bannerText(P), sprintf(gbd.ui.str('flat_banner_extrapolated', 'tr'), ...
                sprintf('ISA+%s °C', gbd.ui.fmt(F.rec.T_corner_new_dT, 'tr', 'Significant', 3, 'Round', 'down'))));
            % at 1500 m the corner power is enough (0.846 · 1305 = 1104 kW): no note
            reg.set('h_TO_m', 1500);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertGreaterThanOrEqual(F.R.delta * tc.P_ct7, tc.P_req);
            tc.verifyFalse(F.extrapolated);
            tc.verifyFalse(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            tc.verifyFalse(contains(bannerText(P), note));
            % at 4000 m, above the power the engine gives there: insufficient, the note
            reg.set('h_TO_m', 4000);
            reg.set('P_req_kW', 0.99 * tc.P_ct7);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'insufficient');
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            tc.verifySubstring(bannerText(P), note);
            % above the corner beyond the upper end of the data: a CT7 typed with a corner
            % of 10 °C on an ISA+40 °C day at sea level, 55 °C, is 45 °C above its corner,
            % more than dT_fit_max of data/flat_rating_lapse.csv; it still gives 1305 (1 −
            % 0.011839·45) = 610 kW, enough for 500 kW, a verdict that rests on that part
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('T_corner_C', 10);
            reg.set('dT_hot_C', 40);
            reg.set('P_req_kW', 500);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            D = gbd.phys.flatRatingData();
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertGreaterThan(F.T_hot - 10, D.dT_fit_max);
            tc.verifyFalse(F.extrapolated);
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            tc.verifySubstring(bannerText(P), note);
            % the hottest day within the data, the corner of the recommended rating above
            % it: the CT7 for 600 kW on an ISA+20 °C day rates at 600 kW, whose corner,
            % 34 + (1 − 600/1305)/0.011839 = 79.6 °C, is 45.6 °C above its own
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('dT_hot_C', tc.dT);
            reg.set('P_req_kW', 600);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertLessThanOrEqual(F.T_hot - tc.Tc_ct7, D.dT_fit_max);
            tc.assertGreaterThan(F.rec.T_corner_new_dT + F.T_isa - tc.Tc_ct7, D.dT_fit_max);
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            % within the data on both: no note (the visual check of the plan, 895 kW)
            reg.set('P_req_kW', tc.P_req);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.verifyFalse(ismember('flat_outside_fit', F.notes));
        end

        function testRecommendedWithinTheInput(tc)
            % the CT7 for 500 kW would come down by 61.7 %,
            % above the upper bound of the rating input (gbd.params.definitions); the
            % recommended rating and the banner's range stop at that bound, which still
            % keeps the power the aircraft needs, and "Önerileni uygula" writes a rating
            % the app accepts
            defs = gbd.params.definitions();
            top = defs(strcmp({defs.id}, 'flat_pct')).hi;
            [P, ctx] = ct7Page(tc, 500, tc.dT);
            F = gbd.phys.flatRatingOf(ctx.Reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertGreaterThan(F.R.pct_max, top);
            tc.verifyEqual(F.R.pct_rec, top);
            tc.verifyEqual(F.pct_hi, top);
            tc.verifyEqual(ctx.Reg.value('flat_pct_max'), F.R.pct_max, 'RelTol', 1e-12);   % physical, uncapped
            tc.verifyGreaterThanOrEqual(F.rec.P_rated, 500);
            txt = bannerText(P);
            tc.verifySubstring(txt, sprintf('ile %%%s arasında olabilir, önerilen oran %%%s.', gbd.ui.fmt(top, 'tr'), gbd.ui.fmt(top, 'tr')));
            % no "no margin" there: 1305 (1 − 0.6) = 522 kW is 22 kW, 4.4 % of the
            % request, above it
            tc.verifyFalse(contains(txt, gbd.ui.str('flat_rec_why', 'tr')));
            tc.verifySubstring(txt, sprintf(gbd.ui.str('flat_rec_capped', 'tr'), '60', '22', '4,4'));
            ctx.Lang = 'en';
            relabel(P);
            refresh(ctx);
            tc.verifySubstring(bannerText(P), sprintf(gbd.ui.str('flat_rec_capped', 'en'), '60', '22', '4.4'));
            tc.verifySubstring(P.FlatApplyButton.Tooltip, sprintf(gbd.ui.str('flat_rec_capped', 'en'), '60', '22', '4.4'));
            ctx.Lang = 'tr';
            relabel(P);
            refresh(ctx);
            % the button's tooltip and the trace say the same, not "no margin"
            capped = sprintf(gbd.ui.str('flat_rec_capped', 'tr'), '60', '22', '4,4');
            tc.verifySubstring(P.FlatApplyButton.Tooltip, capped);
            tc.verifyNotEqual(P.FlatApplyButton.Tooltip, gbd.ui.str('flat_apply_tip', 'tr'));
            S = ctx.Reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            tc.verifyTrue(any(strcmp(E(1).guide_tr.meaning, capped)), strjoin(E(1).guide_tr.meaning, ' | '));
            tc.verifyTrue(any(strcmp(E(1).guide_en.meaning, ...
                sprintf(gbd.ui.str('flat_rec_capped', 'en'), '60', '22', '4.4'))));
            % with no request above zero (a value its field rejects) no share of it: the
            % bound alone, never ∞ or a negative percent
            for P_req = [0, -100]
                S.P_req_kW = P_req;
                G = gbd.phys.flatRatingOf(S);
                tc.verifyTrue(G.capped);
                tc.verifyTrue(isnan(G.marginPct));
                for lang = {'tr', 'en'}
                    t = gbd.ui.flatCapText(G, lang{1}, 3);
                    tc.verifyEqual(t, sprintf(gbd.ui.str('flat_rec_capped_bare', lang{1}), '60'));
                    tc.verifyFalse(contains(t, {'∞', '-', 'Inf', 'NaN'}), t);
                end
            end
            press(P.FlatApplyButton);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(ctx.Reg.value('flat_pct'), top);
            tc.verifyEmpty(ctx.Reg.conflicts());
            tc.verifyEqual(ctx.Reg.value('P_rated_kW'), tc.P_ct7 * (1 - top / 100), 'RelTol', 1e-12);
            tc.verifyFalse(isnan(ctx.Reg.value('T_design_Nm')));
            % the panel's largest rating is the one the input allows
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_max', 'tr') ': %' gbd.ui.fmt(top, 'tr')]);
            % a hottest day so far above a typed corner that the smallest rating is above
            % that bound: no rating the input allows, said with both numbers, no button
            % (aboveInputRegistry); the airfield at sea level is not offered
            reg = aboveInputRegistry();
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertGreaterThan(F.R.pct_min, top);
            tc.verifyEqual(F.R.status, 'above_input');          % not "recommended"
            tc.verifyTrue(isnan(F.R.pct_rec));
            tc.verifyEmpty(F.rec);
            [P, ctx] = page(tc, reg);
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_status', 'tr') ': ' ...
                gbd.ui.str('flat_status_above_input', 'tr')]);
            tc.verifyFalse(contains(lines, gbd.ui.str('flat_status_recommended', 'tr')));
            showFlatPanel(P, false);
            S = reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            tc.verifySubstring(E(1).note_en, gbd.ui.str('flat_status_above_input', 'en'));
            tc.verifyEmpty(ctx.Errors);
            tc.verifyEqual(char(P.FlatApplyButton.Visible), 'off');
            tc.verifySubstring(bannerText(P), sprintf(gbd.ui.str('flat_banner_above_input', 'tr'), ...
                gbd.ui.fmt(F.R.pct_min, 'tr', 'Significant', 3, 'Round', 'up'), gbd.ui.fmt(top, 'tr')));
            tc.verifySubstring(P.FlatBannerText.HTMLSource, '<a data-id="T_corner_C">');
            tc.verifyFalse(contains(P.FlatBannerText.HTMLSource, 'data-id="h_TO_m"'));
            tc.verifyEqual(P.Ranges.flat_pct.Text, gbd.ui.str('ui_range_empty', 'tr'));
            % above sea level the airfield is offered
            reg.set('h_TO_m', 500);
            refresh(ctx);
            tc.assertEqual(gbd.phys.flatRatingOf(reg.toStruct()).R.status, 'above_input');
            tc.verifySubstring(P.FlatBannerText.HTMLSource, '<a data-id="h_TO_m">');
        end

        function testNarrowRangeShowsMoreDigits(tc)
            % a range narrower than three digits show: the CT7 on an ISA+40 °C day at sea
            % level gives 980.55 kW (smallest rating 24.8619 %); for 980.5 kW the largest
            % is 24.8659 %. At three digits the ends would cross (24,9 to 24,8); the banner,
            % the panel and the field's range show both ends and the recommended rating
            % with the fewest digits that keep them in order, and each, typed as shown, is
            % accepted
            [P, ctx] = ct7Page(tc, 980.5, 40);
            F = gbd.phys.flatRatingOf(ctx.Reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.assertEqual([F.R.pct_min, F.R.pct_max], [24.8619, 24.8659], 'AbsTol', 1e-4);
            tc.verifyEqual(gbd.ui.rangeDigits(F.R.pct_min, F.pct_hi, 3), 5);
            shown = regexp(bannerText(P), 'Kısma oranı %([\d.,]+) ile %([\d.,]+) arasında olabilir, önerilen oran %([\d,]+)', ...
                'tokens', 'once');
            tc.assertNumElements(shown, 3);
            tc.verifyEqual(shown, {'24,862', '24,865', '24,865'});
            x = cellfun(@(t) gbd.ui.parseNum(t, 'tr'), shown);
            tc.verifyLessThanOrEqual(x(1), x(2));
            tc.verifyEqual(P.Ranges.flat_pct.Text, sprintf('%s – %s', shown{1}, shown{2}));
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_min', 'tr') ': %' shown{1}]);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_max', 'tr') ': %' shown{2}]);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_rec', 'tr') ': %' shown{3}]);
            showFlatPanel(P, false);
            for k = 1:3
                enterInput(ctx, 'flat_pct', shown{k});
                tc.verifyEqual(ctx.Reg.value('flat_pct'), x(k));
                tc.verifyEmpty(ctx.Reg.conflicts(), shown{k});
            end
        end

        function testLargestRoundsDown(tc)
            % the CT7 for 894 kW on an ISA+20 °C day comes down by at most 31.494 %:
            % rounded to nearest that reads 31,5, above it, which the input rejects; the
            % banner rounds it down, 31,4, which it accepts
            [P, ctx] = ct7Page(tc, 894, tc.dT);
            F = gbd.phys.flatRatingOf(ctx.Reg.toStruct());
            tc.assertEqual(F.R.pct_max, 31.494, 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.ui.fmt(F.R.pct_max, 'tr', 'Significant', 3), '31,5');
            tc.verifySubstring(bannerText(P), 'ile %31,4 arasında olabilir, önerilen oran %31,4.');
            enterInput(ctx, 'flat_pct', '31,5');
            tc.verifyNotEmpty(ctx.Reg.conflicts());
            enterInput(ctx, 'flat_pct', '31,4');
            tc.verifyEmpty(ctx.Reg.conflicts());
        end

        function testShownEndsAreAccepted(tc)
            % each end of the range the banner shows, typed
            % as shown, is accepted; the smallest rounds up, the largest down
            [P, ctx] = ct7Page(tc, tc.P_req, tc.dT);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_req, tc.dT, 0, NaN);
            tc.assertEqual(gbd.ui.fmt(R.pct_min, 'tr', 'Significant', 3), '1,18');   % below 1.1839
            ends = regexp(bannerText(P), 'Kısma oranı %([\d.,]+) ile %([\d.,]+) arasında', 'tokens', 'once');
            tc.assertNotEmpty(ends);
            tc.verifyEqual(ends, {gbd.ui.fmt(R.pct_min, 'tr', 'Significant', 3, 'Round', 'up'), ...
                gbd.ui.fmt(R.pct_max, 'tr', 'Significant', 3, 'Round', 'down')});
            for k = 1:2
                enterInput(ctx, 'flat_pct', ends{k});
                tc.verifyEqual(ctx.Reg.value('flat_pct'), gbd.ui.parseNum(ends{k}, 'tr'));
                tc.verifyEmpty(ctx.Reg.conflicts(), ends{k});
                % the hottest day the rating holds, rounded down: never above the day asked
                F = gbd.phys.flatRatingOf(ctx.Reg.toStruct());
                tc.verifySubstring(bannerText(P), sprintf('ISA+%s °C', ...
                    gbd.ui.fmt(F.R.T_corner_new_dT, 'tr', 'Significant', 3, 'Round', 'down')));
            end
            % 1,18 read off a banner that rounded to nearest is below the smallest: the
            % banner no longer says it holds ISA+20 °C
            enterInput(ctx, 'flat_pct', '1,18');
            tc.verifyNotEmpty(ctx.Reg.conflicts());
            verifySays(tc, bannerText(P), {1.18, 1289.6, 'kW', 19.9, '°C', 'seçilen', 'oran', 'güç'});
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_corner_new', 'tr') ': ISA+19,9 °C']);
            showFlatPanel(P, false);
            % the panel rounds its range inward the same way
            showFlatPanel(P, true);
            lines = strjoin(cellstr(P.FlatPanel.Summary.Text), newline);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_min', 'tr') ': %' ends{1}]);
            tc.verifySubstring(lines, [gbd.ui.str('flat_row_max', 'tr') ': %' ends{2}]);
        end

        function testCornerRowBelowIsa(tc)
            % the panel's row of the hottest day a rating holds reads as the banner does:
            % ISA+19,9 °C, and a day below ISA as ISA−25 °C, never -25 °C
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('P_req_kW', tc.P_req);
            reg.set('dT_hot_C', tc.dT);
            reg.set('flat_pct', 10);
            S = reg.toStruct();
            F = gbd.phys.flatRatingOf(S);
            tc.assertFalse(isnan(F.R.T_corner_new_dT));
            F.R.T_corner_new_dT = -25;
            for l = {'tr', 'en'}
                rows = gbd.ui.flatRatingRows(F, S, l{1});
                r = rows(strcmp({rows.label}, gbd.ui.str('flat_row_corner_new', l{1})));
                tc.assertNumElements(r, 1);
                tc.verifyEqual(r.value, 'ISA−25 °C', l{1});
                tc.verifyEqual(r.unit, '', l{1});
            end
        end

        function testOwnCornerOutsideTheFit(tc)
            % the slope k comes from models whose corners lie between corner_min and
            % corner_max of gbd.phys.flatRatingData (the PT6A-66 and -67 rows of
            % data/flat_rating_lapse.csv), taken relative to their highest power: for an
            % engine rated to a corner above them it is too shallow (optimistic), so its
            % result is noted as outside the data, whatever its hottest day; a corner
            % below them errs on the safe side and is not noted (the CT7's 34 °C)
            D = gbd.phys.flatRatingData();
            L = D.lapse(D.lapse.kind == "point", :);
            tc.verifyEqual([D.corner_min, D.corner_max], [min(L.T_corner_C), max(L.T_corner_C)]);
            reg = studyRegistry();
            gbd.lib.applyEngine(reg, 'ct7_9');
            reg.set('P_req_kW', tc.P_req);
            reg.set('dT_hot_C', tc.dT);
            for T_c = [tc.Tc_ct7, D.corner_min, (D.corner_min + D.corner_max) / 2, D.corner_max]
                reg.set('T_corner_C', T_c);
                F = gbd.phys.flatRatingOf(reg.toStruct());
                tc.verifyFalse(ismember('flat_outside_fit', F.notes), sprintf('%g °C', T_c));
            end
            tc.assertLessThan(tc.Tc_ct7, D.corner_min);
            % a corner above the highest of the data: noted in the model, the panel and
            % the trace
            reg.set('T_corner_C', D.corner_max + 1);
            F = gbd.phys.flatRatingOf(reg.toStruct());
            tc.assertEqual(F.R.status, 'recommended');
            tc.verifyFalse(F.extrapolated);
            tc.verifyTrue(ismember('flat_outside_fit', F.notes));
            P = page(tc, reg);
            showFlatPanel(P, true);
            note = gbd.ui.str('flat_outside_fit', 'tr');
            tc.verifySubstring(strjoin(cellstr(P.FlatPanel.Notes.Text), ' '), note);
            S = reg.toStruct();
            E = gbd.arch.sharedEntries(S, gbd.arch.baseInputs(S));
            tc.verifySubstring(E(1).note_tr, note);
        end

        function testPanelWithoutEngine(tc)
            % no engine: no banner, and the panel names that reason
            P = page(tc, gbd.params.Registry());
            tc.verifyEqual(char(P.FlatBanner.Visible), 'off');
            showFlatPanel(P, true);
            tc.verifyEqual(P.FlatPanel.Summary.Text, gbd.ui.str('flat_status_no_engine', 'tr'));
            tc.verifyEmpty(findobj(P.FlatPanel.Axes, 'Type', 'line'));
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
            % the margin of a rating on its range in percentage points
            points = gbd.ui.fmt(R.pct_rec - R.pct_min, 'tr', 'Significant', 2);
            tc.verifyTrue(any(endsWith(e.guide_tr.meaning, [': pay ' points ' puan'])), ...
                strjoin(e.guide_tr.meaning, ' | '));
            tc.verifyTrue(any(endsWith(e.guide_en.meaning, [': margin ' ...
                gbd.ui.fmt(R.pct_rec - R.pct_min, 'en', 'Significant', 2) ' percentage points'])), ...
                strjoin(e.guide_en.meaning, ' | '));
            tc.verifyFalse(any(contains(e.guide_tr.meaning, 'r_flat = ') & contains(e.guide_tr.meaning, 'pay %')));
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
            % the window: the CT7 example, the request, the recommended rating
            % from the banner, a run; its trace, history, report and script hold it
            app = GearboxDesigner('Visible', 'off');
            tc.addTeardown(@delete, app);
            applyExample(app, 'ct7_9');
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

function reg = aboveInputRegistry()
% A smallest rating above the rating input: an engine of 1000 kW with a corner of
% -10 °C on an ISA+50 °C day at sea level keeps 1000 (1 − 0.011839·75) = 112 kW, enough
% for 50 kW, at a rating of 88.8 %.
reg = studyRegistry();
reg.set('engine_id', 'custom');
reg.set('P_TO_kW', 1000);
reg.set('P_MC_kW', 1000);
reg.set('T_corner_C', -10);
reg.set('dT_hot_C', 50);
reg.set('P_req_kW', 50);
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
