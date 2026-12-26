classdef GearPairCalcTest < matlab.unittest.TestCase
%GEARPAIRCALCTEST The gear pair calculator (gbd.calc.gearpair): its page and output
%   contract, the geometry with profile shift against the worked tables of the KHK Gear
%   Technical Reference and ISO/TR 6336-30:2022, undercut, interference, pointed tips,
%   the given shifts against a given working centre distance and backlash, its own path
%   against the design's path at zero profile shift, the study's three meshes against the
%   trace, the design's root method with a shifted pair and a pair without load.

    methods (Test)
        function testBasics(tc)
            S = gbd.calc.gearpair.spec();
            bad = struct('field', {'z1', 'mn_mm', 'b_mm', 'T1_Nm', 'beta_deg'}, ...
                'value', {[], -1, NaN, [], 60});
            verifyCalcBasics(tc, S, @gbd.calc.gearpair.compute, bad);
        end

        function testThreeStates(tc)
            S = gbd.calc.gearpair.spec();
            tc.verifyEqual(checkOf(computeWith(S, struct()), 'S_H').state, 'pass');
            tc.verifyEqual(checkOf(computeWith(S, struct('T1_Nm', 4000)), 'S_H').state, 'finding');
            c = checkOf(computeWith(S, struct('z1', [])), 'S_H');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'z1'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.gearpair.spec();
            % a spur pinion of 12 teeth cut without shift is undercut: x1 to at least x_min1
            out = computeWith(S, struct('z1', 12, 'beta_deg', 0, 'x1', 0));
            w = onlyWarning(tc, out, 'gearpair_undercut', 'x1', 'warning');
            verifyAction(tc, w, 'increase', rowValue(out, 'x_min1'), 'up');
            % 60000 rpm is above the speed limit: n1 down to the speed of v_max
            out = computeWith(S, struct('n1_rpm', 60000));
            w = onlyWarning(tc, out, 'gearpair_speed', 'n1_rpm', 'warning');
            verifyAction(tc, w, 'decrease', 200 * 60000 / (pi * rowValue(out, 'd1')), 'down');
            % a working centre distance of 1 mm has no working pressure angle
            out = computeWith(S, struct('aw_mm', 1));
            w = onlyWarning(tc, out, 'gearpair_aw_infeasible', 'aw_mm', 'error');
            verifyAction(tc, w, 'increase', rowValue(out, 'a') * cosd(rowValue(out, 'alpha_t')), 'up');
            % ten times the torque: the face width that gives S_H,min back (S_H ~ sqrt(b))
            out = computeWith(S, struct('T1_Nm', 4000));
            w = onlyWarning(tc, out, 'gearpair_strength_H', 'b_mm', 'warning');
            S_H = min(rowValue(out, 'S_H'), rowValue(out, 'S_H_st'));
            verifyAction(tc, w, 'increase', 60 * (1.2 / S_H)^2, 'up');
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct());
            verifySays(tc, {out.summary_tr, out.summary_en}, {rowValue(out, 'S_H'), 1.2, rowValue(out, 'S_F1'), ...
                rowValue(out, 'S_F2'), struct('tr', 'çukurlaşma', 'en', 'pitting')});
            % the headline is the smallest of the six strength ratios S/S_min
            ratios = [rowValue(out, 'S_H') / 1.2, rowValue(out, 'S_F1') / 1.5, ...
                rowValue(out, 'S_F2') / 1.5, rowValue(out, 'S_H_st') / 1.2, ...
                rowValue(out, 'S_F1_st') / 1.5, rowValue(out, 'S_F2_st') / 1.5];
            tc.verifyEqual(out.headline.value, min(ratios), 'RelTol', 1e-12);
            tc.verifyEqual(out.headline.unit, '–');
            % a row has one source for both languages: no letter only Turkish has, no
            % underscore (the page shows it as it is)
            sources = strjoin({out.rows.source}, ' | ');
            tc.verifyEmpty(regexp(sources, '[çğışÇĞİŞ_]', 'match'), sources);
        end

        function testCoverage(tc)
            S = gbd.calc.gearpair.spec();
            C = S.coverage;
            tc.verifyEqual({C.state}, {'supported', 'partial', 'partial', 'supported', ...
                'partial', 'partial', 'supported', 'unsupported', 'unsupported', 'partial'});
            items = {'profil kaydırma', 'Temas gerilmesi', 'Diş dibi', 'Alttan kesilme', ...
                'Diş ucunun kalınlığı', 'diş uçlarının çarpışması', 'Diş boşluğu', 'uç kısaltması', ...
                'mikro çukurlaşma', 'Halkanın diş dibi'};
            for k = 1:numel(items)
                tc.verifySubstring(C(k).item_tr, items{k});
            end
            % the least tip thickness for a material: ISO 21771-1:2024, 9.10 gives no value
            tc.verifySubstring(C(5).reason_en, '9.10');
            % the tip clash of an internal pair is checked (KHK), the pinion cutter is not
            tc.verifySubstring(C(6).reason_en, 'trochoid interference');
            tc.verifySubstring(C(6).reason_en, 'pinion-shaped cutter');
            % a pair outside ISO 6336-1:2019, Clause 1 is not rated, without backlash too
            tc.verifySubstring(C(2).reason_en, 'no backlash');
            % the scope agrees with the checks: the trochoid interference of an internal
            % pair is checked (one row says so), so no row puts it outside the scope
            P = S.panels;
            tc.verifyEmpty(P.scope_en(contains(P.scope_en, 'trochoid') & contains(P.scope_en, 'outside the scope')));
            tc.verifyEmpty(P.scope_tr(contains(P.scope_tr, 'trokoid') & contains(P.scope_tr, 'kapsam dışı')));
            tc.verifyNumElements(P.scope_en(contains(P.scope_en, 'checks') & contains(P.scope_en, '(trochoid interference)')), 1);
            tc.verifyNumElements(P.scope_tr(contains(P.scope_tr, '(trokoid girişimi) kontrol edilir')), 1);
            % no subscript digit (Kst T1, as the method rows write it)
            tc.verifyEmpty(regexp(strjoin([P.scope_tr, P.scope_en]), '[₀-₉]', 'match'));
        end

        function testSymbolsAndCitations(tc)
            S = gbd.calc.gearpair.spec();
            % a choice has no symbol and no unit
            for id = {'pair_type', 'root_method'}
                d = S.inputs(strcmp({S.inputs.id}, id{1}));
                tc.verifyEqual({d.symbol, d.unit}, {'', ''}, id{1});
            end
            % the basic rack: ISO 53:1998, Table 2 and its profile A in Annex A, Table A.1
            for id = {'alphan_deg', 'haP', 'hfP', 'rhofP'}
                d = S.inputs(strcmp({S.inputs.id}, id{1}));
                verifySays(tc, d.source_en, {'ISO 53:1998', 'Table 2', 'Annex A', 'Table A.1', 'profile A', d.default}, id{1});
            end
            % NASA RP-1152, Table 1: 200 m/s for helical, 100 m/s for spur aircraft gears
            d = S.inputs(strcmp({S.inputs.id}, 'vmax_ms'));
            tc.verifySubstring(d.source_en, '100 m/s');
            % Y_eps belongs to the design's root model, as Y_FS does
            out = computeWith(S, struct('root_method', 'design'));
            src = @(o, id) o.rows(strcmp({o.rows.id}, id)).source;
            tc.verifyEqual(src(out, 'Y_eps'), src(out, 'Y_FS1'));
            tc.verifySubstring(src(out, 'Z_B'), 'ISO 6336-2:2019, (17)');
            % in an internal pair Z_D = 1 is ISO 6336-2:2019, 6.3; Z_B = 1 the design's
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 20, 'z2', 70, 'mn_mm', 3, ...
                'beta_deg', 0, 'x2', 0.3));
            tc.verifySubstring(src(out, 'Z_D'), 'ISO 6336-2:2019, 6.3');
            tc.verifySubstring(src(out, 'Z_B'), 'GearboxDesigner');
            m = out.rows(strcmp({out.rows.id}, 'Z_B')).method_en;
            tc.verifySubstring(m, 'assumption of the design');
        end

        function testFaceLoadFactorTakesTheToothDepth(tc)
            % ISO 6336-1:2019, (72): b/h with the tooth depth h = (d_a - d_f)/2, at least 3
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('hfP', 1.4));
            h = (rowValue(out, 'da1') - rowValue(out, 'df1')) / 2;
            tc.verifyEqual(h, 2.4 * 3, 'AbsTol', 1e-12);
            NF = (60 / h)^2 / (1 + 60 / h + (60 / h)^2);
            tc.verifyEqual(rowValue(out, 'K_Fbeta'), 1.15^NF, 'RelTol', 1e-12);
            % a face 10 mm wide: b/h = 10/6.75 below 3, so 3
            out = computeWith(S, struct('b_mm', 10));
            tc.verifyEqual(rowValue(out, 'K_Fbeta'), 1.15^(9 / 13), 'RelTol', 1e-12);
        end

        function testKhkStandardSpurPair(tc)
            % KHK Gear Technical Reference, Table 4.1 (https://khkgears.net/new/gear_knowledge/
            % gear_technical_reference/calculation_gear_dimensions.html, read 2026-12-08):
            % z 12/24, m 3, x 0
            G = gbd.calc.gearpair.geometry(pairOf(12, 24, 3, 0, 0, 0, false));
            tc.verifyEqual(G.a, 54, 'AbsTol', 1e-9);
            tc.verifyEqual(G.aw, 54, 'AbsTol', 1e-9);
            tc.verifyEqual([G.d1, G.d2], [36, 72], 'AbsTol', 1e-9);
            tc.verifyEqual([G.db1, G.db2], [33.829, 67.658], 'AbsTol', 5e-4);
            tc.verifyEqual([G.da1, G.da2], [42, 78], 'AbsTol', 1e-9);
            tc.verifyEqual([G.df1, G.df2], [28.5, 64.5], 'AbsTol', 1e-9);
        end

        function testKhkProfileShiftedSpurPair(tc)
            % KHK Gear Technical Reference, Table 4.3 (address as above, read 2026-12-08):
            % z 12/24, m 3, x 0.6/0.36. The tip diameters here are not shortened, so they
            % differ from KHK's shortened ones (44.840/79.400).
            G = gbd.calc.gearpair.geometry(pairOf(12, 24, 3, 0, 0.6, 0.36, false));
            tc.verifyEqual(involute(G.alpha_wt), 0.034316, 'AbsTol', 1e-6);
            tc.verifyEqual(rad2deg(G.alpha_wt), 26.0886, 'AbsTol', 1e-4);
            tc.verifyEqual(G.aw, 56.4999, 'AbsTol', 1e-4);
            tc.verifyEqual(G.y, 0.83329, 'AbsTol', 1e-5);
            tc.verifyEqual([G.dw1, G.dw2], [37.667, 75.333], 'AbsTol', 1e-3);
            tc.verifyEqual([G.df1, G.df2], [32.100, 66.660], 'AbsTol', 1e-3);
            tc.verifyEqual([G.db1, G.db2], [33.8289, 67.6579], 'AbsTol', 1e-4);
            tc.verifyEqual([G.da1, G.da2], [45.6, 80.16], 'AbsTol', 1e-9);
            tc.verifyEqual(G.xsum_aw, 0.96, 'AbsTol', 1e-12);
        end

        function testKhkHelicalPair(tc)
            % KHK Gear Technical Reference, Table 4.9 (address as above, read 2026-12-08):
            % m_n 3, beta 30 deg, z 12/60, x_n 0.09809/0. KHK shortens the tips (48.153);
            % the tip here is not shortened.
            G = gbd.calc.gearpair.geometry(pairOf(12, 60, 3, 30, 0.09809, 0, false));
            tc.verifyEqual(rad2deg(G.alpha_t), 22.79588, 'AbsTol', 1e-5);
            tc.verifyEqual(involute(G.alpha_wt), 0.023405, 'AbsTol', 1e-6);
            tc.verifyEqual(rad2deg(G.alpha_wt), 23.1126, 'AbsTol', 1e-4);
            tc.verifyEqual(G.y, 0.09744, 'AbsTol', 1e-5);
            tc.verifyEqual(G.aw, 125.000, 'AbsTol', 1e-3);
            tc.verifyEqual([G.d1, G.d2], [41.569, 207.846], 'AbsTol', 1e-3);
            tc.verifyEqual([G.db1, G.db2], [38.322, 191.611], 'AbsTol', 1e-3);
            tc.verifyEqual([G.dw1, G.dw2], [41.667, 208.333], 'AbsTol', 1e-3);
            tc.verifyEqual([G.df1, G.df2], [34.657, 200.346], 'AbsTol', 1e-3);
            tc.verifyEqual(G.da1, 48.158, 'AbsTol', 1e-3);
            % the centre distance given: the shifts stay as entered, the sum a_w asks for
            p = pairOf(12, 60, 3, 30, 0.09809, 0, false);
            p.aw = 125;
            G = gbd.calc.gearpair.geometry(p);
            tc.verifyEqual(G.aw, 125);
            tc.verifyEqual([G.x1, G.x2], [0.09809, 0]);
            tc.verifyEqual(G.xsum_aw, 0.09809, 'AbsTol', 1e-4);
        end

        function testKhkInternalPair(tc)
            % KHK Gear Technical Reference, Table 4.6 (address as above, read 2026-12-08):
            % internal pair z 16/24, m 3, x 0/0.516 (KHK's sign of the ring's shift). KHK's
            % alpha_wt 31.321258 deg comes from its rounded involute.
            G = gbd.calc.gearpair.geometry(pairOf(16, 24, 3, 0, 0, 0.516, true));
            tc.verifyEqual(involute(G.alpha_wt), 0.061857, 'AbsTol', 1e-6);
            tc.verifyEqual(rad2deg(G.alpha_wt), 31.3209, 'AbsTol', 5e-4);
            tc.verifyEqual(G.y, 0.4000, 'AbsTol', 1e-4);
            tc.verifyEqual(G.aw, 13.2, 'AbsTol', 1e-4);
            tc.verifyEqual([G.dw1, G.dw2], [52.7998, 79.1997], 'AbsTol', 1e-3);
            tc.verifyEqual([G.da1, G.df1, G.da2, G.df2], [54, 40.5, 69.096, 82.596], 'AbsTol', 1e-9);
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 16, 'z2', 24, 'mn_mm', 3, ...
                'beta_deg', 0, 'x1', 0, 'x2', 0.516));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'tip_base2').state, 'pass');
            tc.verifyFalse(any(ismember({out.checks.id}, {'undercut2', 'mesh_start2', 'root_form2'})));
        end

        function testTr6336Part30Example1Contact(tc)
            % ISO/TR 6336-30:2022, Example 1 (4.3, Tables 3 and 4; Annex A, A.6 and A.9,
            % pages 45 to 52): z 17/103, m_n 8, alpha_n 20 deg, beta 15.8 deg, b 100,
            % x 0.145/0, a_w 500, d_a 159.66/872.35, T1 9000 N m, n1 360 rpm, every load
            % factor 1, Z_E from E 206000 N/mm2 and nu 0.3 (ISO 6336-2:2019, (24)). The TR
            % prints F_t as 127 352 N; the further digits below are 2000 T1/d1 by hand.
            S = gbd.calc.gearpair.spec();
            ZE = sqrt(206000 / (2 * pi * (1 - 0.3^2)));
            out = computeWith(S, struct('z1', 17, 'z2', 103, 'mn_mm', 8, 'alphan_deg', 20, ...
                'beta_deg', 15.8, 'b_mm', 100, 'x1', 0.145, 'x2', 0, 'aw_mm', 500, ...
                'da1_mm', 159.66, 'da2_mm', 872.35, 'T1_Nm', 9000, 'n1_rpm', 360, 'KA', 1, ...
                'Kv', 1, 'KHb', 1, 'KHa', 1, 'Kgam', 1, 'ZE', ZE));
            tc.verifyEqual(rowValue(out, 'alpha_wt'), 21.06610, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'dw1'), 141.66667, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'eps_alpha'), 1.54909, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'eps_beta'), 1.08337, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'Z_H'), 2.39533, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'Z_eps'), 0.80346, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'Z_beta'), 1.01944, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'Ft'), 127352.381, 'RelTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'sigma_H'), 1206.582, 'AbsTol', 5e-4);
        end

        function testUndercutAndInterference(tc)
            S = gbd.calc.gearpair.spec();
            % z 12/24, m 3, x 0, spur: KHK's limit 1 - z sin^2(alpha)/2 is 0.2981333; the
            % rack's tip radius rho_fP lowers it (ISO 21771-1:2024, (263))
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0, 'x2', 0));
            tc.verifyEqual(rowValue(out, 'x_min1'), 0.2981010, 'AbsTol', 1e-7);
            tc.verifyEqual(checkOf(out, 'undercut1').state, 'finding');
            tc.verifyEqual(rowValue(out, 'g_f1'), -0.93718, 'AbsTol', 1e-5);
            tc.verifyEqual(checkOf(out, 'mesh_start1').state, 'finding');
            % the remedy: the pinion's shift up, or the gear's tip down to the largest that
            % keeps clear of the pinion's root, ISO 21771-1:2024, (82); the pinion is
            % undercut, so its contact may start at the base circle at the lowest
            w = onlyWarning(tc, out, 'gearpair_interference', 'x1', 'warning');
            T = rowValue(out, 'aw') * sind(rowValue(out, 'alpha_wt'));
            dNa2 = sqrt((2 * T)^2 + rowValue(out, 'db2')^2);
            verifyAction(tc, w, 'decrease', dNa2, 'down');
            verifySays(tc, {w.action_tr, w.action_en}, {struct('tr', '“Profil kaydırma, pinyon” değerini artır', ...
                'en', 'Raise “Profile shift, pinion”')});
            % the centre distance given: the shift no longer moves the contact, the tip does
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0, 'x2', 0, 'aw_mm', 54));
            w = onlyWarning(tc, out, 'gearpair_interference', 'da2_mm', 'warning');
            verifyAction(tc, w, 'decrease', dNa2, 'down');
            % interference: ISO 6336 does not apply, the strength checks say why
            c = checkOf(out, 'S_H');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_en, 'ISO 6336-1:2019');
            % x 0.6/0.36: the start of active profile above the root form diameter
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0.6, 'x2', 0.36));
            tc.verifyEqual(rowValue(out, 'dNf1'), 34.48680, 'AbsTol', 1e-5);
            tc.verifyEqual(rowValue(out, 'dFf1'), 34.24100, 'AbsTol', 1e-5);
            tc.verifyEqual(checkOf(out, 'root_form1').state, 'pass');
            tc.verifyEqual(checkOf(out, 'undercut1').state, 'pass');
            % 8/30, x 0.55/1.4: the pinion is not undercut and the shift sum is positive,
            % so a larger x1 raises its root form circle faster than the contact even
            % with g_f1 < 0; the advice is the gear's tip, to the limit of (82)
            out = computeWith(S, struct('z1', 8, 'z2', 30, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0.55, 'x2', 1.4));
            tc.verifyGreaterThanOrEqual(0.55, rowValue(out, 'x_min1'));
            tc.verifyLessThan(rowValue(out, 'g_f1'), 0);
            w = onlyWarning(tc, out, 'gearpair_interference', 'da2_mm', 'warning');
            tc.verifyFalse(contains(w.action_en, 'shift', 'IgnoreCase', true));
            tc.verifyFalse(contains(w.action_tr, 'kaydırma', 'IgnoreCase', true));
            T = rowValue(out, 'aw') * sind(rowValue(out, 'alpha_wt'));
            gFf1 = sqrt(rowValue(out, 'dFf1')^2 - rowValue(out, 'db1')^2) / 2;
            verifyAction(tc, w, 'decrease', sqrt((2 * (T - gFf1))^2 + rowValue(out, 'db2')^2), 'down');
        end

        function testBacklash(tc)
            % ISO 21771-2:2025, 13.3, (215)-(226): the tooth thicknesses at the working
            % pitch circles of the working centre distance a_w + A_a; j_bn = j_wt
            % cos(alpha_wt) cos(beta_b) (ISO 21771-1:2024, (124), (126))
            S = gbd.calc.gearpair.spec();
            base = struct('z1', 20, 'z2', 40, 'mn_mm', 3, 'beta_deg', 0, 'Asn1_mm', -0.05, ...
                'Asn2_mm', -0.05);
            out = computeWith(S, base);
            tc.verifyEqual(rowValue(out, 'jt'), 0.1, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'jn'), 0.1 * cosd(20), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'jn'), 0.0939693, 'AbsTol', 1e-7);
            tc.verifyFalse(any(strcmp({out.checks.id}, 'backlash')), 'no limit, no check');
            tc.verifyFalse(any(strcmp({out.checks.id}, 'shift_sum')), 'no a_w, no check');
            % 0.02 mm farther apart: (215)-(224) at a_w 90.02 by hand, 0.11459647 and
            % 0.10766153 (the linear 0.1 + 2 A_a tan(alpha_wt) gives 0.1145588)
            base.Aa_mm = 0.02;
            out = computeWith(S, base);
            tc.verifyEqual(rowValue(out, 'jt'), 0.11459647, 'AbsTol', 1e-8);
            tc.verifyEqual(rowValue(out, 'jn'), 0.10766153, 'AbsTol', 1e-8);
            % a shifted pair (KHK Table 4.3, x 0.6/0.36): the deviations count at the working
            % pitch circle, times cos(alpha_t)/cos(alpha_wt), so j_bn is 0.1 cos 20 deg again
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0.6, 'x2', 0.36, 'Asn1_mm', -0.05, 'Asn2_mm', -0.05));
            tc.verifyEqual(rowValue(out, 'jn'), 0.093969, 'AbsTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'jt'), 0.1 * cosd(20) / cosd(rowValue(out, 'alpha_wt')), ...
                'AbsTol', 1e-9);
            % a_w given at the reference centre distance of the default pair with x1 0.3: the
            % teeth are 2 m_n tan(alpha_n) 0.3 thicker than a_w takes, the pair cannot be
            % assembled
            a = (25 + 80) * 3 / (2 * cosd(15));
            out = computeWith(S, struct('x1', 0.3, 'x2', 0, 'aw_mm', a, 'Asn1_mm', -0.05, ...
                'Asn2_mm', -0.05));
            c = checkOf(out, 'shift_sum');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.value, 0.3, 'AbsTol', 1e-12);
            tc.verifyEqual(c.limit, 0, 'AbsTol', 1e-9);
            at = atand(tand(20) / cosd(15));
            bb = atand(tand(15) * cosd(at));
            tc.verifyEqual(rowValue(out, 'jn'), ...
                (0.1 - 2 * 3 * tand(20) * 0.3) * cosd(at) * cosd(bb) / cosd(15), 'AbsTol', 1e-9);
            tc.verifyLessThan(rowValue(out, 'jn'), 0);
            % no backlash: ISO 6336-1:2019, Clause 1 leaves the pair out
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                verifySays(tc, c.reason_en, {'backlash', 'ISO 6336-1:2019'}, id{1});
            end
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'gearpair_no_backlash')), ...
                'the shift sum warning is the remedy');
            w = onlyWarning(tc, out, 'gearpair_shift_sum', 'x1', 'warning');
            verifyAction(tc, w, 'decrease', 0, 'down');
            aw0 = rowValue(computeWith(S, struct('x1', 0.3, 'x2', 0)), 'aw');
            verifySays(tc, w.action_en, {'increase', 'centre distance', ...
                gbd.ui.fmt(aw0, 'en', 'Round', 'up')});
            tc.verifySubstring(w.msg_en, gbd.ui.fmt(0.3, 'en'));
            tc.verifyEqual(out.headline.state, 'finding');
            % internal pair: x2 - x1 below what a_w takes is the tight one; a larger centre
            % distance lowers the backlash (ISO 21771-2:2025, 13.3, Note 3)
            ring = struct('pair_type', 'internal', 'z1', 20, 'z2', 70, 'mn_mm', 3, 'beta_deg', 0, ...
                'Asn1_mm', -0.05, 'Asn2_mm', -0.05);
            out = computeWith(S, ring);
            j0 = rowValue(out, 'jn');
            tc.verifyEqual(j0, 0.1 * cosd(20), 'AbsTol', 1e-12);
            ring.Aa_mm = 0.02;
            tc.verifyLessThan(rowValue(computeWith(S, ring), 'jn'), j0);
            ring.Aa_mm = 0;
            ring.aw_mm = 75;
            ring.x2 = 0.3;
            tc.verifyEqual(checkOf(computeWith(S, ring), 'shift_sum').state, 'pass');
            tc.verifyGreaterThan(rowValue(computeWith(S, ring), 'jn'), j0);
            ring.x2 = 0;
            ring.x1 = 0.3;
            out = computeWith(S, ring);
            tc.verifyEqual(checkOf(out, 'shift_sum').state, 'finding');
            w = onlyWarning(tc, out, 'gearpair_shift_sum', 'x1', 'warning');
            verifyAction(tc, w, 'decrease', 0, 'down');
            base.jmin_mm = 0.2;
            out = computeWith(S, base);
            tc.verifyEqual(checkOf(out, 'backlash').state, 'finding');
            tc.verifyEqual(out.headline.state, 'finding');
            % nominal teeth at the centre distance of their shifts: zero backlash, outside
            % ISO 6336 too; the pinion's deviation below 0 gives it backlash
            out = computeWith(S, struct('Asn1_mm', 0, 'Asn2_mm', 0));
            tc.verifyEqual(rowValue(out, 'jn'), 0, 'AbsTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'S_H').state, 'not_evaluated');
            verifySays(tc, checkOf(out, 'S_H').reason_en, {'backlash', 'ISO 6336-1:2019'});
            w = onlyWarning(tc, out, 'gearpair_no_backlash', 'Asn1_mm', 'warning');
            verifyAction(tc, w, 'decrease', 0, 'down');
            % 0.2 mm closer: j_wt is linear in A_sn1 with the slope d_w1/(z1 m_n) at a_w + A_a,
            % d_w1 = d1 (a - 0.2)/a for the unshifted pair, z1 m_n = d1 cos(beta)
            out = computeWith(S, struct('Asn1_mm', -0.05, 'Asn2_mm', -0.05, 'Aa_mm', -0.2));
            jt = rowValue(out, 'jt');
            tc.verifyLessThan(jt, 0);
            tc.verifyEqual(checkOf(out, 'S_F1').state, 'not_evaluated');
            a = rowValue(out, 'a');
            w = onlyWarning(tc, out, 'gearpair_no_backlash', 'Asn1_mm', 'warning');
            verifyAction(tc, w, 'decrease', -0.05 + jt * cosd(15) * a / (a - 0.2), 'down');
            verifySays(tc, w.msg_en, {rowValue(out, 'jn'), 'mm'});
            % a limit without the thickness deviations: not evaluated, and why
            out = computeWith(S, struct('jmin_mm', 0.05));
            c = checkOf(out, 'backlash');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyNotEmpty(c.reason_tr);
            % one deviation alone: a note on the other field
            out = computeWith(S, struct('Asn1_mm', -0.05));
            onlyWarning(tc, out, 'gearpair_backlash_inputs', 'Asn2_mm', 'info');
            tc.verifyFalse(any(strcmp({out.rows.id}, 'jt')));
        end

        function testInvalidCentreDistanceDeviation(tc)
            % A_a acts only on the backlash. Without both thickness deviations an invalid
            % A_a is unused: an info note on its field with the range, the result as with
            % the default
            S = gbd.calc.gearpair.spec();
            d = S.inputs(strcmp({S.inputs.id}, 'Aa_mm'));
            base = computeWith(S, struct());
            for x = {5, NaN}
                out = computeWith(S, struct('Aa_mm', x{1}));
                gbd.calc.validateOut(out, S);
                w = onlyWarning(tc, out, 'gearpair_aa_unused', 'Aa_mm', 'info');
                tc.verifyNumElements(warningsOn(out, 'Aa_mm'), 1);
                tc.verifySubstring(w.msg_tr, d.label_tr);
                tc.verifySubstring(w.msg_en, d.label_en);
                for lang = {'tr', 'en'}
                    tc.verifySubstring(w.(['action_' lang{1}]), gbd.ui.fmt(d.lo, lang{1}));
                    tc.verifySubstring(w.(['action_' lang{1}]), gbd.ui.fmt(d.hi, lang{1}));
                end
                tc.verifyEqual(out.headline, base.headline);
                tc.verifyEqual({out.checks.state}, {base.checks.state});
            end
            % with both deviations the backlash needs it: the input warning, and whether
            % the mesh has backlash is not known, so the six strengths are not evaluated
            out = computeWith(S, struct('Asn1_mm', -0.05, 'Asn2_mm', -0.05, 'Aa_mm', 5));
            gbd.calc.validateOut(out, S);
            onlyWarning(tc, out, 'calc_input_high', 'Aa_mm', 'warning');
            tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'gearpair_aa_unused')));
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifySubstring(c.reason_tr, d.label_tr, id{1});
                tc.verifySubstring(c.reason_en, d.label_en, id{1});
            end
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            tc.verifyFalse(any(strcmp({out.rows.id}, 'jn')), 'no backlash row');
        end

        function testTightShiftSumWithBacklashFromTheDeviations(tc)
            % the default pair with x1 0.01 at a_w = a: the nominal teeth are 0.01 too
            % thick for a_w (the shift sum check stays a finding), but the deviations
            % -0.05/-0.05 leave j_bn about +0.073 mm (ISO 21771-2:2025, (215)-(226)), so
            % the pair has backlash and ISO 6336-1:2019, Clause 1 does not leave it out
            S = gbd.calc.gearpair.spec();
            a = (25 + 80) * 3 / (2 * cosd(15));
            out = computeWith(S, struct('x1', 0.01, 'aw_mm', a, 'Asn1_mm', -0.05, ...
                'Asn2_mm', -0.05));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'shift_sum').state, 'finding');
            at = atand(tand(20) / cosd(15));
            bb = atand(tand(15) * cosd(at));
            jn = (0.1 - 2 * 3 * tand(20) * 0.01) * cosd(at) * cosd(bb) / cosd(15);
            tc.verifyEqual(rowValue(out, 'jn'), jn, 'AbsTol', 1e-9);
            tc.verifyEqual(jn, 0.073, 'AbsTol', 1e-3);
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                tc.verifyEqual(checkOf(out, id{1}).state, 'pass', id{1});
            end
            % without the deviations the backlash is not known: the tight sum leaves the
            % pair out
            out = computeWith(S, struct('x1', 0.01, 'aw_mm', a));
            c = checkOf(out, 'S_H');
            tc.verifyEqual(c.state, 'not_evaluated');
            verifySays(tc, c.reason_en, {'backlash', 'ISO 6336-1:2019'});
        end

        function testThicknessDeviationsAreTheUpperOnes(tc)
            % the least backlash comes from the thickest teeth: the deviations the backlash
            % and its check take are the upper ones, in both languages
            S = gbd.calc.gearpair.spec();
            for id = {'Asn1_mm', 'Asn2_mm'}
                d = S.inputs(strcmp({S.inputs.id}, id{1}));
                verifySays(tc, {gbd.calc.helpText('calc.gearpair', d, 'tr'), gbd.calc.helpText('calc.gearpair', d, 'en')}, ...
                    {struct('tr', 'en kalın', 'en', 'thickest'), struct('tr', 'üst sapma', 'en', 'upper deviation')}, id{1});
            end
            c = checkOf(computeWith(S, struct('jmin_mm', 0.05)), 'backlash');
            tc.verifySubstring(c.reason_tr, 'üst sapma');
            tc.verifySubstring(c.reason_en, 'upper');
        end

        function testOwnPathEqualsTheDesignPathAtZeroShift(tc)
            % the study's three meshes: geometry and rate give the fields of the design's
            % gear_geometry and iso6336_lite, the static rating too
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            tc.verifyNumElements(sets, 3);
            for k = 1:numel(sets)
                v = sets(k).values;
                internal = strcmp(v.pair_type, 'internal');
                p = struct('z1', v.z1, 'z2', v.z2, 'mn', v.mn_mm, 'alpha_n', v.alphan_deg, ...
                    'beta', v.beta_deg, 'b', v.b_mm, 'x1', 0, 'x2', 0, 'internal', internal, ...
                    'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', [], 'da2', []);
                G = gbd.calc.gearpair.geometry(p);
                g = gear_geometry(v.z1, v.z2, v.mn_mm, v.beta_deg, v.b_mm, internal, v.alphan_deg);
                for f = reshape(fieldnames(g), 1, [])
                    tc.verifyEqual(double(G.(f{1})), double(g.(f{1})), 'AbsTol', 1e-12, ...
                        sprintf('set %d geometry %s', k, f{1}));
                end
                [f, fs] = factorsOf(v);
                pairs = {gbd.calc.gearpair.rate(G, v.T1_Nm, v.n1_rpm, f, 'design'), ...
                    iso6336_lite(g, v.T1_Nm, v.n1_rpm, f), 'r'
                    gbd.calc.gearpair.rate(G, v.Kst * v.T1_Nm, v.n1_rpm, fs, 'design'), ...
                    iso6336_lite(g, v.Kst * v.T1_Nm, v.n1_rpm, fs), 'rs'};
                for j = 1:2
                    own = pairs{j, 1};
                    ref = pairs{j, 2};
                    tc.verifyEqual(fieldnames(own), fieldnames(ref));
                    for f2 = reshape(fieldnames(ref), 1, [])
                        tc.verifyEqual(own.(f2{1}), ref.(f2{1}), 'RelTol', 1e-12, ...
                            sprintf('set %d %s %s', k, pairs{j, 3}, f2{1}));
                    end
                end
            end
        end

        function testStudyMeshesReproduceTheTrace(tc)
            res = designCase('M1');
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(res);
            tc.verifyNumElements(sets, 3);
            tags = {'', 'sp', 'pr'};
            map = {'eps_alpha', 'ε_α'; 'Z_H', 'Z_H'; 'Z_eps', 'Z_ε'; 'Z_beta', 'Z_β'; 'Z_B', 'Z_B';
                'Z_D', 'Z_D'; 'sigma_H', 'σ_H'; 'S_H', 'S_H'; 'K_Fbeta', 'K_Fβ'; 'Y_eps', 'Y_ε';
                'Y_beta', 'Y_β'; 'Y_FS1', 'Y_FS,1'; 'Y_FS2', 'Y_FS,2'; 'sigma_F1', 'σ_F,1';
                'sigma_F2', 'σ_F,2'; 'S_F1', 'S_F,1'; 'S_F2', 'S_F,2'; 'S_H_st', 'S_H,st';
                'S_F1_st', 'S_F,1,st'; 'S_F2_st', 'S_F,2,st'};
            % the planet-ring mesh (unshifted, the ring's tip d2 - 2 mn) has the
            % ring's tip below the planet's root form diameter, d_Nf1 < d_Ff1 (ISO
            % 21771-1:2024, (79), (81), (256)): a tip that meets the root fillet, where ISO
            % 6336-1:2019, Clause 1 does not apply. The design's rating does not look at it;
            % here it is a finding, the rating rows stay for information.
            states = {'pass', 'pass', 'finding'};
            for k = 1:3
                out = gbd.calc.gearpair.compute(withSet(S, sets(k)));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(out.headline.state, states{k}, sprintf('set %d', k));
                for j = 1:size(map, 1)
                    tc.verifyEqual(rowValue(out, map{j, 1}), ...
                        traceValue(res, sets(k).entry.z1, traceName(map{j, 2}, tags{k})), ...
                        'RelTol', 1e-9, sprintf('set %d %s', k, map{j, 1}));
                end
            end
            % by hand for 31/101 teeth of 2.25 mm, whatever teeth the design has
            pr = sets(3);
            [pr.values.z1, pr.values.z2, pr.values.mn_mm] = deal(31, 101, 2.25);
            out = gbd.calc.gearpair.compute(withSet(S, pr));
            tc.verifyLessThan(rowValue(out, 'dNf1'), rowValue(out, 'dFf1'));
            tc.verifyEqual(checkOf(out, 'root_form1').state, 'finding');
            tc.verifyEqual(checkOf(out, 'mesh_start1').state, 'pass');
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifySubstring(c.reason_en, 'ISO 6336-1:2019', id{1});
            end
            % the remedy of a ring: its own tip larger (a shorter ring tooth), at least the
            % active tip diameter that meets the planet's root form circle, ISO 21771-1:2024,
            % (82): 223.09 mm against the full addendum's 222.75 mm
            w = onlyWarning(tc, out, 'gearpair_interference', 'da2_mm', 'warning');
            T = rowValue(out, 'aw') * sind(rowValue(out, 'alpha_wt'));
            gFf1 = sqrt(rowValue(out, 'dFf1')^2 - rowValue(out, 'db1')^2) / 2;
            dNa2 = sqrt((2 * (T + gFf1))^2 + rowValue(out, 'db2')^2);
            tc.verifyEqual(dNa2, 223.09, 'AbsTol', 0.01);
            verifyAction(tc, w, 'increase', dNa2, 'up');
            tc.verifySubstring(w.action_en, 'ring tooth shorter');
            % the ring's tip at that limit: the planet's root form holds, no interference
            in = withSet(S, pr);
            in.da2_mm = gbd.ui.parseNum(gbd.ui.fmt(dNa2, 'en', 'Round', 'up'), 'en');
            fixed = gbd.calc.gearpair.compute(in);
            tc.verifyEqual(checkOf(fixed, 'root_form1').state, 'pass');
            tc.verifyFalse(any(strcmp({fixed.warnings.code}, 'gearpair_interference')));
            % the set has no a_w: a larger x2 also moves the working centre distance, and
            % clears the overlap only from about x2 0.40, with a_w about 79.6 mm instead
            % of 78.75 mm; the action says so, x2 rounded the safe way
            x2 = fzero(@(x) marginAt(S, pr, x), [0, 0.8]);
            tc.verifyEqual(x2, 0.40, 'AbsTol', 0.01);
            in = withSet(S, pr);
            in.x2 = gbd.ui.parseNum(gbd.ui.fmt(x2, 'en', 'Round', 'up'), 'en');
            shifted = gbd.calc.gearpair.compute(in);
            tc.verifyEqual(checkOf(shifted, 'root_form1').state, 'pass');
            aw = rowValue(shifted, 'aw');
            tc.verifyEqual(aw, 79.6, 'AbsTol', 0.05);
            for lang = {'tr', 'en'}
                action = w.(['action_' lang{1}]);
                tc.verifySubstring(action, gbd.ui.fmt(x2, lang{1}, 'Round', 'up'));
                tc.verifySubstring(action, gbd.ui.fmt(aw, lang{1}));
            end
            tc.verifyFalse(contains(w.action_en, 'same effect'));
            % with a_w given a larger x2 moves only the ring's tip, to the same limit
            in = withSet(S, pr);
            in.aw_mm = rowValue(out, 'aw');
            w = onlyWarning(tc, gbd.calc.gearpair.compute(in), 'gearpair_interference', ...
                'da2_mm', 'warning');
            verifyAction(tc, w, 'increase', dNa2, 'up');
            tc.verifySubstring(w.action_en, 'same effect');
            % the first stage also its overlap ratio, speed and forces
            out = gbd.calc.gearpair.compute(withSet(S, sets(1)));
            extra = {'eps_beta', 'ε_β'; 'v', 'v_1'; 'Ft', 'F_t1'; 'Fr', 'F_r1'; 'Fa', 'F_a1'};
            for j = 1:size(extra, 1)
                tc.verifyEqual(rowValue(out, extra{j, 1}), traceValue(res, 'stage1', extra{j, 2}), ...
                    'RelTol', 1e-9, extra{j, 1});
            end
            % each value names its trace entry; the set its part
            P = gbd.arch.parts(res);
            for k = 1:3
                tc.verifyEqual(sets(k).label_tr, P.meshes(k).label_tr);
                tc.verifyEqual(sets(k).label_en, P.meshes(k).label_en);
                tc.verifyEqual(fieldnames(sets(k).entry), fieldnames(sets(k).values));
                tc.verifyTrue(all(strcmp(struct2cell(sets(k).entry), P.meshes(k).entry)));
            end
            tc.verifyEqual(sets(3).values.pair_type, 'internal');
            tc.verifyEqual(sets(3).values.ZNTst2, res.R.in.ring_ZNT_static);
        end

        function testProfileShiftChangesTheStudySH(tc)
            % a first stage of 31/112 teeth shifted by x1 0.3, x2 -0.3: the shifts add up to 0,
            % so alpha_wt = alpha_t; Z_B = 1 (eps_beta >= 1) and sigma_H ~ eps_alpha^(-1/2)
            % (Z_eps = sqrt(1/eps_alpha)), so S_H scales with sqrt(eps_alpha)
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            in = withSet(S, sets(1));
            [in.z1, in.z2, in.mn_mm, in.b_mm] = deal(31, 112, 2, 52);
            base = gbd.calc.gearpair.compute(in);
            tc.verifyEqual(rowValue(base, 'eps_alpha'), 1.67406268627, 'RelTol', 1e-9);
            in.x1 = 0.3;
            in.x2 = -0.3;
            out = gbd.calc.gearpair.compute(in);
            tc.verifyEqual(rowValue(out, 'alpha_wt'), rowValue(out, 'alpha_t'), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'eps_alpha'), 1.62141244666, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'Z_B'), 1);
            tc.verifyEqual(rowValue(out, 'S_H'), rowValue(base, 'S_H') * sqrt(1.62141244666 / 1.67406268627), ...
                'RelTol', 1e-9);
        end

        function testDesignRootWithShiftIsNotEvaluated(tc)
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            in = withSet(S, sets(1));
            in.x1 = 0.3;
            in.x2 = -0.3;
            out = gbd.calc.gearpair.compute(in);
            gbd.calc.validateOut(out, S);
            for id = {'S_F1', 'S_F2', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifyNotEmpty(strtrim(c.reason_tr), id{1});
                tc.verifyNotEmpty(strtrim(c.reason_en), id{1});
                tc.verifyTrue(isnan(rowValue(out, id{1})), [id{1} ': no value shown']);
            end
            onlyWarning(tc, out, 'gearpair_root_design_shift', 'x1', 'warning');
            tc.verifyNotEqual(checkOf(out, 'S_H').state, 'not_evaluated');
            tc.verifyNotEqual(checkOf(out, 'S_H_st').state, 'not_evaluated');
            tc.verifyNotEqual(out.headline.state, 'pass');
            % the warning sits on the first shift that is not zero
            in.x1 = 0;
            out = gbd.calc.gearpair.compute(in);
            onlyWarning(tc, out, 'gearpair_root_design_shift', 'x2', 'warning');
        end

        function testInvalidGeometryNeverThrows(tc)
            % geometry the relations cannot give: a warning on its field, checks not
            % evaluated, real numbers only
            S = gbd.calc.gearpair.spec();
            cases = {
                struct('pair_type', 'internal', 'z1', 30, 'z2', 25), 'gearpair_internal_teeth', 'z2', 'error'
                struct('z1', 6, 'z2', 6, 'x1', -1, 'x2', -1), 'gearpair_xsum_infeasible', 'x1', 'error'
                struct('pair_type', 'internal', 'z1', 12, 'z2', 24, 'beta_deg', 0), 'gearpair_tip_base', 'x2', 'warning'
                struct('da1_mm', 75), 'gearpair_eps_low', 'da1_mm', 'warning'
                struct('z1', 6, 'z2', 6, 'beta_deg', 0), 'gearpair_interference', 'x1', 'warning'};
            for k = 1:size(cases, 1)
                out = computeWith(S, cases{k, 1});
                gbd.calc.validateOut(out, S);
                onlyWarning(tc, out, cases{k, 2:4});
                tc.verifyNotEqual(out.headline.state, 'pass', cases{k, 2});
                tc.verifyTrue(all(arrayfun(@(r) isreal(r.value), out.rows)), cases{k, 2});
            end
            % the ring's tip inside its base circle: a finding, its contact clipped there;
            % x2 up until d2 - 2 mn (haP - x2) reaches d_b2
            out = computeWith(S, cases{3, 1});
            tc.verifyEqual(checkOf(out, 'tip_base2').state, 'finding');
            w = onlyWarning(tc, out, 'gearpair_tip_base', 'x2', 'warning');
            verifyAction(tc, w, 'increase', 1 - (rowValue(out, 'd2') - rowValue(out, 'db2')) / 6, 'up');
            % the ring's tip given: the field that moves it
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 12, 'z2', 24, ...
                'beta_deg', 0, 'da2_mm', 66));
            w = onlyWarning(tc, out, 'gearpair_tip_base', 'da2_mm', 'warning');
            verifyAction(tc, w, 'increase', rowValue(out, 'db2'), 'up');
            % a contact ratio below 1: ISO 6336 does not apply; the given pinion tip up to
            % the one that gives eps_alpha 1, g_alpha = p_bt (ISO 21771-1:2024, (94), (113))
            out = computeWith(S, cases{4, 1});
            tc.verifyEqual(checkOf(out, 'eps_alpha').state, 'finding');
            tc.verifyEqual(checkOf(out, 'S_H').state, 'not_evaluated');
            w = onlyWarning(tc, out, 'gearpair_eps_low', 'da1_mm', 'warning');
            pbt = pi * rowValue(out, 'd1') / 25 * cosd(rowValue(out, 'alpha_t'));
            T = rowValue(out, 'aw') * sind(rowValue(out, 'alpha_wt'));
            e2 = sqrt(rowValue(out, 'da2')^2 - rowValue(out, 'db2')^2) / 2;
            da1 = 2 * sqrt((rowValue(out, 'db1') / 2)^2 + (pbt + T - e2)^2);
            verifyAction(tc, w, 'increase', da1, 'up');
            in = gbd.calc.defaults(S);
            in.da1_mm = gbd.ui.parseNum(gbd.ui.fmt(da1, 'en', 'Round', 'up'), 'en');
            tc.verifyGreaterThanOrEqual(rowValue(gbd.calc.gearpair.compute(in), 'eps_alpha'), 1);
        end

        function testPointedTip(tc)
            % z 12, x1 1, spur: the tip thickness s_at = d_a (pi/(2z) + 2 x tan(alpha_n)/z +
            % inv(alpha_t) - inv(alpha_at)) (ISO 21771-1:2024, (43)) is below 0, the tooth is
            % pointed; ISO 6336-1:2019, Clause 1 leaves pointed teeth out
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, 'x1', 1, 'x2', 0));
            psi = pi / 24 + 2 * tand(20) / 12 + involute(deg2rad(20));
            s = 48 * (psi - involute(acos(36 * cosd(20) / 48)));
            tc.verifyEqual(rowValue(out, 's_an1'), s, 'AbsTol', 1e-9);
            tc.verifyLessThan(s, 0);
            tc.verifyEqual(checkOf(out, 'pointed1').state, 'finding');
            tc.verifyEqual(checkOf(out, 'pointed2').state, 'pass');
            c = checkOf(out, 'S_H');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_en, 'pointed');
            % the tip diameter where the flanks meet: inv(alpha_a) = psi
            alpha = fzero(@(a) involute(a) - psi, [0.1, 1.5]);
            w = onlyWarning(tc, out, 'gearpair_pointed', 'x1', 'warning');
            verifyAction(tc, w, 'decrease', 36 * cosd(20) / cos(alpha), 'down');
            % the gear's tip meets the pinion's root fillet above the base tangent point
            % (g_f1 >= 0, dNf1 < dFf1): with a positive shift sum a larger x1 raises the
            % root form circle faster than the contact point, so the remedy is the gear's
            % tip, down to the limit of ISO 21771-1:2024, (82)
            tc.verifyGreaterThanOrEqual(rowValue(out, 'g_f1'), 0);
            tc.verifyEqual(checkOf(out, 'root_form1').state, 'finding');
            w = onlyWarning(tc, out, 'gearpair_interference', 'da2_mm', 'warning');
            T = rowValue(out, 'aw') * sind(rowValue(out, 'alpha_wt'));
            gFf1 = sqrt(rowValue(out, 'dFf1')^2 - rowValue(out, 'db1')^2) / 2;
            verifyAction(tc, w, 'decrease', sqrt((2 * (T - gFf1))^2 + rowValue(out, 'db2')^2), 'down');
            % helical default pair: s_an = s_at cos(beta_a), tan(beta_a) = d_a/d tan(beta)
            % ((16), (53))
            out = computeWith(S, struct());
            d = rowValue(out, 'd1');
            da = rowValue(out, 'da1');
            at = deg2rad(rowValue(out, 'alpha_t'));
            sat = da * (pi / 50 + involute(at) - involute(acos(d * cos(at) / da)));
            tc.verifyEqual(rowValue(out, 's_an1'), sat * cos(atan(da / d * tand(15))), 'AbsTol', 1e-9);
            tc.verifyEqual(checkOf(out, 'pointed1').state, 'pass');
        end

        function testSizeFactorAboveFiveMillimetres(tc)
            % ISO 6336-3, case-hardened steel, long life: Y_X = 1 up to mn = 5 mm, 1.05 -
            % 0.01 mn above, 0.8 from 25 mm on, on the rated bending safety; the static
            % check takes 1. S_F = 2 sigma_Flim Y_NT Y_M Y_X/sigma_F
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct());
            tc.verifyEqual(rowValue(out, 'Y_X'), 1);
            for method = {'iso_b', 'design'}
                for c = [8, 0.97; 30, 0.8]'
                    what = sprintf('%s mn %g', method{1}, c(1));
                    out = computeWith(S, struct('mn_mm', c(1), 'b_mm', 3 * 2.25 * c(1), ...
                        'root_method', method{1}));
                    gbd.calc.validateOut(out, S);
                    tc.verifyEqual(rowValue(out, 'Y_X'), c(2), 'AbsTol', 1e-12, what);
                    for k = 1:2
                        n = sprintf('%d', k);
                        tc.verifyEqual(rowValue(out, ['S_F' n]) * rowValue(out, ['sigma_F' n]), ...
                            2 * 500 * 0.85 * c(2), 'RelTol', 1e-12, [what ' S_F' n]);
                        % the static check: Y_X = 1, the stress Kst times the rated one
                        tc.verifyEqual(rowValue(out, ['S_F' n '_st']), ...
                            rowValue(out, ['S_F' n]) * 2.5 / (0.85 * c(2) * 1.375), 'RelTol', 1e-12, ...
                            [what ' S_F' n '_st']);
                    end
                end
            end
            % the row's source is a citation, free of words (the method names the steel)
            src = @(o, id) o.rows(strcmp({o.rows.id}, id)).source;
            tc.verifyEqual(src(out, 'Y_X'), 'ISO 6336-3:2019, YX');
            % legacy iso6336_lite has no Y_X: at 8 mm its S_F is 1/0.97 times the page's. The
            % design multiplies it by Y_X as the page does (gbd.arch.stage.lifeRating), and the
            % static ones agree without it. The scope says so
            in = gbd.calc.defaults(S);
            [in.mn_mm, in.b_mm, in.root_method] = deal(8, 3 * 2.25 * 8, 'design');
            out = gbd.calc.gearpair.compute(in);
            [f, fs] = factorsOf(in);
            g = gear_geometry(in.z1, in.z2, in.mn_mm, in.beta_deg, in.b_mm, false, in.alphan_deg);
            r = iso6336_lite(g, in.T1_Nm, in.n1_rpm, f);
            rs = iso6336_lite(g, in.Kst * in.T1_Nm, in.n1_rpm, fs);
            for n = {'1', '2'}
                tc.verifyEqual(r.(['S_F' n{1}]) / rowValue(out, ['S_F' n{1}]), 1 / 0.97, 'RelTol', 1e-12, n{1});
                tc.verifyEqual(rowValue(out, ['S_F' n{1} '_st']), rs.(['S_F' n{1}]), 'RelTol', 1e-12, n{1});
            end
            one = struct('Z', [1 1], 'Y', [1 1], 'Zfull', 1, 'Yfull', 1);
            d = gbd.arch.stage.lifeRating(r, one, [1 2], in.mn_mm);
            tc.verifyEqual([d.S_F1, d.S_F2], [rowValue(out, 'S_F1'), rowValue(out, 'S_F2')], 'RelTol', 1e-12);
            tc.verifyEqual([d.S_H1, d.S_H2], [r.S_H1, r.S_H2]);
            panels = S.panels;
            tc.verifyNumElements(panels.scope_en(contains(panels.scope_en, 'design calculation both') ...
                & contains(panels.scope_en, '8 mm') & contains(panels.scope_en, '0.97')), 1);
            tc.verifyNumElements(panels.scope_tr(contains(panels.scope_tr, 'tasarım hesabı da') ...
                & contains(panels.scope_tr, '8 mm') & contains(panels.scope_tr, '0,97')), 1);
            C = S.coverage;
            tc.verifyFalse(contains(C(3).reason_en, 'YX 1'));
            verifySays(tc, C(3).reason_en, {'ISO 6336-3', 'steel', 'two'});
            verifySays(tc, C(3).reason_tr, {'ISO 6336-3', 'tasarım', 'çeliği'});
            verifySays(tc, {gbd.ui.str('gearpair_scope_9', 'tr'), gbd.ui.str('gearpair_scope_9', 'en')}, ...
                {5, 'mm', 'YX', 'ISO 6336-3', struct('tr', 'dibi', 'en', 'root'), struct('tr', 'zayıf', 'en', 'weaker')});
            % the planetary stage: the same factor on its rated bending safeties
            P = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(P);
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(out, 'Y_X'), 1);
            in.m_mm = 8;
            in.b_mm = 120;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, P);
            tc.verifyEqual(rowValue(out, 'Y_X'), 0.97, 'AbsTol', 1e-12);
            tc.verifyEqual(src(out, 'Y_X'), 'ISO 6336-3:2019, YX');
            % its how-to does not name them among what differs from the trace: the design has the factor too
            line = P.panels.howto_en(contains(P.panels.howto_en, 'stage taken with'));
            tc.verifyNumElements(line, 1);
            tc.verifyFalse(contains(line{1}, 'YX'));
            % the sun, gear 1 of the sun-planet mesh: sigma_Flim 500, Y_NT of the mission of
            % the page, Y_M 1
            tc.verifyEqual(rowValue(out, 'S_F1_sp') * rowValue(out, 'sigma_F1_sp'), ...
                2 * 500 * rowValue(out, 'Y_NT_s') * 0.97, 'RelTol', 1e-12);
        end

        function testFormulasHoldOneBendingSafety(tc)
            % the formula panel has one S_F relation, the one the code applies: with Y_X
            % and its floor 0.8 (gbd.calc.shared.sizeFactor)
            S = gbd.calc.gearpair.spec();
            yx = struct('tr', 'Y_X = \max(1{,}05 - 0{,}01\,m_n,\ 0{,}8)', ...
                'en', 'Y_X = \max(1.05 - 0.01\,m_n,\ 0.8)');
            for lang = {'tr', 'en'}
                F = S.panels.(['formulas_' lang{1}]);
                sf = F(contains(F, 'S_F ='));
                tc.verifyNumElements(sf, 1, lang{1});
                tc.verifySubstring(sf{1}, '\frac{2\,\sigma_{Flim} Y_{NT} Y_M Y_X}{\sigma_F}', lang{1});
                tc.verifySubstring(sf{1}, yx.(lang{1}), lang{1});
            end
        end

        function testLeastTipThickness(tc)
            % case-carburized teeth keep at least 0.4 mn at the tip (common design
            % practice); a thinner tip that is not pointed is a finding, the strength is
            % still rated. z 20, x1 0.8, m 3, spur: s_at = d_a (psi + inv(alpha_t) -
            % inv(alpha_at)) (ISO 21771-1:2024, (43)), about 0.91 mm against 1.2 mm
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('z1', 20, 'z2', 60, 'mn_mm', 3, 'beta_deg', 0, 'x1', 0.8, 'x2', 0));
            gbd.calc.validateOut(out, S);
            c0 = pi / 40 + 2 * 0.8 * tand(20) / 20 + involute(deg2rad(20));
            db = 60 * cosd(20);
            s = @(d) d * (c0 - involute(acos(db / d)));
            tc.verifyEqual(rowValue(out, 's_an1'), s(70.8), 'AbsTol', 1e-9);
            c = checkOf(out, 'tip_thick1');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.limit, 1.2, 'AbsTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'pointed1').state, 'pass');
            tc.verifyEqual(checkOf(out, 'tip_thick2').state, 'pass');
            tc.verifyNotEqual(checkOf(out, 'S_H').state, 'not_evaluated');
            % the tip diameter that keeps 1.2 mm, rounded down, or a smaller shift
            w = onlyWarning(tc, out, 'gearpair_tip_thin', 'x1', 'warning');
            verifyAction(tc, w, 'decrease', fzero(@(d) s(d) - 1.2, [db, 70.8]), 'down');
            tc.verifySubstring(w.msg_en, 'case-carburized');
            % the pinion's tip given: that field, down to the same diameter
            out = computeWith(S, struct('z1', 20, 'z2', 60, 'mn_mm', 3, 'beta_deg', 0, 'x1', 0.8, ...
                'x2', 0, 'da1_mm', 70.8));
            w = onlyWarning(tc, out, 'gearpair_tip_thin', 'da1_mm', 'warning');
            verifyAction(tc, w, 'decrease', fzero(@(d) s(d) - 1.2, [db, 70.8]), 'down');
            % a pointed tooth keeps the pointed warning only; the default pair passes
            out = computeWith(S, struct('z1', 12, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, 'x1', 1, 'x2', 0));
            tc.verifyEqual(checkOf(out, 'tip_thick1').state, 'finding');
            tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'gearpair_tip_thin')));
            out = computeWith(S, struct());
            tc.verifyEqual({checkOf(out, 'tip_thick1').state, checkOf(out, 'tip_thick2').state}, ...
                {'pass', 'pass'});
        end

        function testTrochoidInterferenceOfAnInternalPair(tc)
            % KHK Gear Technical Reference, internal gears: the pinion's tip leaving mesh
            % keeps clear of the ring's tip when theta1 z1/z2 + inv(alpha_w) - inv(alpha_a2)
            % - theta2 >= 0. An unshifted spur pair 30/34, m 3: r_a1 = r_a2 = 48 mm, a = 6 mm
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 30, 'z2', 34, 'mn_mm', 3, ...
                'beta_deg', 0, 'x1', 0, 'x2', 0));
            gbd.calc.validateOut(out, S);
            a = 20;
            aw = 6;
            ra = 48;
            rb1 = 45 * cosd(a);
            rb2 = 51 * cosd(a);
            theta1 = acos((ra^2 - ra^2 - aw^2) / (2 * aw * ra)) + involute(acos(rb1 / ra)) - involute(deg2rad(a));
            theta2 = acos((aw^2 + ra^2 - ra^2) / (2 * aw * ra));
            c = rad2deg(theta1 * 30 / 34 + involute(deg2rad(a)) - involute(acos(rb2 / ra)) - theta2);
            tc.verifyLessThan(c, 0);
            k = checkOf(out, 'trochoid2');
            tc.verifyEqual(k.state, 'finding');
            tc.verifyEqual(k.value, c, 'AbsTol', 1e-9);
            % an interference: the strength is not rated (the advice: the next test)
            s = checkOf(out, 'S_H');
            tc.verifyEqual(s.state, 'not_evaluated');
            tc.verifySubstring(s.reason_en, 'interference');
            % KHK's own internal pair 16/24, x2 0.516 and a pair of a large tooth difference
            % keep clear
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 16, 'z2', 24, 'mn_mm', 3, ...
                'beta_deg', 0, 'x1', 0, 'x2', 0.516));
            tc.verifyEqual(checkOf(out, 'trochoid2').state, 'pass');
            out = computeWith(S, struct('pair_type', 'internal', 'z1', 20, 'z2', 70, 'mn_mm', 3, ...
                'beta_deg', 0, 'x2', 0.3));
            tc.verifyEqual(checkOf(out, 'trochoid2').state, 'pass');
            % an external pair has no such check
            tc.verifyFalse(any(strcmp({computeWith(S, struct()).checks.id}, 'trochoid2')));
        end

        function testInternalPairInterference(tc)
            % the three interferences of KHK's page (Gear Technical Reference, 4.2 (2)):
            % 20/24 unshifted has its ring tip, 66 mm, inside the base circle, 67.66 mm (it
            % needs z2 > 34); 37/119 passes all three
            S = gbd.calc.gearpair.spec();
            pair = struct('pair_type', 'internal', 'z1', 20, 'z2', 24, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0, 'x2', 0);
            out = computeWith(S, pair);
            tc.verifyEqual(checkOf(out, 'tip_base2').state, 'finding');
            [pair.z1, pair.z2] = deal(37, 119);
            out = computeWith(S, pair);
            tc.verifyEqual({checkOf(out, 'tip_base2').state, checkOf(out, 'mesh_start1').state, ...
                checkOf(out, 'trochoid2').state}, {'pass', 'pass', 'pass'});
            % KHK 2025 catalogue, p. 208, allowable pinions of a standard ring: the least by
            % the involute, the most by the trochoid interference. The start of contact on
            % the pinion, g_f1 >= 0, is KHK's (4.4), z1/z2 >= 1 - tan(alpha_a2)/tan(alpha_w)
            table = [60 21 51; 80 20 72; 100 19 92; 120 19 112; 160 19 152; 200 18 192];
            for t = table.'
                what = sprintf('ring %d', t(1));
                pair.z2 = t(1);
                for d = [0 1]
                    want = {'pass', 'finding'};
                    pair.z1 = t(2) - d;
                    out = computeWith(S, pair);
                    tc.verifyEqual(checkOf(out, 'mesh_start1').state, want{1 + d}, what);
                    aa2 = acos(t(1) * cosd(20) / (t(1) - 2));
                    tc.verifyEqual(pair.z1 / pair.z2 >= 1 - tan(aa2) / tand(20), d == 0, what);
                    pair.z1 = t(3) + d;
                    tc.verifyEqual(checkOf(computeWith(S, pair), 'trochoid2').state, want{1 + d}, what);
                end
            end
        end

        function testRadialAssembly(tc)
            % KHK (4.11), (4.12): a row for information, never a check. The catalogue's most
            % teeth for a radial assembly, p. 208, and the pinion cutters of KHK's Table 4.8
            % (1), whose addendum is 1.25 modules (the cutter's: it cuts the ring's root)
            S = gbd.calc.gearpair.spec();
            pair = struct('pair_type', 'internal', 'z1', 43, 'z2', 60, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0, 'x2', 0);
            for t = [60 43; 80 64; 100 84; 120 104; 160 144; 200 184].'
                [pair.z1, pair.z2] = deal(t(2), t(1));
                tc.verifyGreaterThanOrEqual(rowValue(computeWith(S, pair), 'radial'), 0, mat2str(t));
                pair.z1 = t(2) + 1;
                out = computeWith(S, pair);
                gbd.calc.validateOut(out, S);
                tc.verifyLessThan(rowValue(out, 'radial'), 0, mat2str(t));
                tc.verifyFalse(any(contains({out.checks.id}, 'radial')));
                tc.verifyEmpty(out.checks(strcmp({out.checks.id}, 'trochoid2') & strcmp({out.checks.state}, 'finding')));
                r = out.rows(strcmp({out.rows.id}, 'radial'));
                tc.verifySubstring(r.method_en, 'only along the axis');
            end
            for t = [18 36; 20 38; 25 43; 30 48; 40 58; 60 78; 100 118].'
                [pair.z1, pair.z2, pair.da1_mm] = deal(t(1), t(2), 3 * (t(1) + 2.5));
                tc.verifyGreaterThanOrEqual(rowValue(computeWith(S, pair), 'radial'), 0, mat2str(t));
                pair.z2 = t(2) - 1;
                tc.verifyLessThan(rowValue(computeWith(S, pair), 'radial'), 0, mat2str(t));
            end
            % a pinion tip not smaller than the ring's cannot pass at all; an external pair
            % has no such row
            pair = rmfield(pair, 'da1_mm');
            [pair.z1, pair.z2] = deal(56, 60);
            out = computeWith(S, pair);
            gbd.calc.validateOut(out, S);
            r = out.rows(strcmp({out.rows.id}, 'radial'));
            tc.verifyTrue(isnan(r.value));
            tc.verifySubstring(r.method_en, 'only along the axis');
            tc.verifyFalse(any(strcmp({computeWith(S, struct()).rows.id}, 'radial')));
        end

        function testTrochoidAdviceKeepsTheContactRatio(tc)
            % A larger tip of the ring clears the trochoid but shortens the path of contact.
            % In the 30/34 pair (m 3, spur, unshifted) the tip that clears the tips leaves
            % eps_alpha below 1, and the contact ratio's own warning sends the tip back down
            % into the clash: the trochoid warning asks for more teeth on the ring instead,
            % naming that tip and its contact ratio. At 35 teeth the tip that clears the
            % tips keeps eps_alpha above 1: that warning is on the tip, and entered as shown
            % both checks pass
            S = gbd.calc.gearpair.spec();
            pair = struct('pair_type', 'internal', 'z1', 30, 'z2', 34, 'mn_mm', 3, 'beta_deg', 0, ...
                'x1', 0, 'x2', 0);
            out = computeWith(S, pair);
            tc.assertEqual(checkOf(out, 'trochoid2').state, 'finding');
            w = onlyWarning(tc, out, 'gearpair_trochoid', 'z2', 'warning');
            verifySays(tc, {w.action_tr, w.action_en}, {struct('tr', 'artır', 'en', 'increase')});
            t = regexp(w.action_en, '([\d.,]+) mm', 'tokens', 'once');
            tc.assertNotEmpty(t);
            tip = pair;
            tip.da2_mm = gbd.ui.parseNum(t{1}, 'en');
            tc.verifySubstring(w.action_tr, gbd.ui.fmt(tip.da2_mm, 'tr'));
            at = computeWith(S, tip);
            c = checkOf(at, 'trochoid2');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyLessThan(c.value, 0.01);         % the tip that just clears, rounded up
            e = checkOf(at, 'eps_alpha');
            tc.verifyEqual(e.state, 'finding');
            for L = {'tr', 'en'}
                tc.verifySubstring(w.(['action_' L{1}]), gbd.ui.fmt(e.value, L{1}, 'Round', 'down'));
            end
            % there the contact ratio's warning sends the tip back down, into the clash
            back = onlyWarning(tc, at, 'gearpair_eps_low', 'da2_mm', 'warning');
            t = regexp(back.action_en, 'at most ([\d.,]+) mm', 'tokens', 'once');
            tc.assertNotEmpty(t);
            tip.da2_mm = gbd.ui.parseNum(t{1}, 'en');
            tc.verifyEqual(checkOf(computeWith(S, tip), 'trochoid2').state, 'finding');
            % one ring tooth more: the advice is the tip, and at it both pass
            pair.z2 = 35;
            out = computeWith(S, pair);
            tc.assertEqual(checkOf(out, 'trochoid2').state, 'finding');
            w = onlyWarning(tc, out, 'gearpair_trochoid', 'da2_mm', 'warning');
            t = regexp(w.action_en, 'at least ([\d.,]+) mm', 'tokens', 'once');
            tc.assertNotEmpty(t);
            pair.da2_mm = gbd.ui.parseNum(t{1}, 'en');
            out = computeWith(S, pair);
            tc.verifyEqual({checkOf(out, 'trochoid2').state, checkOf(out, 'eps_alpha').state}, ...
                {'pass', 'pass'});
            tc.verifyEmpty(out.warnings(ismember({out.warnings.code}, {'gearpair_trochoid', 'gearpair_eps_low'})));
            % 16/19 at alpha_n 25° and beta 25°, m 3.5: the tip that clears the tips leaves
            % eps_alpha about 0.999998. The text rounds it down: rounded to the nearest it
            % would say "down to 1, below 1"
            pair = struct('pair_type', 'internal', 'z1', 16, 'z2', 19, 'mn_mm', 3.5, 'alphan_deg', 25, ...
                'beta_deg', 25, 'x1', 0, 'x2', 0);
            w = onlyWarning(tc, computeWith(S, pair), 'gearpair_trochoid', 'z2', 'warning');
            t = regexp(w.action_en, '([\d.,]+) mm', 'tokens', 'once');
            tc.assertNotEmpty(t);
            pair.da2_mm = gbd.ui.parseNum(t{1}, 'en');
            e = checkOf(computeWith(S, pair), 'eps_alpha').value;
            tc.verifyLessThan(e, 1);
            tc.verifyEqual(gbd.ui.fmt(e, 'en'), '1');
            verifySays(tc, w.action_en, {0.99999, 1, 'contact', 'ratio'});
            verifySays(tc, w.action_tr, {0.99999, 'kavrama oranı'});
        end

        function testShortTimeTorqueWithLimitsOfItsOwn(tc)
            % the short-time torque that gives S_H,st = 1.1 (S_H ~ 1/sqrt(T)): too much for the
            % 1.2 of the lasting load, enough for a limit of 1 of its own
            S = gbd.calc.gearpair.spec();
            in = gbd.calc.defaults(S);
            was = rowValue(computeWith(S, struct()), 'S_H_st');
            K = in.Kst * (was / 1.1)^2;
            of = @(out, id) out.checks(strcmp({out.checks.id}, id));
            a = computeWith(S, struct('Kst', K));
            tc.assertEqual(rowValue(a, 'S_H_st'), 1.1, 'RelTol', 1e-9);
            tc.verifyEqual({of(a, 'S_H_st').limit, of(a, 'S_H_st').state}, {in.SHmin, 'finding'});
            tc.verifyEmpty(strfind(of(a, 'S_H_st').reason_en, 'limit of its own'));
            b = computeWith(S, struct('Kst', K, 'SHminst', 1, 'SFminst', 1));
            gbd.calc.validateOut(b, S);
            for id = {'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = of(b, id{1});
                tc.verifyEqual(c.limit, 1, id{1});
                tc.verifySubstring(c.reason_en, 'limit of its own');
                tc.verifySubstring(c.reason_tr, 'kendi sınırı');
            end
            tc.verifyEqual(of(b, 'S_H_st').state, 'pass');
            for id = {'S_H', 'S_F1', 'S_F2'}       % the lasting load keeps its limits
                tc.verifyEqual(of(b, id{1}), of(a, id{1}));
            end
            % the warning and its advice take the limit that is missed
            c = computeWith(S, struct('Kst', K, 'SHminst', 1.15, 'SFminst', 0.5));
            w = onlyWarning(tc, c, 'gearpair_strength_H', 'b_mm', 'warning');
            verifyAction(tc, w, 'increase', in.b_mm * (1.15 / 1.1)^2, 'up');
        end

        function testZeroTorqueIsNotEvaluated(tc)
            % no load: every safety is unbounded, kept as Inf (shown as ∞ with its
            % reason), so none passes and each says the load is zero
            S = gbd.calc.gearpair.spec();
            out = computeWith(S, struct('T1_Nm', 0));
            gbd.calc.validateOut(out, S);
            tc.verifyTrue(out.zero_load);
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifyEqual(c.value, Inf, id{1});
                tc.verifyEqual({c.reason_tr, c.reason_en}, gbd.ui.notEvaluated(Inf, 'zero_load'), id{1});
            end
            tc.verifyNotEqual(out.headline.state, 'pass');
            for id = {'S_H1', 'S_H2', 'S_H', 'S_F1', 'S_F2'}
                tc.verifyEqual(rowValue(out, id{1}), Inf, id{1});
            end
            onlyWarning(tc, out, 'gearpair_no_load', 'T1_Nm', 'info');
        end
    end
end

function m = marginAt(S, set, x2)
% d_Nf1 - d_Ff1 of the design input set with the ring's shift x2.
in = withSet(S, set);
in.x2 = x2;
out = gbd.calc.gearpair.compute(in);
m = rowValue(out, 'dNf1') - rowValue(out, 'dFf1');
end

function out = computeWith(S, changes)
% The output of compute for the defaults of S with the fields of changes over them.
in = gbd.calc.defaults(S);
for f = reshape(fieldnames(changes), 1, [])
    in.(f{1}) = changes.(f{1});
end
out = gbd.calc.gearpair.compute(in);
end

function p = pairOf(z1, z2, mn, beta, x1, x2, internal)
% The geometry inputs of a pair of ISO 53 profile A, alpha_n 20 deg, b 10 mm, without a
% given centre distance or tip diameters.
p = struct('z1', z1, 'z2', z2, 'mn', mn, 'alpha_n', 20, 'beta', beta, 'b', 10, 'x1', x1, ...
    'x2', x2, 'internal', internal, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', [], 'da1', [], ...
    'da2', []);
end

function v = involute(alpha)
v = tan(alpha) - alpha;
end

function [f, fs] = factorsOf(v)
% The factor structs of iso6336_lite for the values v of an input set, nominal and static.
f = struct('KA', v.KA, 'Kv', v.Kv, 'KHb', v.KHb, 'KHa', v.KHa, 'Kgam', v.Kgam, ...
    'ZNT', v.ZNT1, 'YNT', v.YNT1, 'ZNT2', v.ZNT2, 'YNT2', v.YNT2, 'fZCa', v.fZCa, ...
    'ZLvR', v.ZLvR, 'ZE', v.ZE, 'sHlim1', v.sHlim1_MPa, 'sFlim1', v.sFlim1_MPa, ...
    'sHlim2', v.sHlim2_MPa, 'sFlim2', v.sFlim2_MPa, 'YM1', v.YM1, 'YM2', v.YM2);
fs = f;
fs.ZNT = v.ZNTst1;
fs.YNT = v.YNTst1;
fs.ZNT2 = v.ZNTst2;
fs.YNT2 = v.YNTst2;
end

function w = onlyWarning(tc, out, code, field, severity)
% The one warning of code: on field, of severity.
w = out.warnings(strcmp({out.warnings.code}, code));
tc.verifyNumElements(w, 1, code);
if isempty(w)
    return
end
w = w(1);
tc.verifyEqual(w.field, field, code);
tc.verifyEqual(w.severity, severity, code);
end

function verifyAction(tc, w, direction, limit, rounding)
% The action of w says its direction in both languages and its limit as gbd.ui.fmt writes
% it, rounded the safe way.
words = struct('increase', 'artır', 'decrease', 'azalt');
verifySays(tc, {w.action_tr, w.action_en}, {struct('tr', words.(direction), 'en', direction)}, w.code);
tc.verifySubstring(w.action_tr, gbd.ui.fmt(limit, 'tr', 'Round', rounding), w.code);
tc.verifySubstring(w.action_en, gbd.ui.fmt(limit, 'en', 'Round', rounding), w.code);
end
