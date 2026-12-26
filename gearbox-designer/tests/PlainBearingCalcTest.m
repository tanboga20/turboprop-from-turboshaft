classdef PlainBearingCalcTest < matlab.unittest.TestCase
    %PLAINBEARINGCALCTEST The plain journal bearing calculator: the finite-difference
    %   solution of the Reynolds equation with the Reynolds cavitation condition,
    %   its characteristics per B/D, the heat balance of ISO 7902-1 (force feed and
    %   convection), the checks against the limits of ISO 7902-3 and the trial of the
    %   planet bearings of a design (gbd.calc.plainbearing).
    %
    %   Independent checks: ISO 7902-2:2020, Table 3 (B/D 1) and Table 5 (B/D 0,5), four
    %   rows of the 360° bearing; ISO 7902-1:2026, Annex A, Example 1 (force feed, Table
    %   A.4, step 4, and the data of its convection branch).

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.plainbearing.spec();
            bad = struct('field', {'D_mm', 'B_mm', 'F_N', 'psi_pm'}, 'value', {[], 0, NaN, -1});
            verifyCalcBasics(tc, S, @gbd.calc.plainbearing.compute, bad);
        end

        function testDrawingInTwoAxes(tc)
            % each curve in its own axes, one above the other over the same x, in a figure
            % (the report) and in the grid of a page
            S = gbd.calc.plainbearing.spec();
            out = gbd.calc.plainbearing.compute(gbd.calc.defaults(S));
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
            % the minimum film thickness against h_lim
            S = gbd.calc.plainbearing.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.plainbearing.compute(in), 'hmin').state, 'pass');
            heavy = in;
            heavy.F_N = 40000;
            tc.verifyEqual(checkOf(gbd.calc.plainbearing.compute(heavy), 'hmin').state, 'finding');
            missing = in;
            missing.psi_pm = [];
            c = checkOf(gbd.calc.plainbearing.compute(missing), 'hmin');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'psi_pm'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testFilmLimitByDiameterAndSpeed(tc)
            % the ranges of ISO 7902-3:2026, Table 2: the upper end of each range is in it;
            % the nearest one, marked, beyond its diameters. The values are those of the table,
            % which the app's formula gives
            f = @gbd.calc.plainbearing.filmLimit;
            for c = [60 18 7; 63 30 7; 63.1 30 9; 81 25 9; 160 10.1 9; 160 10 7; 24.1 1 3; ...
                    24.1 0 3; 100 3 5; 100 31 12; 400 20 11; 1000 0.5 8; 1000 40 16]'
                [h, in] = f(c(1), c(2));
                tc.verifyEqual(h, c(3), sprintf('%g mm, %g m/s', c(1:2)));
                tc.verifyTrue(in);
            end
            [h, in] = f(24, 20);
            tc.verifyEqual({h, in}, {7, false});
            [h, in] = f(3000, 20);
            tc.verifyEqual({h, in}, {13, false});           % the last range, up to 1000 mm
            tc.verifyTrue(isnan(f(NaN, 20)) && isnan(f(60, NaN)));
            T = gbd.calc.plainbearing.limits().h_lim;
            tc.verifyTrue(all(diff(T.um, 1, 1) > 0, 'all') && all(diff(T.um, 1, 2) > 0, 'all'));
            % the page takes it for an empty h_lim and says nothing inside the table; a given
            % limit stands
            in = gbd.calc.defaults(gbd.calc.plainbearing.spec());
            in.D_mm = 80;
            out = gbd.calc.plainbearing.compute(in);
            tc.verifyEqual(checkOf(out, 'hmin').limit, 9);
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'plainbearing_hlim_cell')));
            in.D_mm = 20;
            in.hlim_um = 6;
            out = gbd.calc.plainbearing.compute(in);
            tc.verifyEqual(checkOf(out, 'hmin').limit, 6);
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'plainbearing_hlim_cell')));
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.plainbearing.spec();
            base = gbd.calc.defaults(S);

            % convection without the housing's area
            in = base;
            in.pb_feed = 'convection';
            in.A_m2 = [];
            theWarning(tc, gbd.calc.plainbearing.compute(in), 'A_m2', 'plainbearing_convection_inputs', 'warning');

            % a journal below the diameters of the table the default h_lim is read from
            in = base;
            in.D_mm = 20;
            w = theWarning(tc, gbd.calc.plainbearing.compute(in), 'hlim_um', 'plainbearing_hlim_cell', 'info');
            verifySays(tc, {w.msg_tr, w.msg_en}, {20, 24, 1000, 5, 'ISO 7902-3:2026'});
            verifySays(tc, {w.action_tr, w.action_en}, {1, 100});

            % a film thinner than h_lim: the clearance to change and the width to increase.
            % The film has an optimum clearance (the solution of this page: at 6000 rpm and
            % 20 kN h_min is about 6,6 µm at 0,4 and 0,6 per mille and falls on both sides),
            % so the warning says the way that thickens it. 40 kN at 1,2 per mille: a smaller
            % clearance
            in = base;
            in.F_N = 40000;
            out = gbd.calc.plainbearing.compute(in);
            w = theWarning(tc, out, 'psi_pm', 'plainbearing_hmin', 'warning');
            verifySays(tc, {w.msg_tr, w.msg_en}, {out.headline.value, 7});
            directed(tc, w, 'azalt', 'Reduce', 0.3);
            width = S.inputs(strcmp({S.inputs.id}, 'B_mm'));
            tc.verifySubstring(w.action_tr, width.label_tr);
            tc.verifySubstring(w.action_en, width.label_en);
            % 20 kN at 0,4 per mille: a larger clearance
            in.F_N = 20000;
            in.psi_pm = 0.4;
            w = theWarning(tc, gbd.calc.plainbearing.compute(in), 'psi_pm', 'plainbearing_hmin', 'warning');
            directed(tc, w, 'artır', 'Raise', 5);
            tc.verifyEmpty(strfind(w.action_en, 'Reduce'));
        end

        function testPressureAdviceMeetsTheLimit(tc)
            % the width of the advice, entered, brings the mean pressure to its limit; beyond
            % the largest width of the page the diameter is named. A material with a higher
            % limit is offered only where there is one
            S = gbd.calc.plainbearing.spec();
            in = gbd.calc.defaults(S);
            in.F_N = 25000;
            in.B_mm = 15;
            w = theWarning(tc, gbd.calc.plainbearing.compute(in), 'B_mm', 'plainbearing_pbar', 'warning');
            directed(tc, w, 'artır', 'Raise', 59.6);              % 25000/(60·7) = 59.52
            limit = S.inputs(strcmp({S.inputs.id}, 'plim_MPa'));
            material = S.inputs(strcmp({S.inputs.id}, 'pb_material'));
            tc.verifySubstring(w.action_tr, limit.label_tr);
            tc.verifyFalse(contains(w.action_tr, material.label_tr));
            in.B_mm = 59.6;
            tc.verifyEqual(checkOf(gbd.calc.plainbearing.compute(in), 'pbar').state, 'pass');
            in.pb_material = 'sn_alloy';                          % 5 MPa, the others 7
            w = theWarning(tc, gbd.calc.plainbearing.compute(in), 'B_mm', 'plainbearing_pbar', 'warning');
            tc.verifySubstring(w.action_en, material.label_en);
            in.F_N = 1e6;
            w = theWarning(tc, gbd.calc.plainbearing.compute(in), 'D_mm', 'plainbearing_pbar', 'warning');
            verifySays(tc, {w.action_tr, w.action_en}, {2000});
        end

        function testSummarySaysWhetherTheBearingCarriesTheLoad(tc)
            S = gbd.calc.plainbearing.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.plainbearing.compute(in);
            tc.verifyTrue(startsWith(out.summary_tr, 'Yatak bu yükü taşır.'));
            verifySays(tc, {out.summary_tr, out.summary_en}, {out.headline.value, 7, rowValue(out, 'T_ex'), ...
                rowValue(out, 'Pf'), rowValue(out, 'Q')});
            tc.verifyEqual(out.headline.limit, 7);
            in.F_N = 40000;
            out = gbd.calc.plainbearing.compute(in);
            tc.verifyTrue(startsWith(out.summary_en, 'The bearing is not suitable'));
            % it names what fails, here not the film alone
            names = struct('hmin', 'oil film thickness', 'pbar', 'mean pressure', ...
                'temperature', 'temperature', 'laminar', 'oil flow');
            bad = {out.checks(strcmp({out.checks.state}, 'finding')).id};
            tc.verifyTrue(ismember('pbar', bad));
            tc.verifySubstring(out.summary_en, ['What fails: ' ...
                strjoin(cellfun(@(id) names.(id), bad, 'UniformOutput', false), ', ') '.']);
            in = gbd.calc.defaults(S);
            in.pb_feed = 'convection';                            % its three inputs are empty
            out = gbd.calc.plainbearing.compute(in);
            d = S.inputs(strcmp({S.inputs.id}, 'A_m2'));
            verifySays(tc, {out.summary_tr, out.summary_en}, {struct('tr', d.label_tr, 'en', d.label_en)});
            tc.verifyTrue(startsWith(out.summary_en, 'The bearing could not be evaluated.'));
        end

        function testLaminarAdviceKeepsTheLimitMoving(tc)
            % Re ∝ psi_eff but Re_cr = 41.3 sqrt(1/psi_eff) falls as psi_eff grows, so at
            % the same viscosity Re = Re_cr at psi_eff (Re_cr/Re)^(2/3): the clearance given
            % at 20 °C psi - psi_eff (1 - (Re_cr/Re)^(2/3)). The viscosity changes with it,
            % though, so the advice is the heat balance's own limit: entered as the page
            % shows it, Re is at or below Re_cr when the page computes again, and one step
            % of its last digit further it is not (atItsLimit).
            S = gbd.calc.plainbearing.spec();
            base = gbd.calc.defaults(S);
            lo = S.inputs(strcmp({S.inputs.id}, 'psi_pm')).lo;
            speed = @(id) S.inputs(strcmp({S.inputs.id}, id));

            % 400 x 300 mm at 10,000 rpm, 100 kN and 2 per mille: Re about 12,240 against
            % Re_cr about 844 at psi_eff about 2.4 per mille. At the same viscosity the
            % clearance would be about 0.0065 per mille, and the least the page takes, 0.3,
            % still leaves Re above Re_cr: the advice is the speed. At the same viscosity
            % that would be n Re_cr/Re, 689 rpm; the slower bearing runs cooler, so the
            % limit lies higher
            in = base;
            [in.D_mm, in.B_mm, in.nJ_rpm, in.F_N, in.psi_pm] = deal(400, 300, 10000, 1e5, 2);
            out = gbd.calc.plainbearing.compute(in);
            c = checkOf(out, 'laminar');
            tc.assertEqual(c.state, 'finding');
            tc.verifyLessThan(in.psi_pm - rowValue(out, 'psi_eff') * (1 - (c.limit / c.value)^(2/3)), lo);
            tc.verifyEqual(laminarState(in, 'psi_pm', lo), 'finding');
            w = theWarning(tc, out, 'nJ_rpm', 'plainbearing_laminar', 'warning');
            directed(tc, w, 'azalt', 'Reduce', lo);
            verifySays(tc, w.action_en, {'clearance', 'not enough'});
            n = atItsLimit(tc, in, w, 'rpm');
            tc.verifyGreaterThan(n, in.nJ_rpm * c.limit / c.value);
            tc.verifyEqual(n, 829);

            % the bearing turning at 10,000 rpm and the shaft still: the same sliding speed
            % and the same state, the advice on the bearing's speed
            turned = in;
            [turned.nJ_rpm, turned.nB_rpm] = deal(0, 10000);
            out = gbd.calc.plainbearing.compute(turned);
            tc.verifyEqual(checkOf(out, 'laminar').value, c.value, 'RelTol', 1e-12);
            w = theWarning(tc, out, 'nB_rpm', 'plainbearing_laminar', 'warning');
            directed(tc, w, 'azalt', 'Reduce', lo);
            tc.verifyEqual(atItsLimit(tc, turned, w, 'rpm'), n);

            % 200 x 150 mm at 6000 rpm, 100 kN and 2 per mille: at the same viscosity the
            % clearance would be about 1.11 per mille, but there the oil runs hotter and Re
            % stays above Re_cr. The advised clearance is smaller
            in = base;
            [in.D_mm, in.B_mm, in.nJ_rpm, in.F_N, in.psi_pm] = deal(200, 150, 6000, 1e5, 2);
            out = gbd.calc.plainbearing.compute(in);
            c = checkOf(out, 'laminar');
            tc.assertEqual(c.state, 'finding');
            same = in.psi_pm - rowValue(out, 'psi_eff') * (1 - (c.limit / c.value)^(2/3));
            tc.verifyEqual(laminarState(in, 'psi_pm', floor(100 * same) / 100), 'finding');
            w = theWarning(tc, out, 'psi_pm', 'plainbearing_laminar', 'warning');
            directed(tc, w, 'azalt', 'Reduce', lo);
            psi = atItsLimit(tc, in, w, '‰');
            tc.verifyGreaterThanOrEqual(psi, lo);
            tc.verifyLessThan(psi, same);
            % its other way is the faster speed: the shaft's here, the bush's when it turns
            % and the shaft stands
            tc.verifySubstring(w.action_en, ['Or reduce “' speed('nJ_rpm').label_en]);
            turned = in;
            [turned.nJ_rpm, turned.nB_rpm] = deal(0, in.nJ_rpm);
            w = theWarning(tc, gbd.calc.plainbearing.compute(turned), 'psi_pm', 'plainbearing_laminar', 'warning');
            tc.verifySubstring(w.action_en, ['Or reduce “' speed('nB_rpm').label_en]);
            tc.verifySubstring(w.action_tr, ['Ya da “' speed('nB_rpm').label_tr]);
            tc.verifyEmpty(strfind(w.action_en, speed('nJ_rpm').label_en));
        end

        function testLaminarAdviceAtTheEdgesOfTheFilm(tc)
            % the bearings in which one end of the range tells nothing about its middle
            S = gbd.calc.plainbearing.spec();
            base = gbd.calc.defaults(S);
            lo = S.inputs(strcmp({S.inputs.id}, 'psi_pm')).lo;

            % 100 x 75 mm at 10,000 rpm, 1 kN and 3 per mille: at the least clearance the
            % heat balance finds no state at all, but a clearance between the two is laminar
            in = base;
            [in.D_mm, in.B_mm, in.nJ_rpm, in.F_N, in.psi_pm] = deal(100, 75, 10000, 1000, 3);
            out = gbd.calc.plainbearing.compute(in);
            tc.assertEqual(checkOf(out, 'laminar').state, 'finding');
            tc.verifyEqual(laminarState(in, 'psi_pm', lo), 'not_evaluated');
            w = theWarning(tc, out, 'psi_pm', 'plainbearing_laminar', 'warning');
            psi = atItsLimit(tc, in, w, '‰');
            tc.verifyGreaterThan(psi, 3 * lo);

            % 200 x 150 mm, 10 kN and 2 per mille, the load turning with the shaft at 6000
            % rpm: a slower shaft raises omega_h = |omega_J - 2 omega_F| and runs hotter, so
            % the speed of the same viscosity, n Re_cr/Re, does not bring Re to Re_cr
            in = base;
            [in.D_mm, in.B_mm, in.nJ_rpm, in.nF_rpm, in.F_N, in.psi_pm] = deal(200, 150, 6000, 6000, 1e4, 2);
            out = gbd.calc.plainbearing.compute(in);
            c = checkOf(out, 'laminar');
            tc.assertEqual(c.state, 'finding');
            same = in.nJ_rpm * c.limit / c.value;
            tc.verifyEqual(laminarState(in, 'nJ_rpm', floor(same)), 'finding');
            w = theWarning(tc, out, 'nJ_rpm', 'plainbearing_laminar', 'warning');
            tc.verifyLessThan(atItsLimit(tc, in, w, 'rpm'), same);

            % 300 x 225 mm at 6000 rpm, 100 kN and 5 per mille: Re is above Re_cr at every
            % clearance down to the least, and the slower shaft loses the film (eps beyond
            % the table) before Re falls to Re_cr. The advice names both, and no value
            in = base;
            [in.D_mm, in.B_mm, in.nJ_rpm, in.F_N, in.psi_pm] = deal(300, 225, 6000, 1e5, 5);
            out = gbd.calc.plainbearing.compute(in);
            tc.assertEqual(checkOf(out, 'laminar').state, 'finding');
            for psi = [0.3 0.5 1 2 3 4]
                tc.verifyEqual(laminarState(in, 'psi_pm', psi), 'finding', sprintf('psi %g', psi));
            end
            for n = {100, 'not_evaluated'; 500, 'not_evaluated'; 800, 'not_evaluated'; 1000, 'finding'; 3000, 'finding'}'
                tc.verifyEqual(laminarState(in, 'nJ_rpm', n{1}), n{2}, sprintf('n %g', n{1}));
            end
            w = theWarning(tc, out, 'psi_pm', 'plainbearing_laminar', 'warning');
            directed(tc, w, 'azalt', 'Reduce', lo);
            speed = S.inputs(strcmp({S.inputs.id}, 'nJ_rpm'));
            tc.verifySubstring(w.action_tr, ['Onunla birlikte “' speed.label_tr '” değerini de azalt']);
            tc.verifySubstring(w.action_en, ['Reduce “' speed.label_en '” together with it']);
            tc.verifyEmpty(regexp(w.action_en, 'to about', 'once'));
        end

        function testLaminarAdviceAtTheLeastClearance(tc)
            % at the least clearance the page takes only the speed is left: no text asks for
            % a smaller clearance, and each says that the clearance is already at its least
            S = gbd.calc.plainbearing.spec();
            in = gbd.calc.defaults(S);
            lo = S.inputs(strcmp({S.inputs.id}, 'psi_pm')).lo;

            % 400 x 300 mm at 10,000 rpm and 100 kN: a lower speed passes
            [in.D_mm, in.B_mm, in.nJ_rpm, in.F_N, in.psi_pm] = deal(400, 300, 10000, 1e5, lo);
            out = gbd.calc.plainbearing.compute(in);
            tc.assertEqual(checkOf(out, 'laminar').state, 'finding');
            w = theWarning(tc, out, 'nJ_rpm', 'plainbearing_laminar', 'warning');
            tc.verifyEqual(atItsLimit(tc, in, w, 'rpm'), 2810);
            verifySays(tc, w.action_en, {0.3, '‰'});
            verifySays(tc, w.action_tr, {0.3, '‰'});
            tc.verifyEmpty(strfind(w.action_en, 'not enough'));

            % the same bearing at 200 kN, fed at 55 °C, the load turning with the shaft: a
            % slower shaft raises omega_h = |omega_J - 2 omega_F|, and below about 6000 rpm
            % the heat balance has no state. No lower speed passes: the text says so with
            % the lowest speed tried, a tenth of n Re_cr/Re, and asks for no decrease
            [in.F_N, in.nF_rpm, in.Ten_C, in.pen_MPa, in.dL_mm] = deal(2e5, 10000, 55, 0.2, 4);
            out = gbd.calc.plainbearing.compute(in);
            c = checkOf(out, 'laminar');
            tc.assertEqual(c.state, 'finding');
            lowest = floor(in.nJ_rpm * c.limit / c.value / 10);
            tc.verifyEqual(lowest, 186);
            for n = [9000 7000 5000 3000 1000 500 lowest]
                tc.verifyNotEqual(laminarState(in, 'nJ_rpm', n), 'pass', sprintf('n %g', n));
            end
            w = theWarning(tc, out, 'nJ_rpm', 'plainbearing_laminar', 'warning');
            verifySays(tc, w.action_en, {186, 'rpm', 'none', 'speed', 'laminar'});
            verifySays(tc, w.action_tr, {186, 'rpm', 'devir', 'yok'});
            verifySays(tc, w.action_en, {0.3, '‰'});
            verifySays(tc, w.action_tr, {0.3, '‰'});
            tc.verifyEmpty(regexp([w.action_en ' ' w.action_tr], '[Rr]educe|azalt', 'once'));
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.plainbearing.spec();
            out = gbd.calc.plainbearing.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(rowValue(out, 'T_ex'), 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(rowValue(out, 'T_ex'), 'en'));
        end

        function testCoverage(tc)
            C = gbd.calc.plainbearing.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'supported', 'partial', 'unsupported', 'unsupported'});
            tc.verifySubstring(C(1).item_en, 'Reynolds');
            tc.verifySubstring(C(2).item_tr, 'ISO 7902-1');
            tc.verifySubstring(C(3).item_en, 'viscosity');
            tc.verifySubstring(C(5).item_en, 'turbulence');
        end

        function testDefaultsAsEstimatedByHand(tc)
            % the default bearing (60 x 40 mm, 1,2 per mille, 8 kN, 6000 rpm, Eastman Turbo
            % Oil 2380 fed at 70 °C): every check passes and the film lies where a hand
            % estimate from the ISO 7902-2:2020 tables puts it. By hand: T_eff about 77 °C,
            % eta about 8 mPa s (Walther), psi_eff = 1,2 + 0,007 (77 - 20) = 1,6 per mille,
            % So = 8000 (1,6e-3)² / (0,06 0,04 0,0079 628) = 1,7; eps at So 1,7, linear in
            % log So between the rows eps 0,6 and 0,8: 0,80 for B/D 0,5 (Table 5) and 0,65
            % for B/D 1 (Table 3), a third of the way for B/D 0,67: 0,75; h_min = 60 mm 1,6e-3 (1 - 0,75)/2 = 12 µm;
            % P_f about 720 W over about 1,9 L/min: T_ex about 83 °C
            S = gbd.calc.plainbearing.spec();
            out = gbd.calc.plainbearing.compute(gbd.calc.defaults(S));
            tc.verifyEqual({out.checks.id}, {'hmin', 'pbar', 'temperature', 'laminar', 'eps_range'});
            tc.verifyTrue(all(strcmp({out.checks.state}, 'pass')));
            tc.verifyEqual(rowValue(out, 'So'), 1.7, 'RelTol', 0.15);
            tc.verifyEqual(rowValue(out, 'eps'), 0.75, 'AbsTol', 0.04);
            tc.verifyEqual(rowValue(out, 'hmin'), 12, 'AbsTol', 1.5);
            tc.verifyEqual(out.headline.value, rowValue(out, 'hmin'));
            tc.verifyEqual(out.headline.unit, 'µm');
            tc.verifyGreaterThan(rowValue(out, 'T_ex'), 75);
            tc.verifyLessThan(rowValue(out, 'T_ex'), 90);
            tc.verifyEqual(rowValue(out, 'pbar'), 8000 / (60 * 40), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'U_J'), pi * 0.060 * 6000 / 60, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'omega_h'), 2 * pi * 6000 / 60, 'RelTol', 1e-12);
            % the default viscosity: Eastman Turbo Oil 2380, rho nu with nu by Walther
            t = gbd.calc.defaults(S).eta_table;
            tc.verifyEqual(t.T_C.', [40 60 80 100 120]);
            tc.verifyEqual(t.eta_Pas(1), 974.9e-6 * 24.2, 'RelTol', 1e-9);
            tc.verifyEqual(t.eta_Pas(4), 974.9e-6 * 4.97, 'RelTol', 1e-9);
            % the heat balance holds within its end of 0,01 K: T_ex = T_en + P_f/(rho c_p Q)
            tc.verifyEqual(70 + rowValue(out, 'Pf') / (1.8e6 * rowValue(out, 'Q') / 60000), ...
                rowValue(out, 'T_ex'), 'AbsTol', 0.01);
        end

        function testReynoldsAgainstIso7902Part2(tc)
            % ISO 7902-2:2020, Table 3 (B/D 1) and Table 5 (B/D 0,5), 360° bearing, rows
            % eps 0,6 and 0,8: So, beta [°], f'/psi, Q3*
            rows = [1   0.6 1.3182 50.4545 3.2102 0.1164
                    1   0.8 3.5955 36.0278 1.6915 0.1533
                    0.5 0.6 0.4995 47.9703 8.0837 0.0703
                    0.5 0.8 1.74   32.9653 3.2267 0.0938];
            for k = 1:size(rows, 1)
                r = rows(k, :);
                what = sprintf('B/D %g, eps %g', r(1), r(2));
                R = gbd.calc.plainbearing.reynolds(r(2), r(1));
                tc.verifyEqual(R.So, r(3), 'RelTol', 0.01, what);
                tc.verifyEqual(R.beta_deg, r(4), 'AbsTol', 0.3, what);
                tc.verifyEqual(R.fpsi, r(5), 'RelTol', 0.01, what);
                tc.verifyEqual(R.Q3, r(6), 'RelTol', 0.015, what);
                % the grid: 144 intervals round the bearing, 24 over the half width
                tc.verifySize(R.P, [145 25], what);
                tc.verifyEqual(R.phi([1 end]), [0 2 * pi], 'AbsTol', 1e-12, what);
                tc.verifyEqual(R.Z([1 end]), [0 1], what);
                % the cavitation condition and the zero pressure at the feed line and the rims
                tc.verifyGreaterThanOrEqual(min(R.P(:)), 0, what);
                % it is the Reynolds condition: the film runs on past the narrowest gap
                % (phi = pi), where a finished solution clipped at zero would end
                tc.verifyGreaterThan(R.phi(find(R.P(:, 1) > 0, 1, 'last')), pi + 0.1, what);
                tc.verifyEqual(max(abs([R.P(1, :), R.P(end, :), R.P(:, end).'])), 0, what);
                tc.verifyGreaterThan(R.iterations, 0, what);
            end
            % another grid
            R = gbd.calc.plainbearing.reynolds(0.6, 1, [72 12]);
            tc.verifySize(R.P, [73 13]);
            tc.verifyEqual(R.So, 1.3182, 'RelTol', 0.03);
        end

        function testIso7902Part1Example1ForceFeed(tc)
            % ISO 7902-1:2026, Annex A, Example 1, heat dissipation via the lubricant,
            % Table A.4, step 4 (the graphical solution of its Figure A.1): a full
            % bearing D 120 mm, B 60 mm, mean relative clearance 1 per mille (from its
            % fit), aluminium alloy liner 23e-6 1/K on a steel shaft 11e-6 1/K, 36 kN at
            % 33,33 1/s, ISO VG 100 (its Table A.1), fed at 58 °C and 0,5 MPa through a
            % 5 mm hole opposite the load.
            out = gbd.calc.plainbearing.compute(iso7902Example1());
            tc.verifyEqual(rowValue(out, 'T_eff'), 66.44, 'AbsTol', 1);
            tc.verifyEqual(rowValue(out, 'T_ex'), 74.87, 'AbsTol', 1);
            tc.verifyEqual(rowValue(out, 'psi_eff'), 1.557, 'RelTol', 0.01);       % per mille
            tc.verifyEqual(rowValue(out, 'So'), 2.02, 'RelTol', 0.03);
            tc.verifyEqual(rowValue(out, 'eps'), 0.818, 'AbsTol', 0.01);
            tc.verifyEqual(rowValue(out, 'hmin'), 17, 'AbsTol', 1);                % µm
            tc.verifyEqual(rowValue(out, 'fpsi'), 2.895, 'RelTol', 0.03);
            tc.verifyEqual(rowValue(out, 'Pf'), 2040, 'RelTol', 0.03);             % W
            tc.verifyEqual(rowValue(out, 'Q') / 60000, 69.13e-6, 'RelTol', 0.03);  % L/min to m³/s
            % its effective viscosity, log-linear in the table as the example does
            % (0,0287 Pa s at 66,44 °C)
            tc.verifyEqual(rowValue(out, 'eta_eff'), ...
                exp(interp1([60 70], log([0.037 0.025]), rowValue(out, 'T_eff'))), 'RelTol', 1e-9);
            tc.verifyTrue(rowValue(out, 'iterations') < 200);
            tc.verifyEqual(checkOf(out, 'temperature').state, 'pass');      % T_lim 100 °C by default
            tc.verifyEqual(checkOf(out, 'temperature').limit, 100);
            % The example states T_lim = 70 °C in its data and then calls its T_ex of about
            % 74,9 °C below T_lim: the two do not agree. With T_lim 70 °C the outlet
            % temperature is a finding; the default T_lim stays the 100 °C of ISO 7902-3:2026,
            % Table 4 (force feed).
            in = iso7902Example1();
            in.Tlim_C = 70;
            c = checkOf(gbd.calc.plainbearing.compute(in), 'temperature');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.limit, 70);
        end

        function testConvectionBranchExtrapolatesWithAWarning(tc)
            % The bearing of ISO 7902-1:2026, Annex A, Example 1 cooled by convection alone,
            % with the data of that branch of the example (A = 0,3 m², k_A = 20 W/(m² K),
            % T_amb = 40 °C): the bearing runs far hotter than its viscosity table (40 to
            % 70 °C) and than T_lim. The example gives T_B = 134,2 °C (Table A.2) from
            % viscosities beyond its table that it does not explain; that number is not
            % tested, the log-linear extrapolation here gives its own.
            in = iso7902Example1();
            in.pb_feed = 'convection';
            in.A_m2 = 0.3;
            in.kA = 20;
            in.Tamb_C = 40;
            out = gbd.calc.plainbearing.compute(in);
            gbd.calc.validateOut(out, gbd.calc.plainbearing.spec());
            TB = rowValue(out, 'T_B');
            tc.verifyGreaterThan(TB, 100);
            tc.verifyEqual(rowValue(out, 'T_eff'), TB);
            c = checkOf(out, 'temperature');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.limit, 90);              % ISO 7902-3:2026, Table 4, without pressure
            tc.verifyEqual(c.value, TB);
            w = theWarning(tc, out, 'eta_table', 'plainbearing_eta_extrapolated', 'warning');
            verifySays(tc, {w.msg_tr, w.msg_en}, {TB, 40, 70});
            tc.verifyEqual(out.headline.state, 'finding');
            % the heat balance holds within its end of 0,01 K: T_B = T_amb + P_f/(k_A A)
            tc.verifyEqual(40 + rowValue(out, 'Pf') / (20 * 0.3), TB, 'AbsTol', 0.01);
        end

        function testHeavyLoadBeyondTheTableIsNotEvaluated(tc)
            % 2 MN on the default bearing: So above the end of the table (eps above 0,98)
            S = gbd.calc.plainbearing.spec();
            in = gbd.calc.defaults(S);
            in.F_N = 2e6;
            out = gbd.calc.plainbearing.compute(in);
            gbd.calc.validateOut(out, S);
            for id = {'eps_range', 'hmin'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifyNotEmpty(strtrim(c.reason_tr), id{1});
                tc.verifyNotEmpty(strtrim(c.reason_en), id{1});
            end
            w = theWarning(tc, out, 'F_N', 'plainbearing_eps_beyond', 'warning');
            directed(tc, w, 'azalt', 'Reduce', []);
            tc.verifyNotEqual(out.headline.state, 'pass');
        end

        function testNoFilmIsNotEvaluated(tc)
            % no hydrodynamic speed, a clearance that closes when hot and a feed hole as
            % wide as the bearing: each is said on its field and nothing passes
            S = gbd.calc.plainbearing.spec();
            base = gbd.calc.defaults(S);

            in = base;
            in.nJ_rpm = 0;
            out = gbd.calc.plainbearing.compute(in);
            gbd.calc.validateOut(out, S);
            w = theWarning(tc, out, 'nJ_rpm', 'plainbearing_omega_zero', 'warning');
            directed(tc, w, 'artır', 'Raise', []);
            tc.verifyEqual(checkOf(out, 'hmin').state, 'not_evaluated');
            tc.verifyNotEqual(out.headline.state, 'pass');

            in = base;
            in.psi_pm = 0.3;
            in.alphaB = 0;
            in.alphaJ = 5e-5;
            out = gbd.calc.plainbearing.compute(in);
            gbd.calc.validateOut(out, S);
            theWarning(tc, out, 'psi_pm', 'plainbearing_psi_eff', 'warning');
            tc.verifyEqual(checkOf(out, 'hmin').state, 'not_evaluated');

            in = base;
            in.dL_mm = 40;
            out = gbd.calc.plainbearing.compute(in);
            gbd.calc.validateOut(out, S);
            w = theWarning(tc, out, 'dL_mm', 'plainbearing_dl_width', 'warning');
            directed(tc, w, 'azalt', 'Reduce', 40);
            tc.verifyEqual(checkOf(out, 'temperature').state, 'not_evaluated');
        end

        function testCharacteristicsAreCachedPerRatio(tc)
            % the table of B/D 0,5 is solved once in a session: the first call after the
            % cache is cleared solves it, the ones after it return it
            clear(which('gbd.calc.plainbearing.characteristics'));    % its file: the package name does not clear it
            solved = @() callsOf(@() gbd.calc.plainbearing.characteristics(0.5), 'gbd.calc.plainbearing.reynolds');
            tc.verifyGreaterThan(solved(), 0);
            K1 = gbd.calc.plainbearing.characteristics(0.5);
            tc.verifyEqual(solved(), 0);
            tc.verifyTrue(isequal(K1, gbd.calc.plainbearing.characteristics(0.5)));
            % a ratio that rounds to the same 1e-6 is the same table
            tc.verifyTrue(isequal(gbd.calc.plainbearing.characteristics(0.5 + 2e-7), K1));
            tc.verifyEqual(K1.eps, [0.05:0.05:0.90, 0.925, 0.95, 0.97, 0.98], 'AbsTol', 1e-12);
            tc.verifyTrue(all(diff(K1.So) > 0));
        end

        function testPlanetSetFromTheDesign(tc)
            % the study's planet bearing taken as a plain bearing: the pin diameter, the
            % roller length as the width, the bearing load and the planet's speed relative
            % to the carrier (a stationary pin, the bearing turning, the load fixed to the
            % carrier); the design uses a roller bearing and the result is a trial whose
            % state is not tested
            res = designCase('M1');
            sets = gbd.calc.plainbearing.designSets(res);
            tc.verifySize(sets, [1 1]);
            names = {'D_mm', 'd_pin', 49.956
                     'B_mm', 'L_w', 44.8
                     'F_N', 'P_100', 18810.1581965
                     'nB_rpm', 'n_p,rel', 4784.12177831};
            for k = 1:size(names, 1)
                id = names{k, 1};
                tc.verifyEqual(sets.entry.(id), 'layout.bearings', id);
                tc.verifyEqual(sets.values.(id), traceValue(res, 'layout.bearings', names{k, 2}), ...
                    'RelTol', 1e-12, id);
                tc.verifyEqual(sets.values.(id), names{k, 3}, 'RelTol', 1e-9, id);
            end
            tc.verifyEqual([sets.values.nJ_rpm, sets.values.nF_rpm], [0 0]);
            tc.verifySubstring(sets.label_tr, 'planet');
            tc.verifySubstring(sets.label_en, 'planet');
            S = gbd.calc.plainbearing.spec();
            out = gbd.calc.plainbearing.compute(withSet(S, sets));
            gbd.calc.validateOut(out, S);
            tc.verifyFalse(any(strcmp({out.warnings.severity}, 'error')));
            tc.verifyTrue(isfinite(rowValue(out, 'So')));
            % no planetary stage, no set
            tc.verifyEmpty(gbd.calc.plainbearing.designSets(designCase('M0')));
        end
    end
end

function in = iso7902Example1()
% The inputs of ISO 7902-1:2026, Annex A, Example 1 (force feed).
S = gbd.calc.plainbearing.spec();
in = gbd.calc.defaults(S);
in.D_mm = 120;
in.B_mm = 60;
in.psi_pm = 1;
in.alphaB = 23e-6;
in.alphaJ = 11e-6;
in.F_N = 36000;
in.nJ_rpm = 33.33 * 60;
t = in.eta_table;
t = t(ones(4, 1), :);
t.T_C = [40; 50; 60; 70];
t.eta_Pas = [0.098; 0.057; 0.037; 0.025];
in.eta_table = t;
in.rhoc = 1.8e6;
in.Ten_C = 58;
in.pen_MPa = 0.5;
in.dL_mm = 5;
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

function v = atItsLimit(tc, in, w, unit)
% The value v that the action of w advises for its field ("to about v unit", the same number
% in both languages), entered in the inputs in as shown: the laminar check passes there and
% is a finding one step of its last digit further (three digits).
t = regexp(w.action_en, ['to about ([\d.,]+) ' unit], 'tokens', 'once');
tc.assertNotEmpty(t, w.action_en);
v = gbd.ui.parseNum(t{1}, 'en');
tc.verifySubstring(w.action_tr, ['yaklaşık ' gbd.ui.fmt(v, 'tr') ' ' unit]);
step = 10^(floor(log10(v)) - 2);
tc.verifyEqual(laminarState(in, w.field, v), 'pass', sprintf('%s %g', w.field, v));
tc.verifyEqual(laminarState(in, w.field, v + step), 'finding', sprintf('%s %g', w.field, v + step));
end

function state = laminarState(in, field, value)
% The state of the laminar check of the inputs in with field set to value.
in.(field) = value;
state = checkOf(gbd.calc.plainbearing.compute(in), 'laminar').state;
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
