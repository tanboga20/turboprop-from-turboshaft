classdef BoltCalcTest < matlab.unittest.TestCase
    %BOLTCALCTEST The bolted joint calculator: the thread dimensions of ISO 724 and ISO
    %   68-1, the assembly preload at a yield utilisation (the relation of VDI 2230-1 as
    %   the textbook explains it), the tightening torque from the thread mechanics and its
    %   common approximate form, the static checks of the joint and its source tables
    %   (gbd.calc.bolt).
    %
    %   Independent checks: BS ISO 724:2023, Table 1 (M12 x 1,75); ISO 898-1 (A_s of M12,
    %   through its public tables); Wuerth, DINO technical part, Tab. 5 (assembly preloads
    %   and tightening torques by VDI 2230-1). The textbook (Springer Handbook of Mechanical
    %   Engineering (2021), 15.2) has no solved preload or torque example: its Example 15.1
    %   only preselects a diameter and Example 15.2 explains a strength class, so a case is
    %   pinned by hand with every intermediate value.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.bolt.spec();
            bad = struct('field', {'nu', 'alphaA', 'FA_N', 'Phi'}, 'value', {[], 0, NaN, 2});
            verifyCalcBasics(tc, S, @gbd.calc.bolt.compute, bad);
            tc.verifyClass(S.fromDesign, 'function_handle');
        end

        function testFlangesOfADesign(tc)
            % the two flanges of a design of every architecture: the bolts of the plan and
            % the loads by hand
            S = gbd.calc.bolt.spec();
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                in = res.R.in;
                sets = gbd.calc.bolt.designSets(res);
                tc.assertNumElements(sets, 2, code{1});
                P = gbd.cad.partPlan(res);
                h = P.layout.hardware(1);
                v = sets(1).values;
                tc.verifyEqual({v.thread, v.strength_class, v.nb}, {h.thread, ['c' strrep(h.class, '.', '_')], h.qty}, code{1});
                tc.verifyTrue(startsWith(h.size, [h.thread ' x ']), code{1});
                choices = S.inputs(strcmp({S.inputs.id}, 'thread')).choices;
                tc.verifyTrue(any(strcmp(v.thread, choices)), [code{1} ': a thread the page offers']);
                % the thrust alone gives each bolt its share, the moment of the propeller
                % more on the outermost one
                tc.verifyGreaterThan(v.FA_N, in.thrust / v.nb, code{1});
                Mp = max(in.M_gyro, in.M_1P);            % the moment of the propeller at the limit load
                if res.params.D_prop_m > 2.74
                    Mp = in.M_gyro + in.M_1P;
                end
                if any(strcmp(code{1}, {'M1', 'M2', 'M4'}))
                    % only the propeller loads the parts ahead of the joint (the forces of a
                    % planetary stage cancel): its weight at its lever, its gyroscopic or 1P moment
                    % in the worse sense, whichever is larger (both above 2.74 m in diameter),
                    % and the thrust beside the middle of the bolts
                    k = find(strcmp({P.parts.kind}, 'housing'), 1);
                    c = P.parts(k).features(strcmp({P.parts(k).features.name}, 'FlangeHoles')).args.circles;
                    [x, y] = deal(c(:, 1) - mean(c(:, 1)), c(:, 2) - mean(c(:, 2)));
                    H = gbd.calc.housingfea.designHousing(res, true);
                    outer = H.seats(strcmp({H.seats.part}, 'prop') & strcmp({H.seats.role}, 'roller'));
                    [~, last] = max([outer.z0]);
                    outer = outer(last);
                    lever = outer.z0 + outer.B / 2 + in.prop_overhang - H.joint;
                    % a stiff flange loads the bolts by a x + b y, whose moment about y is none
                    M = @(z) in.nz_gyro * in.m_prop * in.g * (lever - z) - in.thrust * mean(c(:, 2)) + [1, -1] * 1000 * Mp;
                    want = @(z) in.thrust / v.nb + max([x, y] / [x.' * x, x.' * y; x.' * y, y.' * y] * [0 0; M(z)], [], 'all');
                    % of the two sides of a plate the rear one has the longer lever. The plate of
                    % M1 holds two rollers of its gear shafts 5 mm ahead of this side, whose
                    % forces add a small moment; ahead of the front side is the propeller alone
                    tol = 1e-6 + 5e-3 * (H.plate > 0);
                    tc.verifyEqual(v.FA_N, want(0), 'RelTol', tol, code{1});
                    tc.verifyGreaterThanOrEqual(v.FA_N, want(H.plate) * (1 - 1e-6), code{1});
                    tc.verifyEqual(v.Dt_mm, 2 * mean(hypot(x, y)), 'RelTol', 1e-12, code{1});
                end
                % the propeller flange: its torque at the limit load and, by the page's own
                % relation, F_A = 4 M/(n D_t) + F/n with the bending moment at the flange
                w = sets(2).values;
                tc.verifyEqual(fieldnames(w), fieldnames(v), 'a set leaves nothing of the one taken before it');
                tc.verifyEqual(w.Tf_Nm, in.K_over * in.T_prop, 'RelTol', 1e-9, code{1});
                F = P.layout.prop_flange;                % 9/16 in bolts, the next metric one below
                [thread, from] = deal('M14', 'published');
                if strcmp(F.state, 'own')                % no published flange holds: the app's own
                    [thread, from] = deal(F.thread, 'chosen by the app');
                end
                tc.verifyEqual({w.Dt_mm, w.nb, w.thread, w.bolt_mode}, {F.circle, F.n, thread, 'axial'}, code{1});
                tc.verifySubstring(sets(2).label_en, from, code{1});
                M = (w.FA_N - in.thrust / w.nb) * w.nb * w.Dt_mm / 4000;
                tc.verifyGreaterThanOrEqual(M, Mp, code{1});
                tc.verifyLessThan(M, Mp + in.nz_gyro * in.m_prop * in.g * in.prop_overhang / 1000, code{1});
                for s = sets
                    out = gbd.calc.bolt.compute(withSet(S, s));
                    gbd.calc.validateOut(out, S);
                    tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), [code{1} ' ' s.label_en]);
                end
                tc.verifySubstring(sets(2).label_tr, 'pimler');
            end
            % a torque that no published flange holds: the app sizes the bolts, and says so
            res = designCase('M2');
            v = gbd.calc.bolt.designSets(res);
            F = gbd.cad.partPlan(res).layout.prop_flange;
            tc.assertEqual(F.state, 'own');
            tc.verifyEqual({v(2).values.Dt_mm, v(2).values.nb, v(2).values.thread, v(2).values.strength_class}, ...
                {F.circle, F.n, F.thread, ['c' strrep(F.class, '.', '_')]});
            tc.verifySubstring(v(2).label_en, 'chosen by the app');
            % the torque of the joint of the study: at least the ring gear's, the propeller
            % torque less that of the sun at the limit load
            res = designCase('M1');
            s = gbd.arch.parts(res).planetary;
            ring = res.R.in.K_over * s.Ts * s.zr / s.zs;
            v = gbd.calc.bolt.designSets(res);
            tc.verifyGreaterThanOrEqual(v(1).values.Tf_Nm, ring * (1 - 1e-9));
            tc.verifyLessThan(v(1).values.Tf_Nm, 2 * ring);
        end

        function testThreeStates(tc)
            % the separation of the joint: the clamp load left must stay above zero
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(in), 'separation').state, 'pass');
            heavy = in;
            heavy.FA_N = 40000;
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(heavy), 'separation').state, 'finding');
            missing = in;
            missing.Phi = [];
            c = checkOf(gbd.calc.bolt.compute(missing), 'separation');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'Phi'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.bolt.spec();
            base = gbd.calc.defaults(S);

            % separation: decrease F_A below F_M,min/(1 - Phi) = 26.237,85/0,8 = 32.797,3 N
            in = base;
            in.FA_N = 40000;
            w = theWarning(tc, gbd.calc.bolt.compute(in), 'FA_N', 'bolt_separation', 'warning');
            directed(tc, w, 'azalt', 'Reduce', {gbd.ui.fmt(32700, 'tr'), gbd.ui.fmt(32700, 'en')});
            in.FA_N = 32700;
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(in), 'separation').state, 'pass', 'the advice holds');

            % slip of the flange: 12 M12 bolts carry F_KR 18.237,85 N each; with the
            % propeller torque, S_H 1,3 and mu_T 0,1, F_K,req = 2000 x 5.027,42 x 1,3/(0,1 x
            % 12 x 160) = 68.079,70 N: ceil(12 x 68.079,70/18.237,85) = ceil(44,79) = 45
            % bolts, while at most floor(pi 160/20,03) = 25 heads (e_min of M12, ISO 4017,
            % grade A) fit on the circle: a larger thread or class first, or the least circle
            % D_t on which n D_t F_KR reaches K = 2000 T S_H/mu_T with n <= pi D_t/e_min
            in = base;
            in.bolt_mode = 'flange';
            in.Tf_Nm = 5027.42379061;
            in.SH = 1.3;
            out = gbd.calc.bolt.compute(in);
            w = theWarning(tc, out, 'thread', 'bolt_slip', 'warning');
            K = 2000 * 5027.42379061 * 1.3 / (0.1 * rowValue(out, 'F_KR'));
            Dt = ceil(sqrt(K * 20.03 / pi));
            while floor(pi * Dt / 20.03) * Dt < K
                Dt = Dt + 1;
            end
            for lang = {'tr', 'en'}
                text = w.(['action_' lang{1}]);
                for x = [45, 25, Dt, ceil(K / Dt)]
                    tc.verifySubstring(text, gbd.ui.fmt(x, lang{1}), lang{1});
                end
            end
            tc.verifyLessThanOrEqual(ceil(K / Dt), floor(pi * Dt / 20.03));
            tc.verifyEmpty(warningsOn(out, 'FA_N'), 'no separation warning in the flange mode');
            % M16 10.9: F_KR 64.449,45 N, ceil(12 x 68.079,70/64.449,45) = 13 bolts, and
            % floor(pi 160/26,75) = 18 heads fit: the advice is on the number of bolts
            in.thread = 'M16';
            in.strength_class = 'c10_9';
            w = theWarning(tc, gbd.calc.bolt.compute(in), 'nb', 'bolt_slip', 'warning');
            directed(tc, w, 'artır', 'Raise', {'13', '13'});
            tc.verifySubstring(w.action_en, '18');

            % service overload: Phi F_A = 0,2 x 100.000 = 20.000 N above 0,1 R_p0,2 A_s =
            % 0,1 x 53.930,48 = 5.393,05 N; the allowed F_A is 5.393,05/0,2 = 26.965,24 N
            in = base;
            in.FA_N = 100000;
            w = theWarning(tc, gbd.calc.bolt.compute(in), 'thread', 'bolt_overload', 'warning');
            directed(tc, w, 'Daha büyük bir cıvata', 'larger bolt', {gbd.ui.fmt(26900, 'tr'), gbd.ui.fmt(26900, 'en')});
            verifySays(tc, {w.msg_tr, w.msg_en}, {20000, 5393.04752, 'N'});

            % a friction coefficient given outside the custom class is not used
            in = base;
            in.muG = 0.3;
            out = gbd.calc.bolt.compute(in);
            w = theWarning(tc, out, 'muG', 'bolt_custom_friction', 'info');
            tc.verifySubstring(w.msg_tr, gbd.ui.fmt(0.14, 'tr'));
            tc.verifyEqual(rowValue(out, 'mu'), 0.14);
            tc.verifyEmpty(warningsOn(gbd.calc.bolt.compute(base), 'muG'), 'no warning with the defaults');
            in.friction_class = 'custom';
            tc.verifyEmpty(warningsOn(gbd.calc.bolt.compute(in), 'muG'), 'none in the custom class');
        end

        function testEquivalentKAndHighPreload(tc)
            % K = M_A/(F_M d) of the thread mechanics; the note above 0,80 of the yield point is
            % information only: the same checks, the same headline state
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(in.nu, 0.9);
            out = gbd.calc.bolt.compute(in);
            K = 1000 * rowValue(out, 'M_A') / (rowValue(out, 'F_M') * 12);
            tc.verifyEqual(rowValue(out, 'K_eq'), K, 'RelTol', 1e-12);
            % by hand, M12 with mu 0,14: [d_2/2 tan(phi + rho') + mu D_Km/2]/d
            phi = atan(1.75 / (pi * 10.863375));
            Dkm = rowValue(out, 'DKm');
            tc.verifyEqual(K, (10.863375 / 2 * tan(phi + atan(0.14 / cosd(30))) + 0.14 * Dkm / 2) / 12, 'RelTol', 1e-9);
            states = {out.checks.state};
            for nu = [0.80 0.81 0.9]
                in.nu = nu;
                out = gbd.calc.bolt.compute(in);
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.code}, 'bolt_high_preload'));
                tc.verifyNumElements(w, double(nu > 0.8), sprintf('nu = %g', nu));
                if ~isempty(w)
                    tc.verifyEqual({w.field, w.severity}, {'nu', 'info'});
                end
                tc.verifyEqual({out.checks.state}, states);
                tc.verifyEqual(out.headline.state, 'pass');
                % the coefficient does not depend on the preload
                tc.verifyEqual(rowValue(out, 'K_eq'), K, 'RelTol', 1e-12);
            end
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.bolt.spec();
            out = gbd.calc.bolt.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(out.headline.value, 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(out.headline.value, 'en'));
        end

        function testTheSummarySaysWhatIsNotEnough(tc)
            % the torque and the preload; then whether the joint carries its load, or the
            % check that fails with its value and its limit, or the input that is missing
            S = gbd.calc.bolt.spec();
            base = gbd.calc.defaults(S);
            said = @(out) {out.summary_tr, out.summary_en};
            out = gbd.calc.bolt.compute(base);
            verifySays(tc, said(out), {'M12', '(8.8)', rowValue(out, 'M_A'), rowValue(out, 'F_M'), ...
                struct('tr', 'taşır', 'en', 'carries')});
            in = setField(base, 'FA_N', 100000);
            out = gbd.calc.bolt.compute(in);
            verifySays(tc, said(out), {rowValue(out, 'F_SA'), rowValue(out, 'F_SAlim'), struct('tr', 'fazla zorluyor', 'en', 'too much')});
            in = setField(setField(base, 'FA_N', 40000), 'Phi', 0.1);
            out = gbd.calc.bolt.compute(in);
            verifySays(tc, said(out), {rowValue(out, 'F_KR'), struct('tr', 'ayrılır', 'en', 'come apart')});
            in = setField(base, 'bolt_mode', 'flange');
            out = gbd.calc.bolt.compute(in);
            verifySays(tc, said(out), {rowValue(out, 'F_KR'), rowValue(out, 'F_Kreq'), struct('tr', 'kayar', 'en', 'slips')});
            in.Tf_Nm = 100;
            verifySays(tc, said(gbd.calc.bolt.compute(in)), {struct('tr', 'kaymaz', 'en', 'does not slip')});
            d = S.inputs(strcmp({S.inputs.id}, 'Phi'));
            verifySays(tc, said(gbd.calc.bolt.compute(setField(base, 'Phi', []))), {struct('tr', d.label_tr, 'en', d.label_en)});
        end

        function testEveryInputSaysWhatItIs(tc)
            S = gbd.calc.bolt.spec();
            for d = S.inputs
                tc.verifyNotEmpty(gbd.calc.helpText('calc.bolt', d, 'tr'), d.id);
                tc.verifyNotEmpty(gbd.calc.helpText('calc.bolt', d, 'en'), d.id);
            end
        end

        function testCoverage(tc)
            C = gbd.calc.bolt.spec().coverage;
            tc.verifyEqual({C.state}, {'supported', 'supported', 'partial', 'unsupported'});
            tc.verifySubstring(C(1).item_en, 'ISO 724');
            tc.verifySubstring(C(1).item_en, 'ISO 68-1');
            tc.verifySubstring(C(2).item_en, 'VDI 2230-1');
            tc.verifySubstring(C(2).item_en, 'torque');
            tc.verifySubstring(C(3).item_en, 'Φ');
            tc.verifySubstring(C(4).item_en, 'joint diagram');
            tc.verifySubstring(C(4).item_en, 'Fatigue');
        end

        function testIso724Thread(tc)
            t = gbd.calc.bolt.thread(12, 1.75);
            tc.verifyEqual(fieldnames(t)', {'d', 'P', 'd2', 'd3', 'd0', 'As'});
            tc.verifyEqual([t.d t.P], [12 1.75]);
            % the coefficients of the shared decision, 0,6495 and 1,2269
            tc.verifyEqual([t.d2 t.d3 t.As], [10.863375 9.852925 84.2663675], 'RelTol', 1e-9);
            tc.verifyEqual(t.d0, (t.d2 + t.d3) / 2, 'RelTol', 1e-15);
            % they are those of ISO 68-1 (H = (sqrt 3/2) P, BS ISO 68-1:2023, 5) and ISO 724
            % (d2 = d - (3/4) H, d3 = d - (17/12) H, BS ISO 724:2023, 5) to four places:
            % less than 1e-4 P apart
            H = sqrt(3) / 2 * 1.75;
            tc.verifyEqual(t.d2, 12 - 3 / 4 * H, 'AbsTol', 1e-4 * 1.75);
            tc.verifyEqual(t.d3, 12 - 17 / 12 * H, 'AbsTol', 1e-4 * 1.75);
            % BS ISO 724:2023, Table 1, M12 x 1,75: d2 10,863, D1 10,106 (d - (5/4) H),
            % d3 9,853
            tc.verifyEqual(t.d2, 10.863, 'AbsTol', 1e-3);
            tc.verifyEqual(t.d3, 9.853, 'AbsTol', 1e-3);
            tc.verifyEqual(12 - 5 / 4 * H, 10.106, 'AbsTol', 1e-3);
            % ISO 898-1: A_s of M12 84,3 mm²
            tc.verifyEqual(t.As, 84.3, 'AbsTol', 0.05);
            % a vector of threads
            v = gbd.calc.bolt.thread([8 12], [1.25 1.75]);
            tc.verifyEqual(v.d2, [7.188125 10.863375], 'RelTol', 1e-12);
        end

        function testPreloadAndTorqueHandCases(tc)
            % 8.8, nu 0,9 (R_p0,2 640 MPa)
            % M8, mu 0,10, D_Km = (11,63 + 9)/2 = 10,315 mm
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            in.thread = 'M8';
            in.friction_class = 'custom';
            in.muG = 0.10;
            in.muK = 0.10;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'DKm'), 10.315, 'RelTol', 1e-12);
            t = gbd.calc.bolt.thread(8, 1.25);
            r = gbd.calc.bolt.preload(t, 640, 0.9, 0.10, 0.10, 10.315);
            tc.verifyEqual(fieldnames(r)', {'F_M', 'M_A', 'M_A_apx', 'phi_deg', 'rho_deg'});
            tc.verifyEqual(r.F_M, 19103.1775, 'RelTol', 1e-8);
            tc.verifyEqual(r.phi_deg, 3.16828455, 'RelTol', 1e-8);
            tc.verifyEqual(r.rho_deg, 6.58677555, 'RelTol', 1e-8);
            tc.verifyEqual(r.M_A, 21.6563110, 'RelTol', 1e-8);
            tc.verifyEqual(r.M_A_apx, 21.6374289, 'RelTol', 1e-8);
            tc.verifyEqual([rowValue(out, 'F_M') rowValue(out, 'M_A') rowValue(out, 'M_A_apx')], ...
                [r.F_M r.M_A r.M_A_apx], 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.value, r.M_A, 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.unit, 'N·m');

            % M12, mu 0,14 (the defaults: class C), D_Km = (16,63 + 13,5)/2 = 15,065 mm
            out = gbd.calc.bolt.compute(gbd.calc.defaults(S));
            tc.verifyEqual(rowValue(out, 'DKm'), 15.065, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'mu'), 0.14);
            tc.verifyEqual(rowValue(out, 'Rp02'), 640);
            tc.verifyEqual(rowValue(out, 'F_M'), 41980.5617, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'M_A'), 93.2310562, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'M_A_apx'), 93.0564660, 'RelTol', 1e-8);
            % the approximate form linearises tan(phi + rho'): the two differ by less
            % than 0,2 %
            tc.verifyLessThan(abs(rowValue(out, 'M_A_apx') / rowValue(out, 'M_A') - 1), 0.002);
            % a given D_Km takes the place of (d_w,min + D_h)/2
            in = gbd.calc.defaults(S);
            in.DKm_mm = 18;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'DKm'), 18);
            tc.verifyEqual(rowValue(out, 'M_A'), ...
                41980.5617 * (10.863375 / 2 * tand(2.935390159 + 9.182882294) + 0.14 * 9) / 1000, 'RelTol', 1e-8);
        end

        function testTextbookBoltExample(tc)
            % The textbook (Springer Handbook of Mechanical Engineering (2021), 15.2.3) has no
            % solved preload or torque example: Example 15.1 (p. 536) only preselects the
            % diameter by its Table 15.23 and Example 15.2 (p. 538) explains a strength class.
            % A case by hand instead, by the book's relations with every intermediate value:
            % M16 10.9, nu 0,9, mu_G = mu_K = 0,12 (class B), D_Km = (22,49 + 17,5)/2 = 19,995 mm.
            %   d2 = 16 - 0,6495 x 2 = 14,701; d3 = 16 - 1,2269 x 2 = 13,5462 mm
            %   d0 = 14,1236 mm; A_s = pi 14,1236²/4 = 156,6681445 mm²
            %   (3/2)(d2/d0)(P/(pi d2) + 1,155 mu_G) = 1,5 x 1,040882 x 0,181905 = 0,284012
            %   F_M = 156,6681 x 0,9 x 940 / sqrt(1 + 3 x 0,284012²) = 132.541,25/1,114445
            %       = 118.930,262 N
            %   phi = atan(2/(pi 14,701)) = 2,479617°; rho' = atan(0,12/cos 30°) = 7,888903°
            %   M_G = F_M (d2/2) tan(phi + rho') = 118.930,262 x 7,3505 x 0,182966 = 159.949 N mm
            %   M_K = F_M mu_K D_Km/2 = 118.930,262 x 0,12 x 9,9975 = 142.681 N mm
            %   M_A = 302,6294 N m; the approximate form 0,16 x 2 + 0,58 x 14,701 x 0,12
            %       + 9,9975 x 0,12 = 2,542890 mm: M_A,apx = 302,4265 N m
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            in.thread = 'M16';
            in.strength_class = 'c10_9';
            in.friction_class = 'custom';
            in.muG = 0.12;
            in.muK = 0.12;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual([rowValue(out, 'd2') rowValue(out, 'd3') rowValue(out, 'd0')], ...
                [14.701 13.5462 14.1236], 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'As'), 156.6681445, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'DKm'), 19.995, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'Rp02'), 940);
            tc.verifyEqual(rowValue(out, 'F_M'), 118930.262, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'M_A'), 302.6293525, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'M_A_apx'), 302.4265265, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'F_02'), 156.6681445 * 940, 'RelTol', 1e-9);

            % Wuerth, DINO technical part, Tab. 5 (p. 1791), the assembly preloads and
            % tightening torques of VDI 2230-1 at 90 % of R_p0,2, heads by ISO 4014 to 4018
            % and medium holes by ISO 273, mu_G = mu_K: its values lie within 1 % of the
            % relations here (thread, class, mu, F_M [kN], M_A [N m])
            table = {'M8',  'c8_8',  0.10, 19.1,  21.6
                     'M12', 'c8_8',  0.14, 41.9,  93
                     'M16', 'c10_9', 0.12, 118.8, 302
                     'M20', 'c12_9', 0.08, 227,   513
                     'M24', 'c8_8',  0.20, 168,   1011
                     'M5',  'c10_9', 0.16, 10.0,  10.4
                     'M10', 'c12_9', 0.24, 42.4,  129};
            for k = 1:size(table, 1)
                in.thread = table{k, 1};
                in.strength_class = table{k, 2};
                in.muG = table{k, 3};
                in.muK = table{k, 3};
                out = gbd.calc.bolt.compute(in);
                what = sprintf('%s %s mu %g', table{k, 1:3});
                tc.verifyEqual(rowValue(out, 'F_M') / 1000, table{k, 4}, 'RelTol', 0.01, what);
                tc.verifyEqual(rowValue(out, 'M_A'), table{k, 5}, 'RelTol', 0.01, what);
            end
        end

        function testStaticCheckHandCases(tc)
            % M12 8.8, class C, alpha_A 1,6, Phi 0,2: F_M 41.980,56 N, F_0,2 = 84,2664 x 640
            % = 53.930,48 N, F_M,min = F_M/1,6 = 26.237,85 N
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual({out.checks.id}, {'bolt_load', 'separation'});
            tc.verifyEqual(rowValue(out, 'F_Mmin'), 41980.5617 / 1.6, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'F_02'), 53930.4752, 'RelTol', 1e-9);
            % F_A 10.000 N: F_S = 41.980,56 + 2000
            tc.verifyEqual(rowValue(out, 'F_S'), 43980.56, 'AbsTol', 0.01);
            tc.verifyEqual(rowValue(out, 'util'), 0.815505, 'RelTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'F_KR'), 18237.851, 'RelTol', 1e-6);
            % the service check of the book's (15.58): Phi F_A = 2000 N at most
            % 0,1 R_p0,2 A_s = 5.393,05 N
            tc.verifyEqual(rowValue(out, 'F_SA'), 2000, 'RelTol', 1e-15);
            tc.verifyEqual(rowValue(out, 'F_SAlim'), 5393.04752, 'RelTol', 1e-9);
            c = checkOf(out, 'bolt_load');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyEqual([c.value c.limit], [rowValue(out, 'F_SA') rowValue(out, 'F_SAlim')]);
            tc.verifyEqual(checkOf(out, 'separation').state, 'pass');
            tc.verifyEqual(checkOf(out, 'separation').value, rowValue(out, 'F_KR'));
            % at nu 0,9 only the note on the high preload
            tc.verifyEqual({out.warnings.code; out.warnings.severity}, {'bolt_high_preload'; 'info'});
            % F_A 40.000 N: F_KR = 26.237,85 - 0,8 x 40.000 < 0
            in.FA_N = 40000;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'F_KR'), -5762.149, 'RelTol', 1e-6);
            tc.verifyEqual(checkOf(out, 'separation').state, 'finding');
            % and Phi F_A = 8000 N is above 5.393,05 N
            tc.verifyEqual(checkOf(out, 'bolt_load').state, 'finding');
            tc.verifyEqual(out.headline.state, 'finding');
            % the service check holds up to F_A = 5.393,05/0,2 = 26.965,24 N
            in.FA_N = 26965;
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(in), 'bolt_load').state, 'pass');
            in.FA_N = 26966;
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(in), 'bolt_load').state, 'finding');
            % F_A 100.000 N: F_S = 61.980,56 N, above F_0,2 too
            in.FA_N = 100000;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(checkOf(out, 'bolt_load').state, 'finding');
            tc.verifyEqual(rowValue(out, 'util'), 61980.5617 / 53930.4752, 'RelTol', 1e-8);
            % no working load: the joint keeps all of F_M,min
            in.FA_N = 0;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'F_KR'), rowValue(out, 'F_Mmin'), 'RelTol', 1e-15);
            tc.verifyEqual(out.headline.state, 'pass');
        end

        function testFlangeSlipHandCase(tc)
            % The book's (15.20), pp. 527-528: T 5.027,42379061 N m over 12 bolts on a
            % 160 mm circle, mu_T 0,1 (the lower end of its dry steel range) and S_H 1,3
            % (static): F_K,req = 2000 T S_H/(mu_T n D_t) = 68.079,697 N per bolt. The page
            % opens on the study's transient torque, 1,375 times the propeller torque, with
            % S_H 1,5 for a fluctuating load.
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual([in.Tf_Nm, in.SH], [1.375 * 5027.42379061, 1.5], 'RelTol', 1e-12);
            in.bolt_mode = 'flange';
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'F_Kreq'), 68079.6971645 * 1.375 * 1.5 / 1.3, 'RelTol', 1e-8);
            in.Tf_Nm = 5027.42379061;
            in.SH = 1.3;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual({out.checks.id}, {'bolt_load', 'slip'});
            tc.verifyEqual(rowValue(out, 'F_Kreq'), 68079.6971645, 'RelTol', 1e-8);
            % mu_T 0,15 without safety: 34.912,665 N
            other = in;
            other.muT = 0.15;
            other.SH = 1;
            tc.verifyEqual(rowValue(gbd.calc.bolt.compute(other), 'F_Kreq'), 34912.665, 'RelTol', 1e-8);
            % M12 8.8 class C: F_KR 18.237,85 N is short of it
            c = checkOf(out, 'slip');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual([c.value c.limit], [rowValue(out, 'F_KR') rowValue(out, 'F_Kreq')]);
            % M16 10.9 class C: F_KR = 115.919,1/1,6 - 0,8 x 10.000 = 64.449,5 N is short
            % of it too
            in.thread = 'M16';
            in.strength_class = 'c10_9';
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'F_KR'), 64449.45133, 'RelTol', 1e-8);
            tc.verifyEqual(checkOf(out, 'slip').state, 'finding');
            % M20 10.9 class C: F_KR = 105.202,27 N passes
            in.thread = 'M20';
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(rowValue(out, 'F_KR'), 105202.26771, 'RelTol', 1e-8);
            tc.verifyEqual(checkOf(out, 'slip').state, 'pass');
            tc.verifyEmpty(warningsOn(out, 'nb'));
            % the housing joint of an engine of 8 MW has more than 100 bolts: they share the torque
            many = in;
            [many.nb, many.Tf_Nm] = deal(10 * in.nb, 10 * in.Tf_Nm);
            tc.assertGreaterThan(many.nb, 100);
            tc.verifyEqual(checkOf(gbd.calc.bolt.compute(many), 'slip').state, 'pass');
            % S_H 1,5 for a fluctuating torque raises F_K,req by 1,5/1,3
            in.SH = 1.5;
            tc.verifyEqual(rowValue(gbd.calc.bolt.compute(in), 'F_Kreq'), 68079.6971645 * 1.5 / 1.3, 'RelTol', 1e-12);
            in.SH = 1.3;
            % the axial mode has no flange rows
            out = gbd.calc.bolt.compute(gbd.calc.defaults(S));
            tc.verifyFalse(any(strcmp({out.rows.id}, 'F_Kreq')));
            % a flange input at fault leaves the slip not evaluated, naming it
            in.Dt_mm = [];
            out = gbd.calc.bolt.compute(in);
            c = checkOf(out, 'slip');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'Dt_mm'));
            tc.verifySubstring(c.reason_en, d.label_en);
            tc.verifyEqual(checkOf(out, 'bolt_load').state, 'pass');
            in.Dt_mm = 160;
            in.SH = 0.5;
            out = gbd.calc.bolt.compute(in);
            tc.verifyEqual(checkOf(out, 'slip').state, 'not_evaluated');
            tc.verifyNotEmpty(warningsOn(out, 'SH'));
        end

        function testSlipAdviceCanBeBuilt(tc)
            % the advised bolts fit on the advised circle with their heads e_min apart
            % (ISO 4017): the count on nb on the given circle, or the count on the least
            % circle the advice names; for each thread of the flange
            S = gbd.calc.bolt.spec();
            [Th, ~, ~] = gbd.calc.bolt.tables();
            nmax = S.inputs(strcmp({S.inputs.id}, 'nb')).hi;
            for t = {'M8', 'M10', 'M12', 'M16', 'M20'}
                in = gbd.calc.defaults(S);
                in.bolt_mode = 'flange';
                in.thread = t{1};
                out = gbd.calc.bolt.compute(in);
                c = checkOf(out, 'slip');
                if ~strcmp(c.state, 'finding')
                    continue
                end
                e = Th.e_min(Th.size == string(t{1}));
                K = 2000 * in.Tf_Nm * in.SH / (in.muT * rowValue(out, 'F_KR'));
                W = out.warnings(strcmp({out.warnings.code}, 'bolt_slip'));
                tc.verifyNumElements(W, 1, t{1});
                if strcmp(W.field, 'nb')
                    n = ceil(K / in.Dt_mm);
                    Dt = in.Dt_mm;
                else
                    tc.verifyEqual(W.field, 'thread', t{1});
                    % the least circle, with at most nmax bolts (the count's range)
                    Dt = ceil(sqrt(K * e / pi));
                    while min(floor(pi * Dt / e), nmax) * Dt < K
                        Dt = Dt + 1;
                    end
                    n = ceil(K / Dt);
                    tc.verifySubstring(W.action_en, gbd.ui.fmt(Dt, 'en'), t{1});
                    tc.verifyLessThanOrEqual(n, nmax, t{1});
                end
                tc.verifySubstring(W.action_en, gbd.ui.fmt(n, 'en'), t{1});
                tc.verifyGreaterThanOrEqual(n * Dt, K * (1 - 1e-12), [t{1} ': the advice carries the torque']);
                tc.verifyGreaterThanOrEqual(pi * Dt / n, e, [t{1} ': the heads e_min apart']);
            end
        end

        function testTablesCarrySources(tc)
            [Th, Fr, Cl] = gbd.calc.bolt.tables();
            tc.verifyEqual(Th.Properties.VariableNames, ...
                {'size', 'd', 'P', 'dw_min', 'e_min', 'Dh_medium', 'source_url', 'read_date'});
            tc.verifyEqual(Fr.Properties.VariableNames, ...
                {'class', 'mu_lo', 'mu_hi', 'example', 'source_url', 'read_date'});
            tc.verifyEqual(Cl.Properties.VariableNames, ...
                {'class', 'd_lo', 'd_hi', 'Rp02', 'Rm', 'source_url', 'read_date'});
            tc.verifyEqual(height(Th), 9);
            tc.verifyEqual(height(Fr), 5);
            tc.verifyGreaterThanOrEqual(height(Cl), 4);
            tc.verifyEqual(cellstr(Th.size)', {'M5', 'M6', 'M8', 'M10', 'M12', 'M14', 'M16', 'M20', 'M24'});
            tc.verifyEqual(cellstr(Fr.class)', {'A', 'B', 'C', 'D', 'E'});
            % every row with its page (the friction classes may fall back on the book) and date
            tables = {Th, Fr, Cl};
            bookAllowed = [false true false];
            for j = 1:3
                t = tables{j};
                for k = 1:height(t)
                    url = char(t.source_url(k));
                    tc.verifyTrue(startsWith(url, 'https://') || (bookAllowed(j) && startsWith(url, 'kitap: ')), url);
                    tc.verifyNotEmpty(regexp(char(t.read_date(k)), '^\d{4}-\d{2}-\d{2}$', 'once'), url);
                end
            end
            M8 = Th(Th.size == "M8", :);
            tc.verifyEqual([M8.d M8.P M8.dw_min M8.Dh_medium], [8 1.25 11.63 9]);
            M12 = Th(Th.size == "M12", :);
            tc.verifyEqual([M12.P M12.dw_min M12.Dh_medium], [1.75 16.63 13.5]);
            % ISO 4017, product grade A: the width across corners, more than the bearing
            % diameter and the width across flats s (M8 13, M12 18 mm)
            tc.verifyEqual([M8.e_min M12.e_min], [14.38 20.03]);
            tc.verifyGreaterThan(Th.e_min, Th.dw_min);
            tc.verifyEqual(Fr.mu_lo(Fr.class == "C"), 0.14);
            tc.verifyEqual([Fr.mu_lo Fr.mu_hi], [0.04 0.10; 0.08 0.16; 0.14 0.24; 0.20 0.35; 0.30 NaN]);
            % ISO 898-1: 8.8 640/800 up to 16 mm and 660/830 above, 10.9 940/1040,
            % 12.9 1100/1220
            c88 = Cl(Cl.class == "c8_8", :);
            tc.verifyEqual(sortrows([c88.d_hi c88.Rp02 c88.Rm]), [16 640 800; 39 660 830]);
            tc.verifyEqual([Cl.Rp02(Cl.class == "c10_9") Cl.Rm(Cl.class == "c10_9")], [940 1040]);
            tc.verifyEqual([Cl.Rp02(Cl.class == "c12_9") Cl.Rm(Cl.class == "c12_9")], [1100 1220]);
            % M20 8.8 takes the row above 16 mm
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            in.thread = 'M20';
            tc.verifyEqual(rowValue(gbd.calc.bolt.compute(in), 'Rp02'), 660);
            in.thread = 'M16';
            tc.verifyEqual(rowValue(gbd.calc.bolt.compute(in), 'Rp02'), 640);
        end

        function testHoldsSaysWhatThePageSays(tc)
            % the quick answer for the plan of a housing: loads all over, on a limit, a hair beside it
            % and outside their ranges
            r = RandStream('twister', 'Seed', 24);
            of = @(q) all(strcmp({gbd.calc.bolt.compute(q).checks.state}, 'pass'));
            seen = [0 0];
            for mode = {'axial', 'flange'}
                for k = 1:40
                    in = gbd.calc.defaults(gbd.calc.bolt.spec());
                    threads = {'M6', 'M8', 'M10', 'M12', 'M16', 'M20'};
                    classes = {'c8_8', 'c10_9', 'c12_9'};
                    [in.bolt_mode, in.thread, in.strength_class] = deal(mode{1}, threads{r.randi(6)}, classes{r.randi(3)});
                    [in.FA_N, in.Tf_Nm, in.nb, in.Dt_mm] = deal(10^(3 + 2 * r.rand), 10^(2 + 2 * r.rand), r.randi([6 60]), 100 + 600 * r.rand);
                    if k > 30                   % on the limit of the bolt's load, and beside it
                        rows = gbd.calc.bolt.compute(in).rows;
                        in.FA_N = rows(strcmp({rows.id}, 'F_SAlim')).value / in.Phi * (1 + (k - 35) * 1e-15);
                        in.Tf_Nm = 1;
                    end
                    ok = of(in);
                    tc.verifyEqual(gbd.calc.bolt.holds(in), ok, sprintf('%s %d', mode{1}, k));
                    seen(1 + ok) = seen(1 + ok) + 1;
                end
            end
            tc.verifyGreaterThan(seen, [10 10]);
            for x = {'FA_N', 'Tf_Nm', 'nb', 'Dt_mm'}
                for value = {NaN, 1e9, -1}
                    y = setField(in, x{1}, value{1});
                    tc.verifyEqual(gbd.calc.bolt.holds(y), of(y), sprintf('%s %g', x{1}, value{1}));
                end
            end
        end

        function testDrawingShowsTheForces(tc)
            S = gbd.calc.bolt.spec();
            in = gbd.calc.defaults(S);
            in.bolt_mode = 'flange';
            out = gbd.calc.bolt.compute(in);
            tc.verifyNumElements(out.figures, 1);
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            tc.verifyEqual(out.figures{1}(ax, 'tr'), 'Cıvatadaki kuvvetler');
            b = findobj(ax, 'Type', 'bar');
            tc.verifyNotEmpty(b);
            tc.verifyEqual(sort(b(1).YData), sort([rowValue(out, 'F_Mmin') rowValue(out, 'F_M') ...
                rowValue(out, 'F_S') rowValue(out, 'F_02') rowValue(out, 'F_Kreq')]), 'RelTol', 1e-12);
            cla(ax);
            tc.verifyEqual(out.figures{1}(ax, 'en'), 'Forces in the bolt');
            % no preload, no drawing
            in.nu = [];
            tc.verifyEmpty(gbd.calc.bolt.compute(in).figures);
        end
    end
end

function in = setField(in, id, value)
in.(id) = value;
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
% The action says the direction in each language and the limit as written in each
% language ({tr, en}).
tc.verifySubstring(w.action_tr, tr, w.code);
tc.verifySubstring(w.action_en, en, w.code);
tc.verifySubstring(w.action_tr, limit{1}, w.code);
tc.verifySubstring(w.action_en, limit{2}, w.code);
end
