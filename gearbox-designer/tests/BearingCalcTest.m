classdef BearingCalcTest < matlab.unittest.TestCase
    %BEARINGCALCTEST The rolling bearing calculator: ISO 281 rating life with a_ISO,
    %   static safety after ISO 76 and the catalogue selector (gbd.calc.bearing).
    %
    %   Independent checks: the worked examples of the Koyo/JTEKT page "Bearing life"
    %   (https://www.jtekt.co.jp/products/bearing/en/support/bearing-knowledge/5-7000.html,
    %   read 2026-12-08), Examples 2, 3 and 6. The simplified a_ISO relations of
    %   ISO 281:2007, 9.3.3.4, Equations (31) to (36), are checked by hand values: neither
    %   ISO 281 nor ISO/TR 1281-2 gives a worked a_ISO example, and Example 3 of the page
    %   reads its a_ISO (7.7) from the maker's own diagram with a fatigue load limit it does
    %   not state.

    methods (Test)
        function testHeatTakesFromTheRating(tc)
            % 0.95 at 175 °C and 0.90 at 200 °C (NSK), nothing of M50
            f = @gbd.calc.bearing.heatFactor;
            tc.verifyEqual(f([20 150 175 200 250 300], 'S1'), [1 1 0.95 0.90 0.75 0.75], 'AbsTol', 1e-12);
            tc.verifyEqual(f([187.5 NaN], 'normal'), [0.925 NaN], 'AbsTol', 1e-12);
            tc.verifyEqual(f([175 260], 'M50'), [1 1]);
            % a roller bearing whose second step runs at 200 °C: it does as much harm as with a load
            % 1/0.9 times as large, L10 = (C/P)^(10/3) by hand
            b = struct('type', 'cyl_roller', 'C', 1e5, 'C0', 1e5, 'Pu', 12000, 'f0', NaN, 'd', 50, 'D', 90, 'n_lim', NaN);
            L = struct('spectrum', [0.5 1e4 0; 0.5 1e4 0], 'n', 1000, 'Fr0', 1e4, 'Fa0', 0, 'kos', 1, ...
                'L10req', 1000, 's0min', 1, 'a1', 1, 'ec', 0.5, 'nu', 10);
            cold = gbd.calc.bearing.life(b, L);
            L.ft = f([100; 200], 'S1');
            hot = gbd.calc.bearing.life(b, L);
            tc.verifyEqual(hot.L10, 10^(10 / 3) / (0.5 + 0.5 * 0.9^(-10 / 3)), 'RelTol', 1e-12);
            tc.verifyEqual(hot.Lnm_h / cold.Lnm_h, 1 / (0.5 + 0.5 * 0.9^(-10 / 3)), 'RelTol', 1e-12);
            tc.verifyEqual([hot.P_eq, hot.s0], [cold.P_eq, cold.s0]);
            L.ft = f([200; 200], 'M50');
            tc.verifyEqual(gbd.calc.bearing.life(b, L).Lnm_h, cold.Lnm_h);
        end


        function testBasics(tc)
            S = gbd.calc.bearing.spec();
            bad = struct('field', {'n_rpm', 'd_mm', 'L10req_h', 's0min'}, ...
                'value', {[], 0, NaN, -1});
            verifyCalcBasics(tc, S, @gbd.calc.bearing.compute, bad);
        end

        function testThreeStates(tc)
            % the static safety of the bearing of the check mode
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.brg_mode = 'check';
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'static').state, 'pass');
            heavy = in;
            heavy.Fr0_N = 20000;
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(heavy), 'static').state, 'finding');
            missing = in;
            missing.C0_N = [];
            c = checkOf(gbd.calc.bearing.compute(missing), 'static');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'C0_N'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.bearing.spec();
            base = gbd.calc.defaults(S);

            % time shares that do not add up to 100 %
            in = base;
            t = [in.load_spectrum; in.load_spectrum];
            t.share_pct = [60; 30];
            in.load_spectrum = t;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'load_spectrum', 'bearing_spectrum_sum', 'warning');
            directed(tc, w, 'artır', 'Raise', 100);

            % axial load on a cylindrical roller bearing
            in = base;
            in.brg_type = 'cyl_roller';
            in.load_spectrum.Fa_N = 1000;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'load_spectrum', 'bearing_roller_axial', 'warning');
            directed(tc, w, 'dört noktalı', 'four-point', 0);
            verifySays(tc, {w.msg_tr, w.msg_en}, {1000, 'NU'});

            % no fatigue load limit given: the estimate of ISO 281:2007, B.3.3 (C0/22)
            in = base;
            in.brg_mode = 'check';
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'Cu_N', 'bearing_cu_estimated', 'info');
            verifySays(tc, {w.msg_tr, w.msg_en}, {24000 / 22, 'ISO 281'});

            % an oil too thin at 200 °C: the viscosity ratio below 0.1
            in = base;
            in.Top_C = 200;
            theWarning(tc, gbd.calc.bearing.compute(in), 'Top_C', 'bearing_kappa_low', 'warning');
            in.brg_mode = 'check';
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'Top_C', 'bearing_kappa_low', 'warning');
            % the temperature at which kappa is 0.1 for the 6308 of the page (D_pw 65 mm)
            nuMin = 0.1 * gbd.calc.bearing.ratedViscosity(800, 65);
            Tmax = fzero(@(T) gbd.calc.shared.walther(24.2, 4.97, T) - nuMin, [40, 200]);
            directed(tc, w, 'azalt', 'Reduce', floor(Tmax));
            % the oil it asks for is thick enough, and both values stand in the message
            tc.verifyGreaterThanOrEqual(str2double(extractBetween(w.action_en, 'at least ', ' mm²/s')), nuMin);
            verifySays(tc, {w.msg_tr, w.msg_en}, {0.1, 10 * nuMin, gbd.calc.shared.walther(24.2, 4.97, 200)});

            % the four-point bearing: ISO 76 against the design's P0 = Fa
            in = base;
            in.brg_type = 'four_point';
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'Fa0_N', 'bearing_qj_design_p0', 'info');
            verifySays(tc, {w.msg_tr, w.msg_en}, {0.58, 1.72, 'ISO 76'});

            % a life below the requirement in the check mode
            in = base;
            in.brg_mode = 'check';
            in.L10req_h = 1e6;
            out = gbd.calc.bearing.compute(in);
            w = theWarning(tc, out, 'C_N', 'bearing_life_short', 'warning');
            verifySays(tc, {w.msg_tr, w.msg_en}, {out.headline.value, 1e6});
            directed(tc, w, 'Daha büyük', 'larger bearing', []);
            % a bearing with the rating it names reaches the life
            in.C_N = str2double(strrep(extractBetween(w.action_en, 'at least ', ' N'), ',', ''));
            in.Cu_N = in.C0_N / 22;                 % known: without it the life would not pass
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, 'pass');
            in.C_N = 0.98 * in.C_N;
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, 'finding');
        end

        function testNoFitLeadsWithABiggerBearing(tc)
            % A life no bearing of the bore reaches: the action first names the first larger
            % bore at which a bearing of the catalogue is enough, then relaxing the
            % requirement, where the life reached is not far below it.
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.L10req_h = 4e5;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            w = theWarning(tc, out, 'L10req_h', 'bearing_no_fit', 'warning');
            T = gbd.calc.bearing.catalog();
            next = str2double(extractBetween(w.action_en, 'for this duty is ', ' mm'));
            larger = in;
            for bore = reshape(unique(T.d(T.type == string(in.brg_type) & T.d > in.d_mm & T.d <= next)), 1, [])
                larger.d_mm = bore;                 % enough at the bore named, not below it
                found = gbd.calc.bearing.compute(larger);
                tc.verifyEqual(~strcmp(found.pick.result, 'none'), bore == next, sprintf('%g mm', bore));
            end
            verifySays(tc, {w.action_tr, w.action_en}, {found.pick.designation});
            d = S.inputs(strcmp({S.inputs.id}, 'd_mm'));
            tc.verifyTrue(startsWith(w.action_tr, ['“' d.label_tr '”']), w.action_tr);
            tc.verifyTrue(startsWith(w.action_en, ['Raise “' d.label_en '”']), w.action_en);
            tc.verifySubstring(w.action_tr, [gbd.ui.fmt(next, 'tr') ' mm']);
            tc.verifySubstring(w.action_en, [gbd.ui.fmt(next, 'en') ' mm']);
            directed(tc, w, 'artır', 'Raise', []);
            directed(tc, w, 'azalt', 'reduce', []);
            tc.verifyLessThan(strfind(w.action_tr, 'artır'), strfind(w.action_tr, 'azalt'));
            tc.verifyLessThan(strfind(w.action_en, 'Raise'), strfind(w.action_en, 'reduce'));
            % the summary says that none was found and why
            verifySays(tc, out.summary_tr, {'bulunamadı', numel(T.d(T.type == "deep_groove")), 4e5});
            verifySays(tc, out.summary_en, {'No bearing was found', numel(T.d(T.type == "deep_groove")), 4e5});
            in.L10req_h = 1e6;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'L10req_h', 'bearing_no_fit', 'warning');
            tc.verifyFalse(contains(w.action_en, 'reduce'), w.action_en);
        end

        function testBoreOutsideTheCatalogueNeverAdvisesASmallerBore(tc)
            % A bore the type's catalogue lacks: the action names the catalogue's bores,
            % read from it, and a bore not below the shaft's, the smallest above it; above
            % the largest bore it says that no catalogue bearing fits, with no bore to enter.
            S = gbd.calc.bearing.spec();
            T = gbd.calc.bearing.catalog();
            for type = {'deep_groove', 'cyl_roller', 'four_point', 'angular_40'}
                in = gbd.calc.defaults(S);
                in.brg_type = type{1};
                bores = unique(T.d(T.type == string(type{1})));
                gaps = setdiff(ceil(bores(1)):floor(bores(end)), bores);
                tc.assertNotEmpty(gaps, type{1});
                range = {sprintf('%s ile %s mm', gbd.ui.fmt(bores(1), 'tr'), gbd.ui.fmt(bores(end), 'tr')), ...
                    sprintf('between %s and %s mm', gbd.ui.fmt(bores(1), 'en'), gbd.ui.fmt(bores(end), 'en'))};
                % inside the range, a bore the catalogue lacks: the next bore above it
                in.d_mm = gaps(end);
                out = gbd.calc.bearing.compute(in);
                gbd.calc.validateOut(out, S);
                w = theWarning(tc, out, 'd_mm', 'bearing_no_fit', 'warning');
                next = min(bores(bores > in.d_mm));
                tc.verifySubstring(w.action_tr, range{1}, type{1});
                tc.verifySubstring(w.action_en, range{2}, type{1});
                tc.verifySubstring(w.action_tr, sprintf('Örneğin %s mm', gbd.ui.fmt(next, 'tr')), type{1});
                tc.verifySubstring(w.action_en, sprintf('Choose %s mm, for example', gbd.ui.fmt(next, 'en')), type{1});
                w.action_tr = regexprep(w.action_tr, ' O delikte .* uygun görünüyor\.', '');     % the bearing
                w.action_en = regexprep(w.action_en, ' At that bore .* looks suitable\.', '');
                verifyNumbers(tc, w, [bores(1), bores(end), in.d_mm, next], type{1});
                % the check of the axial load is named for its type, also without a bearing
                keys = {'axial_most', 'chk_axial', 'axial_least', 'axial_least'};
                key = keys{strcmp(type{1}, {'deep_groove', 'cyl_roller', 'four_point', 'angular_40'})};
                tc.verifyEqual(checkOf(out, 'axial').label_en, gbd.ui.str(['bearing_' key], 'en'), type{1});
                % above the largest bore: no catalogue bearing fits, no bore is offered
                in.d_mm = bores(end) + 5;
                out = gbd.calc.bearing.compute(in);
                gbd.calc.validateOut(out, S);
                w = theWarning(tc, out, 'd_mm', 'bearing_no_fit', 'warning');
                tc.verifySubstring(w.action_tr, range{1}, type{1});
                tc.verifySubstring(w.action_en, range{2}, type{1});
                tc.verifySubstring(w.action_tr, 'hepsi', type{1});
                verifySays(tc, w.action_en, {'All are smaller', 'bearing'}, type{1});
                tc.verifyFalse(contains(w.action_tr, 'Örneğin'), [type{1} ': ' w.action_tr]);
                tc.verifyFalse(contains(w.action_en, 'for example'), [type{1} ': ' w.action_en]);
                verifyNumbers(tc, w, [bores(1), bores(end), in.d_mm], type{1});
            end
        end

        function testNoLoadReadsNoBound(tc)
            % a bearing without load (the idler QJ of M3, a spur shaft without thrust: its
            % design set has no load in any step) has a life without bound: its life check
            % and the summary read "no load: no bound", never a life of Inf hours and never
            % a life that "could not be computed"; in the selector and in the check mode
            S = gbd.calc.bearing.spec();
            for mode = {'select', 'check'}
                in = gbd.calc.defaults(S);
                if strcmp(mode{1}, 'check')
                    in = koyo6308();
                end
                in.load_spectrum.Fr_N(:) = 0;
                in.load_spectrum.Fa_N(:) = 0;
                out = gbd.calc.bearing.compute(in);
                gbd.calc.validateOut(out, S);
                life = checkOf(out, 'life');
                tc.verifyEqual(life.state, 'not_evaluated', mode{1});
                verifySays(tc, life.reason_en, {{'no load', 'without load', 'not loaded'}});
                verifySays(tc, life.reason_tr, {'yok', 'sınır'});
                verifySays(tc, out.summary_en, {{'no load', 'without load', 'not loaded'}});
                verifySays(tc, out.summary_tr, {'yok', 'sınır'});
                tc.verifyFalse(contains(out.summary_en, 'Inf'), out.summary_en);
                tc.verifyFalse(contains(out.summary_en, 'could not be calculated'), out.summary_en);
                tc.verifyFalse(contains(out.summary_tr, 'hesaplanamadı'), out.summary_tr);
            end
        end

        function testNoRatedLifeLeavesTheSelectionOpen(tc)
            % An oil too thin at 200 °C: kappa < 0.1, no candidate's life can be rated, so
            % the page does not say that no bearing fits.
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.Top_C = 200;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'candidates').state, 'not_evaluated');
            tc.verifyTrue(isnan(out.headline.value));
            tc.verifyNotEqual(out.headline.state, 'pass');
            % the open headline: the life of a bearing, no value
            tc.verifyEqual(out.headline.label_tr, gbd.ui.str('bearing_headline_open', 'tr'));
            tc.verifyEqual(out.headline.label_en, gbd.ui.str('bearing_headline_open', 'en'));
            life = checkOf(out, 'life');
            tc.verifyEqual(life.state, 'not_evaluated');
            tc.verifySubstring(out.summary_tr, life.reason_tr);
            tc.verifySubstring(out.summary_en, life.reason_en);
            tc.verifyEmpty(warningsOn(out, 'n_rpm'));
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'bearing_no_fit')));
        end

        function testRowSymbolsTypeset(tc)
            % a symbol with several subscripts is written in TeX, so each typesets whole
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.brg_mode = 'check';
            out = gbd.calc.bearing.compute(in);
            x = out.rows(strcmp({out.rows.id}, 'x'));
            tc.verifyEqual(gbd.ui.symbolHtml(x.symbol), 'e<sub>C</sub> C<sub>u</sub>/P');
            for r = reshape(out.rows, 1, [])
                tex = any(r.symbol == '{') || any(r.symbol == '\');
                if ~tex
                    % a plain symbol: one subscript after its one underscore
                    tc.verifyLessThanOrEqual(sum(r.symbol == '_'), 1, r.id);
                    tc.verifyFalse(any(r.symbol == ' '), r.id);
                end
            end
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.bearing.spec();
            out = gbd.calc.bearing.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(out.headline.value, 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(out.headline.value, 'en'));
        end

        function testSummaryOfABearingEntered(tc)
            % enough, not enough, or not known; both lives stand in it with what parts them
            in = koyo6308();
            in.L10req_h = 5000;                     % reached whatever the Cu is
            out = gbd.calc.bearing.compute(in);
            verifySays(tc, {out.summary_tr, out.summary_en}, {out.headline.value, in.L10req_h, ...
                rowValue(out, 'L10h'), rowValue(out, 's0')});
            tc.verifyTrue(startsWith(out.summary_tr, 'Girilen rulman bu yüke ve devre yeter.'));
            tc.verifyEqual([out.headline.limit, out.headline.value > in.L10req_h], [in.L10req_h, 1]);
            in.C_N = 5000;
            tc.verifyTrue(startsWith(gbd.calc.bearing.compute(in).summary_en, ...
                'The bearing entered is not enough for this. What fails: life.'));
            % a life that is long enough does not hide that the speed is too high
            in = koyo6308();
            [in.n_rpm, in.DNmax] = deal(3000, 1e5);  % d n k_os = 132,000
            out = gbd.calc.bearing.compute(in);
            tc.verifyGreaterThan(out.headline.value, in.L10req_h);
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', 'Uygun olmayan: DN değeri.', ...
                'en', 'What fails: DN value.')});
            in = koyo6308();                        % 12,000 h: the Cu decides
            tc.verifyTrue(startsWith(gbd.calc.bearing.compute(in).summary_en, 'It is not possible to say'));
            in.nlim_rpm = 500;                      % faster than its catalogue: not enough
            tc.verifyTrue(startsWith(gbd.calc.bearing.compute(in).summary_en, 'The bearing entered is not enough'));
        end

        function testLifeOnAnEstimatedFatigueLimitNeverPasses(tc)
            % A bearing entered without its Cu: the life rests on the estimate of ISO 281. It
            % passes only when it is long enough with Cu = 0 too (a_ISO = 0.1, by hand);
            % otherwise the page waits for the maker's value, and passes with it. For e_C = 0
            % Cu does not count.
            in = koyo6308();
            out = gbd.calc.bearing.compute(in);
            least = 0.1 * rowValue(out, 'L10h');                         % 5,075 h
            [~, shown] = gbd.calc.shared.advised(least, 'down');
            estimate = rowValue(out, 'Lnm_h');
            tc.assertGreaterThan(estimate, 1.1 * least);
            in.L10req_h = 0.99 * least;
            out = gbd.calc.bearing.compute(in);
            life = checkOf(out, 'life');
            tc.verifyEqual(life.state, 'pass');
            verifySays(tc, life.reason_en, {'Cu', shown});
            theWarning(tc, out, 'Cu_N', 'bearing_cu_estimated', 'info');
            in.L10req_h = 1.01 * least;
            out = gbd.calc.bearing.compute(in);
            life = checkOf(out, 'life');
            tc.verifyEqual({life.state, out.headline.state}, {'not_evaluated', 'not_evaluated'});
            verifySays(tc, {life.reason_tr, life.reason_en}, {'Cu', in.L10req_h});
            theWarning(tc, out, 'Cu_N', 'bearing_cu_estimated', 'warning');
            in.Cu_N = 24000 / 22;
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, 'pass');
            in.Cu_N = [];
            in.L10req_h = 1.01 * estimate;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(checkOf(out, 'life').state, 'finding');
            theWarning(tc, out, 'C_N', 'bearing_life_short', 'warning');
            in.cleanliness = 'severe';
            for need = [0.99, 1.01] * least
                in.L10req_h = need;
                states = {'finding', 'pass'};
                tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, states{1 + (need < least)});
            end
        end

        function testCoverage(tc)
            C = gbd.calc.bearing.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'partial', 'supported', 'partial', ...
                'unsupported', 'unsupported', 'unsupported', 'partial', 'unsupported'});
            tc.verifySubstring(C(1).item_tr, 'ISO 281');
            tc.verifySubstring(C(3).item_tr, 'ISO 76');
            tc.verifySubstring(C(5).item_en, '16281');
            tc.verifySubstring(C(6).item_en, 'planet');
            % the least radial load of a cylindrical roller bearing (skidding) is not
            % checked: the maker's factor k_r is not in the catalogue rows
            verifySays(tc, C(7).item_en, {'radial load', 'sliding'});
            tc.verifySubstring(C(7).reason_en, 'kr');
            S = gbd.calc.bearing.spec();
            tc.verifyTrue(any(contains(S.panels.scope_en, 'slide instead of roll')));
            % the speed at the mean diameter is shown but not judged, and one bearing is
            % judged at a time: the page says so and where the life of all together is
            verifySays(tc, {C(8).reason_tr, C(8).reason_en}, {'DN', 'Timken', 'NHBB', 'SKF'});
            verifySays(tc, C(9).reason_en, {gbd.ui.str('accept_step_maintenance', 'en')});
            verifySays(tc, C(9).reason_tr, {gbd.ui.str('accept_step_maintenance', 'tr')});
            out = gbd.calc.bearing.compute(koyo6308());
            tc.verifyEqual(rowValue(out, 'ndm'), 800 * 1.1 * 65, 'RelTol', 1e-12);
            tc.verifyFalse(any(strcmp({out.checks.id}, 'ndm')));
        end

        function testKoyoExample2DeepGroove(tc)
            % Koyo/JTEKT page, Example 2: a 6308 (Cr 50.9 kN, C0r 24.0 kN, f0 13.2) under
            % Fr 3500 N and Fa 1000 N at 800 min-1; the page gives X 0.56, Y 1.82 and
            % Pr = 3780 N, and in Example 3 its basic rating life, 50900 h (rounded from
            % its Pr). e and Y here by linear interpolation in f0·Fa/C0 = 0.55 between
            % the loads 0.345 and 0.689 of gbd.calc.bearing.factors.
            in = koyo6308();
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'e'), 0.24163, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'X'), 0.56, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'Y'), 1.818329, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'Y'), 1.82, 'AbsTol', 5e-3);
            P = rowValue(out, 'P_eq');
            tc.verifyEqual(P, 3778.33, 'AbsTol', 1e-2);
            tc.verifyEqual(P, 3780, 'RelTol', 1e-3);
            tc.verifyEqual(rowValue(out, 'P_1'), P, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'L10h'), (50900 / P)^3 * 1e6 / (60 * 800), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'L10h'), 50900, 'RelTol', 5e-3);
        end

        function testKoyoExample3LifeFactors(tc)
            % Example 3 of the page (the bearing and speed of Example 2): a1 = 0.55 for a
            % reliability of 96 %; D_pw = (40 + 90)/2 = 65 mm, nu1 = 21.7 mm2/s and, with
            % the oil at nu = 20 mm2/s, kappa = 20/21.7 = 0.92. nu1 by ISO 281:2007,
            % Equation (28) (n below 1000 min-1); Equation (29) from 1000 min-1 on.
            tc.verifyEqual(gbd.calc.bearing.ratedViscosity(800, 65), 21.7366, 'AbsTol', 1e-4);
            tc.verifyEqual(gbd.calc.bearing.ratedViscosity(800, 65), 21.7, 'RelTol', 2e-3);
            tc.verifyEqual(gbd.calc.bearing.ratedViscosity(1000, 65), 4500 / sqrt(1000 * 65), ...
                'RelTol', 1e-12);
            in = koyo6308();
            in.reliability = 'r96';
            in.nuop_cSt = 20;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'a1'), 0.55, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'nu1'), 21.7366, 'AbsTol', 1e-4);
            tc.verifyEqual(rowValue(out, 'nu'), 20, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'kappa'), 0.920, 'AbsTol', 1e-3);
            tc.verifyEqual(rowValue(out, 'kappa'), 0.92, 'AbsTol', 5e-3);
        end

        function testKoyoExample6AxialLoad(tc)
            % Example 6 of the page: Fr 4000 N, Fa 2400 N at 1000 min-1. For a 6309
            % (C0r 29500 N, f0 13.3) f0·Fa/C0 = 1.082 and the page reads e 0.283 and
            % Y 1.54; here by linear interpolation between the loads 1.03 and 1.38 of
            % gbd.calc.bearing.factors, whose formula gives Y within 0.5 % of the published
            % table (gbd.std.iso281.axialFactors). Its C does not enter e and Y. The 6308 of Example 2 "by the
            % same steps": L10h about 11500 h.
            in = koyo6308();
            in.load_spectrum.Fr_N = 4000;
            in.load_spectrum.Fa_N = 2400;
            in.n_rpm = 1000;
            in.C0_N = 29500;
            in.f0 = 13.3;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'e'), 0.284837, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'e'), 0.283, 'AbsTol', 2e-3);
            tc.verifyEqual(rowValue(out, 'Y'), 1.534366, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'Y'), 1.54, 'RelTol', 5e-3);
            in.C0_N = 24000;
            in.f0 = 13.2;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'L10h'), 11544.3, 'RelTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'L10h'), 11500, 'RelTol', 5e-3);
        end

        function testAisoHandValues(tc)
            % ISO 281:2007, 9.3.3.4: Equations (31) to (33) for radial ball bearings and
            % (34) to (36) for radial roller bearings, kappa above 4 taken as 4, a_ISO at
            % most 50, no value below kappa 0.1. Hand values of the equations.
            a = @gbd.calc.bearing.aiso;
            tc.verifyEqual(a('ball', 0.92, 0.177), 4.43008243373, 'RelTol', 1e-10);
            tc.verifyEqual(a('ball', 2, 0.05), 1.70177736535, 'RelTol', 1e-10);
            tc.verifyEqual(a('ball', 4, 0.05), 2.50075182489, 'RelTol', 1e-10);
            tc.verifyEqual(a('ball', 5, 0.05), a('ball', 4, 0.05), 'RelTol', 1e-15);
            tc.verifyEqual(a('ball', 0.2, 0.1), 0.1 * (1 - (2.5671 - 2.2649 / 0.2^0.054381)^0.83 ...
                * 0.1^(1/3))^-9.3, 'RelTol', 1e-12);
            tc.verifyEqual(a('ball', 2, 0.5), 50, 'RelTol', 1e-15);
            tc.verifyEqual(a('roller', 2, 0.5), 3.08129638509, 'RelTol', 1e-10);
            tc.verifyEqual(a('roller', 0.92, 0.177), 0.528195103296, 'RelTol', 1e-10);
            tc.verifyEqual(a('roller', 0.2, 0.1), 0.1 * (1 - (1.5859 - 1.3993 / 0.2^0.054381) ...
                * 0.1^0.4)^-9.185, 'RelTol', 1e-12);
            tc.verifyTrue(isnan(a('ball', 0.05, 0.1)));
            tc.verifyTrue(isnan(a('roller', 0.05, 0.1)));
            % the bracket at or below zero: the limit
            tc.verifyEqual(a('ball', 1, 10), 50);
            tc.verifyEqual(a('roller', 4, 10), 50);
            % one value per x, real ones, also where some brackets are below zero
            tc.verifyEqual(a('ball', 2, [0.05, 0.5]), [a('ball', 2, 0.05), 50], 'RelTol', 1e-15);
            for kind = {'ball', 'roller'}
                mixed = a(kind{1}, 4, [0.05, 10, NaN, 0]);
                tc.verifyTrue(isreal(mixed), kind{1});
                tc.verifyEqual(mixed, [a(kind{1}, 4, 0.05), 50, NaN, 0.1], 'RelTol', 1e-15, kind{1});
            end
        end

        function testStudyBearingsReproduceTheTrace(tc)
            % The seven main bearings of the study from the design: the design's own
            % relations (legacy bearing_req) give P_eq, C_req and DN again. C_0,req: the
            % same for a roller; for a four-point bearing (QJ) 0.58 times the design's, since
            % the design sizes it with P0 = Fa while the calculator takes the 35° relation of
            % ISO 76:2006, Table 2 (P0 = Fr + 0.58 Fa, here Fr0 = 0): the design is 1/0.58
            % times conservative and stays as it is.
            res = designCase('M1');
            P = gbd.arch.parts(res);
            S = gbd.calc.bearing.spec();
            sets = gbd.calc.bearing.designSets(res);
            tc.verifyNumElements(sets, 7);
            tc.verifyEqual({sets.label_tr}, {P.bearings.label_tr});
            tc.verifyEqual({sets.label_en}, {P.bearings.label_en});
            for k = 1:numel(sets)
                b = P.bearings(k);
                tag = b.tag;
                shaft = extractBefore(tag, ',');
                out = gbd.calc.bearing.compute(withSet(S, sets(k)));
                trace = @(name) traceValue(res, 'layout.bearings', [name tag]);
                tc.verifyEqual(rowValue(out, 'P_eq'), trace('P_eq,'), 'RelTol', 1e-9, tag);
                tc.verifyEqual(rowValue(out, 'C_req'), trace('C_req,'), 'RelTol', 1e-9, tag);
                tc.verifyEqual(rowValue(out, 'DN'), traceValue(res, 'layout.bearings', ['DN_' shaft]), ...
                    'RelTol', 1e-9, tag);
                entries = struct2cell(sets(k).entry);
                tc.verifyTrue(all(strcmp(entries, 'layout.bearings')), tag);
                qj = warningsOn(out, 'Fa0_N');
                if strcmp(b.type, 'QJ')
                    tc.verifyEqual(sets(k).values.brg_type, 'four_point', tag);
                    tc.verifyEqual(rowValue(out, 'C0_req'), 0.58 * trace('C_0,req,'), 'RelTol', 1e-9, tag);
                    tc.verifyTrue(any(strcmp({qj.code}, 'bearing_qj_design_p0')), tag);
                else
                    tc.verifyEqual(sets(k).values.brg_type, 'cyl_roller', tag);
                    tc.verifyEqual(rowValue(out, 'C0_req'), trace('C_0,req,'), 'RelTol', 1e-9, tag);
                    tc.verifyFalse(any(strcmp({qj.code}, 'bearing_qj_design_p0')), tag);
                end
            end
        end

        function testFastRollerIsOrderedAsAnAircraftBearing(tc)
            % The input shaft's roller bearing of the study as the search has it, before the shafts
            % are sized: bore 40 mm at 22000 rpm, too
            % fast for every catalogue bearing of that bore. DN = 968,000 is within the
            % 1,000,000 of a brass cage (Timken, Aerospace Design Guide, page 15), and the
            % size 308 (page 18: C 85,600 N, C0 77,900 N) is the smallest that carries the
            % load: C_req is 67.5 kN. Its maker publishes no Cu, so its life is an estimate: the
            % roller is offered, but nothing says that it passes.
            res = designCase('M1', 'search');
            [in, S] = inputOf(res, 'inp_roller');
            tc.verifyEqual([in.d_mm, in.n_rpm], [40, 22000]);
            tc.verifyEqual({in.brg_type, in.brg_mode}, {'cyl_roller', 'select'});
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.cage, out.pick.sure}, ...
                {'order', 'RUB 308', 'brass', false});
            tc.verifyEqual([out.pick.DN, out.pick.DN_max], [968000, 1e6], 'RelTol', 1e-12);
            % the basic life by hand, from the rating of the guide; the life shown is that with
            % the Cu estimated by ISO 281, B.3.3 (C0/8.2 below a pitch diameter of 100 mm)
            L10h = in.L10req_h * (85600 / rowValue(out, 'C_req'))^(10 / 3);
            tc.verifyEqual(rowValue(out, 'L10h'), L10h, 'RelTol', 1e-9);
            known = loadsOf(in);
            known.ec = 0.5;
            b = struct('type', 'cyl_roller', 'C', 85600, 'C0', 77900, 'Pu', 77900 / 8.2, 'f0', NaN, 'd', 40, 'D', 90);
            % the tilt and the clearance shorten it (ISO 16281); the shorter of both lives counts
            plain = gbd.calc.bearing.life(b, known).Lnm_h;
            [known.gap, known.tilt_load, known.tilt_case] = ...
                deal(in.gap_um / 1000, in.shaft_tilt_mrad / 1000, in.case_tilt_mrad / 1000);
            tilted = gbd.calc.bearing.life(b, known);
            tc.verifyEqual(tilted.Lnm_h, plain, 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.value, min(tilted.Lnm_h, tilted.Lnmr_h), 'RelTol', 1e-9);
            tc.verifyLessThan(out.headline.value, plain);
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifySubstring(out.headline.label_tr, 'RUB 308');
            tc.verifySubstring(out.headline.label_tr, 'Sipariş');
            tc.verifySubstring(out.headline.label_en, 'to order');
            for c = out.checks
                states = {'pass', 'not_evaluated'};
                tc.verifyEqual(c.state, states{1 + ismember(c.id, {'life', 'candidates'})}, c.id);
            end
            verifySays(tc, {checkOf(out, 'life').reason_tr, checkOf(out, 'life').reason_en}, {'Cu', in.L10req_h});
            verifySays(tc, checkOf(out, 'candidates').reason_en, {'RUB 308', 'maker', 'confirm'});
            speed = checkOf(out, 'speed');
            tc.verifyEqual([speed.value, speed.limit], [968000, 1e6], 'RelTol', 1e-12);
            verifySays(tc, speed.reason_tr, {'pirinç', 'Timken'});
            verifySays(tc, speed.reason_en, {'brass', 'Timken'});

            % what the maker does not publish is said to be not known
            tc.verifyTrue(isnan(rowValue(out, 'Cu')));
            tc.verifyTrue(isnan(rowValue(out, 'Lnm_h')));
            for id = {'Cu', 'Lnm_h'}
                r = out.rows(strcmp({out.rows.id}, id{1}));
                tc.verifySubstring(r.method_tr, 'Bilinmiyor');
                tc.verifySubstring(r.method_en, 'Not known');
            end
            r = out.rows(strcmp({out.rows.id}, 'cand_RUB308'));
            verifySays(tc, r.label_tr, {'RUB 308', 'yayımlanmamış'});
            verifySays(tc, r.label_en, {'RUB 308', 'not published'});
            tc.verifyEqual({r.symbol, r.value}, {'L_{nm}', out.headline.value});

            % one warning with the name, the cage and the oil of the order
            w = theWarning(tc, out, 'n_rpm', 'bearing_order', 'warning');
            tc.verifySubstring(w.msg_tr, gbd.ui.fmt(24200, 'tr'));
            tc.verifySubstring(w.msg_en, gbd.ui.fmt(24200, 'en'));
            verifySays(tc, w.action_tr, {'RUB 308', 'pirinç', 'iç bilezi', 'Cu'});
            verifySays(tc, w.action_en, {'RUB 308', 'brass', 'inner ring', 'Cu'});
            % what the maker needs to confirm the life, and that so light a load is outside the
            % 3 to 10 of C/P its guide advises (page 46)
            ratio = 85600 / rowValue(out, 'P_eq');
            tc.assertGreaterThan(ratio, 10);
            verifySays(tc, {w.action_tr, w.action_en}, {22000, 24200, in.L10req_h, ratio, 3, 10, '46'});
            verifySays(tc, w.action_en, {'calculate its life', 'slide'});
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'bearing_no_fit')));

            % every catalogue bearing fails, those of the bore for the speed or the load; the
            % aircraft rollers of the bore follow, none of another bore
            [L, req] = loadsOf(in);
            T = gbd.calc.bearing.catalog();
            [cands, ~, pick] = gbd.calc.bearing.select(L, req, T, gbd.calc.bearing.factors());
            tc.verifyEqual(pick, out.pick);
            tc.verifyFalse(any([cands.pass]));
            tc.verifyEqual(sum(~[cands.confirmed]), sum(T.type == "cyl_roller"));
            tc.verifyEqual(sum([cands.confirmed]), 5);
            for c = cands
                row = gbd.calc.bearing.rowOf(c.designation);
                tc.verifyEqual(ismember('bore', c.reasons), row.d ~= 40, c.designation);
                if row.d == 40
                    tc.verifyEqual(c.speed.state, 'order', c.designation);
                    tc.verifyEqual(c.order, isempty(c.reasons), c.designation);
                end
                tc.verifyEqual(isnan(c.mass), c.confirmed, c.designation);
            end
            tc.verifyEqual(sum(startsWith({out.rows.id}, 'cand_')), numel(cands));
            % the short way of the other tools gives the same bearing
            sets = gbd.calc.bearing.designSets(res);
            tc.verifyEqual(gbd.calc.bearing.choose(sets(1).values), out.pick);
        end

        function testFastFourPointBearingIsAskedFor(tc)
            % The four-point bearing beside it: the size carries the load and its DN is within
            % the 1,500,000 of a brass cage (page 24), but no maker's page confirms it. That is
            % neither passed nor failed, and the warning says what to ask for.
            [in, S] = inputOf(designCase('M1', 'search'), 'inp_QJ');
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.cage, out.pick.DN_max}, {'ask', 'brass', 1.5e6});
            T = gbd.calc.bearing.catalog();
            row = T(T.designation == out.pick.designation, :);
            tc.verifyEqual({char(row.type), row.d}, {'four_point', 40});
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifySubstring(out.headline.label_tr, out.pick.designation);
            for id = {'speed', 'candidates'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
            end
            tc.verifyEqual({checkOf(out, 'life').state, checkOf(out, 'static').state}, {'pass', 'pass'});
            w = theWarning(tc, out, 'n_rpm', 'bearing_ask', 'warning');
            up = @(id, k) subsref(gbd.calc.shared.advised(rowValue(out, id), 'up'), substruct('{}', {k}));
            langs = {'tr', 'en'};
            for k = 1:2
                l = langs(k);
                text = w.(['action_' l{1}]);
                verifySays(tc, text, {gbd.ui.fmt(24200, l{1}), up('C_req', k), up('C0_req', k), 'HT', 'Timken'});
                verifySays(tc, w.(['msg_' l{1}]), {char(row.designation)});
            end
            verifySays(tc, w.action_tr, {'bulunamadı'});
            verifySays(tc, w.action_en, {'No maker'});
        end

        function testAircraftRollerWithAnOpenLife(tc)
            % A load the basic life does not carry but the estimate with the oil does: the
            % roller is still named, its life not judged, and the maker has to confirm it. A
            % standard bearing is judged by the same life.
            [in, S] = inputOf(designCase('M1', 'search'), 'inp_roller');
            in.load_spectrum.Fr_N = 1.5 * in.load_spectrum.Fr_N;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.sure}, {'order', 'RUB 408', false});
            life = checkOf(out, 'life');
            tc.verifyEqual(life.state, 'not_evaluated');
            tc.verifyGreaterThan(life.value, in.L10req_h);
            tc.verifyLessThan(rowValue(out, 'L10h'), in.L10req_h);
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            verifySays(tc, life.reason_tr, {'Cu', 'tahmin'});
            verifySays(tc, theWarning(tc, out, 'n_rpm', 'bearing_order', 'warning').msg_tr, {'Cu', 'tahmin'});
            r = out.rows(strcmp({out.rows.id}, 'cand_RUB408'));
            verifySays(tc, r.method_en, {'rough estimate', 'brass'});
            % an oil too thin for any life (kappa below 0.1): no aircraft roller cures that, the
            % selection stays open and the warning is on the oil
            thin = gbd.calc.defaults(S);
            thin.brg_type = 'cyl_roller';
            thin.load_spectrum.Fa_N = 0;
            thin.Fa0_N = 0;
            thin.Top_C = 200;
            out = gbd.calc.bearing.compute(thin);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, checkOf(out, 'candidates').state}, {'none', 'not_evaluated'});
            tc.verifyFalse(any(ismember({out.warnings.code}, {'bearing_order', 'bearing_no_fit'})));
            theWarning(tc, out, 'Top_C', 'bearing_kappa_low', 'warning');
            tc.verifyFalse(any(contains([{out.rows.method_en}, {out.warnings.msg_en}, {out.summary_en}], 'NaN')));
            % far too much load: nothing fits, and the reason is the load
            in.load_spectrum.Fr_N = 10 * in.load_spectrum.Fr_N;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.headline.value, out.headline.state}, {'none', 0, 'finding'});
            theWarning(tc, out, 'L10req_h', 'bearing_no_fit', 'warning');
        end

        function testTooFastForEveryCage(tc)
            % 40 mm at 80,000 rpm: DN = 3,520,000 is above the 3,000,000 of the best cage. No
            % bearing fits; the warning gives the speed that holds it and the design's limit.
            [in, S] = inputOf(designCase('M1', 'search'), 'inp_roller');
            in.n_rpm = 80000;
            in.load_spectrum.Fr_N(:) = 10;
            in.DNmax = 5e6;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.headline.state}, {'none', 'finding'});
            speed = checkOf(out, 'speed');
            tc.verifyEqual({speed.state, speed.limit}, {'finding', 3e6});
            w = theWarning(tc, out, 'n_rpm', 'bearing_no_fit', 'warning');
            for nMax = [3e6, 2e6] / (40 * in.kos)
                verifySays(tc, {w.action_tr, w.action_en}, {floor(nMax / 100) * 100});
                verifySays(tc, w.action_tr, {'azalt'});
                in.DNmax = 2e6;                     % the design's own limit is the lower one
                w = theWarning(tc, gbd.calc.bearing.compute(in), 'n_rpm', 'bearing_no_fit', 'warning');
            end
            % above 2,000,000 the maker and the user develop the bearing together
            in.n_rpm = 50000;
            in.DNmax = 3e6;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'n_rpm', 'bearing_order', 'warning');
            verifySays(tc, w.action_en, {'steel', 'together'});
        end

        function testAircraftRollerMeetsTheSameLifeAsAStandardBearing(tc)
            % 40 mm at 44,700 rpm under 3,800 N, 12,000 h: the basic life of the size 308 at
            % 90 % is (85600/3800)^(10/3) 10^6/(60 n) = 12,037 h by hand, which is enough. At
            % 99 % (a_1 = 0.25) it is not, and in dirty oil (e_C = 0, a_ISO = 0.1 whatever Cu is)
            % the life is 1,204 h: neither is an aircraft bearing to order.
            S = gbd.calc.bearing.spec();
            in = rollerInputs(40, 44700, 3800);
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.sure}, {'order', 'RUH 308', false});
            tc.verifyEqual(rowValue(out, 'L10h'), 12037, 'RelTol', 1e-4);
            in.reliability = 'r99';
            in.cleanliness = 'typical';
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, checkOf(out, 'candidates').state, out.headline.state}, ...
                {'none', 'finding', 'finding'});
            in.reliability = 'r90';
            in.cleanliness = 'severe';
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, checkOf(out, 'life').state}, {'none', 'finding'});
            [cands, ~, ~] = selected(in);
            c = cands(strcmp({cands.designation}, 'RUH 308'));
            tc.verifyEqual([c.life, c.Lnm_h, c.Lnm_least], 1203.7 * [1 1 1], 'RelTol', 1e-4);
            tc.verifyTrue(c.sure);
            % the same life is long enough for 1,000 h: a known life passes
            in.L10req_h = 1000;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.sure, out.headline.state}, ...
                {'order', 'RUH 308', true, 'pass'});
            tc.verifyEqual([out.headline.value, rowValue(out, 'aISO'), rowValue(out, 'x')], [1203.7, 0.1, 0], 'RelTol', 1e-4);
            % in clean oil the life with Cu = 0 is long enough too: sure without the maker, and
            % this shortest life is the one shown (the static load rules the smaller ones out)
            in.cleanliness = 'normal';
            in.Fr0_N = 38000;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.designation, out.pick.sure, checkOf(out, 'life').state}, {'RUH 308', true, 'pass'});
            tc.verifyEqual(out.headline.value, 1203.7, 'RelTol', 1e-4);
            verifySays(tc, checkOf(out, 'life').reason_en, {'Cu', 1200});
            verifySays(tc, {out.summary_tr, out.summary_en}, {1204, struct('tr', 'en kötü', 'en', 'worst case')});
            % the estimate itself: of the catalogue's rollers, whose Cu is published, that is
            % 0.98 to 1.12 times the estimate
            T = gbd.calc.bearing.catalog();
            T = T(T.type == "cyl_roller", :);
            share = T.Pu ./ arrayfun(@(C0, D) gbd.calc.bearing.cuEstimate('roller', C0, D), T.C0, (T.d + T.D) / 2);
            tc.verifyEqual([min(share), max(share)], [0.98, 1.12], 'AbsTol', 0.005);
            tc.verifyTrue(isnan(gbd.calc.bearing.cuEstimate('ball', 240000, NaN)));
        end

        function testSlowRollerIsNoShortCutToAWeakerLife(tc)
            % 40 mm at 800 rpm under 13,000 N in dirty oil: every standard roller falls short
            % (the best lives 1,470 h of 12,000), and so does every aircraft roller. Where one
            % of them is strong enough, the reason given is the load, not the speed.
            in = rollerInputs(40, 800, 13000);
            in.cleanliness = 'severe';
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual({out.pick.result, checkOf(out, 'candidates').state}, {'none', 'finding'});
            w = theWarning(tc, out, 'L10req_h', 'bearing_no_fit', 'warning');
            verifySays(tc, w.action_en, {'side by side'});
            in = rollerInputs(40, 800, 16000);
            in.L10req_h = 1250;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.sure}, {'order', 'RUB 408', false});
            w = theWarning(tc, out, 'n_rpm', 'bearing_order', 'warning');
            verifySays(tc, w.msg_en, {'can turn at this speed'});
            tc.verifyFalse(contains(w.action_en, 'sprayed'), w.action_en);
        end

        function testTypeHasToCarryTheDirectionOfTheLoad(tc)
            % An NU bearing carries no axial load, a four-point bearing needs F_a >= 1.27 F_r
            % (SKF), a deep groove one takes at most 0.5 C0 and 0.25 C0 in a light series (SKF),
            % and in a single angular contact bearing the radial load induces 1.14 F_r. The
            % rating life sees none of that. Such a type is not chosen, and the warning names
            % those that carry the load.
            S = gbd.calc.bearing.spec();
            names = @(t) gbd.ui.str(['choice_brg_type_' t], 'en');
            % type, F_r, F_a: carried or not, the code of the warning, the types it names
            cases = {'cyl_roller', 2000, 0, true, '', {}
                'cyl_roller', 2000, 500, false, 'bearing_roller_axial', {'deep_groove'}
                'cyl_roller', 0, 5000, false, 'bearing_roller_axial', {'deep_groove', 'four_point', 'angular_40'}
                'four_point', 0, 5000, true, '', {}
                'four_point', 2000, 2540, true, '', {}
                'four_point', 2000, 2539, false, 'bearing_axial_small', {'deep_groove', 'angular_40'}
                'four_point', 2000, 0, false, 'bearing_axial_small', {'deep_groove', 'cyl_roller'}
                'angular_40', 2000, 2280, true, '', {}
                'angular_40', 2000, 0, false, 'bearing_axial_pair', {'deep_groove', 'cyl_roller'}
                'deep_groove', 2000, 500, true, '', {}};
            for k = 1:size(cases, 1)
                [type, Fr, Fa, ok, code, others] = cases{k, :};
                what = sprintf('%s %g %g', type, Fr, Fa);
                in = gbd.calc.defaults(S);
                in.brg_type = type;
                [in.load_spectrum.Fr_N, in.Fr0_N] = deal(Fr);
                [in.load_spectrum.Fa_N, in.Fa0_N] = deal(Fa);
                in.L10req_h = 100;
                out = gbd.calc.bearing.compute(in);
                gbd.calc.validateOut(out, S);
                states = {'finding', 'pass'};
                tc.verifyEqual({checkOf(out, 'axial').state, checkOf(out, 'candidates').state}, states([1 1] + ok), what);
                tc.verifyEqual(strcmp(out.pick.result, 'none'), ~ok, what);
                if ~ok
                    tc.verifyEqual(checkOf(out, 'life').state, 'not_evaluated', what);     % not passed
                    w = theWarning(tc, out, 'load_spectrum', code, 'warning');
                    for t = {'deep_groove', 'cyl_roller', 'four_point', 'angular_40'}
                        tc.verifyEqual(contains(w.action_en, names(t{1})), ismember(t{1}, others), [what ' ' t{1}]);
                    end
                    tc.verifyFalse(any(strcmp({out.warnings.code}, 'bearing_no_fit')), what);
                end
                % the short way of the other tools
                tc.verifyEqual(gbd.calc.bearing.choose(in).result, out.pick.result, what);
            end
            % one step of the duty that is too radial is enough to refuse the bearing
            L = struct('spectrum', [0.9 0 5000; 0.1 1000 1000; 0 1000 0], 'Fa0', 0);
            a = gbd.calc.bearing.axial('four_point', struct(), L);
            tc.verifyEqual({a.ok, a.value, a.limit, a.Fr}, {false, 1000, 1270, 1000});
            % of several such steps the one with the worst ratio, not with the most newtons
            L.spectrum = [0.5 1000 0; 0.5 10000 10000];
            a = gbd.calc.bearing.axial('four_point', struct(), L);
            tc.verifyEqual({a.value, a.Fr, a.ratio}, {0, 1000, Inf});
            % a row without time does not count, in the warnings neither
            in = rollerInputs(40, 800, 5000);
            in.load_spectrum = [in.load_spectrum; in.load_spectrum];
            in.load_spectrum{:, :} = [100 5000 0; 0 0 5000];
            tc.verifyEqual(gbd.calc.bearing.compute(in).pick.result, 'standard');
            in.Fa0_N = 1000;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEmpty(warningsOn(out, 'load_spectrum'));
            theWarning(tc, out, 'Fa0_N', 'bearing_roller_axial', 'warning');
            % too much for every deep groove bearing: it is named by no other type, and its own
            % page names the four-point bearing
            in = rollerInputs(40, 100, 1000);
            in.load_spectrum.Fa_N = 5e5;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'load_spectrum', 'bearing_roller_axial', 'warning');
            tc.verifyFalse(contains(w.action_en, names('deep_groove')), w.action_en);
            in.brg_type = 'deep_groove';
            in.n_rpm = 2000;
            in.L10req_h = 1;
            in.s0min = 0.5;
            in.load_spectrum.Fa_N = 20000;
            w = theWarning(tc, gbd.calc.bearing.compute(in), 'load_spectrum', 'bearing_no_fit', 'warning');
            verifySays(tc, w.action_en, {names('four_point')});
            % the deep groove limit: 6308 (C0 24,000 N) and the light 6003 (C0 3,250 N)
            L = struct('spectrum', [1 0 12000], 'Fa0', 0);
            b = struct('C0', 24000, 'd', 40, 'D', 90);
            tc.verifyTrue(gbd.calc.bearing.axial('deep_groove', b, L).ok);
            L.Fa0 = 12001;
            a = gbd.calc.bearing.axial('deep_groove', b, L);
            tc.verifyEqual({a.ok, a.field, a.limit, a.factor}, {false, 'Fa0_N', 12000, 0.5});
            L = struct('spectrum', [1 0 1000], 'Fa0', 0);
            a = gbd.calc.bearing.axial('deep_groove', struct('C0', 3250, 'd', 17, 'D', 35), L);
            tc.verifyEqual({a.ok, a.limit}, {false, 812.5});
            in = koyo6308();
            in.L10req_h = 1;
            in.load_spectrum.Fa_N = 13000;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            c = checkOf(out, 'axial');
            tc.verifyEqual({c.state, c.value, c.limit}, {'finding', 13000, 12000});
            tc.verifyEqual({checkOf(out, 'life').state, out.headline.state}, {'not_evaluated', 'finding'});
            verifySays(tc, out.summary_en, {'direction'});
            w = theWarning(tc, out, 'load_spectrum', 'bearing_axial_large', 'warning');
            verifySays(tc, {w.action_tr, w.action_en}, {26000});
        end

        function testTheLowerDnLimitDecides(tc)
            % The design's DN limit holds for every bearing, a standard one within its catalogue
            % speed and an aircraft one within its cage; the reason names the limit that decided
            in = rollerInputs(45, 44700, 1000);             % DN = 2,212,650, a steel cage allows 3 million
            in.L10req_h = 100;
            for limit = [2e6, 4e6]
                in.DNmax = limit;
                out = gbd.calc.bearing.compute(in);
                results = {'none', 'order'};
                tc.verifyEqual(out.pick.result, results{1 + (limit > 3e6)});
                tc.verifyEqual(gbd.calc.bearing.choose(in).result, out.pick.result);
                states = {'finding', 'pass'};
                tc.verifyEqual(checkOf(out, 'DN').state, states{1 + (limit > 3e6)});
            end
            in.DNmax = 2e6;
            out = gbd.calc.bearing.compute(in);
            w = theWarning(tc, out, 'n_rpm', 'bearing_no_fit', 'warning');
            verifySays(tc, {w.msg_tr, w.msg_en}, {2e6, struct('tr', 'girilen sınır', 'en', 'limit entered')});
            verifySays(tc, {w.action_tr, w.action_en}, {40400});        % 2e6/(45*1.1) = 40,404
            % a standard bearing: 528,000 within its limiting speed, above the 500,000 entered
            in = gbd.calc.defaults(gbd.calc.bearing.spec());
            in.brg_type = 'four_point';
            [in.load_spectrum.Fr_N, in.Fr0_N] = deal(0);
            in.n_rpm = 12000;
            tc.verifyEqual(gbd.calc.bearing.compute(in).pick.result, 'standard');
            in.DNmax = 5e5;
            tc.verifyEqual(gbd.calc.bearing.compute(in).pick.result, 'none');
            s = gbd.calc.bearing.speed('four_point', 40, 13200, 17500, 5e5);
            tc.verifyEqual({s.state, s.by, s.DN_best}, {'no', 'design', 5e5});
            s = gbd.calc.bearing.speed('four_point', 40, 90000, 17500, 5e6);
            tc.verifyEqual({s.state, s.by, s.DN_best}, {'no', 'cage', 3e6});
        end

        function testAdviceFollowsTheCriterionThatDecides(tc)
            % the worst ratio of the choice and of the advice are the same one: a roller whose
            % static safety lacks most is not told to live shorter
            in = rollerInputs(40, 24200, 3000);
            in.Fr0_N = 90000;
            [cands, nearest] = selected(in);
            tc.verifyTrue(cands(nearest).confirmed);
            tc.verifyTrue(ismember('static', cands(nearest).reasons));
            out = gbd.calc.bearing.compute(in);
            theWarning(tc, out, 's0min', 'bearing_no_fit', 'warning');
        end

        function testBearingEnteredFasterThanItsCatalogue(tc)
            % check mode: within its limiting speed a pass, above it a finding (SKF: "a mechanical
            % limit that should not be exceeded unless the bearing design and the application are
            % adapted"), with the cage such a design would need
            in = koyo6308();
            in.nlim_rpm = 9500;
            state = @(out) checkOf(out, 'speed').state;
            tc.verifyEqual(state(gbd.calc.bearing.compute(in)), 'pass');
            in.n_rpm = 20000;                       % DN 880,000: a brass cage
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, gbd.calc.bearing.spec());
            tc.verifyEqual({state(out), out.pick.result}, {'finding', ''});
            speed = checkOf(out, 'speed');
            tc.verifyEqual([speed.value, speed.limit], [22000, 9500], 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.state, 'finding');
            w = theWarning(tc, out, 'n_rpm', 'bearing_speed_order', 'warning');
            verifySays(tc, w.action_en, {'brass', 8630});                % 9500/1.1 = 8636.4
            in.n_rpm = 50000;                       % DN 2,200,000: above the deep groove's 2,000,000
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(state(out), 'finding');
            theWarning(tc, out, 'n_rpm', 'bearing_speed_high', 'warning');
            % the design's DN limit below that of the cage: the warning names the lower one
            in.DNmax = 1.5e6;
            out = gbd.calc.bearing.compute(in);
            verifySays(tc, theWarning(tc, out, 'n_rpm', 'bearing_dn_high', 'warning').msg_en, {1.5e6});
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'bearing_speed_high')));
            % its limiting speed needs no other input: judged without the bore and the DN limit
            in.DNmax = [];
            in.d_mm = [];
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, gbd.calc.bearing.spec());
            tc.verifyEqual(state(out), 'finding');
        end

        function testStandardBearingComesFirst(tc)
            % where a standard bearing fits no aircraft bearing is looked at
            [in, S] = inputOf(designCase('M1'), 'mid_roller');
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.cage, out.headline.state}, {'standard', '', 'pass'});
            tc.verifyFalse(any(startsWith({out.rows.id}, 'cand_RU')));
            tc.verifyFalse(any(ismember({out.warnings.code}, {'bearing_order', 'bearing_ask'})));
        end

        function testBearingWithoutLoadIsNamedToo(tc)
            % the four-point bearing of a spur stage: no life to judge, but the lightest
            % bearing for the bore and the speed is named
            res = designCase('M3');
            [in, S] = inputOf(res, 'idler_QJ');
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.headline.state}, {'unloaded', 'not_evaluated'});
            w = theWarning(tc, out, 'load_spectrum', 'bearing_unloaded', 'info');
            tc.verifySubstring(w.action_tr, out.pick.designation);
            sets = gbd.calc.bearing.designSets(res);
            k = strcmp({gbd.arch.parts(res).bearings.key}, 'idler_QJ');
            tc.verifyEqual(gbd.calc.bearing.choose(sets(k).values), out.pick);
            % the one of its input shaft turns too fast for the catalogue
            out = gbd.calc.bearing.compute(inputOf(res, 'inp_QJ'));
            tc.verifyEqual({out.pick.result, out.pick.cage}, {'unloaded', 'brass'});
            verifySays(tc, theWarning(tc, out, 'load_spectrum', 'bearing_unloaded', 'info').action_en, {'brass'});
        end

        function testEveryPositionHasABearingOrAReason(tc)
            % each main bearing of a design of every architecture: a bearing of its bore, or a
            % warning that names the field to change
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                S = gbd.calc.bearing.spec();
                P = gbd.arch.parts(res);
                sets = gbd.calc.bearing.designSets(res);
                for k = 1:numel(sets)
                    what = [code{1} ' ' P.bearings(k).key];
                    out = gbd.calc.bearing.compute(withSet(S, sets(k)));
                    gbd.calc.validateOut(out, S);
                    if strcmp(out.pick.result, 'none')
                        tc.verifyTrue(any(strcmp({out.warnings.code}, 'bearing_no_fit')), what);
                    else
                        tc.verifyEqual(gbd.calc.bearing.rowOf(out.pick.designation).d, P.bearings(k).d, what);
                    end
                    fast = any(strcmp(out.pick.result, {'order', 'ask'}));
                    tc.verifyEqual(any(strcmp({out.warnings.code}, ['bearing_' out.pick.result])), ...
                        fast || strcmp(out.pick.result, 'unloaded'), what);
                end
            end
        end

        function testTheBoreAloneGivesTheSameAnswer(tc)
            % The check of a design tries the bearings of the shaft's bore alone, without their rows.
            for change = {{}, {'d_mm', 33.3}, {'d_mm', 500}, {'n_rpm', 60000}, {'Top_C', 200}, {'L10req_h', 1e9}, ...
                    {'Dmax_mm', 1}, {'brg_type', 'four_point'}, {'brg_type', 'deep_groove'}, {'Fa0_N', 2e4}, ...
                    {'n_rpm', 25000, 'L10req_h', 200}}
                in = gbd.calc.defaults(gbd.calc.bearing.spec());
                for k = 1:2:numel(change{1})
                    in.(change{1}{k}) = change{1}{k + 1};
                end
                what = strjoin(cellfun(@char, cellfun(@string, change{1}, 'UniformOutput', false), 'UniformOutput', false));
                [whole, one] = deal(gbd.calc.bearing.compute(in), gbd.calc.bearing.compute(in, 'bore'));
                tc.verifyEqual(one.rows, whole.rows(~startsWith({whole.rows.id}, 'cand_')), what);
                rest = {'rows', 'figures'};
                tc.verifyEqual(rmfield(one, rest), rmfield(whole, rest), what);
            end
        end

        function testTheBearingTakenIsTheFirstOfAll(tc)
            % the sizing takes a bearing without judging the others: over the bores, loads, speeds,
            % tilts and envelopes of designs it is the pick of gbd.calc.bearing.select
            T = gbd.calc.bearing.catalog();
            F = gbd.calc.bearing.factors();
            rng(11);
            some = @(v) v(randi(numel(v)));
            got = {};
            for type = {'cyl_roller', 'deep_groove', 'angular_40', 'four_point'}
                bores = unique(T.d(T.type == type{1}));
                for j = 1:120
                    d = some(bores);
                    Fr = 10^(2.5 + 2 * rand);
                    Fa = some([0, 0, 0.2, 1.5]) * Fr;
                    L = struct('spectrum', [0.2, Fr, Fa; 0.8, 0.6 * Fr, 0.6 * Fa], 'n', 10^(3 + 1.4 * rand), ...
                        'Fr0', 1.5 * Fr, 'Fa0', 1.5 * Fa, 'kos', 1.2, 'L10req', some([500, 5000, 20000]), ...
                        's0min', 1.5, 'a1', some([1, 0.25]), 'ec', NaN, 'nu', some([4, 12, 40]), ...
                        'a_steel', some([1, 4.5]));
                    if rand < 0.6
                        [L.gap, L.tilt_load, L.tilt_case] = deal(some([-0.01, 0.02]), 1e-3 * rand, 2e-4);
                    end
                    req = struct('type', type{1}, 'd', d, 'Dmax', some({[], 2 * d, 1.6 * d}), 'Bmax', [], ...
                        'cleanliness', some({'high', 'typical'}), 'DNmax', some([Inf, 1.5e6]));
                    [~, ~, first] = gbd.calc.bearing.select(L, req, T(T.d == d, :), F);
                    pick = gbd.calc.bearing.take(L, req);
                    tc.verifyEqual(pick, first);
                    got{end + 1} = pick.result; %#ok<AGROW>
                end
            end
            for result = {'standard', 'order', 'ask', 'none'}
                tc.verifyGreaterThan(nnz(strcmp(got, result{1})), 2, result{1});
            end
        end

        function testPassingCandidatesRankedByMass(tc)
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.bearing.compute(in);
            [L, req] = loadsOf(in);
            T = gbd.calc.bearing.catalog();
            F = gbd.calc.bearing.factors();
            cands = gbd.calc.bearing.select(L, req, T, F);
            pass = cands([cands.pass]);
            tc.assertNotEmpty(pass);
            n = numel(pass);
            tc.verifyTrue(all([cands(1:n).pass]), 'The candidates that fit come first.');
            tc.verifyTrue(issorted([pass.mass]), 'The candidates that fit by mass.');
            tc.verifyTrue(issorted([cands(n + 1:end).excess]), 'The others by their excess.');
            tc.verifySubstring(out.headline.label_tr, pass(1).designation);
            tc.verifySubstring(out.headline.label_en, pass(1).designation);
            tc.verifyEqual(out.headline.value, pass(1).Lnm_h, 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.state, 'pass');
            ec = F.ec(F.ec.class == string(in.cleanliness), :);
            for c = reshape(pass, 1, [])
                t = T(T.designation == c.designation, :);
                b = struct('type', in.brg_type, 'C', t.C, 'C0', t.C0, 'Pu', t.Pu, 'f0', t.f0, ...
                    'd', t.d, 'D', t.D, 'n_lim', t.n_lim);
                L.ec = ec.ec_small_lo;
                if (t.d + t.D) / 2 >= 100
                    L.ec = ec.ec_large_lo;
                end
                r = gbd.calc.bearing.life(b, L);
                tc.verifyEqual(t.d, in.d_mm, c.designation);
                tc.verifyGreaterThanOrEqual(r.Lnm_h, in.L10req_h, c.designation);
                tc.verifyGreaterThanOrEqual(r.s0, in.s0min, c.designation);
                tc.verifyLessThanOrEqual(r.n_need, t.n_lim, c.designation);
                tc.verifyEqual(c.Lnm_h, r.Lnm_h, 'RelTol', 1e-12, c.designation);
            end

            % an envelope: an outside diameter of at most 85 mm
            in.Dmax_mm = 85;
            [L, req] = loadsOf(in);
            cands = gbd.calc.bearing.select(L, req, T, F);
            for c = reshape(cands, 1, [])
                if T.D(T.designation == c.designation) > 85
                    tc.verifyTrue(ismember('envelope', c.reasons), c.designation);
                    tc.verifyFalse(c.pass, c.designation);
                end
            end
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifySubstring(out.headline.label_tr, pass(1).designation);

            % both limits too small: the advice names both, and its sizes are enough
            in.Dmax_mm = 50;
            in.Bmax_mm = 5;
            out = gbd.calc.bearing.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'bearing_no_fit'));
            tc.assertNumElements(w, 1);
            sizes = str2double(regexp(w.action_en, '[\d.]+(?= mm)', 'match'));
            tc.assertNumElements(sizes, 2, w.action_en);
            in.Dmax_mm = sizes(1);
            in.Bmax_mm = sizes(2);
            [L, req] = loadsOf(in);
            cands = gbd.calc.bearing.select(L, req, T, F);
            near = cands(arrayfun(@(c) contains(w.msg_en, c.designation), cands));
            tc.assertNotEmpty(near, w.msg_en);
            tc.verifyFalse(ismember('envelope', near(1).reasons), w.action_en);
        end
    end
end

% ---------------------------------------------------------------- helpers

function [in, S] = inputOf(res, key)
% The page's inputs for the main bearing key of a design, and the page definition.
S = gbd.calc.bearing.spec();
sets = gbd.calc.bearing.designSets(res);
in = withSet(S, sets(strcmp({gbd.arch.parts(res).bearings.key}, key)));
end

function in = koyo6308()
% The inputs of Example 2 of the Koyo/JTEKT page in the check mode: a 6308 under
% Fr 3500 N and Fa 1000 N at 800 min-1.
S = gbd.calc.bearing.spec();
in = gbd.calc.defaults(S);
in.brg_mode = 'check';
in.brg_type = 'deep_groove';
in.C_N = 50900;
in.C0_N = 24000;
in.f0 = 13.2;
in.d_mm = 40;
in.D_mm = 90;
in.n_rpm = 800;
in.load_spectrum.share_pct = 100;
in.load_spectrum.Fr_N = 3500;
in.load_spectrum.Fa_N = 1000;
end

function [L, req] = loadsOf(in)
% The loads and requirements of gbd.calc.bearing.select for the inputs in of the
% selector: the time shares as fractions, the oil's viscosity at its temperature, a1 of
% the reliability; the selector takes e_C of each candidate from the cleanliness class.
F = gbd.calc.bearing.factors();
t = in.load_spectrum;
nu = in.nuop_cSt;
if isempty(nu)
    nu = gbd.calc.shared.walther(in.nu40_cSt, in.nu100_cSt, in.Top_C);
end
reliability = str2double(in.reliability(2:end));
L = struct('spectrum', [t.share_pct / 100, t.Fr_N, t.Fa_N], 'n', in.n_rpm, 'Fr0', in.Fr0_N, ...
    'Fa0', in.Fa0_N, 'kos', in.kos, 'L10req', in.L10req_h, 's0min', in.s0min, ...
    'a1', F.a1.a1(F.a1.reliability_pct == reliability), 'ec', NaN, 'nu', nu);
req = struct('type', in.brg_type, 'd', in.d_mm, 'Dmax', in.Dmax_mm, 'Bmax', in.Bmax_mm, ...
    'cleanliness', in.cleanliness, 'DNmax', in.DNmax);
end

function [cands, nearest, pick] = selected(in)
% The candidates of the selector for the inputs in.
[L, req] = loadsOf(in);
[cands, nearest, pick] = gbd.calc.bearing.select(L, req, gbd.calc.bearing.catalog(), gbd.calc.bearing.factors());
end

function in = rollerInputs(d, n, Fr)
% The selector for a cylindrical roller bearing of bore d at n under the radial load Fr, the
% other inputs at their defaults.
in = gbd.calc.defaults(gbd.calc.bearing.spec());
in.brg_type = 'cyl_roller';
in.d_mm = d;
in.n_rpm = n;
[in.load_spectrum.Fr_N, in.Fr0_N] = deal(Fr);
[in.load_spectrum.Fa_N, in.Fa0_N] = deal(0);
end

function w = theWarning(tc, out, field, code, severity)
% The one warning code on field, of severity.
W = warningsOn(out, field);
w = W(strcmp({W.code}, code));
tc.verifyNumElements(w, 1, sprintf('%s on %s', code, field));
if isscalar(w)
    tc.verifyEqual(w.severity, severity, code);
end
end

function verifyNumbers(tc, w, allowed, what)
% The numbers the action of warning w names, in either language, are among allowed (the
% catalogue's range, the shaft's bore and the bore advised): no bore below the shaft's.
for t = {w.action_tr, w.action_en}
    found = str2double(regexp(t{1}, '\d+', 'match'));
    tc.verifyTrue(all(ismember(found, allowed)), sprintf('%s: %s', what, t{1}));
end
end

function directed(tc, w, wordTr, wordEn, limit)
% The action of warning w says which way (wordTr, wordEn) and, when limit is given, the
% allowed limit in the number format of each language.
if ~isscalar(w)
    return
end
tc.verifySubstring(w.action_tr, wordTr, w.code);
tc.verifySubstring(w.action_en, wordEn, w.code);
if ~isempty(limit)
    tc.verifySubstring(w.action_tr, gbd.ui.fmt(limit, 'tr'), w.code);
    tc.verifySubstring(w.action_en, gbd.ui.fmt(limit, 'en'), w.code);
end
end
