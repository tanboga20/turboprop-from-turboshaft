classdef ValidationTest < matlab.unittest.TestCase
%VALIDATIONTEST The validation against the published gearboxes and the labels it gives.
%   The class setup runs the validation once (gbd.validate.run): the free and the forced
%   run of the three examples with published gear data (the PT6A, the T56-A-1 and the
%   CT7-9: six runs) and the stage-level check of the first stage of the PT6 turboshaft.
%   The tests compare these rows with the record data/validation.csv (a guard against
%   drift: the record is written by make_validation), check every published number of
%   data/gearboxes.csv in the record, the labels of data/labels.csv against the rule
%   recomputed from the verdict rows of the record, the deviation and the verdict of one
%   value against hand-computed cases, the forced run of the CT7-9, which cannot pass,
%   the stage-level check, which gives no label, and a run that gives no design, which is
%   recorded and not raised; the free run leaves the direction of rotation and the least
%   axis offset free, and the stage-level check keeps the pitch line speed limit. The
%   independent checks are the published values of
%   data/gearboxes.csv, the hand cases of compare and the label rule.
%   Beside the validation: the derived values computed without a registry against those
%   of a registry, the study at half, once and twice its power (the mass rises, its parts
%   add up to it, every group of planet counts has its row in the selection), and the
%   contact stress of the design's ISO 6336 path against a worked example of
%   ISO/TR 6336-30.

    properties
        V       % the rows of the validation, as gbd.validate.run gives them for every example
    end

    methods (TestClassSetup)
        function runTheValidation(tc)
            ids = {'pt6a_1971', 't56_a1', 'ct7_9', 'pt6_ts1'};
            parts = cellfun(@gbd.validate.run, ids, 'UniformOutput', false);
            tc.V = vertcat(parts{:});
        end
    end

    methods (Test)
        function testRunsMatchTheRecord(tc)
            % the live rows are the record's: the numbers within RelTol 1e-9 (%.10g keeps
            % ten significant digits), an empty cell empty in both, pass and every text
            % the same
            R = record('validation.csv', {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            V = tc.V;
            tc.assertEqual(height(R), height(V));
            tc.verifyEqual(R.Properties.VariableNames, {'example', 'arch', 'run', 'stage', 'quantity', ...
                'published', 'app', 'unit', 'deviation_pct', 'pass', 'source', 'source_en'});
            for c = {'example', 'arch', 'run', 'quantity', 'unit', 'source', 'source_en'}
                tc.verifyEqual(R.(c{1}), V.(c{1}), c{1});
            end
            for c = {'stage', 'published', 'app', 'deviation_pct'}
                tc.verifyEqual(isnan(R.(c{1})), isnan(V.(c{1})), c{1});
                k = ~isnan(V.(c{1}));
                tc.verifyEqual(R.(c{1})(k), V.(c{1})(k), 'RelTol', 1e-9, c{1});
            end
            tc.verifyEqual(R.pass, V.pass);
            tc.verifyTrue(all(isnan(R.pass) | R.pass == 0 | R.pass == 1));
        end

        function testEveryPublishedNumberIsInTheRecord(tc)
            % every row of data/gearboxes.csv stands in the record with its value and
            % source, in the forced run of its example (or its stage-level check), unless
            % that run gave no design (one row 'design' then)
            G = gbd.lib.gearboxes();
            R = record('validation.csv', {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            R = R(ismember(R.run, ["forced" "partial"]), :);
            for k = 1:height(G)
                mine = R(R.example == G.example(k), :);
                if any(mine.quantity == "design")
                    tc.verifyEqual(height(mine), 1 + any(mine.run == "forced"), G.example(k));
                    continue
                end
                j = find(mine.quantity == G.quantity(k) & (mine.stage == G.stage(k) | ...
                    (isnan(mine.stage) & isnan(G.stage(k)))));
                where = sprintf('%s %s %g', G.example(k), G.quantity(k), G.stage(k));
                tc.assertNumElements(j, 1, where);
                tc.verifyEqual(mine.published(j), G.value(k), where);
                tc.verifyEqual([mine.source(j), mine.source_en(j)], [G.source(k), G.source_en(k)], where);
                tc.verifyEqual(mine.arch(j), G.arch(k), where);
            end
        end

        function testLabelsFollowTheRule(tc)
            % labels.csv holds one row per architecture of the catalog: validated when
            % some example passes both runs (verdict 1 in its free and its forced run),
            % else experimental; M0 and M4 are experimental (no example), the
            % stage-level check gives no label. The basis says which example and how its
            % two runs ended, in both languages
            R = record('validation.csv', {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            L = record('labels.csv', {});
            codes = {gbd.arch.catalog().code};
            tc.verifyEqual(cellstr(L.arch)', codes);
            E = gbd.lib.examples();
            for c = codes
                ex = unique(R.example(R.arch == c{1} & R.run ~= "partial"))';
                ok = false;
                for e = ex
                    verdict = @(run) R.pass(R.example == e & R.run == run & R.quantity == "verdict");
                    ok = ok || (verdict("free") == 1 && verdict("forced") == 1 && isempty(gbd.validate.loosened(e)));
                    name = @(lang) E.value(E.example == e & E.param == "name_" + lang);
                    tc.verifySubstring(L.basis_tr(L.arch == c{1}), name("tr"), c{1});
                    tc.verifySubstring(L.basis_en(L.arch == c{1}), name("en"), c{1});
                end
                want = "experimental";
                if ok
                    want = "validated";
                end
                tc.verifyEqual(L.label(L.arch == c{1}), want, c{1});
                tc.verifyEqual(gbd.arch.label(c{1}).label, char(want), c{1});
            end
            tc.verifyEqual(L.label(ismember(L.arch, ["M0" "M4"]))', ["experimental" "experimental"]);
            % the notes the basis must carry: the T56 planet count is that of the T56/501 of the
            % same family; the PT6A runs on plain planet bearings with an oil outlet limit that is
            % an assumption, and its published module is not in the series
            tc.verifySubstring(L.basis_tr(L.arch == "M1"), 'NASA TM-87014');
            tc.verifySubstring(L.basis_en(L.arch == "M1"), 'NASA TM-87014');
            tc.verifySubstring(L.basis_tr(L.arch == "M2"), '1,323 mm');
            tc.verifySubstring(L.basis_en(L.arch == "M2"), '1.323 mm');
            tc.verifySubstring(L.basis_tr(L.arch == "M2"), 'kaymalı');
            tc.verifySubstring(L.basis_en(L.arch == "M2"), 'plain bearings');
            tc.verifyFalse(contains(L.basis_tr(L.arch == "M2"), 'makaralı'));
            tc.verifyFalse(contains(L.basis_en(L.arch == "M2"), 'roller'));
            t = E.typed{E.example == "pt6a_1971" & E.param == "T_oil_out_C"};
            verifySays(tc, L.basis_en(L.arch == "M2"), {'oil', 'limit', t, 'assumption'});
            % a place among the first two that follows from fewer than three ranked
            % candidates is said, and only for an architecture the free run ranked (that of
            % the PT6A ranks three: the basis of M2 must not say it)
            for e = unique(R.example(R.run == "free"))'
                n = R.app(R.example == e & R.run == "free" & R.quantity == "n_ranked");
                rank = R.app(R.example == e & R.run == "free" & R.quantity == "rank");
                a = R.arch(find(R.example == e, 1));
                for g = {'tr', 'en'}
                    few = sprintf(gbd.ui.str('val_basis_few', g{1}), n);
                    said = contains(L.(['basis_' g{1}])(L.arch == a), few);
                    tc.verifyEqual(said, n < 3 && ~isnan(rank), sprintf('%s %s', e, g{1}));
                end
            end
            tc.verifyFalse(contains(L.basis_en(L.arch == "M2"), 'shows nothing by itself'));
            % the published tooth data of the PT6A and the T56-A-1 were expected to
            % validate M2 and M1. With every face width tried, the forced run of the PT6A does
            % not pass: both stage ratios are more than 10 % from the published ones, and the
            % basis of M2 names them. The limit its example loosens is then not the reason and
            % is not named. The basis of M2 therefore says that the runs differ from what was
            % expected of it; that of no other arrangement does
            for g = {'tr', 'en'}
                differs = gbd.ui.str('val_basis_expected_differs', g{1});
                d = gbd.validate.loosened('pt6a_1971');
                held = sprintf(gbd.ui.str('val_basis_loosened', g{1}), d.(['label_' g{1}]));
                for c = codes
                    basis = L.(['basis_' g{1}])(L.arch == c{1});
                    tc.verifyEqual(contains(basis, differs), strcmp(c{1}, 'M2'), [c{1} ' ' g{1}]);
                    tc.verifyFalse(contains(basis, held), [c{1} ' ' g{1}]);
                end
                ratio = gbd.ui.str('val_q_ratio', g{1});
                tc.verifySubstring(L.(['basis_' g{1}])(L.arch == "M2"), ratio, g{1});
            end
            % no basis cites a document the repository does not hold, nor nests parentheses
            for text = [L.basis_tr; L.basis_en]'
                tc.verifyFalse(contains(text, {'tasarım belgesi', 'design document'}, 'IgnoreCase', true), text);
                tc.verifyEmpty(regexp(char(text), '\([^()]*\(', 'match', 'once'), text);
            end
            % the stage-level case by its name, and no raw identifier in any basis
            tc.verifySubstring(L.basis_tr(L.arch == "M4"), gbd.ui.str('val_case_pt6_ts1', 'tr'));
            tc.verifySubstring(L.basis_en(L.arch == "M4"), gbd.ui.str('val_case_pt6_ts1', 'en'));
            tc.verifyEmpty(regexp(char(strjoin([L.basis_tr; L.basis_en])), '[a-z]_[a-z0-9]', 'match', 'once'));
            tc.verifyEmpty(regexp(char(strjoin(L.basis_en)), '[ığşçöüİĞŞÇÖÜ]', 'match', 'once'));
        end

        function testSummaryCountsAndWorst(tc)
            % four rows by hand: two stage ratios of one example (-4 % passes, 12.5 % does
            % not), an unscored module of it (+2 %) and a planet count of another. A ratio
            % that is not published is not counted; a run without a design is
            V = rowsOf({ ...
                'a', 'ratio', 3.125, 3, -4, 1
                'a', 'module', 2.5, 2.55, 2, NaN
                'a', 'ratio', 4, 4.5, 12.5, 0
                'b', 'planets', 5, 5, 0, 1});
            T = gbd.validate.summary(V);
            tc.verifyEqual(T.Properties.VariableNames, ...
                {'example', 'quantity', 'scored', 'n', 'worst_pct', 'band_pct', 'passed'});
            tc.assertEqual(height(T), 3);
            tc.verifyEqual(T.example', ["a" "a" "b"]);
            tc.verifyEqual(T.quantity', ["ratio" "module" "planets"]);
            tc.verifyEqual(T.scored', [true false true]);
            tc.verifyEqual(T.n', [2 1 1]);
            tc.verifyEqual(T.worst_pct', [12.5 2 0]);
            tc.verifyEqual(T.band_pct', [10 NaN 0]);
            tc.verifyEqual(T.passed', [1 NaN 1]);
            more = rowsOf({'a', 'ratio', NaN, 5, NaN, NaN; 'c', 'design', NaN, NaN, NaN, 0; ...
                'c', 'verdict', NaN, NaN, NaN, 0});
            U = gbd.validate.summary([V; more]);
            tc.assertEqual(height(U), 4);
            tc.verifyEqual(U(1:3, :), T);
            tc.verifyEqual(U.quantity(4), "design");
            tc.verifyEqual([U.n(4), U.passed(4)], [1 0]);
            tc.verifyTrue(isnan(U.worst_pct(4)) && isnan(U.band_pct(4)));
            tc.verifyEqual(height(gbd.validate.summary(V([], :))), 0);
        end

        function testSummaryOfTheRuns(tc)
            % the summary of the live rows: the two stage ratios of the T56-A-1 within 10 % and
            % its number of planets as published, found by the app; both ratios of the PT6A
            % more than 10 % away, both planet counts as published
            T = gbd.validate.summary(tc.V);
            r = T(T.example == "t56_a1" & T.quantity == "ratio", :);
            tc.assertEqual(height(r), 1);
            tc.verifyEqual([r.n r.band_pct r.passed], [2 10 2]);
            app = tc.V.app(tc.V.example == "t56_a1" & tc.V.quantity == "ratio");
            tc.verifyEqual(r.worst_pct, max(abs(100 * (app ./ [3.125; 4] - 1))), 'RelTol', 1e-9);
            r = T(T.example == "t56_a1" & T.quantity == "planets", :);
            tc.verifyEqual([r.scored r.n r.passed], [1 1 1]);
            r = T(T.example == "pt6a_1971" & T.scored, :);
            tc.verifyEqual(r.quantity', ["ratio" "planets"]);
            tc.verifyEqual([r.n'; r.passed'], [2 2; 0 2]);
            % the propeller shaft of the T56 beside the published bore of its bearings,
            % compared and not scored
            r = tc.V(tc.V.quantity == "prop_shaft_d" & tc.V.example == "t56_a1" & tc.V.run == "forced", :);
            tc.verifyEqual(r.published, 125);
            tc.verifyTrue(isnan(r.pass));
            tc.verifyEqual(r.deviation_pct, 100 * (r.app / 125 - 1), 'RelTol', 1e-9);
        end

        function testTheRealPlanetCountIsFound(tc)
            % the lightest M1 design of the app has the 5 planets of the T56-A-1 by itself, so
            % the count is scored and no example has a second row with a count of the app's own
            % (testTheLabelRestsOnTheRealPlanetCount has a stand-in that differs). The mass stands beside that of
            % the T56-A-14 (562 lb), not scored
            F = tc.V(tc.V.example == "t56_a1" & tc.V.run == "forced", :);
            tc.verifyFalse(any(tc.V.run == "choice"));
            n = F(F.quantity == "planets", :);
            tc.verifyEqual([n.app n.published n.pass], [5 5 1]);
            m = F(F.quantity == "mass_family", :);
            tc.assertEqual(height(m), 1);
            tc.verifyEqual(m.published, 562 * 0.45359237, 'AbsTol', 1e-4);
            tc.verifyEqual(m.deviation_pct, 100 * (m.app / m.published - 1), 'RelTol', 1e-9);
            tc.verifyTrue(isnan(m.pass));
            x = F(F.quantity == "mass_layout", :);
            tc.assertEqual(height(x), 1);
            tc.verifyEqual([x.published x.deviation_pct], [m.published 100 * (x.app / m.published - 1)], 'RelTol', 1e-9);
            tc.verifyTrue(isnan(x.pass));
        end

        function testTheShaftsOfTheRealT56(tc)
            % the M1 design of the T56-A-1 with its propeller shaft carried as in the real box
            % (NASA TM-87014, PDF p. 21, Fig. 1): the parts of the difference add up, the nose
            % gets shorter, the two bearings stand further apart than in the app's nose, and the
            % bearing behind the planets goes round the shaft of the sun. The numbers are printed
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 't56_a1');
            reg.set('architecture', 'M1');
            res = gbd.run(reg);
            tc.assertTrue(res.ok);
            [L, in] = deal(res.R.best, res.R.in);
            x = gbd.validate.realShafts(L, in);
            fprintf(['T56-A-1, M1 %.1f kg: nose %.0f mm shorter -%.2f kg, coupling -%.2f kg, rear bearing (bore %.0f mm) ' ...
                '+%.2f kg, saved %.2f kg; span %.0f mm for %.0f mm\n'], gbd.arch.massOf(L), x.cut, x.nose, x.coupling, ...
                x.bore, x.rear, x.saved, x.span, x.span_app);
            tc.verifyEqual(x.saved, x.nose + x.coupling - x.rear, 'AbsTol', 1e-9);
            tc.verifyGreaterThan([x.cut x.nose x.coupling x.rear], 0);
            tc.verifyGreaterThan(x.span, x.span_app);
            tc.verifyGreaterThan(x.bore, L.mid.sh.d_o);
        end

        function testTheLabelRestsOnTheRealPlanetCount(tc)
            % a stand-in M1 that chooses 4 planets, far from the published ratios (3.125 and
            % 4), and with the 5 given comes to ratios of its own. Within 10 % the T56-A-1
            % validates M1; with one ratio outside it does not, and the basis names it. The
            % app's own choice changes neither
            near = gbd.validate.run('t56_a1', 'Catalog', planetStub([3.0 4.1]), 'Run', @gbd.run);
            far = gbd.validate.run('t56_a1', 'Catalog', planetStub([3.6 4.1]), 'Run', @gbd.run);
            tc.assertEqual(near.pass(near.run == "choice" & near.quantity == "ratio")', [0 0]);
            for c = {near, "validated", 1; far, "experimental", 0}'
                v = c{1}(c{1}.run == "forced" & c{1}.quantity == "verdict", :);
                tc.assertEqual(v.pass, c{3});
                L = gbd.validate.labels(c{1});
                tc.verifyEqual(L.arch', string({gbd.arch.catalog().code}));
                M = L(L.arch == "M1", :);
                tc.verifyEqual(M.label, c{2});
                tc.verifySubstring(M.basis_tr, v.source);
                tc.verifySubstring(M.basis_en, v.source_en);
                tc.verifySubstring(M.basis_en, 'The planet count of the real gearbox (5) was given');
                tc.verifySubstring(M.basis_en, 'has 4 planets and a calculated mass of 60.0 kg');
                tc.verifySubstring(M.basis_en, 'With 5 planets this mass is 70.0 kg');
                tc.verifySubstring(M.basis_tr, 'NASA TM-87014');
                tc.verifySubstring(M.basis_en, 'NASA TM-87014');
                missed = sprintf(gbd.ui.str('val_forced_fail', 'en'), ...
                    sprintf(gbd.ui.str('val_row_stage', 'en'), gbd.ui.str('val_q_ratio', 'en'), 1));
                tc.verifyEqual(contains(M.basis_en, missed), c{3} == 0);
            end
        end

        function testPt6aRunsWithPlainBearings(tc)
            % the PT6A runs on plain planet bearings. Its forced run gives a design whose
            % stage ratios are compared, or its reason in the words of the plain bearing:
            % the mean pressure, no life and no roller. The rows are those of the record
            % (testRunsMatchTheRecord)
            F = tc.V(tc.V.example == "pt6a_1971" & tc.V.run == "forced", :);
            d = F(F.quantity == "design", :);
            if isempty(d)
                r = F(F.quantity == "ratio", :);
                tc.verifyEqual(height(r), 2);
                tc.verifyFalse(any(isnan(r.deviation_pct)));
            else
                tc.verifyEqual(d.pass, 0);
                verifySays(tc, d.source_en, {'planet', 'bearing', 'pressure'});
                tc.verifySubstring(d.source_en, 'p_m,st,1 = ');
                tc.verifySubstring(d.source_en, '> 7 MPa');
                verifySays(tc, d.source, {'planet', 'basınç'});
                tc.verifyFalse(contains(d.source_en, {'L_10', 'life', 'roller'}));
                tc.verifyFalse(contains(d.source, {'L_10', 'ömr', 'makara'}));
            end
        end

        function testLabelFollowsTheRule(tc)
            % the rule by itself: an architecture is 'validated' only when an example passes
            % its free and its forced run. M2 follows it like the others
            R = record('validation.csv', {'stage', 'published', 'app', 'deviation_pct', 'pass'});
            for c = {'M1', 'M2', 'M3'; 't56_a1', 'pt6a_1971', 'ct7_9'}
                v = R.pass(R.example == c{2} & R.quantity == "verdict");
                tc.assertNumElements(v, 2, c{1});
                tc.verifyEqual(strcmp(gbd.arch.label(c{1}).label, 'validated'), ...
                    all(v == 1) && isempty(gbd.validate.loosened(c{2})), c{1});
            end
        end

        function testALoosenedLimitGivesNoLabel(tc)
            % the PT6A comes with an oil outlet limit of 120 °C instead of 100 °C, an
            % assumption without which M2 gives no design: it is named, and M2 stays
            % experimental whatever its runs give. The other examples keep every default
            tc.verifyEqual({gbd.validate.loosened('pt6a_1971').id}, {'T_oil_out_C'});
            for id = {'study_t700', 't56_a1', 'ct7_9'}
                tc.verifyEmpty(gbd.validate.loosened(id{1}), id{1});
            end
            tc.verifyEqual(gbd.arch.label('M2').label, 'experimental');
        end

        function testMassBoundIsShownAsABound(tc)
            % the published mass of the CT7-9B gearbox is an upper bound (365.1 - 194.6 kg):
            % a row of its forced run with the bound and the total mass of the design, no
            % deviation and no verdict
            r = tc.V(tc.V.quantity == "mass_bound", :);
            tc.assertEqual(height(r), 1);
            tc.verifyEqual([r.example r.run r.unit], ["ct7_9" "forced" "kg"]);
            tc.verifyEqual(r.published, 365.1 - 194.6, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(r.app, 0);
            tc.verifyTrue(isnan(r.deviation_pct) && isnan(r.pass));
            tc.verifySubstring(r.source, 'Yalnız üst sınır');
            verifySays(tc, r.source_en, {'only', 'upper bound'});
            tc.verifyEqual(contains(r.source_en, 'above this bound'), r.app > r.published);
            tc.verifyEqual(contains(r.source, 'bu sınırın üstünde'), r.app > r.published);
            T = gbd.validate.summary(tc.V);
            t = T(T.quantity == "mass_bound", :);
            tc.verifyEqual([t.n t.scored], [1 0]);
            tc.verifyTrue(isnan(t.worst_pct) && isnan(t.band_pct) && isnan(t.passed));
        end

        function testCompareHandCases(tc)
            [dev, pass] = gbd.validate.compare('ratio', 3.0, 3.125);
            tc.verifyEqual(dev, -4, 'AbsTol', 1e-12); tc.verifyEqual(pass, 1);   % 100 (3.0 - 3.125)/3.125; |-4| <= 10
            [dev, pass] = gbd.validate.compare('ratio', 4.5, 4);
            tc.verifyEqual(dev, 12.5, 'AbsTol', 1e-12); tc.verifyEqual(pass, 0);  % 100 (4.5 - 4)/4
            [~, pass] = gbd.validate.compare('ratio', 4.4, 4); tc.verifyEqual(pass, 1);   % 10 % is within
            [~, pass] = gbd.validate.compare('planets', 4, 5); tc.verifyEqual(pass, 0);
            [dev, pass] = gbd.validate.compare('planets', 5, 5);
            tc.verifyEqual([dev, pass], [0 1]);
            [~, pass] = gbd.validate.compare('paths', 2, 2); tc.verifyEqual(pass, 1);
            % compared, not scored: a deviation without a verdict
            [dev, pass] = gbd.validate.compare('z_s', 30, 27);
            tc.verifyEqual(dev, 100 * 3 / 27, 'AbsTol', 1e-12); tc.verifyTrue(isnan(pass));
            [dev, pass] = gbd.validate.compare('ratio_total', 15, 15.07246377);
            tc.verifyEqual(dev, 100 * (15 - 15.07246377) / 15.07246377, 'AbsTol', 1e-12);
            tc.verifyTrue(isnan(pass));
            % a published 0 (the helix angle of a spur stage) gives no deviation
            [dev, pass] = gbd.validate.compare('helix_angle', 0, 0);
            tc.verifyTrue(isnan(dev)); tc.verifyTrue(isnan(pass));
            % an upper bound: neither
            [dev, pass] = gbd.validate.compare('mass_bound', 100, 170.5);
            tc.verifyTrue(isnan(dev)); tc.verifyTrue(isnan(pass));
            % a value not published: neither
            [dev, pass] = gbd.validate.compare('ratio', 3.2, NaN);
            tc.verifyTrue(isnan(dev)); tc.verifyTrue(isnan(pass));
        end

        function testCT7CannotPassTheForcedRun(tc)
            % the CT7-9 publishes its paths and its overall ratio but no stage ratio: its
            % forced run fails with that reason even when every scored row passes
            F = tc.V(tc.V.example == "ct7_9" & tc.V.run == "forced", :);
            v = F(F.quantity == "verdict", :);
            tc.assertEqual(height(v), 1);
            tc.verifyEqual(v.pass, 0);
            tc.verifyEqual(char(v.source), gbd.ui.str('val_no_stage_ratio', 'tr'));
            tc.verifyEqual(char(v.source_en), gbd.ui.str('val_no_stage_ratio', 'en'));
            verifySays(tc, char(v.source_en), {'published', 'ratio', 'no'});
            tc.verifyTrue(all(isnan(F.published(F.quantity == "ratio"))));
            tc.verifyEqual(F.source(F.quantity == "ratio")', repmat(string(gbd.ui.str('val_no_data', 'tr')), 1, 2));
            tc.verifyEqual(F.pass(F.quantity == "paths"), 1);       % two paths, as published
        end

        function testTurboshaftStageGivesNoLabel(tc)
            % the stage-level check has no verdict. The rules of M4 at 33000/6230 rpm
            % give the published set (17/28/73, three planets), but no set of the window
            % sizes: at 33000 rpm the roller planet bearing of the app falls short of
            % its mission life (the real planets run on plain bearings), so the check
            % is one row 'design' that names the set nearest to passing and its bearing
            % life against the limit
            P = tc.V(tc.V.run == "partial", :);
            tc.assertNotEmpty(P);
            tc.verifyEqual(unique(P.example), "pt6_ts1");
            tc.verifyEqual(unique(P.arch), "M4");
            tc.verifyFalse(any(P.quantity == "verdict"));
            i_t = 33000 / 6230;                                 % SAE 630042, Table 1, PDF p. 3
            sets = gbd.arch.stage.planetarySets(gbd.arch.m4.ranges(), i_t * [0.995 1.005], [3 4 5], 1.0);
            tc.verifyTrue(any([sets.zs] == 17 & [sets.zp] == 28 & [sets.zr] == 73 & [sets.N] == 3));
            tc.assertEqual(height(P), 1);
            tc.verifyEqual(P.quantity, "design");
            tc.verifyEqual(P.pass, 0);
            verifySays(tc, char(P.source_en), {'none', numel(sets)});
            tc.verifySubstring(char(P.source_en), 'L_nm');       % the life with tilt, clearance and oil
            tc.verifySubstring(char(P.source), sprintf('%d diş sayısı bileşiminin hiçbiri', numel(sets)));
            tc.verifySubstring(char(P.source_en), '(limit ≥ 8,000 h)');      % numbers as the app writes them
            tc.verifySubstring(char(P.source), '(sınır ≥ 8.000 h)');
        end

        function testFailedRunIsRecordedNotRaised(tc)
            V = gbd.validate.run('t56_a1', 'Catalog', stubCatalog(struct('code', 'M1', 'fail', 'noset')));
            F = V(V.run == "forced", :);
            tc.verifyEqual(F.quantity', ["design" "verdict"]); tc.verifyTrue(isnan(F.app(1))); tc.verifyEqual(F.pass', [0 0]);
            tc.verifyEqual(F.source(1), "takım yok");                % the message of the run
            tc.verifyEqual(F.source_en(1), "no tooth set");
            tc.verifyEqual(V.pass(V.run == "free" & V.quantity == "verdict"), 0);
            tc.verifyTrue(isnan(V.app(V.run == "free" & V.quantity == "rank")));
            tc.verifyEqual(V.app(V.run == "free" & V.quantity == "n_ranked"), 0);
            tc.verifyError(@() gbd.validate.run('study_t700'), 'gbd:validate:unknown');
        end

        function testFreeRunLeavesEveryLayoutRequirementFree(tc)
            % the free run gives no requirement that screens or removes an architecture
            % by its layout: like the axis, the direction of rotation and the least axis
            % offset are left free. With a direction the stand-in M1 does not turn and a
            % least offset its design does not reach, entered on top of the example, the
            % free run still ranks the real architecture (M1, the lighter) first of two
            C = stubCatalog(struct('code', {'M1', 'M3'}, 'rotation', {'opposite', 'same'}, ...
                'offset', {200, 200}, 'mass', {50, 60}));
            V = gbd.validate.run('t56_a1', 'Catalog', C, ...
                'Entered', {'prop_rotation', 'same'; 'offset_min_mm', 500}, 'Run', @gbd.run);
            F = V(V.run == "free", :);
            tc.verifyEqual(F.app(F.quantity == "rank"), 1);
            tc.verifyEqual(F.app(F.quantity == "n_ranked"), 2);
            tc.verifyEqual(F.pass(F.quantity == "verdict"), 1);
            % the forced run keeps them, and gives no design under them
            P = V(V.run == "forced", :);
            tc.verifyEqual(P.pass(P.quantity == "verdict"), 0);
        end

        function testStageLevelCheckKeepsThePitchLineSpeedLimit(tc)
            % the stage-level check takes the lightest set within the pitch line speed
            % limit of the architecture, not the lightest that sizes: a lighter set at
            % 120 m/s gives way to a heavier one at 80 m/s; when every set runs too fast,
            % none is taken and the one nearest to the limit is named with v_sp
            sets = struct('zs', {20, 30}, 'zp', {30, 40}, 'zr', {80, 110}, 'N', {3, 3});
            v = [120 80];
            m = [10 12];
            k = @(t) find([sets.zs] == t.zs);
            sizeOf = @(t) deal(struct('r_sp', struct('v', v(k(t)))), []);
            massOf = @(t, s) m(k(t));
            [best, near] = gbd.validate.lightestSet(sets, sizeOf, massOf, 100);
            tc.assertNotEmpty(best);
            tc.verifyEqual(best.t.zs, 30);
            tc.verifyEqual(best.mass, 12);
            tc.verifyEqual(near.t.zs, 20);
            tc.verifyEqual(near.why.reading.name, 'v_sp');
            v = [120 110];
            sizeOf = @(t) deal(struct('r_sp', struct('v', v(k(t)))), []);
            [best, near] = gbd.validate.lightestSet(sets, sizeOf, massOf, 100);
            tc.verifyEmpty(best);
            tc.verifyEqual(near.t.zs, 30);
            tc.verifyEqual(near.why.reading.value, 110);
            tc.verifyEqual(near.why.reading.limit, 100);
        end

        % ---- beside the validation
        function testDeriveMatchesTheRegistry(tc)
            % the derived values computed without a registry are those of a registry
            reg = studyRegistry();
            S = reg.toStruct();
            defs = gbd.params.definitions();
            ids = {defs(strcmp({defs.kind}, 'derived')).id};
            D = gbd.params.derive(rmfield(S, ids));
            for id = ids
                tc.verifyEqual(D.(id{1}), S.(id{1}), id{1});
            end
            % and outside the ranges of a registry: the turboshaft's 6230 rpm
            S.n_prop_rpm = 6230;
            D = gbd.params.derive(S);
            tc.verifyEqual(D.i_total, S.n_out_rpm / 6230, 'RelTol', 1e-15);
        end

        function testTheStudyScalesWithItsPower(tc)
            % the study at half, once and twice its power: the mass of the selected design
            % rises with the power, its parts add up to its total, and the selection has
            % the row of every group of planet counts
            m = zeros(1, 3);
            k = 0;
            for f = [0.5 1 2]
                S = gbd.lib.studyCase();
                [S.P_TO_kW, S.P_MC_kW] = deal(f * 895);
                res = gbd.run(S);
                tc.assertTrue(res.ok, res.message_en);
                k = k + 1;
                M = res.R.best.mass;
                m(k) = M.total;
                parts = rmfield(M, intersect(fieldnames(M), {'total', 'drawn', 'prop_shaft'}));     % the shafts have the propeller shaft
                tc.verifyEqual(sum(cellfun(@(x) x, struct2cell(parts))), M.total, 'RelTol', 1e-12, num2str(f));
                sel = entryOf(res.trace, 'select');
                for N = S.planet_counts
                    tc.verifyTrue(any(strcmp(sel.outputs.name, sprintf('m_total,N=%d', N))), sprintf('%g N=%d', f, N));
                end
            end
            tc.verifyTrue(all(diff(m) > 0), mat2str(m, 5));
        end

        function testIsoPathAgainstAWorkedExample(tc)
            % the contact stress of the design's ISO 6336 path (legacy iso6336_lite)
            % against Example 4 of PD ISO/TR 6336-30:2022 (4.6, a spur case-carburized
            % pair, Tables 9 and 10, PDF pp. 30-33): z = 17/108, m_n = 8 mm, alpha_n = 20
            % deg, b = 100 mm, T_1 = 9000 N m at 360 rpm, K_A = K_gamma = K_v = K_Halpha
            % = 1, K_Hbeta = 1.18, Z_E = 189.81. The example's profile shifts are
            % +0.1/-0.1: their sum is zero, so the centre distance (500 mm), the
            % pitch-point contact and Z_H stay those of the design's unshifted pair, and
            % only the tip diameters differ (154.60 and 878.40 mm against 152 and 880 mm):
            % the geometry takes the example's, with the transverse contact ratio they
            % give (1.70), before the rating.
            % Bending is not compared: the design's root model (Y_FS with Y_eps, load at
            % the tip) is not the example's method B.
            g = gear_geometry(17, 108, 8, 0, 100, false, 20);
            g.da1 = 154.60;                                                  % Table 9
            g.da2 = 878.40;
            g.eps_alpha = (sqrt(g.da1^2 - g.db1^2)/2 + sqrt(g.da2^2 - g.db2^2)/2 - g.a*sin(g.alpha_t)) ...
                / (pi*g.mn*cos(g.alpha_t));
            tc.assertEqual(g.eps_alpha, 1.70, 'AbsTol', 0.005);             % eps_alpha, Table 10: the geometry
            f = struct('KA', 1, 'Kv', 1, 'KHb', 1.18, 'KHa', 1, 'Kgam', 1, 'ZNT', 0.91, 'YNT', 0.89, ...
                'ZLvR', 1.05 * 0.97 * 0.96, 'ZE', 189.81, 'sHlim1', 1500, 'sHlim2', 1500, ...
                'sFlim1', 500, 'sFlim2', 500, 'YM1', 1, 'YM2', 1);
            r = iso6336_lite(g, 9000, 360, f);
            tc.verifyEqual(g.a, 500, 'AbsTol', 1e-9);                       % Table 9
            tc.verifyEqual(r.Ft, 132353, 'AbsTol', 0.5);                    % F_t, Table 10
            tc.verifyEqual(r.v, 2.56, 'AbsTol', 0.005);                     % v_w
            tc.verifyEqual(r.Z_H, 2.49, 'AbsTol', 0.005);                   % Z_H
            tc.verifyEqual(r.Z_eps, 0.88, 'AbsTol', 0.005);                 % Z_eps
            tc.verifyEqual(r.sigma_H, 1392 * sqrt(1.18), 'RelTol', 0.01);   % sigma_H0 sqrt(K_Hbeta) = 1512, the wheel's sigma_H (Z_D = 1)
            tc.verifyEqual(r.Z_B, 1.07, 'AbsTol', 0.005);                   % Z_B
            tc.verifyEqual(r.S_H1, 0.83, 'RelTol', 0.02);                   % S_H of the pinion
        end
    end
end

function C = planetStub(u)
% A catalog of one stand-in M1 that takes 4 planets when it may, with ratios far from those
% of the T56-A-1, and with another number given the stage ratios u.
C = stubCatalog(struct('code', 'M1'));
plain = C.run;
C.run = @(S, rec, varargin) planetRun(S, rec, plain, u);
end

function [R, ok, msg, msg_en] = planetRun(S, rec, plain, u)
% The run of the stand-in (planetStub): its design as the validation reads one of M1.
[R, ok, msg, msg_en] = plain(S, rec);
[n, m] = deal(4, 60);
if ~ismember(4, S.planet_counts)
    [n, m] = deal(S.planet_counts(1), 70);
else
    u = [2 6];
end
L = R.best;
L.mass.total = m;
L.key.mass = m;
L.t = struct('z1', 1000, 'z2', round(1000 * u(1)), 'zs', 1000, 'zp', 1, 'zr', round(1000 * (u(2) - 1)), 'N', n);
L.s1 = struct('mn', 4);
L.s2 = struct('m', 3, 'b', 90);
R.in = struct('beta1', 0, 'alpha_n', 20);
[R.best, R.designs, R.best_N] = deal(L, L, {L});
end

function V = rowsOf(c)
% Validation rows by hand from the cells {example, quantity, published, app, deviation, pass}.
V = cell2table(c, 'VariableNames', {'example', 'quantity', 'published', 'app', 'deviation_pct', 'pass'});
V.example = string(V.example);
V.quantity = string(V.quantity);
end

function T = record(name, numericVars)
% A file of the record in data/, read as the app reads its libraries.
root = fileparts(fileparts(mfilename('fullpath')));
T = gbd.lib.readLibrary(fullfile(root, 'data', name), numericVars);
for v = T.Properties.VariableNames(~ismember(T.Properties.VariableNames, numericVars))
    T.(v{1})(ismissing(T.(v{1}))) = "";
end
end
