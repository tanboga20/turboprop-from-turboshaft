classdef GearPairCalcTest < matlab.unittest.TestCase
%GEARPAIRCALCTEST The gear pair calculator (gbd.calc.gearpair): its page and output
%   contract, the geometry with profile shift against the worked tables of the KHK Gear
%   Technical Reference and ISO/TR 6336-30:2022, undercut, interference and backlash,
%   its own path against the design's path at zero profile shift, the study's three
%   meshes against the trace and the design's root method with a shifted pair.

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
            tc.verifySubstring(out.summary_tr, gbd.ui.fmt(out.headline.value, 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmt(out.headline.value, 'en'));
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
                'unsupported', 'supported', 'unsupported', 'unsupported'});
            items = {'profil kaydırma', 'temas gerilmesi', 'Diş dibi', 'alttan kesilme', ...
                'ikincil girişim', 'Diş boşluğu', 'uç kısaltması', 'mikro çukurlaşma'};
            for k = 1:numel(items)
                tc.verifySubstring(C(k).item_tr, items{k});
            end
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
            % factor 1, Z_E from E 206000 N/mm2 and nu 0.3 (ISO 6336-2:2019, (24)).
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
            onlyWarning(tc, out, 'gearpair_interference', 'x1', 'warning');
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
        end

        function testBacklash(tc)
            S = gbd.calc.gearpair.spec();
            base = struct('z1', 20, 'z2', 40, 'mn_mm', 3, 'beta_deg', 0, 'Asn1_mm', -0.05, ...
                'Asn2_mm', -0.05);
            out = computeWith(S, base);
            tc.verifyEqual(rowValue(out, 'jt'), 0.1, 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'jn'), 0.1 * cosd(20), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'jn'), 0.0939693, 'AbsTol', 1e-7);
            tc.verifyFalse(any(strcmp({out.checks.id}, 'backlash')), 'no limit, no check');
            base.Aa_mm = 0.02;
            out = computeWith(S, base);
            tc.verifyEqual(rowValue(out, 'jt'), 0.1145588, 'AbsTol', 1e-7);
            tc.verifyEqual(rowValue(out, 'jn'), 0.1076501, 'AbsTol', 1e-7);
            base.jmin_mm = 0.2;
            out = computeWith(S, base);
            tc.verifyEqual(checkOf(out, 'backlash').state, 'finding');
            tc.verifyEqual(out.headline.state, 'finding');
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
            % the planet-ring mesh (31/101, unshifted, the ring's tip d2 - 2 mn) has the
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
            out = gbd.calc.gearpair.compute(withSet(S, sets(3)));
            tc.verifyLessThan(rowValue(out, 'dNf1'), rowValue(out, 'dFf1'));
            tc.verifyEqual(checkOf(out, 'root_form1').state, 'finding');
            tc.verifyEqual(checkOf(out, 'mesh_start1').state, 'pass');
            for id = {'S_H', 'S_F1', 'S_F2', 'S_H_st', 'S_F1_st', 'S_F2_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifySubstring(c.reason_en, 'ISO 6336-1:2019', id{1});
            end
            % the remedy of a ring: its own tip larger, not smaller
            w = onlyWarning(tc, out, 'gearpair_interference', 'x1', 'warning');
            tc.verifySubstring(w.action_en, 'increase the tip diameter of the ring');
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
            % the study's first stage shifted by x1 0.3, x2 -0.3: the shifts add up to 0,
            % so alpha_wt = alpha_t; Z_B = 1 (eps_beta >= 1) and sigma_H ~ eps_alpha^(-1/2)
            % (Z_eps = sqrt(1/eps_alpha)), so S_H scales with sqrt(eps_alpha)
            S = gbd.calc.gearpair.spec();
            sets = gbd.calc.gearpair.designSets(designCase('M1'));
            base = gbd.calc.gearpair.compute(withSet(S, sets(1)));
            tc.verifyEqual(rowValue(base, 'eps_alpha'), 1.67406268627, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(base, 'S_H'), 1.23686004402, 'RelTol', 1e-9);
            in = withSet(S, sets(1));
            in.x1 = 0.3;
            in.x2 = -0.3;
            out = gbd.calc.gearpair.compute(in);
            tc.verifyEqual(rowValue(out, 'alpha_wt'), rowValue(out, 'alpha_t'), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'eps_alpha'), 1.62141244666, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'Z_B'), 1);
            tc.verifyEqual(rowValue(out, 'S_H'), 1.23686004402 * sqrt(1.62141244666 / 1.67406268627), ...
                'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'S_H'), 1.21725468071, 'RelTol', 1e-9);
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
                struct('da1_mm', 75), 'gearpair_eps_low', 'x1', 'warning'
                struct('z1', 6, 'z2', 6, 'beta_deg', 0), 'gearpair_interference', 'x1', 'warning'};
            for k = 1:size(cases, 1)
                out = computeWith(S, cases{k, 1});
                gbd.calc.validateOut(out, S);
                onlyWarning(tc, out, cases{k, 2:4});
                tc.verifyNotEqual(out.headline.state, 'pass', cases{k, 2});
                tc.verifyTrue(all(arrayfun(@(r) isreal(r.value), out.rows)), cases{k, 2});
            end
            % the ring's tip inside its base circle: a finding, its contact clipped there
            out = computeWith(S, cases{3, 1});
            tc.verifyEqual(checkOf(out, 'tip_base2').state, 'finding');
            % a contact ratio below 1: ISO 6336 does not apply
            out = computeWith(S, cases{4, 1});
            tc.verifyEqual(checkOf(out, 'eps_alpha').state, 'finding');
            tc.verifyEqual(checkOf(out, 'S_H').state, 'not_evaluated');
        end
    end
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
words = struct('increase', 'artırın', 'decrease', 'azaltın');
tc.verifySubstring(w.action_tr, words.(direction), w.code);
tc.verifySubstring(w.action_en, direction, w.code);
tc.verifySubstring(w.action_tr, gbd.ui.fmt(limit, 'tr', 'Round', rounding), w.code);
tc.verifySubstring(w.action_en, gbd.ui.fmt(limit, 'en', 'Round', rounding), w.code);
end
