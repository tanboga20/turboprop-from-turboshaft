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
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, 'pass');
            in.C_N = 0.98 * in.C_N;
            tc.verifyEqual(checkOf(gbd.calc.bearing.compute(in), 'life').state, 'finding');
        end

        function testNoFitLeadsWithABiggerBearing(tc)
            % A life no bearing of the bore reaches: the action first names the next bore of
            % the catalogue (or another type), then relaxing the requirement, where the life
            % reached is not far below it.
            S = gbd.calc.bearing.spec();
            in = gbd.calc.defaults(S);
            in.L10req_h = 4e5;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            w = theWarning(tc, out, 'L10req_h', 'bearing_no_fit', 'warning');
            T = gbd.calc.bearing.catalog();
            bores = unique(T.d(T.type == string(in.brg_type)));
            next = min(bores(bores > in.d_mm));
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
                verifyNumbers(tc, w, [bores(1), bores(end), in.d_mm, next], type{1});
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
            in = koyo6308();
            in.nlim_rpm = 500;                      % faster than its catalogue: the maker is asked
            tc.verifyTrue(startsWith(gbd.calc.bearing.compute(in).summary_en, 'It is not possible to say'));
            % a selection that carries the load but fails another check says so
            in = gbd.calc.defaults(gbd.calc.bearing.spec());
            in.brg_type = 'cyl_roller';
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(checkOf(out, 'axial').state, 'finding');
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', 'başka bir kontrol uygun değil: eksenel yük', ...
                'en', 'another check has failed: axial load')});
        end

        function testCoverage(tc)
            C = gbd.calc.bearing.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'partial', 'supported', 'partial', ...
                'unsupported', 'unsupported', 'unsupported'});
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
        end

        function testKoyoExample2DeepGroove(tc)
            % Koyo/JTEKT page, Example 2: a 6308 (Cr 50.9 kN, C0r 24.0 kN, f0 13.2) under
            % Fr 3500 N and Fa 1000 N at 800 min-1; the page gives X 0.56, Y 1.82 and
            % Pr = 3780 N, and in Example 3 its basic rating life, 50900 h (rounded from
            % its Pr). e and Y here by linear interpolation in f0·Fa/C0 = 0.55 between
            % the rows 0.345 and 0.689 of the maker's table (data/bearing_xy.csv).
            in = koyo6308();
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'e'), 0.24384, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'X'), 0.56, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'Y'), 1.823140, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'Y'), 1.82, 'AbsTol', 5e-3);
            P = rowValue(out, 'P_eq');
            tc.verifyEqual(P, 3783.14, 'AbsTol', 1e-2);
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
            % Y 1.54; here by linear interpolation between the rows 1.03 and 1.38 of the
            % maker's table. Its C does not enter e and Y. The 6308 of Example 2 "by the
            % same steps": L10h about 11500 h.
            in = koyo6308();
            in.load_spectrum.Fr_N = 4000;
            in.load_spectrum.Fa_N = 2400;
            in.n_rpm = 1000;
            in.C0_N = 29500;
            in.f0 = 13.3;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'e'), 0.282973, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'e'), 0.283, 'AbsTol', 5e-4);
            tc.verifyEqual(rowValue(out, 'Y'), 1.55 - 0.1 * (13.3 * 2400 / 29500 - 1.03) / 0.35, ...
                'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'Y'), 1.535133, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'Y'), 1.54, 'AbsTol', 5e-3);
            in.C0_N = 24000;
            in.f0 = 13.2;
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(rowValue(out, 'L10h'), 11494.1, 'RelTol', 1e-5);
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
            % one value per x
            tc.verifyEqual(a('ball', 2, [0.05, 0.5]), [a('ball', 2, 0.05), 50], 'RelTol', 1e-15);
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
            % The input shaft's roller bearing of the study: bore 40 mm at 22000 rpm, too
            % fast for every catalogue bearing of that bore. DN = 968,000 is within the
            % 1,000,000 of a brass cage (Timken, Aerospace Design Guide, page 15), and the
            % size 308 (page 18: C 85,600 N, C0 77,900 N) is the smallest that carries the
            % load: C_req is 67.5 kN.
            res = designCase('M1');
            [in, S] = inputOf(res, 'inp_roller');
            tc.verifyEqual([in.d_mm, in.n_rpm], [40, 22000]);
            tc.verifyEqual({in.brg_type, in.brg_mode}, {'cyl_roller', 'select'});
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.cage, out.pick.sure}, ...
                {'order', 'RUB 308', 'brass', true});
            tc.verifyEqual([out.pick.DN, out.pick.DN_max], [968000, 1e6], 'RelTol', 1e-12);
            % the basic life by hand, from the rating of the guide
            L10h = in.L10req_h * (85600 / rowValue(out, 'C_req'))^(10 / 3);
            tc.verifyEqual(out.headline.value, L10h, 'RelTol', 1e-9);
            tc.verifyEqual(out.headline.state, 'pass');
            tc.verifySubstring(out.headline.label_tr, 'RUB 308');
            tc.verifySubstring(out.headline.label_tr, 'Sipariş');
            tc.verifySubstring(out.headline.label_en, 'to order');
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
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
            tc.verifyEqual(r.symbol, 'L_{10h}');

            % one warning with the name, the cage and the oil of the order
            w = theWarning(tc, out, 'n_rpm', 'bearing_order', 'warning');
            tc.verifySubstring(w.msg_tr, gbd.ui.fmt(24200, 'tr'));
            tc.verifySubstring(w.msg_en, gbd.ui.fmt(24200, 'en'));
            verifySays(tc, w.action_tr, {'RUB 308', 'pirinç', 'iç bilezi', 'Cu'});
            verifySays(tc, w.action_en, {'RUB 308', 'brass', 'inner ring', 'Cu'});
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
            [in, S] = inputOf(designCase('M1'), 'inp_QJ');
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
            % roller is still named, its life not judged, and the maker has to confirm it
            [in, S] = inputOf(designCase('M1'), 'inp_roller');
            in.load_spectrum.Fr_N = 1.5 * in.load_spectrum.Fr_N;
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual({out.pick.result, out.pick.designation, out.pick.sure}, {'order', 'RUB 408', false});
            life = checkOf(out, 'life');
            tc.verifyEqual(life.state, 'not_evaluated');
            tc.verifyLessThan(life.value, in.L10req_h);
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            verifySays(tc, life.reason_tr, {'ISO 281', 'üretici'});
            verifySays(tc, theWarning(tc, out, 'n_rpm', 'bearing_order', 'warning').msg_tr, {'onayla'});
            r = out.rows(strcmp({out.rows.id}, 'cand_RUB408'));
            verifySays(tc, r.method_en, {'roughly', 'brass'});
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
            [in, S] = inputOf(designCase('M1'), 'inp_roller');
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

        function testBearingEnteredFasterThanItsCatalogue(tc)
            % check mode: within its limiting speed a pass, above it neither passed nor failed
            % with the cage it would need, above every cage a finding
            in = koyo6308();
            in.nlim_rpm = 9500;
            state = @(out) checkOf(out, 'speed').state;
            tc.verifyEqual(state(gbd.calc.bearing.compute(in)), 'pass');
            in.n_rpm = 20000;                       % DN 880,000: a brass cage
            out = gbd.calc.bearing.compute(in);
            gbd.calc.validateOut(out, gbd.calc.bearing.spec());
            tc.verifyEqual({state(out), out.pick.result}, {'not_evaluated', ''});
            w = theWarning(tc, out, 'n_rpm', 'bearing_speed_order', 'warning');
            verifySays(tc, w.action_en, {'brass', 8630});                % 9500/1.1 = 8636.4
            in.n_rpm = 50000;                       % DN 2,200,000: above the deep groove's 2,000,000
            out = gbd.calc.bearing.compute(in);
            tc.verifyEqual(state(out), 'finding');
            theWarning(tc, out, 'n_rpm', 'bearing_speed_high', 'warning');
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
    'cleanliness', in.cleanliness);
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
