classdef BlocksTest < matlab.unittest.TestCase
%BLOCKSTEST The blocks the architectures are built from, each against the legacy code or a hand case.
%   The class setup runs the legacy search of the study once, rgb_search(rgb_inputs()).
%   The tests cover the shared input mapping (gbd.arch.baseInputs), the stage sizing and
%   the tooth sets of a planetary stage (gbd.arch.stage), the beam and the three shafts
%   (gbd.arch.layout), the order, the selection with its limits and the messages
%   (gbd.arch.select), the trace entry builders (gbd.arch.entries) and the two limits
%   through a run of M1: a smallest axis offset no design reaches.

    properties
        Legacy  % rgb_search(rgb_inputs()): the designs of the study
    end

    methods (TestClassSetup)
        function searchTheStudy(tc)
            tc.Legacy = rgb_search(rgb_inputs());
        end
    end

    methods (Test)
        % ---- inputs
        function testBaseInputsAreTheSharedMapping(tc)
            % the mapping every architecture shares: rgb_inputs without the search ranges
            % of M1, which gbd.arch.m1.toLegacyInputs adds in the order of rgb_inputs
            S = studyRegistry().toStruct();
            ranges = {'z1_range', 'u1_range', 'zs_range', 'zp_range'};
            base = gbd.arch.baseInputs(S);
            tc.verifyEqual(base, rmfield(rgb_inputs(), ranges));
            tc.verifyFalse(any(isfield(base, ranges)));
            m1 = gbd.arch.m1.toLegacyInputs(S);
            tc.verifyEqual(fieldnames(m1), fieldnames(rgb_inputs()));
            tc.verifyEqual(rmfield(m1, ranges), base);
            S.T_design_Nm = 450; S.planet_counts = [5 3 3]; S.gear_steel = 'carb_1300';
            base = gbd.arch.baseInputs(S);
            tc.verifyEqual({base.T_PT, base.N_list, base.Kgam, base.f.sHlim1}, {450, [3 5], [1.00 1.19], 1300});
            S.gear_steel = 'steel';
            tc.verifyError(@() gbd.arch.baseInputs(S), 'gbd:arch:steel');
        end

        % ---- shafts
        function testBeamHandCases(tc)
            B = gbd.arch.layout.beam(100, struct('x', 50, 'F1', 1000, 'F2', 500, 'C1', 0, 'C2', 10));
            tc.verifyEqual(B.M, sqrt(25000^2 + 17500^2) / 1000, 'RelTol', 1e-12);      % 30.5164 N·m
            tc.verifyEqual(max(B.R0, B.RL), hypot(500, 350), 'RelTol', 1e-12);         % 610.33 N
            B = gbd.arch.layout.beam(300, struct('x', 550, 'F1', 0, 'F2', 1000, 'C1', 0, 'C2', 2000));
            tc.verifyEqual([B.R0 B.RL B.M], [7500 8500 2250], 'RelTol', 1e-12);
            % two forces in one plane, 600 N at 100 mm and 300 N at 300 mm of 400 mm:
            % R_0 = (600 x 300 + 300 x 100)/400 = 525 N, R_L = 375 N, M = 525 x 0.1 = 52.5 N·m
            B = gbd.arch.layout.beam(400, struct('x', {100, 300}, 'F1', {600, 300}, 'F2', 0, 'C1', 0, 'C2', 0));
            tc.verifyEqual([B.R0 B.RL B.M], [525 375 52.5], 'RelTol', 1e-12);
        end

        function testQuillShaftHandCase(tc)
            % torque only: no bending moment and no axial force; the critical speed is
            % that of a shaft simply supported at both ends with the sun at mid-span,
            % the disc stiffness 48 E I/L^3 combined with the shaft mass by Dunkerley's
            % formula, computed here from the diameter the block chose
            in = rgb_inputs();
            [T, n, L, m_disc] = deal(900, 8000, 180, 2.5);
            x = gbd.arch.layout.quillShaft(T, n, L, m_disc, in);
            tc.verifyEqual(fieldnames(x)', {'M', 'F_a', 'n', 'sh', 'n_cr', 'ncr_ok'});
            tc.verifyEqual([x.M, x.F_a, x.n], [0, 0, n]);
            tc.verifyEqual(x.sh, size_shaft(T, 0, 0, in.K_over * T, 0, 0, in.shaft_d0_stage1, in));
            tc.verifyEqual(x.sh.sigma_a, 0);                           % no alternating bending
            [d_o, d_i] = deal(x.sh.d_o, x.sh.d_i);
            I = pi / 64 * (d_o^4 - d_i^4);                              % mm^4
            k = 48 * in.shaft_E * I / L^3 * 1e3;                        % N/m
            mu = in.rho_steel * pi / 4 * (d_o^2 - d_i^2) * 1e3;         % kg/m
            w_d2 = k / m_disc;
            w_s2 = (pi / (L / 1e3))^4 * (in.shaft_E * 1e6) * (I * 1e-12) / mu;
            n_cr = 60 / (2 * pi) / sqrt(1 / w_d2 + 1 / w_s2);
            tc.verifyEqual(x.n_cr, n_cr, 'RelTol', 1e-12);
            tc.verifyEqual(x.ncr_ok, n_cr >= in.ncr_margin * in.n_cont_max * n);
            % a torque no diameter up to shaft_d_max carries
            tc.verifyEmpty(gbd.arch.layout.quillShaft(1e7, n, L, m_disc, in));
        end

        function testShaftsReproduceTheLegacyLayout(tc)
            in = rgb_inputs(); L = tc.Legacy.best;                                     % 31/112, 39/31/101
            tc.assertEqual([L.t.z1 L.t.z2 L.t.zs L.t.zp L.t.zr L.t.N], [31 112 39 31 101 5]);
            s1 = L.s1; r = s1.r;
            L1 = s1.b + in.span1_extra;
            % the first-stage gear at mid-span: tangential force in plane 1, separating
            % force and the couple of the axial force in plane 2
            shafts = {L.inp, s1.g.d1 / 2, in.T_PT,          in.n_PT,          L.mass.pinion
                      L.mid, s1.g.d2 / 2, in.T_PT * L.t.u1, in.n_PT / L.t.u1, L.mass.gear2};
            for j = 1:2
                [ref, rg, T, n, m_gear] = shafts{j, :};
                loads = struct('x', L1 / 2, 'F1', r.Ft, 'F2', r.Fr, 'C1', 0, 'C2', r.Fa * rg / 1e3);
                x = gbd.arch.layout.gearShaft(loads, r.Fa, T, n, L1, struct('x', L1 / 2, 'm', m_gear), in);
                tc.verifyEqual(fieldnames(x), fieldnames(ref));
                for f = {'M', 'R', 'F_a', 'n', 'sh', 'roller', 'QJ', 'n_cr', 'ncr_ok'}
                    tc.verifyEqual(x.(f{1}), ref.(f{1}), 'RelTol', 1e-12, sprintf('shaft %d: %s', j, f{1}));
                end
                % a torque no diameter up to shaft_d_max carries
                tc.verifyEmpty(gbd.arch.layout.gearShaft(loads, r.Fa, 1e7, n, L1, struct('x', L1 / 2, 'm', m_gear), in));
            end
            % the propeller shaft: every field of the legacy one
            prop = gbd.arch.layout.propShaft(in);
            tc.verifyEqual(fieldnames(prop), fieldnames(L.prop));
            tc.verifyEqual(prop, L.prop, 'RelTol', 1e-12);
            heavy = in; heavy.M_gyro = 1e9;
            tc.verifyEmpty(gbd.arch.layout.propShaft(heavy));
        end

        function testGearShaftCriticalSpeedWithTwoDiscs(tc)
            % two discs off mid-span: each with the stiffness 3 E I L/(x^2 (L - x)^2) at
            % its place, combined with the shaft mass by Dunkerley's formula
            in = rgb_inputs();
            [L, T, n] = deal(240, 600, 9000);
            discs = struct('x', {60, 150}, 'm', {1.5, 4});
            loads = struct('x', {60, 150}, 'F1', {4000, -2500}, 'F2', {1500, 900}, 'C1', 0, 'C2', 0);
            x = gbd.arch.layout.gearShaft(loads, 0, T, n, L, discs, in);
            B = gbd.arch.layout.beam(L, loads);
            tc.verifyEqual([x.M, x.R], [B.M, max(B.R0, B.RL)]);
            tc.verifyEqual(x.roller.P, x.R * in.mission(:, 2), 'RelTol', 1e-12);      % load steps tau_j R
            [d_o, d_i] = deal(x.sh.d_o, x.sh.d_i);
            I = pi / 64 * (d_o^4 - d_i^4);
            k = 3 * in.shaft_E * I * L ./ ([60 150].^2 .* (L - [60 150]).^2) * 1e3;    % N/m
            mu = in.rho_steel * pi / 4 * (d_o^2 - d_i^2) * 1e3;                        % kg/m
            w_s2 = (pi / (L / 1e3))^4 * (in.shaft_E * 1e6) * (I * 1e-12) / mu;
            n_cr = 60 / (2 * pi) / sqrt(sum([1.5 4] ./ k) + 1 / w_s2);
            tc.verifyEqual(x.n_cr, n_cr, 'RelTol', 1e-12);
        end

        % ---- stages
        function testStageSizingEqualsLegacy(tc)
            in = rgb_inputs(); L = tc.Legacy.best;
            s = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'helical');
            tc.verifyTrue(isequaln(s, size_stage1(31, 112, in)));
            tc.verifyTrue(isequaln(s, L.s1));
            % the torque and the speed given are the ones rated, whatever in holds
            other = in; other.T_PT = 1; other.n_PT = 1; other.beta1 = 7;
            tc.verifyTrue(isequaln(gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, other, 'helical'), s));
            % a spur stage: no helix, no axial force
            spur = in; spur.beta1 = 0;
            s = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'spur');
            tc.verifyTrue(isequaln(s, size_stage1(31, 112, spur)));
            tc.verifyEqual([s.g.beta, s.r.Fa], [0 0]);
            tc.verifyError(@() gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'bevel'), 'gbd:arch:tooth');
            % the planetary stage of the study: 39/31/101, N = 5, at the sun torque and speed
            set = gbd.arch.stage.planetarySets(struct('zs', 39, 'zp', 31), [2 10], 5, in.tip_clear_min);
            tc.assertNumElements(set, 1);
            s = gbd.arch.stage.planetarySize(set, in.T_PT * L.t.u1, in.n_PT / L.t.u1, in);
            tc.verifyTrue(isequaln(s, size_stage2(L.t, in)));
            tc.verifyTrue(isequaln(s, L.s2));
        end

        function testPlanetarySetsCountIndependently(tc)
            % the sets and the number passing each rule, counted independently with
            % array operations (countPlanetary, shared with M4Test)
            r = struct('zs', 17:60, 'zp', 17:70);
            cases = {6 * [0.995 1.005], [3 4 5], 1.0       % a narrow window
                     [2.566 10],        [3 4 5], 1.0       % every stage ratio up to the published limit
                     [9 12],            [3 5],   1.0       % the published limit cuts the window
                     [3 3.2],           [4 5],   2.5       % a wider gap
                     [10.05 30],        3,       1.0};     % beyond the published limit: no set
            for j = 1:size(cases, 1)
                [win, N_list, c_min] = cases{j, :};
                [sets, counts] = gbd.arch.stage.planetarySets(r, win, N_list, c_min);
                [n, list] = countPlanetary(r, win, N_list, c_min);
                what = sprintf('case %d', j);
                tc.verifyEqual([counts.space, counts.window, counts.published, counts.assembly, counts.gap], n, what);
                tc.verifyEqual(reshape([[sets.N]; [sets.zs]; [sets.zp]].', [], 3), list, what);
                tc.verifySize(sets, [1 n(5)], what);
                tc.verifyEqual(fieldnames(sets)', {'zs', 'zp', 'zr', 'N', 'i', 'gap', 'hunt_sp', 'hunt_pr'}, what);
            end
            tc.verifyGreaterThan(n(2), 0); tc.verifyEqual(n(3:5), [0 0 0]);      % the last case: beyond the limit
            % one set by hand: 17/28/73, i = 1 + 73/17; three planets fit, four do not
            % space equally ((17 + 73)/4), five leave no gap
            sets = gbd.arch.stage.planetarySets(struct('zs', 17, 'zp', 28), [5 6], [3 4 5], 1.0);
            tc.verifyEqual([sets.N], 3);
            tc.verifyEqual({sets.zr, sets.i, sets.hunt_sp, sets.hunt_pr}, {73, 1 + 73 / 17, true, true});
            tc.verifyEqual(sets.gap, 45 * sin(pi / 3) - 30, 'RelTol', 1e-15);
        end

        % ---- selection
        function testOrderIsThePhase1Rule(tc)
            % within the band of the lightest: hunting first, then the ratio error, then
            % the mass; the others follow by mass
            key = @(m, h, err) struct('mass', m, 'ratio', 10, 'ratio_err', err, 'hunt', h, 'v', 1, 'v_max', 2, 'offset', NaN);
            keys = [key(50.0, false, 0.001), key(50.4, true, 0.003), key(50.3, true, 0.002), ...
                    key(52, true, 0), key(51, true, 0)];
            [idx, near] = gbd.arch.select.order(keys, 0.5);
            tc.verifyEqual(idx, [3 2 1 5 4]);
            tc.verifyEqual(near, [true true true false false]);
            [idx, near] = gbd.arch.select.order(keys([]), 0.5);
            tc.verifyEqual({idx, near}, {zeros(1, 0), false(1, 0)});
        end

        function testPickEqualsTheLegacySelection(tc)
            % the designs of the study with their keys: the selection among them is the
            % legacy one, over all and for each planet count
            in = rgb_inputs(); R = tc.Legacy;
            D = withKeys(R.designs, in);
            group = arrayfun(@(d) find(in.N_list == d.t.N), D);
            lim = struct('m_max', in.m_max, 'select_band', in.select_band, 'offset_min', NaN);
            [best, best_N, keep, why, shown] = gbd.arch.select.pick(D, group, lim, 3);
            tc.verifyEqual(rmfield(best, 'key'), R.best);
            for j = 1:3
                tc.verifyEqual(rmfield(best_N{j}, 'key'), R.best_N{j});
            end
            % 1,708 valid designs of the study are above 100 kg; none is above a pitch
            % line speed limit
            m = arrayfun(@(d) d.mass.total, R.designs);
            tc.verifyEqual(why, struct('mass', nnz(m > in.m_max), 'plv', 0, 'offset', 0));
            tc.verifyEqual(why.mass, 1708);
            tc.verifyEqual(keep, m <= in.m_max);
            tc.verifyEqual(rmfield(D(shown), 'key'), R.best);
            % the order of the same designs starts with that selection
            idx = gbd.arch.select.order([D.key], in.select_band);
            tc.verifyEqual(idx(1), shown);
        end

        function testPickAppliesTheLimitsInOrder(tc)
            key = @(m, v, a, h) struct('mass', m, 'ratio', 10, 'ratio_err', 0, 'hunt', h, 'v', v, ...
                'v_max', [200 100], 'offset', a);
            D = struct('key', {key(50, [100 50], 100, false), key(120, [300 50], 100, false), ...
                key(60, [210 50], 100, false), key(55, [100 50], 80, false), key(70, [100 100], 95, true)});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', 90);
            [best, best_N, keep, why, shown] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            tc.verifyEqual(keep, [true false false false true]);
            tc.verifyEqual(why, struct('mass', 1, 'plv', 1, 'offset', 1));    % each design at its first limit
            tc.verifyEqual({best.key.mass, shown}, {50, 1});
            tc.verifyEqual(best_N{1}.key.mass, 50); tc.verifyEqual(best_N{2}.key.mass, 70);
            tc.verifyEmpty(best_N{3});
            [~, best_N] = gbd.arch.select.pick(D, [1 1 2 2 2], lim);          % the groups up to the last one used
            tc.verifySize(best_N, [1 2]);
            % no offset asked for: the design below 90 mm stays
            lim.offset_min = NaN;
            [~, ~, keep, why] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            tc.verifyEqual(keep, [true false false true true]); tc.verifyEqual(why.offset, 0);
            % an offset no design reaches: the design shown is the lightest the offset
            % filter received, and the message gives the largest offset
            lim.offset_min = 200;
            [best, ~, keep, why, shown] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            tc.verifyEmpty(best); tc.verifyFalse(any(keep));
            tc.verifyEqual({why.mass, why.plv, why.offset, shown}, {1, 1, 3, 1});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(en, ['the minimum axis offset removed 3 (offset_min_mm = 200.00 mm; the largest axis offset ' ...
                'among the designs within the mass and pitch line speed limits is 100.00 mm)']);
            tc.verifySubstring(en, 'the mass limit removed 1 (m_max_kg = 100.00 kg; the lightest valid design is 50.00 kg)');
            % the speed number is that of the one design the speed limit removed (210/200),
            % not of a design that passes it (100/200)
            tc.verifySubstring(en, ['the pitch line speed limit removed 1 (among the designs within the mass limit that it removed, the nearest to it has v = 210 m/s, v_max = 200 m/s, ' ...
                'v/v_max = 1.05)']);
            tc.verifySubstring(tr, ['çevre hızı sınırı 1 tasarımı eledi (kütle sınırı içinde bu sınırın eledikleri arasında sınıra en yakın olanında v = 210 m/s, v_max = 200 m/s, ' ...
                'v/v_max = 1,05)']);
            tc.verifyFalse(contains(en, '0.50') || contains(tr, '0,50'));
            tc.verifySubstring(en, 'of 5 valid designs');
            tc.verifySubstring(tr, '200,00 mm'); tc.verifySubstring(tr, 'offset_min_mm');
            at = cellfun(@(part) strfind(en, part), {'the mass limit removed', ...
                'the pitch line speed limit removed', 'the minimum axis offset removed'});
            tc.verifyTrue(issorted(at, 'strictascend'));          % in the order of the filters
            % a mass limit below every design: the lightest valid design is shown
            lim = struct('m_max', 40, 'select_band', 0.5, 'offset_min', NaN);
            [best, ~, ~, why, shown] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            tc.verifyEmpty(best); tc.verifyEqual({why.mass, why.plv, why.offset, shown}, {5, 0, 0, 1});
            [~, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifyFalse(contains(en, 'pitch line') || contains(en, 'offset'));        % only the limit that removed
            % no design at all
            [best, best_N, keep, why, shown] = gbd.arch.select.pick(D([]), [], lim, 2);
            tc.verifyEmpty(best); tc.verifyEqual(best_N, {[], []}); tc.verifyEqual(keep, false(1, 0));
            tc.verifyEqual(why, struct('mass', 0, 'plv', 0, 'offset', 0)); tc.verifyEmpty(shown);
        end

        function testPitchLineLimitRemovesEveryDesign(tc)
            key = @(m, v) struct('mass', m, 'ratio', 10, 'ratio_err', 0, 'hunt', true, 'v', v, 'v_max', [200 100], 'offset', 150);
            D = struct('key', {key(50, [210 50]), key(51, [250 120])});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            [best, ~, keep, why, shown] = gbd.arch.select.pick(D, [1 1], lim);
            tc.verifyEmpty(best); tc.verifyFalse(any(keep)); tc.verifyEqual(why.plv, 2);
            tc.verifyEqual(shown, 1);                            % the lightest within the mass limit
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(en, '210');                       % the smallest v/v_max: 210/200
            tc.verifySubstring(en, 'v = 210 m/s, v_max = 200 m/s, v/v_max = 1.05');
            tc.verifySubstring(tr, 'v = 210 m/s, v_max = 200 m/s, v/v_max = 1,05');
        end

        function testOffsetLimitPassesADesignWithoutOffset(tc)
            % offset_min applies to the architectures with an axis offset only: a design
            % without one (key.offset NaN, a coaxial architecture) passes the offset
            % filter whatever offset_min is, so an automatic run with offset_min_mm given
            % keeps the coaxial designs; a design with an offset below it is removed
            key = @(m, a) struct('mass', m, 'ratio', 6, 'ratio_err', 0, 'hunt', true, 'v', 50, ...
                'v_max', 100, 'offset', a);
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', 90);
            D = struct('key', {key(52, NaN), key(50, NaN), key(51, NaN)});
            [best, best_N, keep, why, shown] = gbd.arch.select.pick(D, [1 1 2], lim);
            tc.verifyEqual(keep, [true true true]);
            tc.verifyEqual(why, struct('mass', 0, 'plv', 0, 'offset', 0));
            tc.verifyEqual({best.key.mass, shown}, {50, 2});
            tc.verifyEqual(cellfun(@(L) L.key.mass, best_N), [50 51]);
            % the rule is that of each design: one with an offset below the limit goes
            D = struct('key', {key(52, NaN), key(50, 80), key(51, 120)});
            [best, ~, keep, why] = gbd.arch.select.pick(D, [1 1 1], lim);
            tc.verifyEqual(keep, [true false true]);
            tc.verifyEqual(why.offset, 1);
            tc.verifyEqual(best.key.mass, 51);
        end

        function testEmptyMessageCountsOverTheDesignsEachFilterReceived(tc)
            % two filters remove designs: the number of each is taken over the designs
            % the filter received, not over a design an earlier filter removed
            key = @(m, v, a) struct('mass', m, 'ratio', 10, 'ratio_err', 0, 'hunt', true, 'v', v, ...
                'v_max', [200 100], 'offset', a);
            % the 120 kg design is far below its speed limits, but the mass limit removes it
            D = struct('key', {key(50, [210 50], 150), key(60, [100 120], 150), key(120, [50 20], 150)});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            [best, ~, ~, why] = gbd.arch.select.pick(D, [1 1 1], lim);
            tc.verifyEmpty(best); tc.verifyEqual({why.mass, why.plv, why.offset}, {1, 2, 0});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(en, ['the pitch line speed limit removed 2 (among the designs within the mass limit ' ...
                'that it removed, the nearest to it has v = 210 m/s, v_max = 200 m/s, v/v_max = 1.05)']);
            tc.verifySubstring(tr, ['çevre hızı sınırı 2 tasarımı eledi (kütle sınırı içinde bu sınırın eledikleri ' ...
                'arasında sınıra en yakın olanında v = 210 m/s, v_max = 200 m/s, v/v_max = 1,05)']);
            tc.verifyFalse(contains(en, '0.25') || contains(tr, '0,25'));      % the 120 kg design is not named
            % the largest offset belongs to a design above the mass limit: the offset
            % named is the largest among the designs the offset filter received
            D = struct('key', {key(50, [100 50], 120), key(60, [100 50], 140), key(120, [100 50], 300), ...
                key(70, [250 50], 145)});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', 150);
            [best, ~, ~, why] = gbd.arch.select.pick(D, [1 1 1 1], lim);
            tc.verifyEmpty(best); tc.verifyEqual({why.mass, why.plv, why.offset}, {1, 1, 2});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(en, ['the minimum axis offset removed 2 (offset_min_mm = 150.00 mm; the largest axis ' ...
                'offset among the designs within the mass and pitch line speed limits is 140.00 mm)']);
            tc.verifySubstring(tr, ['en küçük eksen kaçıklığı 2 tasarımı eledi (offset_min_mm = 150,00 mm; kütle ve ' ...
                'çevre hızı sınırları içindeki tasarımlarda en büyük eksen kaçıklığı 140,00 mm)']);
            tc.verifyFalse(contains(en, '300.00') || contains(en, '145.00'));
        end

        function testOffsetMinAboveEveryDesign(tc)
            % an axis offset no design of the study reaches: the design shown passes the
            % mass and the pitch line speed, and the selection stops the run
            S = gbd.lib.studyCase(); S.offset_min_mm = 2000; res = gbd.run(S);
            tc.verifyFalse(res.ok); tc.verifyEqual(res.trace(end).id, 'select');
            % the largest offset among the designs within the mass and pitch line speed
            % limits, the designs the offset filter received
            D = tc.Legacy.designs;
            in_limits = arrayfun(@(d) d.mass.total <= 100 && d.s1.r.v <= 200 && d.s2.r_sp.v <= 100, D);
            a = max(arrayfun(@(d) d.s1.g.a, D(in_limits)));
            tc.verifySubstring(res.message_en, gbd.ui.fmt(a, 'en', 'Decimals', 2));
            tc.verifySubstring(res.message, 'offset_min_mm');
            tc.verifySubstring(res.message, gbd.ui.fmt(a, 'tr', 'Decimals', 2));
            m = arrayfun(@(d) d.mass.total, tc.Legacy.designs);
            n = nnz(m <= 100);                                   % the designs within the mass limit
            tc.verifySubstring(res.message_en, sprintf('the minimum axis offset removed %s', gbd.ui.fmt(n, 'en')));
            % every entry before the selection passes; the selection has no design
            E = res.trace;
            tc.verifyTrue(all(arrayfun(@(e) all([e.checks.pass]), E(1:end - 1))));
            sel = E(end);
            tc.verifyEqual({sel.checks(~[sel.checks.pass]).quantity}, {'n_keep', 'm_total'});
            tc.verifyEqual(cellfun(@(id) valueOf(sel.outputs, id), {'n_within', 'n_plv', 'n_offset', 'n_keep'}), [n 0 n 0]);
            tc.verifyEqual(valueOf(sel.inputs, 'offset_min'), 2000);
            tc.verifyTrue(isnan(valueOf(sel.outputs, 'z_1')));
            % the design shown is the lightest valid one, and its tooth counts say so
            tc.verifyEqual(valueOf(entryOf(E, 'mass').outputs, 'm_total'), min(m));
            tc.verifyEqual(entryOf(E, 'stage1').inputs.source{1}, ...
                'sınırlar içindeki en hafif tasarım (offset_min_mm sınırının altında; iz: select)');
            verifyTraceTexts(tc, E);
        end

        % ---- messages
        function testNoSetMessageKeepsTheTextOfM1(tc)
            rules = struct('set_tr', '(z_1, z_2, z_s, z_p, N)', 'set_en', '(z_1, z_2, z_s, z_p, N)', ...
                'tr', {{'oran penceresinden', 'birinci kademe hunting kuralından', 'montaj kuralından', ...
                'planet boşluğu kuralından'}}, 'en', {{'the ratio window', 'the first-stage hunting rule', ...
                'the assembly rule', 'the planet gap rule'}});
            [tr, en] = gbd.arch.select.noSetMessage('M1', 100 / 3, 5, rules, [1234 56 7 0], [6.933 37.156]);
            tc.verifyEqual(tr, ['Hedef oran i = 33,33 için M1''de bütün diş sayısı kurallarını sağlayan takım yok. ' ...
                'Planet sayıları 5; her planet sayısı için ayrı sayılan (z_1, z_2, z_s, z_p, N) ' ...
                'takımlarından oran penceresinden 1.234, birinci kademe hunting kuralından 56, montaj ' ...
                'kuralından 7, planet boşluğu kuralından 0 takım geçti. Planet sayılarını ya da hedef ' ...
                'oranı değiştirin. M1''in izinli oran aralığı: 6,93 – 37,16.']);
            tc.verifyEqual(en, ['No tooth set of M1 meets every tooth-count rule for the target ratio ' ...
                'i = 33.33. Planet counts 5; of the (z_1, z_2, z_s, z_p, N) sets, counted once for ' ...
                'each planet count, 1,234 pass the ratio window, 56 the first-stage hunting rule, 7 the ' ...
                'assembly rule and 0 the planet gap rule. Change the planet counts or the target ' ...
                'ratio. Allowed ratio range of M1: 6.93 – 37.16.']);
            % another code takes its own case endings; several planet counts are listed
            rules = struct('set_tr', '(z_s, z_p, N)', 'set_en', '(z_s, z_p, N)', ...
                'tr', {{'oran penceresinden', 'planet boşluğu kuralından'}}, ...
                'en', {{'the ratio window', 'the planet gap rule'}});
            [tr, en] = gbd.arch.select.noSetMessage('M4', 9.5, [3 4], rules, [12 0], [2.566 10]);
            tc.verifySubstring(tr, 'i = 9,50 için M4''te'); tc.verifySubstring(tr, 'M4''ün izinli oran aralığı: 2,57 – 10,00.');
            tc.verifySubstring(tr, 'Planet sayıları 3, 4;');
            tc.verifySubstring(en, '12 pass the ratio window and 0 the planet gap rule.');
            % an architecture without planets names none
            rules = struct('set_tr', '(z_1, z_2)', 'set_en', '(z_1, z_2)', 'tr', {{'oran penceresinden'}}, ...
                'en', {{'the ratio window'}});
            [tr, en] = gbd.arch.select.noSetMessage('M0', 3, [], rules, 0, [2 4]);
            tc.verifySubstring(tr, 'M0''da'); tc.verifySubstring(tr, 'M0''ın');
            tc.verifySubstring(tr, 'takım yok. (z_1, z_2) takımlarından oran penceresinden 0 takım geçti. Hedef oranı değiştirin.');
            tc.verifySubstring(en, 'i = 3.00. Of the (z_1, z_2) sets, 0 pass the ratio window. Change the target ratio.');
            tc.verifyFalse(contains(tr, 'Planet') || contains(en, 'lanet'));
        end

        function testCausesMostFrequentFirst(tc)
            counts = struct('stage1', 3, 'stage2', 1200, 'shaft', 0, 'DN', 1200, 'critical', 1);
            [tr, en] = gbd.arch.select.causes('M1', counts, [6.933 37.156]);
            tc.verifySubstring(en, 'M1: 2,404 tooth sets found, but none gives a valid design.');
            tc.verifySubstring(tr, 'M1: 2.404 diş takımı bulundu');
            at = @(s, part) strfind(s, part);
            order = [at(en, 'the second stage passes with no module'), at(en, 'a main bearing exceeds the DN limit'), ...
                at(en, 'the first stage passes with no module'), at(en, 'a shaft misses the critical speed margin')];
            tc.verifySize(order, [1 4]);
            tc.verifyTrue(issorted(order));                      % by count; equal counts in the order given
            tc.verifySubstring(en, 'planet gap): 1,200; a main bearing exceeds the DN limit: 1,200; ');
            tc.verifySubstring(tr, 'bir ana rulmanda DN sınırı aşılıyor: 1.200; ');
            tc.verifyFalse(contains(en, 'finds no diameter'));     % a cause that stopped no set is left out
            tc.verifySubstring(en, 'Allowed ratio range of M1: 6.93 – 37.16.');
            tc.verifySubstring(tr, 'İzinli oran aralığı (M1): 6,93 – 37,16.');
            tc.verifyError(@() gbd.arch.select.causes('M1', struct('weather', 1), [1 2]), 'gbd:arch:cause');
        end

        % ---- trace entries
        function testStageEntriesCheckThePitchLineSpeed(tc)
            % the stage builders add v <= v_max as their last check, and it fails on a
            % design above the limit
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            lead = {'z_1', L.t.z1, '–', 'iz: select'};
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a');
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, L.s1, in, opt);
            tc.verifyEqual({e.id, e.title_tr, e.title_en, e.formula_tex}, {'stage1', 'Kademe', 'Stage', 'v \le v_{max}'});
            c = e.checks(end);
            tc.verifyEqual({c.quantity, c.value, c.op, c.limit, c.pass}, {'v_1', L.s1.r.v, '<=', 200, true});
            tc.verifyEqual(e.inputs.name{1}, 'z_1'); tc.verifyEqual(valueOf(e.outputs, 'v_1'), L.s1.r.v);
            % the limit is an input row with its source, the last one
            row = e.inputs(end, :);
            tc.verifyEqual({row.name{1}, row.value{1}, row.unit{1}, row.source{1}}, ...
                {'v_max,1', 200, 'm/s', 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a'});
            opt.v_max = L.s1.r.v / 2;
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, L.s1, in, opt);
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'v_1'});
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a');
            e = gbd.arch.entries.planetaryStage('stage2', txt, lead, L.t, L.s2, L.mid.n, in, opt);
            row = e.inputs(end, :);
            tc.verifyEqual({row.name{1}, row.value{1}, row.unit{1}, row.source{1}}, ...
                {'v_max,2', 100, 'm/s', 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a'});
            c = e.checks(end);
            tc.verifyEqual({c.quantity, c.value, c.op, c.limit, c.pass}, {'v_sp', L.s2.r_sp.v, '<=', 100, true});
            opt.v_max = 1;
            e = gbd.arch.entries.planetaryStage('stage2', txt, lead, L.t, L.s2, L.mid.n, in, opt);
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'v_sp'});
        end

        function testBearingEntryWithoutAndWithTwoPlanetaryStages(tc)
            % no planetary stage and no gear shaft: the propeller shaft alone; two
            % planetary stages are kept apart by their tags
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Rulmanlar', 'title_en', 'Bearings', 'formula_tex', 'DN \le DN_{max}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            none = struct('t', {}, 's', {}, 'stage', {}, 'id', {}, 'tag', {});
            e = gbd.arch.entries.bearings('layout.bearings', txt, none, cell(0, 4), cell(0, 2), L.prop, in);
            tc.verifyEqual({e.checks.quantity}, {'DN_prop'});
            tc.verifyFalse(any(strcmp(e.inputs.name, 'D_w/D_or')));
            tc.verifyEqual(valueOf(e.outputs, 'C_req,prop,QJ'), L.prop.QJ.C_req);
            two = struct('t', L.t, 's', L.s2, 'stage', {'1', '2'}, 'id', {'stage1', 'stage2'}, 'tag', {'1', '2'});
            e = gbd.arch.entries.bearings('layout.bearings', txt, two, cell(0, 4), {'in', L.inp}, L.prop, in);
            tc.verifyEqual({e.checks.quantity}, {'L_10,mis,1', 's_0,1', 'L_10,mis,2', 's_0,2', 'DN_in', 'DN_prop'});
            tc.verifyEqual(numel(unique(e.inputs.name)), height(e.inputs));
            tc.verifyEqual(numel(unique(e.outputs.name)), height(e.outputs));
            tc.verifyEqual(e.inputs.source{strcmp(e.inputs.name, 'd_s,1')}, 'iz: stage1');
            tc.verifyEqual(valueOf(e.outputs, 'R_in'), L.inp.R);
        end

        % ---- the steps every architecture run shares
        function testRecordStopsAtTheFirstFailedEntry(tc)
            % the entries are built and added in turn; the first one that fails a check
            % gives the message of its failure (its own, or the one naming its first
            % failed check), and the entries after it are neither built nor added
            entry = @(id, value) gbd.trace.entry(id, 'Adım', 'Step', 'y \ge 1', ...
                gbd.trace.inTable({'x', 1, '–', 'iz: a'}), gbd.trace.outTable({'y', value, '–'}), ...
                'ISO 6336-2:2019', 'ISO 6336-2:2019', gbd.trace.check('y', value, '>=', 1), '', '');
            never = @() error('BlocksTest:built', 'an entry after the failed one was built');
            rec = gbd.trace.Recorder();
            [ok, tr, en] = gbd.arch.entries.record(rec, {@() entry('a', 2), []; @() entry('b', 3), @() deal('x', 'y')});
            tc.verifyEqual({ok, tr, en}, {true, '', ''});
            tc.verifyEqual(rec.ids()', {'a', 'b'});
            rec = gbd.trace.Recorder();
            [ok, tr, en] = gbd.arch.entries.record(rec, {@() entry('a', 2), []
                                                         @() entry('b', 0), @() deal('neden', 'cause')
                                                         never, []});
            tc.verifyEqual({ok, tr, en}, {false, 'neden', 'cause'});
            tc.verifyEqual(rec.ids()', {'a', 'b'});
            rec = gbd.trace.Recorder();
            [ok, tr, en] = gbd.arch.entries.record(rec, {@() entry('c', 0), []; never, []});
            [tr_c, en_c] = gbd.trace.checkMessage(entry('c', 0));
            tc.verifyEqual({ok, tr, en}, {false, tr_c, en_c});
            tc.verifyEqual(rec.ids()', {'c'});
        end

        function testApplyShowsADesignAndNamesIt(tc)
            % the selection of pick, the design the entries of a run describe and the
            % source text of its tooth counts: the selected design; when a limit leaves
            % none, the lightest design of the set that limit received, named after the
            % limit (the pitch line speed one by the row the run gives, after the stage
            % entries that check it); the message of an empty selection
            key = @(m, v, a) struct('mass', m, 'ratio', 6, 'ratio_err', 0, 'hunt', true, 'v', v, ...
                'v_max', 100, 'offset', a);
            D = struct('key', {key(60, 50, 120), key(50, 150, 110), key(55, 50, 100)}, 'id', {1, 2, 3});
            T = gbd.ui.str('tr');
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            [sel, L, source, empty] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            [best, best_N, keep, why] = gbd.arch.select.pick(D, [1 1 2], lim, 2);
            tc.verifyEqual(sel, struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why));
            tc.verifyEqual({L.id, source}, {3, T.label_selected});        % the 50 kg design runs too fast
            [tr, en] = empty();
            [tr_e, en_e] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifyEqual({tr, en}, {tr_e, en_e});
            lim.m_max = 40;                                               % the mass limit removes all
            [~, L, source] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            tc.verifyEqual({L.id, source}, {2, T.label_lightest});
            lim.m_max = 100;
            for plv = {'label_lightest_plv', 'label_lightest_plv_stage1'}  % the speed removes the rest
                [~, L, source] = gbd.arch.select.apply(D(2), 1, 1, lim, plv{1});
                tc.verifyEqual({L.id, source}, {2, T.(plv{1})});
            end
            tc.verifySubstring(T.label_lightest_plv_stage1, 'iz: stage1)');
            lim.offset_min = 130;                                         % the offset removes the rest
            [sel, L, source] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            tc.verifyEqual(sel.why, struct('mass', 0, 'plv', 1, 'offset', 2));
            tc.verifyEqual({L.id, source}, {3, T.label_lightest_offset});
        end
    end
end

function D = withKeys(D, in)
% The legacy designs with the design key of M1 (gbd.arch.catalog).
for k = 1:numel(D)
    L = D(k);
    D(k).key = struct('mass', L.mass.total, 'ratio', L.t.i, 'ratio_err', abs(L.t.i / in.i_target - 1), ...
        'hunt', L.t.hunt_sp && L.t.hunt_pr, 'v', [L.s1.r.v, L.s2.r_sp.v], 'v_max', [200 100], ...
        'offset', L.s1.g.a);
end
end
