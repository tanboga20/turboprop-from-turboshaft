classdef ShaftCalcTest < matlab.unittest.TestCase
    %SHAFTCALCTEST The shaft calculator: the fatigue and static safeties by the design's
    %   method (Shigley's Marin factors and Goodman line), the first bending critical
    %   speed (a disc at any place and the shaft's own mass by Dunkerley's formula, or an
    %   overhung disc), the deflection and slope (Shigley 10th ed., Table A-9) and the
    %   shafts taken from a design (gbd.calc.shaft).
    %
    %   Independent checks: hand-computed cases of the relations (every intermediate value
    %   in the comments); the stored numbers of the study's three shafts in the trace.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.shaft.spec();
            bad = struct('field', {'do_mm', 'L_mm', 'Su_MPa', 'n_rpm'}, 'value', {[], 0, NaN, -1});
            verifyCalcBasics(tc, S, @gbd.calc.shaft.compute, bad);
        end

        function testDrawingInTwoAxes(tc)
            % each curve in its own axes, one above the other over the same x, in a figure
            % (the report) and in the grid of a page
            S = gbd.calc.shaft.spec();
            out = gbd.calc.shaft.compute(gbd.calc.defaults(S));
            fig = figure('Visible', 'off');
            tc.addTeardown(@() close(fig));
            win = uifigure('Visible', 'off');
            tc.addTeardown(@() delete(win));
            for ax = {axes(fig), uiaxes(uigridlayout(win, [1 1]))}
                box = ax{1}.Parent;
                out.figures{1}(ax{1}, 'tr');
                both = findall(box, 'Type', 'axes');
                tc.assertNumElements(both, 2);
                other = both(both ~= ax{1});
                for one = [ax{1}, other]
                    curve = findobj(one, 'Type', 'line');
                    tc.assertNumElements(curve, 1);
                    tc.verifyGreaterThan(max(curve.YData), 0);
                    tc.verifyNotEmpty(one.Subtitle.String);
                end
                tc.verifyEqual(other.XLim, ax{1}.XLim);
                if isa(box, 'matlab.ui.container.GridLayout')
                    tc.verifyEqual(box.RowHeight, {'1x', '1x'});
                    tc.verifyEqual([ax{1}.Layout.Row, other.Layout.Row], [1 2]);
                else
                    tc.verifyGreaterThan(ax{1}.Position(2), sum(other.Position([2 4])));
                end
            end
        end

        function testThreeStates(tc)
            % the Goodman fatigue safety against n_f,min
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(in), 'n_f').state, 'pass');
            heavy = in;
            heavy.Malt_Nm = 2000;
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(heavy), 'n_f').state, 'finding');
            missing = in;
            missing.do_mm = [];
            c = checkOf(gbd.calc.shaft.compute(missing), 'n_f');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'do_mm'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.shaft.spec();
            base = gbd.calc.defaults(S);

            % a bore as wide as the shaft
            in = base;
            in.di_mm = 50;
            out = gbd.calc.shaft.compute(in);
            w = theWarning(tc, out, 'di_mm', 'shaft_bore', 'error');
            directed(tc, w, 'azalt', 'Reduce', 40);
            tc.verifyEqual(checkOf(out, 'n_f').state, 'not_evaluated');
            tc.verifyEqual(checkOf(out, 'critical').state, 'not_evaluated');

            % a shaft that breaks: the load it breaks at, as a multiple of the limit load
            in = base;
            in.Mlim_Nm = 20000;
            out = gbd.calc.shaft.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'shaft_ultimate'));
            tc.assertNumElements(w, 1);
            tc.verifySubstring(w.msg_tr, 'limit yükün 1,5 katında kırılır');
            tc.verifySubstring(w.msg_en, 'breaks at 1.5 times the limit load');

            % the disc beyond the span
            in = base;
            in.x_mm = 300;
            out = gbd.calc.shaft.compute(in);
            w = theWarning(tc, out, 'x_mm', 'shaft_position', 'error');
            directed(tc, w, 'azalt', 'Reduce', 200);
            tc.verifyEqual(checkOf(out, 'deflection').state, 'not_evaluated');
            tc.verifyEqual(checkOf(out, 'n_f').state, 'pass');

            % fatigue: the action names the least whole-millimetre diameter that passes,
            % found here by computing the page at each diameter
            in = base;
            in.Malt_Nm = 2000;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_fatigue', 'warning');
            d = 41;
            while rowValue(gbd.calc.shaft.compute(setField(in, 'do_mm', d)), 'n_f') < in.nfmin
                d = d + 1;
            end
            directed(tc, w, 'artır', 'Raise', d);
            verifySays(tc, {w.msg_tr, w.msg_en}, {rowValue(gbd.calc.shaft.compute(in), 'n_f'), in.nfmin});

            % the critical speed below its limit: the least whole-millimetre diameter that
            % reaches it, or a shorter span
            in = base;
            in.n_rpm = 60000;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_critical', 'warning');
            d = 41;
            while strcmp(checkOf(gbd.calc.shaft.compute(setField(in, 'do_mm', d)), 'critical').state, 'finding')
                d = d + 1;
            end
            directed(tc, w, 'artır', 'Raise', d);
            verifySays(tc, {w.action_tr, w.action_en}, {labelOf(S, 'L_mm'), struct('tr', 'azalt', 'en', 'reduce')});
            % no diameter the field takes reaches it: the action says so
            in.L_mm = 1e4;
            in.do_mm = 1000;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_critical', 'warning');
            directed(tc, w, 'yetmez', 'not enough', 1000);

            % the static safeties advise the load that strains the section most: the torque
            % counts sqrt(3)/2 times the bending moment in the von Mises stress
            in = base;
            in.do_mm = 1000;
            for c = {'Tlim_Nm', 1e6, 137.5; 'Mlim_Nm', 275, 1e6}'
                in.di_mm = 999;
                in.Tlim_Nm = c{2};
                in.Mlim_Nm = c{3};
                w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_yield', 'warning');
                verifySays(tc, {w.action_tr, w.action_en}, {labelOf(S, c{1})}, c{1});
            end

            % the deflection above its limit: y goes with 1/I, so the diameter that gives
            % y_lim is (d_i^4 + (d_o^4 - d_i^4) y/y_lim)^(1/4), shown rounded up
            in = base;
            in.Fr_N = 10000;
            out = gbd.calc.shaft.compute(in);
            w = theWarning(tc, out, 'do_mm', 'shaft_deflection', 'warning');
            need = (40^4 * rowValue(out, 'y_load') / in.ylim_mm)^(1 / 4);
            directed(tc, w, 'artır', 'Raise', ceil(need));
            tc.verifySubstring(w.action_en, 'reduce');
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(setField(in, 'do_mm', ceil(need))), 'deflection').state, 'pass');
            % beyond the largest diameter the field takes: no diameter is offered
            in.Fr_N = 1e7;
            in.L_mm = 1e4;
            in.x_mm = [];
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_deflection', 'warning');
            directed(tc, w, 'yetmez', 'not enough', 1000);
        end

        function testTheSummarySaysWhatIsNotEnough(tc)
            % good: the safety factor nearest to its limit and the other two; the strength
            % too small; the strength sufficient, but another check fails: that one with its
            % numbers; a check not evaluated: said
            S = gbd.calc.shaft.spec();
            base = gbd.calc.defaults(S);
            out = gbd.calc.shaft.compute(base);
            verifySays(tc, {out.summary_tr, out.summary_en}, {rowValue(out, 'n_f'), 1.5, rowValue(out, 'n_y'), ...
                rowValue(out, 'n_u'), struct('tr', 'taşır', 'en', 'carries')});
            weak = gbd.calc.shaft.compute(setField(base, 'Malt_Nm', 2000));
            verifySays(tc, {weak.summary_tr, weak.summary_en}, {rowValue(weak, 'n_f'), 1.5, ...
                struct('tr', 'taşımaz', 'en', 'does not carry'), ...
                struct('tr', 'Sınırın en çok altında kalan değer', 'en', 'furthest below its limit')});
            tc.verifySubstring(out.summary_tr, 'Sınıra en yakın değer');
            fast = gbd.calc.shaft.compute(setField(base, 'n_rpm', 60000));
            verifySays(tc, {fast.summary_tr, fast.summary_en}, {rowValue(fast, 'n_crit'), rowValue(fast, 'n_lim'), ...
                struct('tr', 'kritik devri', 'en', 'critical speed'), struct('tr', 'yeterli', 'en', 'strong enough')});
            soft = gbd.calc.shaft.compute(setField(base, 'Fr_N', 10000));
            verifySays(tc, {soft.summary_tr, soft.summary_en}, {rowValue(soft, 'y_load'), base.ylim_mm, 'mm'});
            open = gbd.calc.shaft.compute(setField(base, 'E_MPa', []));
            verifySays(tc, {open.summary_tr, open.summary_en}, {struct('tr', 'değerlendirilemedi', 'en', 'could not be evaluated')});
            none = gbd.calc.shaft.compute(setField(base, 'do_mm', []));
            verifySays(tc, {none.summary_tr, none.summary_en}, {labelOf(S, 'do_mm')});
        end

        function testEveryInputSaysWhatItIs(tc)
            S = gbd.calc.shaft.spec();
            for d = S.inputs
                tc.verifyNotEmpty(gbd.calc.helpText('calc.shaft', d, 'tr'), d.id);
                tc.verifyNotEmpty(gbd.calc.helpText('calc.shaft', d, 'en'), d.id);
            end
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.shaft.spec();
            out = gbd.calc.shaft.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(rowValue(out, 'n_f'), 'tr', 1.5));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(rowValue(out, 'n_f'), 'en', 1.5));
        end

        function testSurfaceFactorCitesItsEdition(tc)
            % 1.38 S_u^-0.067 is the ground surface of Table 6-2 in Shigley's 11th edition,
            % the one the design's layout.shafts cites: the page cites it for this factor,
            % the 10th for the rest of the method
            S = gbd.calc.shaft.spec();
            ka = S.inputs(strcmp({S.inputs.id}, 'ka'));
            verifySays(tc, ka.source_tr, {1.38, -0.067, 11, 6, 2});
            verifySays(tc, ka.source_en, {1.38, -0.067, 6, 2});
            verifySays(tc, S.panels.sources_tr{1}, {11, 6, 2});
            verifySays(tc, S.panels.sources_en{1}, {6, 2});
        end

        function testCoverage(tc)
            C = gbd.calc.shaft.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'unsupported', 'partial', 'unsupported', ...
                'unsupported', 'partial', 'partial'});
            tc.verifySubstring(C(1).item_en, 'Goodman');
            tc.verifySubstring(C(2).item_tr, 'DIN 743');
            verifySays(tc, C(2).reason_tr, {'Shigley', 'onun yerine', 'yoktur', '15.3.5'});
            verifySays(tc, C(2).reason_en, {'Shigley', 'instead', 'not', '15.3.5'});
            tc.verifySubstring(C(3).item_en, 'stepped');
            tc.verifySubstring(C(4).item_en, 'gyroscopic');
            % a propeller's gyroscopic effect raises the forward critical speed and lowers
            % the backward one: the reason gives a direction for the bearings alone
            verifySays(tc, C(4).reason_tr, {'kritik devri düşürür', 'jiroskop', 'hesaplanmaz'});
            verifySays(tc, C(4).reason_en, {'bearing', 'decrease', 'critical speed', 'gyroscopic', 'none'});
            tc.verifySubstring(C(5).item_en, 'Torsional');
            % the second transverse load of a design's shaft that the one-load model leaves out
            tc.verifySubstring(C(6).reason_en, 'M0');
            tc.verifySubstring(C(6).reason_en, 'M3');
            % the Intermediate shaft of M3 by the name its set carries: its one load at
            % mid-span, the other left out
            tc.verifySubstring(C(6).reason_tr, 'Ara mil');
            tc.verifySubstring(C(6).reason_en, 'Intermediate shaft');
            tc.verifySubstring(C(6).reason_en, 'mid-span');
            % Dudley's mesh limit is not applied to an overhung tip
            tc.verifySubstring(C(7).item_en, 'overhung tip');
            tc.verifySubstring(C(7).reason_en, 'not a mesh');
        end

        function testDefaultsAsEstimatedByHand(tc)
            % d 40, L 200, the disc of 5 kg and 1000 N at mid-span, 20000 rpm. By hand:
            % y = F L^3/(48 E I) = 1000 200^3/(48 205e3 125664) = 0,0065 mm <= 0,0254 mm;
            % n_crit about 48600 rpm >= 1,2 1,01 20000 = 24240 rpm; n_f about 7,6 >= 1,5
            S = gbd.calc.shaft.spec();
            out = gbd.calc.shaft.compute(gbd.calc.defaults(S));
            tc.verifyEqual({out.checks.id}, {'n_f', 'n_y', 'n_u', 'critical', 'deflection'});
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            tc.verifyEqual(rowValue(out, 'y_load'), 0.0065, 'RelTol', 0.01);
            tc.verifyEqual(rowValue(out, 'n_crit'), 48600, 'RelTol', 0.01);
            tc.verifyEqual(rowValue(out, 'n_lim'), 24240, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'n_f'), 7.6, 'RelTol', 0.01);
            % the headline: the least of n_f/n_f,min, n_y and n_u
            tc.verifyEqual(out.headline.value, min([rowValue(out, 'n_f') / 1.5, rowValue(out, 'n_y'), ...
                rowValue(out, 'n_u')]), 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.unit, '–');
            tc.verifyNumElements(out.figures, 1);
        end

        function testShigleyMethodHandCase(tc)
            % A hand-checkable case (Shigley's solved examples use other criteria): d_o 30,
            % d_i 0, T 200, M_alt 100, F_a 0, T_lim 275, M_lim 137,5, S_u 1240, S_y 1100,
            % K_f 2, K_fs 1,6, k_a empty (1,38 1240^-0,067 = 0,856287951938), k_e 0,753:
            % W_b = pi 30^3/32 = 2650,72; sigma_a = 2 100e3/W_b; sigma_m = sqrt(3) 1,6 200e3/(2 W_b);
            % k_b = 1,24 30^-0,107; S_e = 620 k_a k_b k_e; n_f = 1/(sigma_a/S_e + sigma_m/S_u);
            % sigma_lim = sqrt((137,5e3/W_b)^2 + 3 (275e3/(2 W_b))^2); n_y = S_y/sigma_lim;
            % n_u = S_u/(1,5 sigma_lim)
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            in.do_mm = 30;
            out = gbd.calc.shaft.compute(in);
            want = struct('sigma_a', 75.4512322806, 'sigma_m', 104.548294243, 'k_b', 0.861727020333, ...
                'S_e', 344.489675223, 'n_f', 3.29667057486, 'sigma_lim', 103.745444386, ...
                'n_y', 10.6028752059, 'n_u', 7.96822136683);
            for f = reshape(fieldnames(want), 1, [])
                tc.verifyEqual(rowValue(out, f{1}), want.(f{1}), 'RelTol', 1e-10, f{1});
            end
        end

        function testSizeFactorHeldToItsRange(tc)
            % Shigley's k_b (6-20) holds from 2.79 to 254 mm: below, its value at 2.79 mm
            % (1.24 2.79^-0.107), above, 0.6, the lower end of the 0.60 to 0.75 Shigley gives
            % for larger sizes after (6-20), not the relation's 1.51 254^-0.157 = 0.633; S_e
            % and n_f follow, with an info note on d_o that says which. Inside the range
            % nothing changes (the hand case of 30 mm above)
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            in.di_mm = 0;
            ref = gbd.calc.shaft.compute(in);
            tc.verifyEmpty(warningsOn(ref, 'do_mm'));
            for c = [2, 1.24 * 2.79^(-0.107), 1.24 * 2^(-0.107); 400, 0.6, 1.51 * 400^(-0.157)]'
                in.do_mm = c(1);
                out = gbd.calc.shaft.compute(in);
                gbd.calc.validateOut(out, S);
                what = sprintf('d_o %g', c(1));
                tc.verifyEqual(rowValue(out, 'k_b'), c(2), 'RelTol', 1e-12, what);
                % S_e = min(0.5 S_u, 700) k_a k_b k_e: legacy's S_e scaled to the held k_b
                lin = struct('shaft_su', in.Su_MPa, 'shaft_sy', in.Sy_MPa, 'Kf', in.Kf, ...
                    'Kfs', in.Kfs, 'ka', 1.38 * in.Su_MPa^(-0.067), 'ke', in.ke, ...
                    'nf_min', in.nfmin, 'ult_factor', in.kult);
                if ~isempty(in.ka)
                    lin.ka = in.ka;
                end
                sh = shaft_check(c(1), 0, in.T_Nm, in.Malt_Nm, in.Fa_N, in.Tlim_Nm, in.Mlim_Nm, ...
                    in.Falim_N, lin);
                Se = sh.S_e * c(2) / c(3);
                tc.verifyEqual(rowValue(out, 'S_e'), Se, 'RelTol', 1e-12, what);
                tc.verifyEqual(rowValue(out, 'n_f'), 1 / (sh.sigma_a / Se + sh.sigma_m / in.Su_MPa), ...
                    'RelTol', 1e-12, what);
                w = theWarning(tc, out, 'do_mm', 'shaft_kb_range', 'info');
                tc.verifySubstring(w.msg_en, '2.79–254 mm', what);
                tc.verifySubstring(w.msg_tr, gbd.ui.fmt(c(2), 'tr'), what);
                tc.verifySubstring(w.msg_en, gbd.ui.fmt(c(2), 'en'), what);
                tc.verifyEmpty(strfind(w.msg_en, 'end value'), what);
            end
            % the note says which: held at the value at 2.79 mm below, Shigley's lower end
            % of 0.60–0.75 for larger sizes above
            in.do_mm = 2;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_kb_range', 'info');
            tc.verifySubstring(w.msg_en, 'too thin');
            verifySays(tc, w.msg_en, {2.79, 'mm'});
            tc.verifySubstring(w.msg_tr, 'ince');
            tc.verifySubstring(w.msg_tr, '2,79 mm’deki değerini');
            in.do_mm = 400;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_kb_range', 'info');
            tc.verifySubstring(w.msg_en, 'too thick');
            verifySays(tc, w.msg_en, {0.60, 0.75, 6, 20, 'smallest'});
            tc.verifySubstring(w.msg_tr, 'kalın');
            verifySays(tc, w.msg_tr, {0.60, 0.75, 6, 20, 'en küçüğü'});
            tc.verifyLessThan(0.6, 1.51 * 254^(-0.157));
            tc.verifyEqual(1.51 * 254^(-0.157), 0.633, 'AbsTol', 5e-4);
        end

        function testCriticalSpeedHandCases(tc)
            % E 205e3 MPa, rho 7,85e-6 kg/mm^3. d 40, L 500 without a disc: the shaft's own
            % mass alone, (pi/0,5)^2 sqrt(E I/mu) = 19265,1866448 rpm; a disc of 10 kg at
            % mid-span: n_disc = 30/pi sqrt(48 E I/L^3 1e3/10) = 9497,709 rpm, Dunkerley
            % 1/sqrt(1/n_disc^2 + 1/n_shaft^2) = 8518,73254748 rpm
            mat = struct('E', 205e3, 'rho', 7.85e-6);
            n = gbd.calc.shaft.critical('simply_supported', 40, 0, 500, 0, [], 250, mat);
            tc.verifyEqual(n, 19265.1866448, 'RelTol', 1e-10);
            [n, n_disc, n_shaft] = gbd.calc.shaft.critical('simply_supported', 40, 0, 500, 10, [], 250, mat);
            tc.verifyEqual(n_disc, 9497.709, 'RelTol', 1e-6);
            tc.verifyEqual(n_shaft, 19265.1866448, 'RelTol', 1e-10);
            tc.verifyEqual(n, 8518.73254748, 'RelTol', 1e-10);
            % the overhung disc: d 75/45, L 300, a 250, 76,4 kg: 30/pi sqrt(3 E I/(a^2 (L + a)) 1e3/m)
            tc.verifyEqual(gbd.calc.shaft.critical('overhung', 75, 45, 300, 76.4, 250, [], mat), ...
                5372.88845652, 'RelTol', 1e-10);
            % at mid-span it is the design's legacy critical_speed
            in = struct('shaft_E', 205e3, 'rho_steel', 7.85e-6);
            tc.verifyEqual(gbd.calc.shaft.critical('simply_supported', 40, 10, 500, 10, [], 250, mat), ...
                critical_speed('simply_supported', 40, 10, 500, 10, [], in), 'RelTol', 1e-12);
            tc.verifyEqual(gbd.calc.shaft.critical('overhung', 75, 45, 300, 76.4, 250, [], mat), ...
                critical_speed('overhung', 75, 45, 300, 76.4, 250, in), 'RelTol', 1e-12);
            % an empty x is mid-span
            tc.verifyEqual(gbd.calc.shaft.critical('simply_supported', 40, 0, 500, 10, [], [], mat), ...
                8518.73254748, 'RelTol', 1e-10);
            % the disc off centre: the stiffness 3 E I L/(x^2 (L - x)^2)
            [~, n150] = gbd.calc.shaft.critical('simply_supported', 40, 0, 500, 10, [], 150, mat);
            k = @(x) 3 * 500 / (x^2 * (500 - x)^2);
            tc.verifyEqual(n150 / n_disc, sqrt(k(150) / k(250)), 'RelTol', 1e-12);
        end

        function testDeflectionHandCases(tc)
            % Shigley 10th ed., Table A-9, by hand: d 40 (I = pi 40^4/64 = 125663,7 mm^4),
            % L 500, F 5000, E 205e3.
            D = gbd.calc.shaft.deflection('simply_supported', 40, 0, 500, 5000, 250, [], 205e3);
            % load at mid-span: F L^3/(48 E I) and F L^2/(16 E I)
            tc.verifyEqual(D.y_load, 0.505446338579, 'RelTol', 1e-10);
            tc.verifyEqual(D.y_max, D.y_load, 'RelTol', 1e-12);
            tc.verifyEqual(D.x_max, 250, 'RelTol', 1e-12);
            tc.verifyEqual(D.theta_A, 0.00303267803148, 'RelTol', 1e-10);
            tc.verifyEqual(D.theta_B, D.theta_A, 'RelTol', 1e-12);
            tc.verifyEqual(D.M_max, 5000 * 500 / 4 / 1000, 'RelTol', 1e-12);
            tc.verifyTrue(isnan(D.y_tip));
            % load at x 200 (p 200, q 300): under the load F p^2 q^2/(3 E I L) = 0,465819345635.
            % The largest deflection lies in the longer segment, between the load and
            % mid-span: in the segment beyond the load (s >= p) dy/ds = 0 at
            % s = L - sqrt((L^2 - p^2)/3) = 235,424868894, where
            % y = F p (L^2 - p^2)^(3/2)/(9 sqrt(3) E I L) = 0,479283056168. (The relation of
            % the segment before the load, sqrt((L^2 - q^2)/3) = 230,940, falls beyond that
            % segment's end at p = 200 and is not the maximum.)
            D = gbd.calc.shaft.deflection('simply_supported', 40, 0, 500, 5000, 200, [], 205e3);
            tc.verifyEqual(D.y_load, 0.465819345635, 'RelTol', 1e-10);
            tc.verifyEqual(D.y_max, 0.479283056168, 'RelTol', 1e-10);
            tc.verifyEqual(D.x_max, 235.424868894, 'AbsTol', 1e-6);
            tc.verifyEqual(max(D.ys), D.y_max, 'RelTol', 1e-4);       % the drawn curve agrees
            tc.verifyEqual(interp1(D.xs, D.ys, 200), D.y_load, 'RelTol', 1e-12);
            % the slopes F p q (L + q)/(6 E I L) and F p q (L + p)/(6 E I L)
            EI = 205e3 * pi * 40^4 / 64;
            tc.verifyEqual(D.theta_A, 5000 * 200 * 300 * 800 / (6 * EI * 500), 'RelTol', 1e-12);
            tc.verifyEqual(D.theta_B, 5000 * 200 * 300 * 700 / (6 * EI * 500), 'RelTol', 1e-12);
            % mirrored load (x 300): the same maximum at L - 235,42
            M = gbd.calc.shaft.deflection('simply_supported', 40, 0, 500, 5000, 300, [], 205e3);
            tc.verifyEqual(M.y_max, D.y_max, 'RelTol', 1e-12);
            tc.verifyEqual(M.x_max, 500 - D.x_max, 'AbsTol', 1e-9);
            % overhung d 75/45, L 300, a 250, F 1000: F a^2 (L + a)/(3 E I) = 0,0413460243846
            D = gbd.calc.shaft.deflection('overhung', 75, 45, 300, 1000, [], 250, 205e3);
            tc.verifyEqual(D.y_tip, 0.0413460243846, 'RelTol', 1e-10);
            tc.verifyEqual(D.y_load, D.y_tip);
            tc.verifyEqual(D.M_max, 1000 * 250 / 1000, 'RelTol', 1e-12);
            tc.verifyEqual(D.ys(end), D.y_tip, 'RelTol', 1e-12);
            EI = 205e3 * pi * (75^4 - 45^4) / 64;
            tc.verifyEqual(D.theta_B, 1000 * 250 * 300 / (3 * EI), 'RelTol', 1e-12);
        end

        function testStudyShaftsReproduceTheTrace(tc)
            res = designCase('M1');
            S = gbd.calc.shaft.spec();
            sets = gbd.calc.shaft.designSets(res);
            tc.verifyNumElements(sets, 3);
            tags = {'in', 'mid', 'prop'};
            names = {'sigma_a', 'σ_a'; 'sigma_m', 'σ_m'; 'S_e', 'S_e'; 'sigma_lim', 'σ_lim'; ...
                'n_f', 'n_f'; 'n_y', 'n_y'; 'n_u', 'n_u'};
            for k = 1:3
                out = gbd.calc.shaft.compute(withSet(S, sets(k)));
                for j = 1:size(names, 1)
                    tc.verifyEqual(rowValue(out, names{j, 1}), ...
                        traceValue(res, 'layout.shafts', [names{j, 2} ',' tags{k}]), 'RelTol', 1e-9, ...
                        sprintf('%s of %s', names{j, 1}, tags{k}));
                end
                tc.verifyEqual(rowValue(out, 'n_crit'), traceValue(res, 'layout.critical', ...
                    ['n_crit,' tags{k}]), 'RelTol', 1e-9, tags{k});
                tc.verifyEqual(rowValue(out, 'n_lim'), traceValue(res, 'layout.critical', ...
                    ['n_lim,' tags{k}]), 'RelTol', 1e-9, tags{k});
                tc.verifyEqual(sets(k).entry.do_mm, 'layout.shafts');
                tc.verifyEqual(sets(k).entry.n_rpm, 'layout.critical');
                tc.verifyEqual(sets(k).entry.md_kg, 'layout.critical');
            end
            P = gbd.arch.parts(res);
            tc.verifyEqual({sets.label_en}, {P.shafts.label_en});
            tc.verifyEqual(sets(3).values.shaft_model, 'overhung');
            tc.verifyEqual(sets(1).values.shaft_model, 'simply_supported');
        end

        function testSlopeCheckOnlyWhenGiven(tc)
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.shaft.compute(in);
            tc.verifyFalse(any(strcmp({out.checks.id}, 'slope')));
            theta = rowValue(out, 'theta_A');
            in.thetalim_rad = 1e-4;
            c = checkOf(gbd.calc.shaft.compute(in), 'slope');
            expected = 'finding';
            if theta <= 1e-4
                expected = 'pass';
            end
            tc.verifyEqual(c.state, expected);
            tc.verifyEqual(c.value, theta, 'RelTol', 1e-12);
            in.thetalim_rad = theta / 2;
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(in), 'slope').state, 'finding');
            in.thetalim_rad = 2 * theta;
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(in), 'slope').state, 'pass');
        end

        function testDesignMethodIsTheDefault(tc)
            % The simplified DIN 743 path is not offered (no source of its relations at
            % hand): the design's method is the one choice and every design set uses it.
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(in.shaft_method, 'design');
            d = S.inputs(strcmp({S.inputs.id}, 'shaft_method'));
            tc.verifyEqual(d.choices, {'design'});
            for set = reshape(gbd.calc.shaft.designSets(designCase('M1')), 1, [])
                tc.verifyEqual(set.values.shaft_method, 'design');
            end
            out = gbd.calc.shaft.compute(in);
            tc.verifyEmpty(intersect({out.checks.id}, {'S_D', 'S_F743'}));
            % another method is refused on its field and leaves the strength not evaluated
            in.shaft_method = 'din743';
            out = gbd.calc.shaft.compute(in);
            theWarning(tc, out, 'shaft_method', 'calc_input_choice', 'error');
            for id = {'n_f', 'n_y', 'n_u'}
                tc.verifyEqual(checkOf(out, id{1}).state, 'not_evaluated', id{1});
            end
            tc.verifyEqual(checkOf(out, 'critical').state, 'pass');
        end

        function testOverhungModel(tc)
            % the overhung disc: the deflection check takes the tip, the critical speed the
            % overhung model; x is not asked for, a is
            S = gbd.calc.shaft.spec();
            in = gbd.calc.defaults(S);
            in.shaft_model = 'overhung';
            in.x_mm = 'not a number';
            out = gbd.calc.shaft.compute(in);
            tc.verifyEmpty(warningsOn(out, 'x_mm'));
            % no tip limit: no deflection check, the tip deflection stays a row
            tc.verifyFalse(any(strcmp({out.checks.id}, 'deflection')));
            tc.verifyGreaterThan(rowValue(out, 'y_tip'), 0);
            % a tip limit: the check takes the tip; above it the advice names the overhang
            in.ytiplim_mm = 1;
            tc.verifyEqual(checkOf(gbd.calc.shaft.compute(in), 'deflection').value, ...
                rowValue(out, 'y_tip'), 'RelTol', 1e-12);
            in.ytiplim_mm = rowValue(out, 'y_tip') / 2;
            w = theWarning(tc, gbd.calc.shaft.compute(in), 'do_mm', 'shaft_deflection', 'warning');
            tc.verifySubstring(w.action_en, 'Overhang');
            in.ytiplim_mm = [];
            mat = struct('E', in.E_MPa, 'rho', in.rho_kgm3 * 1e-9);
            tc.verifyEqual(rowValue(out, 'n_crit'), gbd.calc.shaft.critical('overhung', 40, 0, 200, 5, ...
                100, [], mat), 'RelTol', 1e-12);
            in.a_mm = [];
            out = gbd.calc.shaft.compute(in);
            tc.verifyNotEmpty(warningsOn(out, 'a_mm'));
            tc.verifyEqual(checkOf(out, 'critical').state, 'not_evaluated');
            % no disc mass: the model has no mass to vibrate (the shaft's own is left out)
            in.a_mm = 100;
            in.md_kg = 0;
            out = gbd.calc.shaft.compute(in);
            c = checkOf(out, 'critical');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyNotEmpty(strtrim(c.reason_en));
            w = theWarning(tc, out, 'md_kg', 'shaft_overhung_mass', 'info');
            tc.verifyEqual(count(w.action_en, 'Enter'), 1, 'the remedy is said once');
        end

        function testDiscMassIsNamedAnEquivalentMass(tc)
            % the disc mass of the propeller shafts of M0 and M3 and of the idler of M3 is an
            % equivalent mass of the critical speed model, not the mass of a part
            S = gbd.calc.shaft.spec();
            d = S.inputs(strcmp({S.inputs.id}, 'md_kg'));
            tc.verifySubstring(d.label_tr, 'Eşdeğer');
            tc.verifySubstring(d.label_en, 'Equivalent');
            tc.verifySubstring(d.source_en, 'M0');
            verifySays(tc, d.source_en, {'none', 'mass'});
            tc.verifySubstring(d.source_tr, 'Ara mil');
            tc.verifySubstring(d.source_en, 'Intermediate shaft');
        end

        function testStudyPropellerShaftHasNoTipFinding(tc)
            % Dudley's limit is for a mesh: the propeller shaft of the M1 study, taken from
            % the design, lists no tip deflection check and gives no resize advice from the
            % tip; its tip deflection stays in the results
            sets = gbd.calc.shaft.designSets(designCase('M1'));
            set = sets(3);
            tc.verifyEqual(set.values.shaft_model, 'overhung');
            out = gbd.calc.shaft.compute(withSet(gbd.calc.shaft.spec(), set));
            tc.verifyFalse(any(strcmp({out.checks.id}, 'deflection')));
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'shaft_deflection')));
            tc.verifyGreaterThan(rowValue(out, 'y_tip'), 0);
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
        end

    end
end

% ---------------------------------------------------------------- helpers

function in = setField(in, id, value)
in.(id) = value;
end

function t = labelOf(S, id)
% The label of the input id, a fact of each language.
d = S.inputs(strcmp({S.inputs.id}, id));
t = struct('tr', d.label_tr, 'en', d.label_en);
end

function w = theWarning(tc, out, field, code, severity)
% The one warning code on field, of severity; its action filled in both languages.
W = warningsOn(out, field);
w = W(strcmp({W.code}, code));
tc.verifySize(w, [1 1], sprintf('one warning %s on %s', code, field));
if isscalar(w)
    tc.verifyEqual(w.severity, severity, code);
    tc.verifyNotEmpty(strtrim(w.action_tr), code);
    tc.verifyNotEmpty(strtrim(w.action_en), code);
else
    w = gbd.calc.warn(code, field, severity, {'', ''}, {'', ''});
end
end

function directed(tc, w, tr, en, limit)
% The action says the direction in each language and, when limit is given, the limit
% in the number format of each language.
tc.verifySubstring(w.action_tr, tr, w.code);
tc.verifySubstring(w.action_en, en, w.code);
if ~isempty(limit)
    tc.verifySubstring(w.action_tr, gbd.ui.fmt(limit, 'tr'), w.code);
    tc.verifySubstring(w.action_en, gbd.ui.fmt(limit, 'en'), w.code);
end
end
