classdef GearPairRootTest < matlab.unittest.TestCase
%GEARPAIRROOTTEST The tooth root of the gear pair calculator by Method B of ISO
%   6336-3:2019 (gbd.calc.gearpair.rootFormB and the root method 'iso_b'): the worked
%   example of PD ISO/TR 6336-30:2022, the default method, the study's first stage with
%   and without profile shift, the ring of an internal pair and the common basics with
%   the other method chosen.

    methods (Test)
        function testTr6336Part30Example1Pinion(tc)
            % PD ISO/TR 6336-30:2022, Example 1, Annex A: the generating profile shift from
            % the span measurement (A.6, p. 45), the form factor and the stress correction
            % factor (A.10.1, pp. 55-59). The 2022 edition follows ISO 6336-3:2019, so its
            % Y_F already holds f_eps (14). Each tolerance is half the last digit printed,
            % 2e-5 where the TR prints more digits.
            Y = gbd.calc.gearpair.rootFormB(exampleOne(), 1);
            tc.verifyEqual(Y.s_Fn, 16.046, 'AbsTol', 5e-4);
            tc.verifyEqual(Y.rho_F, 4.72850, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.h_Fe, 8.64849, 'AbsTol', 2e-5);
            tc.verifyEqual(rad2deg(Y.alpha_Fen), 18.887, 'AbsTol', 5e-4);
            tc.verifyEqual(Y.q_s, 1.69677, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.L, 1.85539, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.Y_S, 1.78839, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.eps_alphan, 1.65760, 'AbsTol', 1e-5);
            tc.verifyEqual(Y.f_eps, 0.77671, 'AbsTol', 5e-6);
            tc.verifyEqual(Y.Y_F, 1.26087, 'AbsTol', 2e-5);
        end

        function testTr6336Part30Example1Wheel(tc)
            % PD ISO/TR 6336-30:2022, Example 1, Annex A, A.10.1 (pp. 57-59), as above
            Y = gbd.calc.gearpair.rootFormB(exampleOne(), 2);
            tc.verifyEqual(Y.s_Fn, 18.783, 'AbsTol', 5e-4);
            tc.verifyEqual(Y.rho_F, 3.98647, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.h_Fe, 10.106, 'AbsTol', 5e-4);
            tc.verifyEqual(rad2deg(Y.alpha_Fen), 20.090, 'AbsTol', 5e-4);
            tc.verifyEqual(Y.q_s, 2.35588, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.L, 1.85856, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.Y_S, 2.04598, 'AbsTol', 2e-5);
            tc.verifyEqual(Y.f_eps, 0.77671, 'AbsTol', 5e-6);
            tc.verifyEqual(Y.Y_F, 1.06734, 'AbsTol', 2e-5);
        end

        function testTr6336Part30Example1RootStress(tc)
            % PD ISO/TR 6336-30:2022, Example 1, Annex A, A.10.1 (p. 59): the nominal root
            % stress sigma_F0 = F_t/(b m_n) Y_F Y_S Y_beta Y_B Y_DT (ISO 6336-3:2019, (4)),
            % here with every load factor 1, so sigma_F = sigma_F0; Y_beta 0.97469 (66). The
            % TR multiplies its printed values (F_t 127 352 N, the factors to five decimals):
            % a relative tolerance of 1e-5 holds that rounding
            G = exampleOne();
            f = struct('KA', 1, 'Kv', 1, 'KHb', 1, 'KHa', 1, 'Kgam', 1, 'ZNT', 1, 'YNT', 1, ...
                'ZLvR', 1, 'ZE', 189.8, 'sHlim1', 1500, 'sFlim1', 500, 'sHlim2', 1500, ...
                'sFlim2', 500, 'YM1', 1, 'YM2', 1);
            r = gbd.calc.gearpair.rate(G, 9000, 360, f, 'iso_b');
            tc.verifyEqual(r.Y_beta, 0.97469, 'AbsTol', 5e-6);
            tc.verifyEqual([r.Y_B, r.Y_DT], [1, 1]);
            tc.verifyEqual(r.sigma_F1, 349.8766, 'RelTol', 1e-5);
            tc.verifyEqual(r.sigma_F2, 338.8344, 'RelTol', 1e-5);
            % S_F = sigma_Flim Y_ST Y_NT Y_M/sigma_F with Y_ST = 2 (ISO 6336-3:2019, (5))
            tc.verifyEqual(r.S_F1, 2 * 500 / r.sigma_F1, 'RelTol', 1e-12);
            tc.verifyFalse(isfield(r, 'Y_FS1'));
        end

        function testDefaultRootMethodIsIsoB(tc)
            S = gbd.calc.gearpair.spec();
            tc.verifyEqual(gbd.calc.defaults(S).root_method, 'iso_b');
            d = S.inputs(strcmp({S.inputs.id}, 'root_method'));
            tc.verifyEqual(d.choices, {'design', 'iso_b'});
            for lang = {'tr', 'en'}
                tc.verifyNotEmpty(gbd.ui.str('choice_root_method_iso_b', lang{1}));
            end
            tc.verifySubstring(gbd.ui.str('choice_root_method_iso_b', 'en'), 'Method B');
            % every set taken from a design keeps the design's method, and its trace
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            tc.verifyNotEmpty(sets);
            for k = 1:numel(sets)
                tc.verifyEqual(sets(k).values.root_method, 'design', sprintf('set %d', k));
            end
        end

        function testIsoBOnTheStudyMesh(tc)
            % the study's first stage (31/112): Method B is less conservative than the
            % design's Y_FS with Y_eps, the contact rating does not change
            res = designCase('M1');
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(res);
            in = withSet(S, sets(1));
            in.root_method = 'iso_b';
            out = gbd.calc.gearpair.compute(in);
            gbd.calc.validateOut(out, S);
            entry = sets(1).entry.z1;
            tc.verifyGreaterThan(rowValue(out, 'S_F1'), traceValue(res, entry, 'S_F,1'));
            tc.verifyGreaterThan(rowValue(out, 'S_F2'), traceValue(res, entry, 'S_F,2'));
            tc.verifyEqual(rowValue(out, 'S_H'), traceValue(res, entry, 'S_H'), 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.state, 'pass');
            % the rows of Method B; the design's Y_eps and Y_FS are not shown
            ids = {out.rows.id};
            tc.verifyTrue(all(ismember({'eps_alphan', 'f_eps', 's_Fn1', 'rho_F1', 'h_Fe1', ...
                'alpha_Fen1', 'Y_F1', 'Y_S1', 'Y_F2', 'Y_S2', 'Y_B', 'Y_DT'}, ids)));
            tc.verifyFalse(any(ismember({'Y_eps', 'Y_FS1', 'Y_FS2'}, ids)));
            % sigma_F = F_t/(b m_n) Y_F Y_S Y_beta K_A K_gamma K_v K_Fbeta K_Halpha
            v = sets(1).values;
            sigma = rowValue(out, 'Ft') / (v.b_mm * v.mn_mm) * rowValue(out, 'Y_F1') ...
                * rowValue(out, 'Y_S1') * rowValue(out, 'Y_beta') * v.KA * v.Kgam * v.Kv ...
                * rowValue(out, 'K_Fbeta') * v.KHa;
            tc.verifyEqual(rowValue(out, 'sigma_F1'), sigma, 'RelTol', 1e-12);
            src = out.rows(strcmp(ids, 'sigma_F1')).source;
            tc.verifySubstring(src, 'ISO 6336-3:2019, (3), (4)');
        end

        function testProfileShiftWithIsoB(tc)
            % x1 0.3, x2 -0.3 on the study's first stage: Method B rates the shifted pair.
            % The gear's root thins and its safety falls. The pinion's root chord grows, but
            % its fillet radius at the 30 deg tangent shrinks (G of ISO 6336-3:2019, (27),
            % (31)), which raises Y_S, and the smaller contact ratio raises f_eps
            % = eps_alphan^-0.5 (14): its safety stays within a few per cent of the
            % unshifted one (2.566 against 2.582)
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            in = withSet(S, sets(1));
            in.root_method = 'iso_b';
            base = gbd.calc.gearpair.compute(in);
            in.x1 = 0.3;
            in.x2 = -0.3;
            out = gbd.calc.gearpair.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyLessThan(rowValue(out, 'S_F2'), rowValue(base, 'S_F2'));
            tc.verifyLessThan(rowValue(out, 's_Fn2'), rowValue(base, 's_Fn2'));
            tc.verifyGreaterThan(rowValue(out, 's_Fn1'), rowValue(base, 's_Fn1'));
            tc.verifyLessThan(rowValue(out, 'rho_F1'), rowValue(base, 'rho_F1'));
            tc.verifyGreaterThan(rowValue(out, 'Y_S1'), rowValue(base, 'Y_S1'));
            tc.verifyLessThan(rowValue(out, 'eps_alpha'), rowValue(base, 'eps_alpha'));
            tc.verifyEqual(rowValue(out, 'f_eps') / rowValue(base, 'f_eps'), ...
                sqrt(rowValue(base, 'eps_alpha') / rowValue(out, 'eps_alpha')), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'S_F1') / rowValue(base, 'S_F1'), 1, 'AbsTol', 0.02);
            for id = {'S_F1', 'S_F2', 'S_F1_st', 'S_F2_st'}
                tc.verifyNotEqual(checkOf(out, id{1}).state, 'not_evaluated', id{1});
            end
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'gearpair_root_design_shift')));
        end

        function testInternalRingKeepsTheDesignApproximation(tc)
            % the study's planet-ring mesh (31/101): the planet by Method B, the ring by the
            % design's Y_FS = 3.47 + 13.2/z_n with z = 400
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            in = withSet(S, sets(3));
            tc.verifyEqual(in.pair_type, 'internal');
            in.root_method = 'iso_b';
            out = gbd.calc.gearpair.compute(in);
            gbd.calc.validateOut(out, S);
            at = deg2rad(rowValue(out, 'alpha_t'));
            beta_b = atan(tand(in.beta_deg) * cos(at));
            zn = 400 / (cos(beta_b)^2 * cosd(in.beta_deg));
            tc.verifyEqual(rowValue(out, 'Y_FS2'), 3.47 + 13.2 / zn, 'RelTol', 1e-12);
            ids = {out.rows.id};
            tc.verifyTrue(all(ismember({'Y_F1', 'Y_S1', 'Y_eps', 'Y_FS2'}, ids)));
            tc.verifyFalse(any(ismember({'Y_F2', 'Y_S2', 's_Fn2'}, ids)));
            w = warningsOn(out, 'root_method');
            w = w(strcmp({w.code}, 'gearpair_ring_root_design'));
            tc.verifyNumElements(w, 1);
            tc.verifyEqual(w(1).severity, 'info');
            tc.verifyNotEmpty(w(1).action_tr);
            tc.verifyNotEmpty(w(1).action_en);
            % the coverage item of the ring's root
            C = S.coverage;
            c = C(contains({C.reason_tr}, 'Pinyon biçimli bir kesiciyle açılan iç dişlilerin'));
            tc.verifyNumElements(c, 1);
            tc.verifyEqual(c(1).state, 'partial');
            tc.verifySubstring(c(1).reason_en, '6.2.5');
            % the design's method gives no such note
            in.root_method = 'design';
            out = gbd.calc.gearpair.compute(in);
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'gearpair_ring_root_design')));
        end

        function testShiftedRingIsNotRatedByTheDesignApproximation(tc)
            % the planet-ring mesh with x2 0.2 under iso_b: the ring keeps the design's
            % approach, which leaves the profile shift out, so the ring's root checks are not
            % evaluated (the rule of the design's method); the planet stays rated by Method B.
            % x2 0.2 alone brings the ring's tip onto the planet's fillet (interference, its
            % action asks for d_a2 of at least 238.94 mm): the ring's tip is entered as 239 mm
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            in = withSet(S, sets(3));
            in.root_method = 'iso_b';
            in.x2 = 0.2;
            in.da2_mm = 239;
            out = gbd.calc.gearpair.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'gearpair_interference')));
            for id = {'S_F2', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                verifySays(tc, c.reason_en, {'profile shift', {'leaves', 'leave', 'not', 'without'}}, id{1});
                tc.verifySubstring(c.reason_tr, 'profil kaydırmayı hesaba katmaz', id{1});
            end
            for id = {'S_F1', 'S_F1_st', 'S_H'}
                tc.verifyNotEqual(checkOf(out, id{1}).state, 'not_evaluated', id{1});
            end
            tc.verifyTrue(isnan(rowValue(out, 'S_F2')));
            tc.verifyTrue(isnan(rowValue(out, 'sigma_F2')));
            tc.verifyTrue(isfinite(rowValue(out, 'S_F1')));
            % the warning on x2, with its direction
            w = warningsOn(out, 'x2');
            w = w(strcmp({w.code}, 'gearpair_ring_root_shift'));
            tc.verifyNumElements(w, 1);
            tc.verifyEqual(w(1).severity, 'warning');
            tc.verifySubstring(w(1).action_en, 'to 0');
            tc.verifySubstring(w(1).action_tr, 'değerini 0 yap');
            % no "no change is needed" note, no underscores on screen
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'gearpair_ring_root_design')));
            for k = 1:numel(out.warnings)
                tc.verifyFalse(contains(out.warnings(k).action_en, 'no change is needed'));
                tc.verifyFalse(contains([out.warnings(k).msg_tr, out.warnings(k).action_tr, ...
                    out.warnings(k).msg_en, out.warnings(k).action_en], '_'));
            end
        end

        function testBasicsWithTheMethodChoice(tc)
            % the other method on bad input: no throw, a warning on the field; the default
            % 'iso_b' is covered by the basics of GearPairCalcTest
            S = gbd.calc.gearpair.spec();
            set = struct('root_method', 'design');
            bad = struct('field', {'b_mm', 'T1_Nm'}, 'value', {NaN, []}, 'set', {set, set});
            verifyCalcBasics(tc, S, @gbd.calc.gearpair.compute, bad);
        end
    end
end

function G = exampleOne()
% The geometry of PD ISO/TR 6336-30:2022, Example 1 (Annex A, Tables A.1; A.6, p. 45):
% z 17/103, m_n 8, alpha_n 20 deg, beta 15.8 deg, b 100, a_w 500, d_a 159.66/872.35, the
% tool's rack h_fP 1.4 m_n, rho_fP 0.39 m_n, and as shifts the generating profile shifts
% x_E of the span measurements W_k 38.196/307.943 mm over k 2/13 teeth, x_E = (W_k - m_n
% cos(alpha_n) (pi (k - 0.5) + z inv(alpha_t)))/(2 m_n sin(alpha_n)) (0.11779/-0.02748).
z = [17, 103];
at = atan(tand(20) / cosd(15.8));
xE = ([38.196, 307.943] - 8 * cosd(20) * (pi * ([2, 13] - 0.5) + z * (tan(at) - at))) ...
    / (2 * 8 * sind(20));
p = struct('z1', z(1), 'z2', z(2), 'mn', 8, 'alpha_n', 20, 'beta', 15.8, 'b', 100, ...
    'x1', xE(1), 'x2', xE(2), 'internal', false, 'haP', 1, 'hfP', 1.4, 'rhofP', 0.39, ...
    'aw', 500, 'da1', 159.66, 'da2', 872.35);
G = gbd.calc.gearpair.geometry(p);
G.hfP = p.hfP;
G.rhofP = p.rhofP;
end
