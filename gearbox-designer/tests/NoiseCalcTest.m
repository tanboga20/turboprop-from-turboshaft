classdef NoiseCalcTest < matlab.unittest.TestCase
    %NOISECALCTEST The noise calculator (gbd.calc.noise): the published formulas by hand, each
    %   within its range only, sound pressure converted to sound power; the transmission error
    %   against the prediction of NASA for the same gears and against a fine grid; the index
    %   against the noise NASA measured, its phase between the planets, its speed and its use on
    %   designs of every arrangement; the page, its report and the design set.

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.noise.spec();
            wrong = S.inputs(strcmp({S.inputs.id}, 'nz_mesh')).default;
            wrong.z_c(2) = 40;                              % neither of the two gears
            bad = struct('field', {'nz_P_kW', 'nz_n_rpm', 'nz_share', 'nz_Ca_um', 'nz_ref_dB', 'nz_limit_dB', 'nz_mesh'}, ...
                'value', {[], 0, NaN, -1, 1e3, 1, wrong}, 'set', {[], [], [], struct('nz_relief', 'own'), [], [], []});
            verifyCalcBasics(tc, S, @gbd.calc.noise.compute, bad);
        end

        % ---------------------------------------------------------------- the published ways
        function testHelicopterFormulaByHand(tc)
            % NASA CP-2052, p. 668, at 1000 lbf in and 1000 Hz: 20*3 + 37.8*3 - 91 = 82.4 dB and
            % 12.8*3 + 37.8*3 - 59 = 92.8 dB for the mesh frequency; the 2nd and 3rd harmonics
            % add 10 lg(1 + 10^-0.5 + 10^-2.2) and 10 lg(1 + 10^-1.05 + 10^-2.3)
            T = 1000 / 8.8507458;
            P = gbd.calc.noise.published(mesh(30, 60, 0, false, T, 2000, 1, 0), 1e6, 1500);
            tc.verifyEqual(P(1).low, 82.4 + 10 * log10(1 + 10^-0.5 + 10^-2.2), 'AbsTol', 1e-6);
            P = gbd.calc.noise.published(mesh(30, 60, 0, false, T / 4, 2000, 4, 30), 1e6, 1500);
            tc.verifyEqual(P(1).low, 92.8 + 10 * log10(1 + 10^-1.05 + 10^-2.3), 'AbsTol', 1e-6);
            % the torque is that of the sun, also where the sun is the larger gear
            Q = gbd.calc.noise.published(mesh(30, 60, 0, false, T / 8, 2000, 4, 60), 1e6, 1500);
            tc.verifyEqual(Q(1).detail.T, T, 'RelTol', 1e-12);
        end

        function testHelicopterFormulaOnItsOwnGearbox(tc)
            % the planetary stage of the SH-2D (its Table I and p. 662): sun of 35 teeth, 348 Hz
            % at 80 % speed; 15,000 lbf in at 6120 rpm give the sun, at 1033 rpm, 88,900 lbf in,
            % 80 % of it. Its Fig. 9 predicts 98.5 and measures 97 dB for the mesh frequency
            T = 0.8 * 15000 * 6120 / 1033 / 8.8507458;
            z = 35;
            m = mesh(28, z, 0, false, T / 6 * 28 / z, 348 * 60 / 28, 6, z);
            P = gbd.calc.noise.published(m, 0.64 * 1086e3, 230);
            tc.verifyTrue(P(1).valid);
            tc.verifyEqual(P(1).low - 10 * log10(1 + 10^-1.05 + 10^-2.3), 98.5, 'AbsTol', 1);
        end

        function testGeneralFormula(tc)
            % UFC 3-450-01, Table B-27: 1200 rpm and 1000 hp give 99 dB, 600 rpm and 50 hp 93 dB
            % in an octave; seven octaves and the two lower ones, then 8 dB to sound power
            sum9 = 10 * log10(7 + 10^-0.3 + 10^-0.6);
            for r = [1200 1000 99; 600 50 93; 4800 2000 102]'
                P = gbd.calc.noise.published(mesh(30, 60, 0, false, 100, 2000, 1, 0), r(2) * 745.69987, r(1));
                tc.verifyEqual(P(4).low - sum9 - 8, r(3), 'AbsTol', 0.5);
                tc.verifyTrue(P(4).valid);
            end
        end

        function testMeasuredGearboxes(tc)
            % the AH-64 gearbox, 110.8 dB at 2828 hp (NASA CR-191057, p. 103), and the ends of
            % the trend of its Fig. 47; a very good gearbox gives off 10^-8 to 10^-7 of its power
            at = @(hp) gbd.calc.noise.published(mesh(30, 60, 0, false, 100, 2000, 1, 0), hp * 745.69987, 1500);
            P = at(2828);
            tc.verifyEqual(P(2).low, 110.8, 'AbsTol', 0.3);
            tc.verifyTrue(P(2).valid);
            tc.verifyEqual([P(3).low, P(3).high], 10 * log10(2828 * 745.69987) + [40 50], 'AbsTol', 1e-9);
            P = at(5000);
            tc.verifyEqual(P(2).low, 115, 'AbsTol', 0.2);
            P = at(1200);
            tc.verifyFalse(P(2).valid);
        end

        function testOutsideTheRangeIsSaid(tc)
            % 31/112 and 39/31/101 teeth on the T700 example: the first stage runs above
            % 10 kHz, far above the field of the helicopter formula (348 to 3060 Hz), the
            % planetary stage inside it. The first is left out of its sum, said on the page;
            % so is the measured trend at its 1200 hp. The range comes from the ways that
            % hold, at least 10 dB to each side
            res = designCase('M1');
            in0 = res.R.in;
            res.R.best.t = struct('z1', 31, 'z2', 112, 'zs', 39, 'zp', 31, 'zr', 101, 'N', 5);
            res.R.best.s1 = gbd.arch.stage.parallelSize(31, 112, in0.T_PT, in0.n_PT, in0, 'helical');
            res.R.best.s2 = gbd.arch.stage.planetStage(39, 31, 101, 5, 2.25, 56, in0.T_PT * 112 / 31, ...
                in0.n_PT * 31 / 112, in0);
            S = gbd.calc.noise.spec();
            in = withSet(S, S.fromDesign(res));
            out = gbd.calc.noise.compute(in);
            tc.verifyGreaterThan(rowValue(out, 'f_1'), 10e3);
            W = out.warnings(strcmp({out.warnings.code}, 'noise_range'));
            tc.assertNumElements(W, 1);
            t = res.R.best.t;
            tc.verifySubstring(W.msg_en, sprintf('%d/%d', t.z1, t.z2));
            M = gbd.calc.noise.meshes('M1', res.R.best, 1);
            P = gbd.calc.noise.published(M, res.R.in.P, res.R.in.n_prop);
            tc.verifyEqual([P.valid], [true false true true]);
            d = P(1).detail;
            tc.verifyEqual([d.valid], [false true false]);
            tc.verifyEqual(P(1).low, d(2).L, 'AbsTol', 1e-9);
            tc.verifyLessThan(P(1).low, d(1).L);            % the mesh left out would have led
            tc.verifySubstring(out.rows(strcmp({out.rows.id}, 'L_trend')).method_en, 'does not count');
            R = [rowValue(out, 'L_lo'), rowValue(out, 'L_hi')];
            tc.verifyEqual(R, gbd.calc.noise.soundRange(P));
            tc.verifyGreaterThanOrEqual(diff(R), 20);
            tc.verifyLessThanOrEqual(R(1), min([P([P.valid]).low]));
            tc.verifyGreaterThanOrEqual(R(2), max([P([P.valid]).high]));
            tc.verifyTrue(all(isnan(gbd.calc.noise.soundRange(P([])))));
        end

        function testUnitsOfIndustry(tc)
            % ISO 8579-1:2002, Figure B.11, the 80 % line: 87.7 at 1 kW and 4.4 dB a decade,
            % for 6 to 12,500 kW. 895 kW give 100.7 dB(A); the AH-64 gearbox lies 8.5 dB above
            tc.verifyEqual(gbd.calc.noise.industrial(895), 100.69, 'AbsTol', 0.01);
            tc.verifyEqual(110.8 - gbd.calc.noise.industrial(2109), 8.5, 'AbsTol', 0.05);
            tc.verifyEqual(isnan(arrayfun(@gbd.calc.noise.industrial, [0 5.9 6 12500 12501 NaN])), ...
                logical([1 1 0 0 1 1]));
            % a line to compare with: the range of the page does not take it
            S = gbd.calc.noise.spec();
            res = designCase('M1');
            out = gbd.calc.noise.compute(withSet(S, S.fromDesign(res)));
            row = out.rows(strcmp({out.rows.id}, 'L_industrial'));
            tc.assertNumElements(row, 1);
            tc.verifyEqual(row.value, gbd.calc.noise.industrial(res.R.in.P / 1000), 'AbsTol', 1e-9);
            tc.verifyEqual(row.unit, 'dB(A)');
            tc.verifySubstring(row.method_en, 'does not count for the range');
            M = gbd.calc.noise.meshes('M1', res.R.best, 1);
            range = gbd.calc.noise.soundRange(gbd.calc.noise.published(M, res.R.in.P, res.R.in.n_prop));
            tc.verifyEqual([rowValue(out, 'L_lo'), rowValue(out, 'L_hi')], range);
            % a gearbox without planets has no such line
            out = gbd.calc.noise.compute(withSet(S, S.fromDesign(designCase('M0'))));
            tc.verifyFalse(any(strcmp({out.rows.id}, 'L_industrial')));
        end

        % ---------------------------------------------------------------- the transmission error
        function testErrorOfTheNasaGears(tc)
            % pair 1 of NASA TM-106647 at 2269 lbf in: its Fig. 7 gives 159.6, 64.5 and 13.5 uin
            % and 366 uin from peak to peak; Fig. 8 the least error at 4800 lbf in and 235 uin
            % without load. Its relief of 8e-4 in starts at the pitch point (Fig. 5)
            [H, D] = nasaError(2269);
            tc.verifyEqual(H(1), 159.6, 'RelTol', 0.05);
            tc.verifyEqual(H(2), 64.5, 'RelTol', 0.15);
            tc.verifyEqual(H(3), 13.5, 'RelTol', 0.10);
            tc.verifyEqual((max(D.e) - min(D.e)) / 0.0254, 366, 'RelTol', 0.05);
            tc.verifyEqual(nasaHarmonic(1), 235, 'RelTol', 0.05);
            T = 1000:200:8000;
            [~, k] = min(arrayfun(@nasaHarmonic, T));
            tc.verifyEqual(T(k), 4800, 'AbsTol', 400);
        end

        function testQuietestTorqueOfAnotherGear(tc)
            % the gears of NASA TM-105331 (28/28, 3.175 mm, 6.35 mm wide, relief 18 um from a roll
            % angle of 24.5 deg): NASA's own code finds the least dynamic load at 79 or 94 % of
            % 71.8 N·m, the measurement the least noise near 100 %
            g = gear_geometry(28, 28, 3.175, 0, 6.35, false, 20);
            tc.verifyEqual(g.eps_alpha, 1.64, 'AbsTol', 0.005);
            tip = sqrt((g.da1 / g.db1)^2 - 1);
            m = struct('g', g, 'T1', 71.77, 'n1', 5000, 'count', 1, 'z_c', 0, 'C_a', 18, ...
                'L', (rad2deg(tip) - 24.5) / (360 / 28));
            share = [0.16 0.31 0.47 0.63 0.79 0.94 1.10 1.26 1.42];
            I = arrayfun(@(s) gbd.calc.noise.index(m, s), share);
            [~, k] = min(I);
            tc.verifyTrue(ismember(k, [5 6]), mat2str(I, 4));
        end

        function testStiffnessAddsUpToThatOfIso6336(tc)
            % without relief the load over the deflection is the stiffness; its mean over a pitch
            % is c_ga of gbd.calc.shared.meshStiffness
            for ea = [1.2 1.7 2.3]
                [~, D] = gbd.calc.noise.transmissionError(ea, 0, 20, 200, 0, 0);
                tc.verifyEqual(mean(200 ./ D.e), 20, 'RelTol', 0.01);
            end
        end

        function testReliefThatFitsTakesTheSwingAway(tc)
            % at the torque the relief fits, over the whole path with two pairs, the error of a
            % spur gear swings far less than without it, and more again at half that torque
            none = gbd.calc.noise.transmissionError(1.6, 0, 20, 200, 0, 0);
            [fit, D] = gbd.calc.noise.transmissionError(1.6, 0, 20, 200, [], 0.6, [200, 20]);
            half = gbd.calc.noise.transmissionError(1.6, 0, 20, 100, [], 0.6, [200, 20]);
            tc.verifyLessThan(fit(1), 0.35 * none(1));
            tc.verifyGreaterThan(half(1), fit(1));
            tc.verifyGreaterThan(D.C_a, 200 / 20);
        end

        function testGridIsFineEnough(tc)
            % the amplitudes against the same sum on a fine grid, written out here
            for c = {{1.43, 0, 20.3, 0.7}, {1.68, 0, 0, 0}, {1.67, 2.14, 12, 0.67}, {1.67, 1, 12, 0.67}, {1.91, 0, 8, 0.9}}
                [ea, eb, C_a, L] = c{1}{:};
                H = gbd.calc.noise.transmissionError(ea, eb, 18, 220, C_a, L);
                tc.verifyEqual(H, fineHarmonics(ea, eb, 18, 220, C_a, L), 'AbsTol', 0.02 + 0.03 * H(1), mat2str([ea eb]));
            end
        end

        function testWholeOverlapRatioIsNotSilent(tc)
            % slices that share the load evenly would cancel at every whole overlap ratio; with the
            % uneven load of a real gear an error stays, close to that beside it
            at = @(eb) subsref(gbd.calc.noise.transmissionError(1.67, eb, 18, 190, 12, 0.67), substruct('()', {1}));
            for eb = [1 2]
                tc.verifyGreaterThan(at(eb), 0.05);
                tc.verifyEqual(at(eb), (at(eb - 0.1) + at(eb + 0.1)) / 2, 'RelTol', 0.25);
            end
        end

        function testSwingIsLeastAboveTheTorqueOfTheRelief(tc)
            % A tooth pair is softer at the ends of its path: at the torque the relief fits, a new
            % tooth enters without a load, but two pairs still lie a little behind one pair in the
            % middle of its path. The error swings least at a higher torque (spur gears).
            share = 0.3:0.02:1.2;
            for ea = [1.5 1.6 1.75]
                H = arrayfun(@(x) subsref(gbd.calc.noise.transmissionError(ea, 0, 20, 400 * x, [], ea - 1, [200, 20]), ...
                    substruct('()', {1})), share);
                [~, k] = min(H);
                tc.verifyGreaterThan(share(k), 1.2 * 0.5);
                tc.verifyLessThan(share(k), 1.5 * 0.5);
            end
        end

        function testNoLoadLeavesTheRelief(tc)
            H = gbd.calc.noise.transmissionError(1.43, 0, 18, 0, 20.3, 0.715);
            tc.verifyEqual(H(1), 20.3 * 0.5 / 0.715 * 4 / pi^2, 'RelTol', 0.01);       % a triangle
            tc.verifyEqual(gbd.calc.noise.transmissionError(1.43, 0, 18, 0, 0, 0), [0 0 0]);
        end

        % ---------------------------------------------------------------- the index
        function testRankOfTheNasaGears(tc)
            % the mean over the six test conditions, from loud to quiet: spur, spur of high contact
            % ratio, helical 20 deg, then double helical and helical 27 deg, helical of high contact
            % ratio. Measured the two in the middle change places, 0.7 dB apart; the index has them
            % 0.6 dB apart, so both count as equal (noise_scope_2 says so)
            T = gbd.calc.noise.nasaPairs();
            tc.assertEqual(height(T), 36);
            G = groupsummary(T, 'pair', 'mean', {'d_index', 'd_measured'});
            [~, byIndex] = sort(G.mean_d_index, 'descend');
            [~, measured] = sort(G.mean_d_measured, 'descend');
            tc.verifyEqual(byIndex', [1 2 3 4 5 6]);
            tc.verifyEqual(measured', [1 2 3 5 4 6]);
            tc.verifyLessThan(abs(diff(G.mean_d_index(4:5))), 1);
            tc.verifyLessThan(abs(diff(G.mean_d_measured(4:5))), 1);
            tc.verifyLessThan(max(G.mean_d_index(3:6)), min(G.mean_d_index(1:2)));
            tc.verifyEqual(G.mean_d_index, G.mean_d_measured, 'AbsTol', 3);
            tc.verifyEqual(T.index(T.pair == 1 & T.n == 5000 & T.T > 200), 0, 'AbsTol', 1e-4);   % the reference
        end

        function testResolutionAgainstTheMeasurement(tc)
            % at each condition: pairs whose indices differ by more than the resolution. The
            % numbers stand in the scope of the page (noise_scope_1)
            T = gbd.calc.noise.nasaPairs();
            [right, all_, most] = deal(0);
            for c = unique(T{:, {'n', 'T'}}, 'rows')'
                U = T(T.n == c(1) & T.T == c(2), :);
                most = max([most; abs(U.d_index - U.d_measured)]);
                for k = nchoosek(1:6, 2)'
                    d = U.index(k(1)) - U.index(k(2));
                    if abs(d) > gbd.calc.noise.resolution()
                        all_ = all_ + 1;
                        right = right + (d * (U.measured(k(1)) - U.measured(k(2))) > 0);
                    end
                end
            end
            tc.verifyEqual([right, all_, round(most)], [57 58 8]);
            t = gbd.ui.str('noise_scope_1', 'en');
            tc.verifyTrue(contains(t, sprintf('In %d comparisons', all_)) && contains(t, sprintf('In %d of them', right)));
        end

        function testPhaseOfThePlanets(tc)
            % NASA/CR-2001-210939, pp. 91-92: z_c/N whole, the planets work together; one tooth
            % beside it, they push aside; else they cancel. 2 z_c/N counts for the second
            % harmonic
            R = @(z, N) phaseOf(z, N);
            tc.verifyEqual(R(40, 4), [0 0 0]);
            side = 9.8 * log10(sqrt(2));
            tc.verifyEqual(R(39, 5), [side 11 11], 'AbsTol', 1e-12);
            tc.verifyEqual(R(42, 4), [11 0 11]);
            tc.verifyEqual(R(40, 3), [side side 0], 'AbsTol', 1e-12);
            tc.verifyEqual(R(39, 2), [0 0 0]);          % two planets push along one line
            a = gbd.calc.noise.index(mesh(30, 40, 0, false, 200, 3000, 4, 40));
            b = gbd.calc.noise.index(mesh(30, 42, 0, false, 200, 3000, 4, 42));
            tc.verifyGreaterThan(a - b, 2);
        end

        function testWhatMakesAGearboxQuieter(tc)
            m = mesh(30, 60, 0, false, 300, 2500, 1, 0);
            base = gbd.calc.noise.index(m, 0.5);
            slow = m;
            slow.n1 = 0.9 * m.n1;
            tc.verifyLessThan(gbd.calc.noise.index(slow, 0.5), base);
            helix = m;
            helix.g.eps_beta = 1.2;
            tc.verifyLessThan(gbd.calc.noise.index(helix, 0.5), base - 5);
            tc.verifyLessThan(gbd.calc.noise.index(m, 0.5, 0.5), base);         % relief for the cruise
            two = m;
            two.count = 2;
            tc.verifyEqual(gbd.calc.noise.index(two, 0.5) - base, 9.8 * log10(sqrt(2)), 'AbsTol', 1e-9);
            % above 20 kHz nothing is heard; a contact ratio below 1 has no index
            fast = m;
            fast.n1 = 60 * 21000 / 30;
            tc.verifyEqual(gbd.calc.noise.index(fast), -Inf);
            low = m;
            low.g.eps_alpha = 0.9;
            tc.verifyTrue(isnan(gbd.calc.noise.index(low)));
        end

        function testEveryArrangementHasAnIndex(tc)
            % the meshes read from the design are those of gbd.arch.parts; the index of the search
            % is that of the page
            S = gbd.calc.noise.spec();
            I = [NaN NaN];
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(code{1});
                D = gbd.arch.parts(res);
                M = gbd.calc.noise.meshes(code{1}, res.R.best);
                tc.verifyEqual([M.T1], [D.meshes.T1], 'RelTol', 1e-12, code{1});
                tc.verifyEqual([M.n1], [D.meshes.n1], 'RelTol', 1e-12, code{1});
                op = gbd.calc.noise.point(res.R.in, 1000 * res.params.P_MC_kW);
                [I(1), I(2)] = gbd.calc.noise.index(code{1}, res.R.best, op);
                tc.verifyTrue(all(isfinite(I)), code{1});
                out = gbd.calc.noise.compute(withSet(S, S.fromDesign(res)));
                gbd.calc.validateOut(out, S);
                tc.verifyEqual([rowValue(out, 'I_c'), rowValue(out, 'I_mc')], I, 'AbsTol', 1e-9, code{1});
                q = out.rows(startsWith({out.rows.id}, 'q_'));
                tc.verifyEqual(sum([q.value]), 100, 'AbsTol', 1e-9, code{1});
            end
            tc.verifyEmpty(gbd.calc.noise.meshes('M9', res.R.best));
        end

        function testCruiseIsTheLongestStep(tc)
            op = gbd.calc.noise.point(struct('P', 1000, 'mission', [0.2 1; 0.7 0.6; 0.1 0.3]), 900);
            tc.verifyEqual(op, struct('mc', 0.9, 'cruise', 0.6), 'AbsTol', 1e-12);
            op = gbd.calc.noise.point(struct('P', 1000, 'mission', [1 0.9]), NaN);
            tc.verifyEqual([op.mc, op.cruise], [1 0.9]);
        end

        function testIndexIsFast(tc)
            % the quiet goal calls the index for thousands of designs
            res = designCase('M1');
            op = gbd.calc.noise.point(res.R.in, res.R.in.P);
            L = res.R.best;
            t = timeit(@() gbd.calc.noise.index('M1', L, op));
            fprintf('noise index of a design: %.2f ms\n', 1000 * t);
            tc.verifyLessThan(1000 * t, 10);        % only a runaway trips it
        end

        % ---------------------------------------------------------------- the page
        function testComparisonOnThePage(tc)
            S = gbd.calc.noise.spec();
            in = gbd.calc.defaults(S);
            I = gbd.calc.noise.compute(in).headline.value;
            words = {-3, 'count as equal'; 8, 'expected to be quieter'; -8, 'expected to be louder'};
            for k = 1:3
                in.nz_ref_dB = I + words{k, 1};
                out = gbd.calc.noise.compute(in);
                tc.verifySubstring(out.summary_en, words{k, 2});
                tc.verifyEqual(rowValue(out, 'dI_ref'), -words{k, 1}, 'AbsTol', 1e-9);
            end
            in.nz_limit_dB = 150;
            out = gbd.calc.noise.compute(in);
            tc.verifyEqual(out.checks(3).state, 'pass');
        end

        function testRowsThatDescribeNoMesh(tc)
            S = gbd.calc.noise.spec();
            in = gbd.calc.defaults(S);
            for c = {{'z1', 30.5}, {'ring', 2}, {'beta_deg', 50}, {'n1_rpm', 0}}
                x = in;
                x.nz_mesh.(c{1}{1})(2) = c{1}{2};
                out = gbd.calc.noise.compute(x);
                gbd.calc.validateOut(out, S);
                w = warningsOn(out, 'nz_mesh');
                tc.verifySubstring(w(1).msg_en, 'row 2', c{1}{1});
                tc.verifyEqual(out.headline.state, 'not_evaluated');
            end
            x = in;
            x.nz_mesh.n1_rpm(:) = 60 * 25000 / 31;          % nothing the ear hears
            out = gbd.calc.noise.compute(x);
            gbd.calc.validateOut(out, S);
            tc.verifySubstring(out.summary_en, '20,000 Hz');
            in.nz_mesh.count(:) = 0;
            out = gbd.calc.noise.compute(in);
            tc.verifyTrue(any(strcmp({out.warnings.code}, 'noise_row')));
        end

        function testStory(tc)
            % the report with every choice of the relief, for the default and for a design; the
            % entry of the page is written here, so that the test does not wait for the menu
            S = gbd.calc.noise.spec();
            e = struct('id', 'calc.noise', 'group', 'calc', 'title_tr', 'Gürültü', 'title_en', 'Noise', ...
                'summary_tr', 'x', 'summary_en', 'x', 'keywords_tr', {{'x'}}, 'keywords_en', {{'x'}}, ...
                'calc', @gbd.calc.noise.spec, 'build', [], 'compute', @gbd.calc.noise.compute);
            cases = {gbd.calc.defaults(S), withSet(S, S.fromDesign(designCase('M3')))};
            for r = {'cruise', 'none', 'own'}
                cases{end + 1} = setfield(cases{1}, 'nz_relief', r{1}); %#ok<AGROW,SFLD>
            end
            for c = cases
                out = gbd.calc.noise.compute(c{1});
                [B, Y] = gbd.report.calcDocument(e, S, c{1}, out);
                tc.verifyWarningFree(@() gbd.report.doc.validate(B));
                tc.verifyEmpty(setdiff({out.checks.id}, fieldnames(Y.meaning)));
                rows = {Y.steps.row};
                tc.verifyEmpty(setdiff(rows(~cellfun(@isempty, rows)), {out.rows.id}));
                kinds = cellfun(@(b) b.kind, B.sections(3).blocks, 'UniformOutput', false);
                tc.verifyEqual(nnz(strcmp(kinds, 'formula')), nnz(~cellfun(@isempty, {Y.steps.tpl})));
            end
        end
    end
end

% ---------------------------------------------------------------- helpers

function m = mesh(z1, z2, beta, ring, T1, n1, count, z_c)
m = struct('g', gear_geometry(z1, z2, 3, beta, 40, ring, 20), 'T1', T1, 'n1', n1, 'count', count, 'z_c', z_c, ...
    'C_a', NaN, 'L', NaN);
end

function [H, D] = nasaError(T)
% Pair 1 of NASA TM-106647 at T [lbf in], its amplitudes in uin.
g = struct('z1', 25, 'z2', 31, 'internal', false, 'beta', 0, 'alpha_t', deg2rad(25), 'eps_alpha', 1.43);
w = 2000 * T * 0.112984829 / (25 * 3.175) / 31.75;
s = gbd.calc.shared.meshStiffness(g, w);
[H, D] = gbd.calc.noise.transmissionError(1.43, 0, s.c_ga, w / cosd(25), 8e-4 * 25400, 1.43 / 2);
H = H / 0.0254;
end

function h = nasaHarmonic(T)
H = nasaError(T);
h = H(1);
end

function R = phaseOf(z, N)
[~, D] = gbd.calc.noise.index(mesh(30, z, 0, false, 200, 3000, N, z));
R = D.R;
end

function H = fineHarmonics(ea, eb, c, w, C_a, L)
% The amplitudes with 512 steps of a pitch and 200 slices, each load found by bisection; one side
% of a helical gear carries 1.15 times the mean.
b0 = ((1.11 + ea / 2)^2 / 2 - 1.17)^-0.5;
K = c * b0 / (2 * sin(b0 * ea / 2));
[y, gap] = deal(0);
if eb > 0
    y = ((1:200) - 0.5) / 200 * eb;
    gap = 0.3 * w / c * y' / eb;
end
e = zeros(512, 1);
for k = 1:512
    xi = (k - 1) / 512 + y' + (-5:3);
    s = K / numel(y) * cos(b0 * (xi - ea / 2)) .* (xi >= 0 & xi <= ea);
    C = zeros(size(xi)) + gap;
    if C_a > 0
        C = C + C_a / L * (max(0, L - xi) + max(0, xi - ea + L));
    end
    [lo, hi] = deal(0, 10 * w / c + 10 * C_a);
    for j = 1:60
        mid = (lo + hi) / 2;
        if sum(s .* max(0, mid - C), 'all') < w
            lo = mid;
        else
            hi = mid;
        end
    end
    e(k) = hi;
end
H = 2 * abs(mean(e .* exp(-2i * pi * (0:511)' * (1:3) / 512), 1));
end
