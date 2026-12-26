classdef EfficiencyCalcTest < matlab.unittest.TestCase
    %EFFICIENCYCALCTEST The loss model (gbd.calc.efficiency): mesh, bearing and windage
    %   losses against the values of a separate Python calculation, the mean diameter of a bearing
    %   known by its bore, the losses of a design of every architecture with their counts
    %   and speeds, at a share of the torque and of the speed, inputs outside the range of the model, the page and the column of the
    %   comparison of the architectures.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.efficiency.spec();
            rows = S.inputs(strcmp({S.inputs.id}, 'eff_brg')).default;
            rows.dm_mm(2) = 0;
            bad = struct('field', {'P_kW', 'Toil_C', 'Ra_um', 'XL', 'eff_brg'}, ...
                'value', {[], NaN, 0, -1, rows});
            verifyCalcBasics(tc, S, @gbd.calc.efficiency.compute, bad);
        end

        function testExternalMeshLoss(tc)
            g = gear_geometry(31, 110, 2, 15, 52, false, 20);
            r = gbd.calc.efficiency.meshLoss(g, 388.5, 22000, earlierOil(115).eta, 0.3, 1);
            % 73.94 m/s on the pitch line: the friction is that of 50 m/s, 1.4788^0.2 times
            % the 0.0292743 of the formula
            verifyValues(tc, r, struct('eps1', 0.792109, 'eps2', 0.881154, 'H_V', 0.0978448, ...
                'F_bt', 12936.1, 'v_sum', 52.1424, 'v_t', 73.9383, 'line', 248.771, 'rho_red', 9.10172, ...
                'mu_mz', 0.0316568, 'P_mesh', 895040, 'P_loss', 2772.34));
            tc.verifyEqual(gbd.calc.efficiency.meshLoss(g, 388.5, 22000, earlierOil(115).eta, 0.3, 0.8).P_loss, ...
                0.8 * r.P_loss, 'RelTol', 1e-12);
        end

        function testRangeOfTheFriction(tc)
            % ISO/TR 14179-2:2001, limits to (12): not below 150 N/mm, not above 50 m/s
            [line, v] = gbd.calc.efficiency.meshRange([20 150 300], [10 50 80]);
            tc.verifyEqual([line; v], [150 150 300; 10 50 50]);
            % inside the range the loss goes with T F^0.2 and n^0.8, outside with T and n alone
            g = gear_geometry(37, 119, 2, 0, 60, true, 20);
            f = @(T, n) gbd.calc.efficiency.meshLoss(g, T, n, 5, 0.3, 0.8).P_loss;
            tc.verifyEqual(f(800, 5000) / f(400, 5000), 2^1.2, 'RelTol', 1e-12);
            tc.verifyEqual(f(200, 5000) / f(100, 5000), 2, 'RelTol', 1e-12);
            tc.verifyEqual(f(400, 8000) / f(400, 4000), 2^0.8, 'RelTol', 1e-12);
            tc.verifyEqual(f(400, 32000) / f(400, 16000), 2, 'RelTol', 1e-12);
        end

        function testManyAtOnceAsEachAlone(tc)
            % the search for a goal asks for many designs at once (gbd.goal.grid): each as alone,
            % also outside the range of the contact ratio, without speed and below nu n = 2000
            z2 = [119; 60; 12];
            n = [0; 400; 9000];
            G = arrayfun(@(z) gear_geometry(37, z, 2, 0, 60, false, 20), z2);
            many = struct('internal', false);
            for f = {'z1', 'z2', 'd1', 'd2', 'da1', 'da2', 'db1', 'db2', 'b', 'alpha_t', 'beta_b', 'eps_alpha'}
                many.(f{1}) = reshape([G.(f{1})], [], 1);
            end
            many.b = [60 30];
            r = gbd.calc.efficiency.meshLoss(many, [200; 300; 50], n, 5, 0.3, 0.8);
            for i = 1:3
                for j = 1:2
                    G(i).b = many.b(j);
                    one = gbd.calc.efficiency.meshLoss(G(i), 200 * (i == 1) + 300 * (i == 2) + 50 * (i == 3), n(i), 5, 0.3, 0.8);
                    tc.verifyEqual(r.P_loss(i, j), one.P_loss, 'RelTol', 1e-13);
                end
            end
            tc.verifyEqual(r.P_loss(1, :), [0 0]);
            tc.verifyTrue(all(r.P_loss(2:3, 1) > 0));
            [d, L] = deal([40 60 90], [10 24 40]);
            P = gbd.calc.efficiency.bearingLoss(d, n, 4, 1000 * d, 2, 0.0003).P;
            W = gbd.calc.efficiency.windageLoss(d, L, n, 5);
            [f0, f1] = gbd.calc.efficiency.planetFactors(L, 12, d);
            for j = 1:3
                tc.verifyEqual(P(:, j), arrayfun(@(x) gbd.calc.efficiency.bearingLoss(d(j), x, 4, 1000 * d(j), 2, 0.0003).P, n), 'RelTol', 1e-13);
                tc.verifyEqual(W(:, j), arrayfun(@(x) gbd.calc.efficiency.windageLoss(d(j), L(j), x, 5), n), 'RelTol', 1e-13);
                [a, b] = gbd.calc.efficiency.planetFactors(L(j), 12, d(j));
                tc.verifyEqual([f0(j), f1(j)], [a, b], 'RelTol', 1e-13);
            end
        end

        function testFactorsOfThePlanetBearing(tc)
            % by the length over the diameter of a roller: 1 and less, 3 and more, half way
            f = @gbd.calc.efficiency.planetFactors;
            [f0, f1] = f(10, 12, 40);
            tc.verifyEqual([f0, f1], [2, 0.0003]);
            [f0, f1] = f(32, 5, 39);                        % 18 * 32/(33 + 39)
            tc.verifyEqual([f0, f1], [8, 0.0005], 'RelTol', 1e-12);
            [f0, f1] = f(24, 12, 75);                       % 18 * 24/108 = 4 at a ratio of 2
            tc.verifyEqual([f0, f1], [3, 0.0004], 'RelTol', 1e-12);
        end

        function testInternalMeshLoss(tc)
            g = gear_geometry(37, 119, 2, 0, 60, true, 20);
            r = gbd.calc.efficiency.meshLoss(g, 200, 5000, earlierOil(115).eta, 0.3, 1);
            % 95.87 N/mm: the friction is that of 150 N/mm, 1.5646^0.2 times 0.0276486
            verifyValues(tc, r, struct('eps1', 0.849016, 'eps2', 1.06423, 'H_V', 0.0550074, ...
                'rho_red', 18.3648, 'line', 95.8719, 'mu_mz', 0.0302380, 'P_loss', 174.182));
        end

        function testLossFactorOfThePaper(tc)
            % the spur gear C40 of Fernandes et al. (2015), Tables 1 and 2: 16/24, module
            % 4.5, H_V 0.1959. The tip diameters follow from the profile shifts of Table 1;
            % that gives the printed 82.64 mm for the pinion and 118.54 mm for the gear,
            % whose printed 115.54 mm does not agree with its own shift or with the printed
            % contact ratio 1.44. Without the tip shortening the ratio is 1.46, so H_V
            % is compared within 2 %
            [z, m, a] = deal([16, 24], 4.5, 91.5);
            db = m * z * cosd(20);
            aw = acos(sum(db) / 2 / a);
            da = m * (z + 2 + 2 * [0.1817, 0.1715]);
            tc.verifyEqual(da(1), 82.64, 'AbsTol', 0.01);
            e = sum((sqrt(da.^2 - db.^2) - db * tan(aw)) / 2) / (pi * m * cosd(20));
            tc.verifyEqual(e, 1.44, 'AbsTol', 0.03);
            g = struct('z1', z(1), 'z2', z(2), 'b', 40, 'internal', false, 'alpha_t', aw, 'beta_b', 0, ...
                'd1', 2 * a * z(1) / sum(z), 'd2', 2 * a * z(2) / sum(z), 'db1', db(1), 'db2', db(2), ...
                'da1', da(1), 'da2', da(2), 'eps_alpha', e);
            r = gbd.calc.efficiency.meshLoss(g, 100, 1000, 10, 0.7, 1);
            tc.verifyEqual(r.eps1 + r.eps2, e, 'RelTol', 1e-9);
            tc.verifyEqual(r.H_V, 0.1959, 'RelTol', 0.02);
        end

        function testWindage(tc)
            f = @gbd.calc.efficiency.windageLoss;
            tc.verifyEqual(f(230, 52, 6200, 0.023), 520.514, 'RelTol', 1e-3);
            tc.verifyEqual(f(64, 52, 22000, 0.023), 116.659, 'RelTol', 1e-3);
            tc.verifyEqual(f(64, 52, 0, 0.023), 0);
        end

        function testPalmgren(tc)
            r = gbd.calc.efficiency.bearingLoss(62, 22000, 3.9, 7000, 3, 0.0003);
            verifyValues(tc, r, struct('M0', 139.087, 'M1', 130.2, 'P', 620.394));
            r = gbd.calc.efficiency.bearingLoss(50, 100, 5, 1000, 3, 0.0003);
            verifyValues(tc, r, struct('M0', 6, 'P', 0.219911));
            tc.verifyEqual(gbd.calc.efficiency.bearingLoss(50, 0, 5, 1000, 3, 0.0003).P, 0);
        end

        function testMeanDiameter(tc)
            f = @gbd.calc.efficiency.meanDiameter;
            % NU 208 ECP 40 x 80 and not the heavier NU 308 ECP 40 x 90
            [d_m, info] = f('roller', 40);
            tc.verifyEqual({d_m, info.designation, info.scaled}, {60, 'NU 208 ECP', false});
            % a bore between two rows takes the next one, 45 x 85
            [d_m, info] = f('roller', 42);
            tc.verifyEqual({d_m, info.designation, info.scaled}, {65, 'NU 209 ECP', false});
            [d_m, info] = f('QJ', 40);
            tc.verifyEqual({d_m, info.designation}, {60, 'QJ208-XL-MPA'});
            % beyond the catalogue: the ratio of its last row, NU 240 ECM 200 x 360
            [d_m, info] = f('roller', 260);
            tc.verifyEqual(d_m, 260 * 280 / 200, 'RelTol', 1e-12);
            tc.verifyEqual({info.designation, info.scaled}, {'NU 240 ECM', true});
            tc.verifyTrue(isnan(f('roller', NaN)));
        end

        function testStudyLosses(tc)
            res = designCase('M1');
            D = gbd.calc.efficiency.designLosses(res);
            tc.assertTrue(D.complete);
            tc.verifyEmpty(D.missing);
            tc.verifyEqual(D.P_in, 895e3, 'RelTol', 1e-12);
            tc.verifyEqual(sum([D.items.P]), D.P_loss, 'RelTol', 1e-12);
            tc.verifyEqual(D.Q_oil, D.P_loss);
            tc.verifyEqual(D.eta, 1 - D.P_loss / D.P_in, 'RelTol', 1e-12);
            tc.verifyGreaterThan(D.eta, 0.975);
            tc.verifyLessThan(D.eta, 0.995);
            % each part once: three meshes, the nine main bearings (the rollers of a gear
            % shaft in pairs) and the planets' own, five turning gears; the ring stands
            % still
            N = res.R.best.t.N;
            tc.verifyEqual(countsOf(D, 'mesh'), {'stage1', 1; 'stage2_sp', N; 'stage2_pr', N});
            tc.verifyEqual(countsOf(D, 'bearing'), {'stage2', N; 'inp_roller', 2; 'inp_QJ', 1; ...
                'mid_roller', 2; 'mid_QJ', 1; 'prop_QJ', 1; 'prop_roller_out', 1; 'prop_roller_in', 1});
            tc.verifyEqual(countsOf(D, 'windage'), {'stage1', 1; 'stage1', 1; 'stage2', 1; 'stage2', N; 'stage2', 1});
            tc.verifyFalse(any(contains([{D.items.label_tr}, {D.items.label_en}], '_')));
        end

        function testSpeedsAndLoadsOfThePlanetaryStage(tc)
            % the mesh power uses the sun's speed relative to the carrier, the planet
            % bearing the planet's; the windage the absolute speeds. Written out from the
            % stage's own kinematics
            res = designCase('M1');
            D = gbd.calc.efficiency.designLosses(res);
            [t, s, in] = deal(res.R.best.t, res.R.best.s2, res.R.in);
            oil = gbd.calc.shared.oil('mil23699', 115);
            Ts = in.T_PT * t.u1;
            ns = in.n_PT / t.u1;
            nc = ns / (1 + t.zr / t.zs);
            np = (ns - nc) * t.zs / t.zp;
            k = strcmp({D.items.part}, 'stage2_sp');
            % the friction takes the smaller gear of the mesh, the sun or the planet
            z = s.g_sp.z1;
            r = gbd.calc.efficiency.meshLoss(s.g_sp, Ts / t.N * z / t.zs, (ns - nc) * t.zs / z, oil.eta, 0.3, 0.8);
            tc.verifyEqual(D.items(k).P, t.N * r.P_loss, 'RelTol', 1e-9);
            tc.verifyLessThan(t.N * r.P_mesh, D.P_in);              % the rest goes with the carrier
            % the mean planet's load without the load sharing factor
            [f0, f1] = gbd.calc.efficiency.planetFactors(s.brg.L_w, s.brg.D_w, s.brg.d_pin);
            F = hypot(2 * 2000 * Ts / t.N / s.ds, s.brg.F_c);
            b = gbd.calc.efficiency.bearingLoss(s.brg.D_pw, np, oil.nu, F, f0, f1);
            tc.verifyEqual(itemOf(D, 'bearing', 'stage2', 1).P, t.N * b.P, 'RelTol', 1e-9);
            f = @(d, b, n) gbd.calc.efficiency.windageLoss(d, b, n, oil.eta);
            tc.verifyEqual(itemOf(D, 'windage', 'stage2', 1).P, f(s.ds, s.b, ns), 'RelTol', 1e-9);
            tc.verifyEqual(itemOf(D, 'windage', 'stage2', 2).P, t.N * f(s.dp, s.b, np - nc), 'RelTol', 1e-9);
            tc.verifyEqual(itemOf(D, 'windage', 'stage2', 3).P, f(s.ds + 2 * s.dp, 1.5 * s.b, nc), 'RelTol', 1e-9);
        end

        function testLoadShareScalesTheTorqueOnly(tc)
            res = designCase('M1');
            loss = @(f) gbd.calc.efficiency.designLosses(res, struct('f_T', f));
            [full, half] = deal(loss(1), loss(0.5));
            tc.verifyEqual(half.P_in, full.P_in / 2, 'RelTol', 1e-12);
            wind = @(D) [D.items(strcmp({D.items.kind}, 'windage')).P];
            mesh = @(D) [D.items(strcmp({D.items.kind}, 'mesh')).P];
            tc.verifyEqual(wind(half), wind(full));                 % the speeds stay
            [line, ~] = meshesOfM1(res);
            low = max(line / 2, 150) ./ max(line, 150);
            tc.verifyEqual(mesh(half), mesh(full) * 0.5 .* low.^0.2, 'RelTol', 1e-9);   % T F^0.2 above 150 N/mm
            % the thrust and the gears' loads fall with the torque, the propeller's weight stays
            tc.verifyEqual(itemOf(half, 'bearing', 'prop_roller_out', 1).P, ...
                itemOf(full, 'bearing', 'prop_roller_out', 1).P);
            tc.verifyLessThan(itemOf(half, 'bearing', 'prop_QJ', 1).P, itemOf(full, 'bearing', 'prop_QJ', 1).P);
            % a maximum continuous power below the design power: the same design, the
            % same losses as that share of it
            low = res;
            low.params.P_MC_kW = 447.5;
            D = gbd.calc.efficiency.designLosses(low);
            tc.verifyEqual([D.P_in, D.P_loss], [half.P_in, half.P_loss], 'RelTol', 1e-9);
            % accessory power is a loss of its own
            D = gbd.calc.efficiency.designLosses(res, struct('P_extra_W', 1000));
            tc.verifyEqual(D.P_loss, full.P_loss + 1000, 'RelTol', 1e-12);
            tc.verifyEqual(D.items(end).kind, 'extra');
        end

        function testLossesUnchangedAtFullSpeed(tc)
            % the speed share 1 is no change, to the last bit
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                tc.verifyEqual(gbd.calc.efficiency.designLosses(res, struct('f_n', 1)), ...
                    gbd.calc.efficiency.designLosses(res), code{1});
            end
            res = plainCase('M1');
            tc.verifyTrue(isequaln(gbd.calc.efficiency.designLosses(res, struct('f_n', 1)), ...
                gbd.calc.efficiency.designLosses(res)));
        end

        function testSpeedShareScalesEverySpeed(tc)
            res = designCase('M1');
            loss = @(f) gbd.calc.efficiency.designLosses(res, struct('f_n', f));
            [full, half] = deal(loss(1), loss(0.5));
            tc.verifyEqual(half.P_in, full.P_in / 2, 'RelTol', 1e-12);
            of = @(D, kind) arrayfun(@(x) x.P, D.items(strcmp({D.items.kind}, kind)));
            % windage with n^2.8, a mesh with n and, up to 50 m/s, the friction n^-0.2
            tc.verifyEqual(of(half, 'windage'), of(full, 'windage') * 0.5^2.8, 'RelTol', 1e-9);
            [~, v] = meshesOfM1(res);
            low = min(v / 2, 50) ./ min(v, 50);
            tc.verifyEqual(of(half, 'mesh'), of(full, 'mesh') * 0.5 .* low.^-0.2, 'RelTol', 1e-9);
            % a planet bearing: its centrifugal load falls with n²
            [s, t, in] = deal(res.R.best.s2, res.R.best.t, res.R.in);
            oil = gbd.calc.shared.oil('mil23699', 115);
            ns = in.n_PT / t.u1;
            np = (ns - ns / (1 + t.zr / t.zs)) * t.zs / t.zp;
            F = hypot(2 * 2000 * in.T_PT * t.u1 / t.N / s.ds, s.brg.F_c / 4);
            [f0, f1] = gbd.calc.efficiency.planetFactors(s.brg.L_w, s.brg.D_w, s.brg.d_pin);
            b = gbd.calc.efficiency.bearingLoss(s.brg.D_pw, np / 2, oil.nu, F, f0, f1);
            tc.verifyEqual(itemOf(half, 'bearing', 'stage2', 1).P, t.N * b.P, 'RelTol', 1e-9);
            % at rest nothing is lost, and no speed at all is no number
            still = loss(0);
            tc.verifyEqual(still.P_loss, 0);
            tc.verifyTrue(isnan(loss(-1).eta));
        end

        function testLossWithoutTheLoad(tc)
            % P0: the part that stays when the torque and the forces are gone
            res = designCase('M1');
            D = gbd.calc.efficiency.designLosses(res);
            of = @(kind, f) arrayfun(@(x) x.(f), D.items(strcmp({D.items.kind}, kind)));
            tc.verifyEqual(of('mesh', 'P0'), zeros(1, 3));
            tc.verifyEqual(of('windage', 'P0'), of('windage', 'P'));
            b = itemOf(D, 'bearing', 'mid_roller', 1);
            d_m = gbd.calc.efficiency.meanDiameter('roller', res.R.best.mid.sh.d_o);
            oil = gbd.calc.shared.oil('mil23699', 115);
            r = gbd.calc.efficiency.bearingLoss(d_m, res.R.best.mid.n, oil.nu, 0, 2, 0.0003);
            tc.verifyEqual(b.P0, 2 * r.P, 'RelTol', 1e-9);
            tc.verifyTrue(all(of('bearing', 'P0') > 0 & of('bearing', 'P0') < of('bearing', 'P')));
            % a plain bearing does not tell the two apart
            D = gbd.calc.efficiency.designLosses(plainCase('M1'));
            tc.verifyTrue(isnan(itemOf(D, 'bearing', 'stage2', 1).P0));
        end

        function testEveryArchitectureHasLosses(tc)
            % meshes, bearings and turning gears of each architecture
            count = struct('M0', [1 6 2], 'M1', [9 13 8], 'M2', [12 9 10], 'M3', [4 12 6], 'M4', [6 6 5]);
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                D = gbd.calc.efficiency.designLosses(designCase(code{1}));
                tc.verifyTrue(D.complete, code{1});
                tc.verifyGreaterThan(D.eta, 0.975, code{1});
                tc.verifyLessThan(D.eta, 1, code{1});
                tc.verifyTrue(all([D.items.P] >= 0), code{1});
                want = count.(code{1});
                kinds = {'mesh', 'bearing', 'windage'};
                for j = 1:3
                    tc.verifyEqual(sum([D.items(strcmp({D.items.kind}, kinds{j})).count]), want(j), ...
                        [code{1} ' ' kinds{j}]);
                end
                % the page gives the same efficiency from the design's set
                S = gbd.calc.efficiency.spec();
                set = gbd.calc.efficiency.designSets(designCase(code{1}));
                tc.assertNumElements(set, 1, code{1});
                out = gbd.calc.efficiency.compute(withSet(S, set));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(out.headline.state, 'pass', code{1});
                tc.verifyEqual(out.headline.value, 100 * D.eta, 'RelTol', 1e-9, code{1});
            end
            % both rollers of both idler shafts of M3
            D = gbd.calc.efficiency.designLosses(designCase('M3'));
            tc.verifyEqual(itemOf(D, 'bearing', 'idler_roller', 1).count, 4);
            tc.verifyEqual(itemOf(D, 'bearing', 'idler_QJ', 1).count, 2);
        end

        function testOneMissionStepGivesTheSameLoads(tc)
            % what follows the torque and what stays is known by its cause: a mission of one step
            % tells the same as one of three
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                in = res.R.in;
                tc.assertGreaterThan(size(in.mission, 1), 1);
                b = gbd.calc.efficiency.bearingLoads(res);
                for k = 1:size(in.mission, 1)
                    one = res;
                    one.R.in.mission = in.mission(k, :);
                    one.R.in.thrust_spectrum = in.thrust_spectrum(min(k, end), :);
                    c = gbd.calc.efficiency.bearingLoads(one);
                    same = in.mission(k, 2) == max(in.mission(:, 2)) | ~strcmp({b.part}, 'prop_QJ');   % the thrust has its own steps
                    tc.verifyEqual([c(same).F_t], [b(same).F_t], 'RelTol', 1e-6, arch{1});
                    tc.verifyEqual([c(same).F_0], [b(same).F_0], 'RelTol', 1e-6, 'AbsTol', 1e-3, arch{1});
                end
                % only the propeller and the planets themselves load a bearing without torque
                still = strncmp({b.part}, 'prop_roller', 11) | ismember({b.part}, {gbd.arch.parts(res).planetary.key});
                tc.verifyEqual([b(~still).F_0], zeros(1, nnz(~still)));
                % without its load a bearing gives the heat of the oil alone, to the last digit
                D = gbd.calc.efficiency.designLosses(res, struct('f_T', 0));
                tc.verifyGreaterThanOrEqual([D.items.P] - [D.items.P0], 0, arch{1});
                tc.verifyGreaterThan([b(strncmp({b.part}, 'prop_roller', 11)).F_0], 0);
            end
        end

        function testLossesOutsideTheirRange(tc)
            eta = 5;
            f = @(g, T, n) gbd.calc.efficiency.meshLoss(g, T, n, eta, 0.3, 1);
            g = gear_geometry(31, 110, 2, 15, 52, false, 20);
            % no speed or no torque: no loss, never NaN or negative; a sign does not matter
            tc.verifyEqual([f(g, 0, 1000).P_loss, f(g, 100, 0).P_loss, f(g, 0, 0).P_loss], [0 0 0]);
            tc.verifyEqual(f(g, -100, 1000).P_loss, f(g, 100, 1000).P_loss);
            % a contact ratio below 1 or above 2, a tip circle inside the base circle
            for bad = {gear_geometry(5, 5, 2, 45, 20, false, 20), gear_geometry(30, 36, 2, 0, 20, true, 20), ...
                    gear_geometry(10, 24, 2, 0, 20, true, 20)}
                r = f(bad{1}, 100, 1000);
                tc.verifyTrue(isnan(r.P_loss) && isnan(r.H_V));
                tc.verifyTrue(isnan(f(bad{1}, 0, 1000).P_loss));
            end
            % a design with such a mesh is not complete and names it; no efficiency
            res = designCase('M4');
            broken = res;
            broken.R.best.s.g_pr.eps_alpha = 2.1;
            D = gbd.calc.efficiency.designLosses(broken);
            tc.verifyFalse(D.complete);
            tc.verifyEqual({D.missing.part}, {'stage1_pr'});
            tc.verifyNotEmpty(D.missing.reason_tr);
            tc.verifyTrue(isnan(D.eta));
            tc.verifyEqual(sum(isnan([D.items.P])), 1);
            % shares from nothing to far beyond: at most 100 %, no negative loss, and no
            % efficiency where more is lost than given. It falls again at a high load, the
            % coefficient of friction grows with it
            eta = [];
            for share = [0, 1e-6, 1e-3, 0.01, 0.1, 0.5, 1, 10]
                D = gbd.calc.efficiency.designLosses(res, struct('f_T', share));
                tc.verifyTrue(all([D.items.P] >= 0) && D.P_loss > 0);
                tc.verifyEqual(isnan(D.eta), D.P_loss > D.P_in);
                eta(end + 1) = D.eta; %#ok<AGROW>
            end
            tc.verifyTrue(all(isnan(eta(1:3))));        % at a thousandth of the torque the oil alone takes more
            tc.verifyTrue(all(eta(4:end) >= 0 & eta(4:end) < 1));
            tc.verifyGreaterThan(eta(5), eta(4));
            % values that are no number, an unknown oil: said, not thrown
            for op = {struct('f_T', NaN), struct('T_oil', NaN), struct('oil', 'yok'), struct('f_T', -1), struct('Ra', NaN)}
                D = gbd.calc.efficiency.designLosses(res, op{1});
                tc.verifyFalse(D.complete);
                tc.verifyTrue(isnan(D.eta));
            end
            for none = {[], struct('ok', false)}
                D = gbd.calc.efficiency.designLosses(none{1});
                tc.verifyFalse(D.complete);
                tc.verifyNumElements(D.missing, 1);
                tc.verifyEmpty(D.items);
            end
        end

        function testPageWarnings(tc)
            S = gbd.calc.efficiency.spec();
            base = gbd.calc.defaults(S);
            compute = @gbd.calc.efficiency.compute;
            % sample gears run faster than the tests of the source: a note only
            out = compute(base);
            tc.verifyEqual({out.warnings.code}, {'efficiency_tested'});
            tc.verifyEqual(out.warnings.severity, 'info');
            % a mesh that carries more than the power given
            in = base;
            in.P_kW = 500;
            w = warningsOn(compute(in), 'P_kW');
            tc.verifyEqual({w.code}, {'efficiency_power'});
            verifySays(tc, {w.action_tr, w.action_en}, {struct('tr', S.inputs(1).label_tr, 'en', S.inputs(1).label_en), ...
                struct('tr', 'en az', 'en', 'at least'), 'kW'});
            % a row that is no gear pair, a row left out by its count
            in = base;
            in.eff_mesh.z1(2) = 31.5;
            out = compute(in);
            tc.verifyEqual({warningsOn(out, 'eff_mesh').code}, {'efficiency_row'});
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            in = base;
            in.eff_mesh.count(:) = 0;
            out = compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(out.headline.state, 'not_evaluated');
            % no power: the no-load losses stay, the efficiency has no value
            in = base;
            in.P_kW = 0;
            out = compute(in);
            tc.verifyTrue(out.zero_load);
            tc.verifyTrue(isnan(out.headline.value));
            tc.verifyGreaterThan(rowValue(out, 'P_wind'), 0);
        end

        function testPowerOfAMeshAgainstTheInputPower(tc)
            % the sets of the designs, whose mesh power differs from the input power by the
            % rounding of the ratios, give neither the warning nor the note
            S = gbd.calc.efficiency.spec();
            compute = @gbd.calc.efficiency.compute;
            codes = {'efficiency_power', 'efficiency_power_low'};
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                out = compute(withSet(S, gbd.calc.efficiency.designSets(designCase(code{1}))));
                tc.verifyFalse(any(ismember({out.warnings.code}, codes)), code{1});
            end
            % 895 kW: 3 % more is a warning; a mesh without torque a note that names it
            in = gbd.calc.defaults(S);
            in.P_kW = 895 / 1.03;
            tc.verifyEqual({warningsOn(compute(in), 'P_kW').code}, codes(1));
            in = gbd.calc.defaults(S);
            in.eff_mesh.T1_Nm(1) = 0;
            out = compute(in);
            w = out.warnings(strcmp({out.warnings.code}, codes{2}));
            tc.assertNumElements(w, 1);
            tc.verifyEqual({w.severity, w.field}, {'info', 'eff_mesh'});
            tc.verifySubstring(w.msg_en, 'Mesh 1 (31/112)');
            % the paths of a shared power written in rows of their own count together
            in = gbd.calc.defaults(S);
            in.eff_mesh = in.eff_mesh([1 1 1 1 1 1 2 3], :);
            in.eff_mesh.T1_Nm(1:6) = 388.5 / 6;
            out = compute(in);
            tc.verifyFalse(any(ismember({out.warnings.code}, codes)));
        end

        function testTableCellsHaveUpperLimits(tc)
            pages = {'efficiency', 'lube'};
            for p = pages
                S = gbd.calc.(p{1}).spec();
                for d = S.inputs(strcmp({S.inputs.type}, 'table'))
                    hi = d.default.Properties.CustomProperties.hi;
                    names = d.default.Properties.VariableNames;
                    tc.verifyTrue(all(d.default{:, :} <= hi, 'all'), d.id);
                    for k = find(isfinite(hi))
                        in = gbd.calc.defaults(S);
                        in.(d.id).(names{k})(2) = 1e9;
                        out = gbd.calc.(p{1}).compute(in);
                        gbd.calc.validateOut(out, S);
                        what = [d.id ' ' names{k}];
                        w = warningsOn(out, d.id);
                        tc.verifyEqual({w.code}, {'calc_input_cell_high'}, what);
                        tc.verifyEqual(out.headline.state, 'not_evaluated', what);
                        tc.verifySubstring(w.msg_en, sprintf('row 2, “%s”', ...
                            d.default.Properties.CustomProperties.label_en{k}));
                        tc.verifySubstring(w.msg_tr, sprintf('2. satırında “%s”', ...
                            d.default.Properties.CustomProperties.label_tr{k}));
                        tc.verifySubstring(w.action_en, gbd.ui.fmt(hi(k), 'en'));
                    end
                end
            end
        end

        function testPumpPowerIsAddedToTheFilmLoss(tc)
            % the field may hold the film loss of plain planet bearings: every text that
            % sends the pump power there says to add it
            for key = {'lube_howto_6', 'lube_m_P_pumps', 'efficiency_help_Pextra_W', 'efficiency_scope_5'}
                tc.verifyNotEmpty(regexpi(gbd.ui.str(key{1}, 'tr'), '\<ekle(nir)?\>'), key{1});
                tc.verifyNotEmpty(regexpi(gbd.ui.str(key{1}, 'en'), '\<add(ed)?\>'), key{1});
            end
        end

        function testEfficiencyColumnDoesNotChangeTheRanking(tc)
            % the comparison of the two designs of a run: M1 and M4 side by side. The rank
            % and the mass are those of the run, whatever the efficiency
            res = designCase('M1');
            C = res.candidates(strcmp({res.candidates.status}, 'ranked'));
            other = designCase('M4');
            C(2) = other.candidates(strcmp({other.candidates.status}, 'ranked'));
            C(2).rank = 2;
            C(3) = C(2);
            [C(3).status, C(3).R, C(3).rank, C(3).mass] = deal('failed', [], NaN, NaN);
            res.candidates = C;
            t = gbd.ui.architectureRows(res, 'en');
            tc.verifyEqual(t.rank', ["1" "2" ""]);
            two = @(x) string(gbd.ui.fmt(x, 'en', 'Decimals', 2));
            tc.verifyEqual(t.mass(1:2)', [two(C(1).mass), two(C(2).mass)]);
            tc.verifyEqual(t.eta(1), two(100 * gbd.calc.efficiency.designLosses(designCase('M1')).eta));
            tc.verifyGreaterThan(double(t.eta(2)), double(t.eta(1)));   % better, still second
            tc.verifyEqual(t.eta(3), "–");
            tc.verifyEqual(t.reason(1:2)', ["" ""]);
        end
    end
end

function [line, v] = meshesOfM1(res)
% Load on a millimetre of face width [N/mm] and pitch line speed [m/s] of the three meshes.
[t, b, in] = deal(res.R.best.t, res.R.best, res.R.in);
ns = in.n_PT / t.u1;
np = (ns - ns / (1 + t.zr / t.zs)) * t.zs / t.zp;
Tp = in.T_PT * t.u1 / t.N * t.zp / t.zs;
z = b.s2.g_sp.z1;                               % the smaller of sun and planet
r = {gbd.calc.efficiency.meshLoss(b.s1.g, in.T_PT, in.n_PT, 5, 0.3, 1), ...
    gbd.calc.efficiency.meshLoss(b.s2.g_sp, Tp * z / t.zp, np * t.zp / z, 5, 0.3, 1), gbd.calc.efficiency.meshLoss(b.s2.g_pr, Tp, np, 5, 0.3, 1)};
line = cellfun(@(x) x.line, r);
v = cellfun(@(x) x.v_t, r);
end

function o = earlierOil(T)
% The oil of that calculation.
o = gbd.calc.shared.oil(struct('nu40', 27.6, 'nu100', 5.1, 'rho15', 1003.5, 'alpha_rho', 7e-4, 'cp', 2000), T);
end

function verifyValues(tc, r, want)
% The fields of want in r within 0.1 %.
for f = reshape(fieldnames(want), 1, [])
    tc.verifyEqual(r.(f{1}), want.(f{1}), 'RelTol', 1e-3, f{1});
end
end

function c = countsOf(D, kind)
% The parts and counts of the items of a kind, one row each.
k = strcmp({D.items.kind}, kind);
c = [reshape({D.items(k).part}, [], 1), reshape({D.items(k).count}, [], 1)];
end

function t = itemOf(D, kind, part, k)
% Item k of a kind and part.
t = D.items(strcmp({D.items.kind}, kind) & strcmp({D.items.part}, part));
t = t(k);
end
