classdef FlatRatingTest < matlab.unittest.TestCase
    % gbd.phys.flatRating, gbd.phys.flatRatingCurve and their data (data/flat_rating_lapse.csv,
    % data/flat_rating_examples.csv, the T_corner_C column of data/engines.csv).

    properties (Constant)
        P_ct7 = 1305      % CT7-9B normal take-off power [kW], EASA TCDS IM.E.010 PDF p. 13
        Tc_ct7 = 34       % its flat rating temperature [°C], EASA TCDS IM.E.010 PDF p. 24
        dT_ct7 = 19       % the same hot day as ISA + dT at sea level [°C]: 34 - 15
        P_study = 895     % the study's take-off power [kW] (data/engines.csv, study_t700)
    end

    methods (Test)
        function testNoRatingIsIdentity(tc)
            R = gbd.phys.flatRating(1305, 15, NaN, 0, 0, NaN);
            tc.verifyEqual(R.P_rated, 1305);
            tc.verifyTrue(isnan(R.T_corner_new_dT));
        end

        function testStudyEngineFromCT7(tc)
            pct = 100 * (1 - tc.P_study / tc.P_ct7);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_study, tc.dT_ct7, 0, pct);
            tc.verifyLessThan(abs(R.P_rated - tc.P_study), 1e-9);
            tc.verifyTrue(R.status == "recommended");
            tc.verifyEqual(R.pct_rec, pct, 'AbsTol', 1e-12);
            tc.verifyEqual(R.P_avail_hot, tc.P_ct7, 'AbsTol', 1e-9);   % at its own corner
            tc.verifyEqual(R.pct_min, 0, 'AbsTol', 1e-9);
            % the lower rating holds to a hotter day: T_c + (1 - P_rated/P_c)/k above ISA
            D = gbd.phys.flatRatingData();
            tc.verifyEqual(R.T_corner_new_dT, tc.Tc_ct7 + (pct / 100) / D.k - 15, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(R.T_corner_new_dT, tc.dT_ct7);
            tc.verifyEqual(R.k, D.k);
        end

        function testInsufficientEngine(tc)
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 1.2 * tc.P_ct7, tc.dT_ct7, 0, NaN);
            tc.verifyTrue(R.status == "insufficient");
            tc.verifyTrue(isnan(R.pct_rec));
            % a hot day the engine cannot hold the requested power on
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_ct7, tc.dT_ct7 + 10, 0, NaN);
            tc.verifyTrue(R.status == "insufficient");
            tc.verifyLessThan(R.P_avail_hot, tc.P_ct7);
        end

        function testNotNeeded(tc)
            % a request within the smallest rating step of the type certificates
            D = gbd.phys.flatRatingData();
            P_req = tc.P_ct7 * (1 - 0.5 * D.pct_threshold / 100);
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, P_req, 0, 0, NaN);
            tc.verifyTrue(R.status == "not_needed");
            tc.verifyTrue(isnan(R.pct_rec));                % no rating recommended
        end

        function testMissingInputsNeedThem(tc)
            % no status without the requirement, no recommendation without the hot-day check
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, NaN, tc.dT_ct7, 0, NaN);
            tc.verifyTrue(R.status == "needs_request");
            tc.verifyTrue(isnan(R.pct_rec));
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_study, NaN, 0, NaN);
            tc.verifyTrue(R.status == "needs_hot_day");
            tc.verifyTrue(isnan(R.pct_rec) && isnan(R.P_avail_hot) && isnan(R.pct_min));
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, NaN, NaN, 0, NaN);
            tc.verifyTrue(R.status == "needs_request");
        end

        function testInvalidPctIsNotApplied(tc)
            for pct = [-5 100 120 Inf]
                R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_study, tc.dT_ct7, 0, pct);
                what = sprintf('pct %g', pct);
                tc.verifyTrue(ismember('flat_pct_invalid', R.notes), what);
                tc.verifyEqual(R.P_rated, tc.P_ct7, what);
                tc.verifyTrue(isnan(R.T_corner_new_dT), what);
                tc.verifyTrue(R.status == "recommended", what);   % the range is still shown
            end
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, tc.P_study, tc.dT_ct7, 0, 0);
            tc.verifyFalse(ismember('flat_pct_invalid', R.notes));
            tc.verifyEqual(R.P_rated, tc.P_ct7);
        end

        function testRangeOrdering(tc)
            for T_c = [15 34 50]
                for dT = [0 10 20 30]
                    for h = [0 1500]
                        for f = [0.5 0.7 0.9]
                            R = gbd.phys.flatRating(tc.P_ct7, T_c, f * tc.P_ct7, dT, h, NaN);
                            if R.status == "insufficient"
                                continue
                            end
                            what = sprintf('T_c %g dT %g h %g f %g', T_c, dT, h, f);
                            tc.verifyGreaterThanOrEqual(R.pct_min, 0, what);
                            tc.verifyLessThanOrEqual(R.pct_min, R.pct_max + 1e-12, what);
                            Rm = gbd.phys.flatRating(tc.P_ct7, T_c, f * tc.P_ct7, dT, h, R.pct_min);
                            tc.verifyGreaterThanOrEqual(Rm.T_corner_new_dT, dT - 1e-9, what);
                        end
                    end
                end
            end
        end

        function testHotterDayNeedsMore(tc)
            for h = [0 2000]
                dT = 0:2:50;
                p = arrayfun(@(d) gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, NaN, d, h, NaN).pct_min, dT);
                tc.verifyGreaterThanOrEqual(diff(p), -1e-12);
                tc.verifyGreaterThan(p(end), p(1));
            end
        end

        function testAltitudeLowersPower(tc)
            % the pressure ratio delta scales the power at one ambient temperature
            % (W. Johnson, NDARC Theoretical Basis and Architecture, rev. May 2011: referred
            % power P/(delta sqrt(theta)), PDF p. 32-34)
            R0 = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, NaN, tc.dT_ct7, 0, NaN);
            R2 = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, NaN, tc.dT_ct7, 2000, NaN);
            tc.verifyLessThan(R2.P_avail_hot, R0.P_avail_hot);
            [~, T2, ~, p2] = gbd.phys.isa(2000);
            D = gbd.phys.flatRatingData();
            T = T2 - 273.15 + tc.dT_ct7;
            tc.verifyEqual(R2.P_avail_hot, p2 / 101325 * tc.P_ct7 * (1 - D.k * (T - tc.Tc_ct7)), ...
                'RelTol', 1e-12);
            C = gbd.phys.flatRatingCurve(tc.P_ct7, tc.Tc_ct7, 2000, T);
            tc.verifyEqual(C, R2.P_avail_hot, 'RelTol', 1e-12);
        end

        function testOutsideFitNotes(tc)
            D = gbd.phys.flatRatingData();
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 500, tc.Tc_ct7 - 15 + D.dT_fit_max + 2, 0, NaN);
            tc.verifyTrue(ismember('flat_outside_fit', R.notes));
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 500, tc.dT_ct7, 0, NaN);
            tc.verifyFalse(ismember('flat_outside_fit', R.notes));
            % a new corner far above the data
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 500, tc.dT_ct7, 0, 60);
            tc.verifyTrue(ismember('flat_outside_fit', R.notes));
        end

        function testBeyondExamplesNote(tc)
            D = gbd.phys.flatRatingData();
            tc.verifyEqual(D.pct_examples_max, max(D.examples.derating_pct));
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 500, tc.dT_ct7, 0, D.pct_examples_max + 1);
            tc.verifyTrue(ismember('flat_beyond_examples', R.notes));
            R = gbd.phys.flatRating(tc.P_ct7, tc.Tc_ct7, 500, tc.dT_ct7, 0, D.pct_examples_max - 1);
            tc.verifyFalse(ismember('flat_beyond_examples', R.notes));
        end

        function testUnknownCornerTakesIsa(tc)
            R = gbd.phys.flatRating(tc.P_ct7, NaN, tc.P_study, 10, 0, 20);
            S = gbd.phys.flatRating(tc.P_ct7, 15, tc.P_study, 10, 0, 20);
            tc.verifyTrue(ismember('flat_corner_assumed', R.notes));
            tc.verifyFalse(ismember('flat_corner_assumed', S.notes));
            for f = {'P_avail_hot', 'pct_min', 'pct_max', 'pct_rec', 'P_rated', 'T_corner_new_dT'}
                tc.verifyEqual(R.(f{1}), S.(f{1}), f{1});
            end
            tc.verifyEqual(gbd.phys.flatRatingCurve(tc.P_ct7, NaN, 0, [0 30 60]), ...
                gbd.phys.flatRatingCurve(tc.P_ct7, 15, 0, [0 30 60]));
        end

        function testCurve(tc)
            T = [0 tc.Tc_ct7 60 200];
            C = gbd.phys.flatRatingCurve(tc.P_ct7, tc.Tc_ct7, 0, T);
            tc.verifySize(C, size(T));
            tc.verifyEqual(C(2), tc.P_ct7, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(C(1), tc.P_ct7);           % the line above the flat rating
            tc.verifyLessThan(C(3), tc.P_ct7);
            tc.verifyEqual(C(4), 0);                         % no negative power
        end

        function testLapseFileHasSources(tc)
            D = gbd.phys.flatRatingData();
            L = D.lapse;
            tc.assertNotEmpty(L);
            for k = 1:height(L)
                what = sprintf('row %d (%s)', k, L.kind(k));
                tc.verifyNotEmpty(strtrim(L.source(k)), what);
                tc.verifyNotEmpty(strtrim(L.source_en(k)), what);
                tc.verifyNotEmpty(regexp(L.pdf_page(k), '^\d+(, \d+)*$', 'once'), what);
                tc.verifyEmpty(regexp(L.source_en(k), '[ığşçöüİĞŞÇÖÜ]|PDF s\.', 'once'), what);
                if L.kind(k) == "point"
                    tc.verifyTrue(~isnan(L.P_TO_kW(k)) && ~isnan(L.T_corner_C(k)), what);
                else
                    tc.verifyTrue(~isnan(L.value(k)) && strlength(L.unit(k)) > 0, what);
                end
            end
            E = D.examples;
            tc.assertNotEmpty(E);
            for k = 1:height(E)
                tc.verifyNotEmpty(regexp(E.source(k), 'PDF s\. \d', 'once'), E.engine(k));
                tc.verifyNotEmpty(regexp(E.source_en(k), 'PDF p\. \d', 'once'), E.engine(k));
                tc.verifyEmpty(regexp(E.source_en(k), '[ığşçöüİĞŞÇÖÜ]|PDF s\.', 'once'), E.engine(k));
                tc.verifyTrue(all(~isnan([E.P_TO_kW(k) E.T_corner_C(k) E.derating_pct(k)])), E.engine(k));
            end
        end

        function testLapseFitReproduces(tc)
            % the stored k, R² and data range follow from the stored points
            D = gbd.phys.flatRatingData();
            L = D.lapse(D.lapse.kind == "point", :);
            A = [ones(height(L), 1), L.T_corner_C];
            c = A \ L.P_TO_kW;
            r = L.P_TO_kW - A * c;
            R2 = 1 - sum(r.^2) / sum((L.P_TO_kW - mean(L.P_TO_kW)).^2);
            tc.verifyEqual(D.k, -c(2) / max(L.P_TO_kW), 'AbsTol', 5e-7);
            tc.verifyEqual(D.R2, R2, 'AbsTol', 5e-4);
            tc.verifyGreaterThanOrEqual(D.R2, 0.8);
            full = L.P_TO_kW == max(L.P_TO_kW);
            tc.verifyEqual(D.dT_fit_max, max(L.T_corner_C) - min(L.T_corner_C(full)));
            tc.verifyEqual(D.dT_fit_min, 0);
        end

        function testEngineCorners(tc)
            E = gbd.lib.engines();
            tc.verifyEqual(E.T_corner_C(E.id == "ct7_9"), tc.Tc_ct7);
            tc.verifyTrue(isnan(E.T_corner_C(E.id == "study_t700")));
            tc.verifyTrue(contains(E.source(E.id == "ct7_9"), "PDF s. 24"));
            tc.verifyTrue(contains(E.source_en(E.id == "ct7_9"), "PDF p. 24"));
        end
    end
end
