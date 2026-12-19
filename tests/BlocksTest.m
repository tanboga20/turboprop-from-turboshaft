classdef BlocksTest < matlab.unittest.TestCase
%BLOCKSTEST The blocks the architectures are built from, each against the legacy code or a hand case.
%   The class setup runs the legacy search of the study once, rgb_search(rgb_inputs()).
%   The tests cover the shared input mapping (gbd.arch.baseInputs), the stage sizing (and
%   why no module passes a stage) and the tooth sets of a planetary stage
%   (gbd.arch.stage), the beam and the three shafts (with the check at the largest
%   diameter of a shaft no diameter carries; gbd.arch.layout), the order, the selection
%   with its limits and the messages (gbd.arch.select: the mass limit that removes every
%   design, the causes with the best value of the most frequent one, the readings), the
%   trace entry builders and the notes they add (gbd.arch.entries) and the two limits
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
            tc.verifyEqual(fieldnames(x)', {'M', 'F_a', 'n', 'L', 'sh', 'n_cr', 'ncr_ok'});
            tc.verifyEqual([x.M, x.F_a, x.n, x.L], [0, 0, n, L]);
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
            % one function gives the helix angle of the first-stage tooth choice
            tc.verifyEqual(gbd.arch.stage.helixAngle('helical'), in.beta1);
            tc.verifyEqual(gbd.arch.stage.helixAngle("spur"), 0);
            tc.verifyError(@() gbd.arch.stage.helixAngle('bevel'), 'gbd:arch:tooth');
            for f = {'+m1/toLegacyInputs.m', '+stage/parallelSize.m'}
                src = fileread(fullfile(fileparts(fileparts(mfilename('fullpath'))), '+gbd', '+arch', f{1}));
                tc.verifySubstring(src, 'gbd.arch.stage.helixAngle(', f{1});
                tc.verifyFalse(contains(src, 'gbd:arch:tooth'''), f{1});      % no error of its own
            end
            % the planetary stage of the study: 39/31/101, N = 5, at the sun torque and speed
            set = gbd.arch.stage.planetarySets(struct('zs', 39, 'zp', 31), [2 10], 5, in.tip_clear_min);
            tc.assertNumElements(set, 1);
            s = gbd.arch.stage.planetarySize(set, in.T_PT * L.t.u1, in.n_PT / L.t.u1, in);
            tc.verifyTrue(isequaln(s, size_stage2(L.t, in)));
            tc.verifyTrue(isequaln(s, L.s2));
            % the module loop of size_stage2 the help cites stands at those lines
            lines = splitlines(fileread(which('size_stage2')));
            tc.verifyEqual(strtrim(lines([20 29]))', {'for m = in.modules', 'end'});
            root = fileparts(fileparts(mfilename('fullpath')));
            for f = {fullfile('+gbd', '+arch', '+stage', 'planetarySize.m'), fullfile('tests', 'M1Test.m')}
                src = fileread(fullfile(root, f{1}));
                tc.verifySubstring(src, 'size_stage2.m:20-29', f{1});
                tc.verifyFalse(contains(src, ['size_stage2.m:' '52-64']), f{1});
            end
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
            tc.verifySubstring(en, ['the minimum axis offset removed 3 (offset_min = 200.00 mm; the largest axis offset ' ...
                'among the designs within the mass and pitch line speed limits is 100.00 mm)']);
            tc.verifySubstring(en, 'the mass limit removed 1 (the gearbox mass limit m_max = 100.00 kg; the lightest valid design is 50.00 kg)');
            % the speed number is that of the one design the speed limit removed (210/200),
            % not of a design that passes it (100/200)
            tc.verifySubstring(en, ['the pitch line speed limit removed 1 (among the designs within the mass limit that it removed, the nearest to it has v = 210 m/s, v_max = 200 m/s, ' ...
                'v/v_max = 1.05)']);
            tc.verifySubstring(tr, ['çevre hızı sınırı 1 tasarımı eledi (kütle sınırı içinde bu sınırın eledikleri arasında sınıra en yakın olanında v = 210 m/s, v_max = 200 m/s, ' ...
                'v/v_max = 1,05)']);
            tc.verifyFalse(contains(en, '0.50') || contains(tr, '0,50'));
            tc.verifySubstring(en, 'of 5 valid designs');
            tc.verifySubstring(tr, '200,00 mm'); tc.verifySubstring(tr, '(offset_min = 200,00 mm;');
            at = cellfun(@(part) strfind(en, part), {'the mass limit removed', ...
                'the pitch line speed limit removed', 'the minimum axis offset removed'});
            tc.verifyTrue(issorted(at, 'strictascend'));          % in the order of the filters
            % a mass limit below every design: the lightest valid design is shown, and the
            % message says that the mass limit cannot be met and how many of the designs
            % it removed the later limits remove too: two run above their pitch line
            % speed limit (300 and 210 m/s against 200 m/s); no offset is asked for
            lim = struct('m_max', 40, 'select_band', 0.5, 'offset_min', NaN);
            [best, ~, ~, why, shown] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            tc.verifyEmpty(best); tc.verifyEqual({why.mass, why.plv, why.offset, shown}, {5, 0, 0, 1});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifyEqual(en, ['The mass limit cannot be met: it removed all 5 valid designs ' ...
                '(the gearbox mass limit m_max = 40.00 kg; the lightest valid design is 50.00 kg); 2 of them also exceed ' ...
                'the pitch line speed limit. No valid design is within the limit; raise the gearbox mass limit or ' ...
                'change the inputs (the mass model is rough, see the mass step).']);
            tc.verifyEqual(tr, ['Kütle sınırı sağlanamıyor: sınır 5 geçerli tasarımın hepsini eledi ' ...
                '(dişli kutusu kütle üst sınırı m_max = 40,00 kg; en hafif geçerli tasarım 50,00 kg); bunlardan 2 tasarım çevre ' ...
                'hızı sınırını da aşıyor. Sınırın altında geçerli tasarım yok; dişli kutusu kütle üst sınırını ' ...
                'artırın ya da girdileri değiştirin (kütle modeli kabadır, mass adımına bakın).']);
            % with an offset asked for, the designs below it are counted as well (all five
            % are below 120 mm, the two above the speed limit too)
            lim.offset_min = 120;
            [~, ~, ~, why] = gbd.arch.select.pick(D, [1 1 2 2 2], lim, 3);
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(en, ['; 2 of them also exceed the pitch line speed limit and 5 of them ' ...
                'are also below the minimum axis offset.']);
            tc.verifySubstring(tr, ['; bunlardan 2 tasarım çevre hızı sınırını da aşıyor ve 5 tasarım ' ...
                'en küçük eksen kaçıklığının da altında kalıyor.']);
            % the designs of the speed limit alone: none of them below an offset
            D1 = D([2 3]);
            lim.offset_min = 50;
            [~, ~, ~, why] = gbd.arch.select.pick(D1, [1 1], lim, 1);
            [~, en] = gbd.arch.select.emptyMessage(D1, why, lim);
            tc.verifySubstring(en, '(the gearbox mass limit m_max = 40.00 kg; the lightest valid design is 60.00 kg); 2 of them also exceed');
            tc.verifyFalse(contains(en, 'offset'));             % a later limit that removes none is left out
            % one design only, which a later limit removes as well: its own wording, with
            % no count and no lightest among one
            [~, ~, ~, why] = gbd.arch.select.pick(D(2), 1, lim, 1);
            [tr, en] = gbd.arch.select.emptyMessage(D(2), why, lim);
            tc.verifyEqual(en, ['The mass limit cannot be met: it removed the one valid design ' ...
                '(the gearbox mass limit m_max = 40.00 kg; that design is 120.00 kg); the design also exceeds the pitch ' ...
                'line speed limit. No valid design is within the limit; raise the gearbox mass limit or change the ' ...
                'inputs (the mass model is rough, see the mass step).']);
            tc.verifyEqual(tr, ['Kütle sınırı sağlanamıyor: sınır tek geçerli tasarımı eledi ' ...
                '(dişli kutusu kütle üst sınırı m_max = 40,00 kg; bu tasarım 120,00 kg); tasarım çevre hızı sınırını da aşıyor. ' ...
                'Sınırın altında geçerli tasarım yok; dişli kutusu kütle üst sınırını artırın ya da girdileri ' ...
                'değiştirin (kütle modeli kabadır, mass adımına bakın).']);
            lim.offset_min = 500;
            [~, ~, ~, why] = gbd.arch.select.pick(D(2), 1, lim, 1);
            [tr, en] = gbd.arch.select.emptyMessage(D(2), why, lim);
            tc.verifySubstring(en, ['; the design also exceeds the pitch line speed limit and is below ' ...
                'the minimum axis offset. ']);
            tc.verifySubstring(tr, ['; tasarım çevre hızı sınırını da aşıyor ve en küçük eksen kaçıklığının ' ...
                'da altında kalıyor. ']);
            for t = {tr, en}
                tc.verifyFalse(contains(t{1}, ' 1 ') || contains(t{1}, 'lightest') || contains(t{1}, 'en hafif'), t{1});
            end
            % one design within the later limits: nothing after the masses
            [~, ~, ~, why] = gbd.arch.select.pick(D(1), 1, struct('m_max', 40, 'select_band', 0.5, ...
                'offset_min', NaN), 1);
            [tr, en] = gbd.arch.select.emptyMessage(D(1), why, struct('m_max', 40, 'select_band', 0.5, ...
                'offset_min', NaN));
            tc.verifySubstring(en, 'that design is 50.00 kg). No valid design');
            tc.verifySubstring(tr, 'bu tasarım 50,00 kg). Sınırın altında');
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

        function testMassMessageTellsTheLimitFromTheLightest(tc)
            % two decimals that keep the limit and the lightest mass apart where the
            % nearest values would read equal: m_max_kg = 78.5195 kg below the lightest
            % design of 78.51973 kg reads 78,51 against 78,52 (the limit rounded down,
            % the lightest up), not 78,52 against 78,52; a limit above the lightest is
            % rounded up and the lightest down, so that the lightest never reads above a
            % limit it meets. Values that read apart anyway are rounded to the nearest
            key = @(m, v) struct('mass', m, 'ratio', 10, 'ratio_err', 0, 'hunt', true, 'v', v, ...
                'v_max', 100, 'offset', NaN);
            D = struct('key', {key(78.51973, 50), key(80.2, 50)});
            lim = struct('m_max', 78.5195, 'select_band', 0.5, 'offset_min', NaN);
            [~, ~, ~, why] = gbd.arch.select.pick(D, [1 1], lim);
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(tr, '(dişli kutusu kütle üst sınırı m_max = 78,51 kg; en hafif geçerli tasarım 78,52 kg)');
            tc.verifySubstring(en, '(the gearbox mass limit m_max = 78.51 kg; the lightest valid design is 78.52 kg)');
            % the mass limit removes one of three designs, the pitch line speed limit the
            % two left: the lightest valid design (78.5197 kg) is within the limit of
            % 78.5199 kg, and it reads so
            D = struct('key', {key(78.5197, 150), key(78.5197, 150), key(80.2, 50)});
            lim.m_max = 78.5199;
            [~, ~, ~, why] = gbd.arch.select.pick(D, [1 1 1], lim);
            tc.assertEqual({why.mass, why.plv}, {1, 2});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(tr, 'kütle sınırı 1 tasarımı eledi (dişli kutusu kütle üst sınırı m_max = 78,52 kg; en hafif geçerli tasarım 78,51 kg)');
            tc.verifySubstring(en, 'the mass limit removed 1 (the gearbox mass limit m_max = 78.52 kg; the lightest valid design is 78.51 kg)');
            % two values that read apart anyway are rounded to the nearest: a typed limit
            % of 78.511 kg above the lightest design of 78 kg reads 78,51, not 78,52
            D = struct('key', {key(78, 150), key(80.2, 50)});
            lim.m_max = 78.511;
            [~, ~, ~, why] = gbd.arch.select.pick(D, [1 1], lim);
            tc.assertEqual({why.mass, why.plv}, {1, 1});
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(tr, '(dişli kutusu kütle üst sınırı m_max = 78,51 kg; en hafif geçerli tasarım 78,00 kg)');
            tc.verifySubstring(en, '(the gearbox mass limit m_max = 78.51 kg; the lightest valid design is 78.00 kg)');
            % and below every design: 40.006 against 80.204 kg reads 40,01 against 80,20
            D = struct('key', {key(80.204, 50), key(81, 50)});
            lim.m_max = 40.006;
            [~, ~, ~, why] = gbd.arch.select.pick(D, [1 1], lim);
            [tr, en] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifySubstring(tr, '(dişli kutusu kütle üst sınırı m_max = 40,01 kg; en hafif geçerli tasarım 80,20 kg)');
            tc.verifySubstring(en, '(the gearbox mass limit m_max = 40.01 kg; the lightest valid design is 80.20 kg)');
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
            tc.verifySubstring(en, ['the minimum axis offset removed 2 (offset_min = 150.00 mm; the largest axis ' ...
                'offset among the designs within the mass and pitch line speed limits is 140.00 mm)']);
            tc.verifySubstring(tr, ['en küçük eksen kaçıklığı 2 tasarımı eledi (offset_min = 150,00 mm; kütle ve ' ...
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
            tc.verifySubstring(res.message, '(offset_min = 2.000,00 mm;');
            tc.verifySubstring(res.message, gbd.ui.fmt(a, 'tr', 'Decimals', 2));
            m = arrayfun(@(d) d.mass.total, tc.Legacy.designs);
            n = nnz(m <= 100);                                   % the designs within the mass limit
            tc.verifySubstring(res.message_en, sprintf('the minimum axis offset removed %s', gbd.ui.fmt(n, 'en')));
            % every entry before the selection passes; the selection has no design, so it
            % has no band check m_total <= m_min + Δm either (no values to check)
            E = res.trace;
            tc.verifyTrue(all(arrayfun(@(e) all([e.checks.pass]), E(1:end - 1))));
            sel = E(end);
            tc.verifyEqual({sel.checks(~[sel.checks.pass]).quantity}, {'n_keep'});
            tc.verifyEqual({sel.checks.quantity}, {'n_within', 'n_keep'});
            tc.verifyEqual(cellfun(@(id) valueOf(sel.outputs, id), {'n_within', 'n_plv', 'n_offset', 'n_keep'}), [n 0 n 0]);
            tc.verifyEqual(valueOf(sel.inputs, 'offset_min'), 2000);
            tc.verifyTrue(isnan(valueOf(sel.outputs, 'z_1')));
            % the design shown is the lightest valid one, and its tooth counts say so
            tc.verifyEqual(valueOf(entryOf(E, 'mass').outputs, 'm_total'), min(m));
            tc.verifyEqual(entryOf(E, 'stage1').inputs.source{1}, ...
                'sınırlar içindeki en hafif tasarım (en küçük eksen kaçıklığının altında; iz: select)');
            verifyTraceTexts(tc, E);
        end

        % ---- messages
        function testNoSetMessageKeepsTheTextOfM1(tc)
            rules = struct('set_tr', '(z_1, z_2, z_s, z_p, N)', 'set_en', '(z_1, z_2, z_s, z_p, N)', ...
                'tr', {{'oran penceresinden', 'birinci kademe hunting kuralından', 'montaj kuralından', ...
                'planet boşluğu kuralından'}}, 'en', {{'the ratio window', 'the first-stage hunting rule', ...
                'the assembly rule', 'the planet gap rule'}});
            % the window with three decimals, rounded inward as the parameter model and the
            % screening write it: a ratio entered as shown is inside it
            [tr, en] = gbd.arch.select.noSetMessage('M1', 100 / 3, 5, rules, [1234 56 7 0], [6.933 37.156]);
            tc.verifyEqual(tr, ['Hedef oran i = 33,33 için M1''de bütün diş sayısı kurallarını sağlayan takım yok. ' ...
                'Planet sayıları 5; her planet sayısı için ayrı sayılan (z_1, z_2, z_s, z_p, N) ' ...
                'takımlarından oran penceresinden 1.234, birinci kademe hunting kuralından 56, montaj ' ...
                'kuralından 7, planet boşluğu kuralından 0 takım geçti. Planet sayılarını ya da hedef ' ...
                'oranı değiştirin. M1''in izinli oran aralığı: 6,933 – 37,156.']);
            tc.verifyEqual(en, ['No tooth set of M1 meets every tooth-count rule for the target ratio ' ...
                'i = 33.33. Planet counts 5; of the (z_1, z_2, z_s, z_p, N) sets, counted once for ' ...
                'each planet count, 1,234 pass the ratio window, 56 the first-stage hunting rule, 7 the ' ...
                'assembly rule and 0 the planet gap rule. Change the planet counts or the target ' ...
                'ratio. Allowed ratio range of M1: 6.933 – 37.156.']);
            [~, en] = gbd.arch.select.noSetMessage('M1', 7, 5, rules, [1 1 1 0], [6.93349 37.15649]);
            tc.verifySubstring(en, 'Allowed ratio range of M1: 6.934 – 37.156.');          % inward, not to the nearest
            % another code takes its own case endings; several planet counts are listed
            rules = struct('set_tr', '(z_s, z_p, N)', 'set_en', '(z_s, z_p, N)', ...
                'tr', {{'oran penceresinden', 'planet boşluğu kuralından'}}, ...
                'en', {{'the ratio window', 'the planet gap rule'}});
            [tr, en] = gbd.arch.select.noSetMessage('M4', 9.5, [3 4], rules, [12 0], [2.566 10]);
            tc.verifySubstring(tr, 'i = 9,50 için M4''te'); tc.verifySubstring(tr, 'M4''ün izinli oran aralığı: 2,566 – 10.');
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
            % the count of the causes, each set with the reading of its cause: the message
            % gives the causes by count (equal counts in the order of the count's fields),
            % then the best value the most frequent one reaches against its limit, then
            % the window with three decimals
            c = gbd.arch.select.countCause({'stage1_gears', 'stage2_gears', 'stage2_gap', 'stage2_L10', ...
                'stage2_s0', 'shaft', 'DN', 'critical'});
            tc.verifyEqual(c.stage2_L10, struct('n', 0, 'best', []));
            for k = 1:1200
                c = gbd.arch.select.countCause(c, 'stage2_L10', ...
                    gbd.arch.select.reading({'L_10,mis', 2000 + k / 10, '>=', 12000, 'h'}));
                c = gbd.arch.select.countCause(c, 'DN', gbd.arch.select.reading({'DN', 2.1e6, '<=', 2e6, 'mm·rpm'}, 'in'));
            end
            for k = 1:3
                c = gbd.arch.select.countCause(c, 'stage1_gears', ...
                    gbd.arch.select.reading({'S_H', 1.1, '>=', 1.2, '–'; 'S_F,1', 1.4, '>=', 1.5, '–'}));
            end
            c = gbd.arch.select.countCause(c, 'critical', ...
                gbd.arch.select.reading({'n_crit', 4500, '>=', 4800, 'rpm'}, 'prop'));
            tc.verifyEqual([c.stage2_L10.n, c.stage2_L10.best.value], [1200 2120]);      % the best of its sets
            [tr, en] = gbd.arch.select.causes('M1', c, [6.933 37.156]);
            tc.verifyEqual(en, ['M1: 2,404 tooth sets found, but none gives a valid design. Causes (with ' ...
                'the number of sets): the second stage passes with no module (planet bearing life): 1,200; ' ...
                'a main bearing exceeds the DN limit: 1,200; the first stage passes with no module (gear ' ...
                'safety factors): 3; a shaft misses the critical speed margin: 1. Best value of the ' ...
                'dominant cause: L_10,mis = 2,120 h < 12,000 h. Allowed ratio range of M1: 6.933 – 37.156.']);
            tc.verifyEqual(tr, ['M1: 2.404 diş takımı bulundu, ancak hiçbiri geçerli bir tasarım vermedi. ' ...
                'Nedenler (takım sayısıyla): ikinci kademe hiçbir modülle geçmiyor (planet rulmanı ömrü): ' ...
                '1.200; bir ana rulmanda DN sınırı aşılıyor: 1.200; birinci kademe hiçbir modülle geçmiyor ' ...
                '(dişli emniyet katsayıları): 3; bir milde kritik hız payı sağlanmıyor: 1. Baskın nedenin ' ...
                'en iyi değeri: L_10,mis = 2.120 h < 12.000 h. İzinli oran aralığı (M1): 6,933 – 37,156.']);
            % a shaft named in the words of each language; a value rounded away from its
            % limit, so that it never reads as meeting it (down below a lower limit, up
            % above an upper one); the causes of a one-stage architecture
            c = gbd.arch.select.countCause({'stage_gears', 'stage_gap', 'stage_L10', 'stage_s0', 'shaft', 'DN', 'critical'});
            c = gbd.arch.select.countCause(c, 'shaft', gbd.arch.select.reading({'n_f', 1.62, '>=', 1.5, '–'; ...
                'n_y', 0.85, '>=', 1, '–'; 'n_u', 0.5666, '>=', 1, '–'}, 'prop'));
            [tr, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            tc.verifySubstring(en, 'a shaft finds no diameter up to the largest one: 1. Best value of the dominant cause: propeller shaft, n_u = 0.5666 < 1.');
            tc.verifySubstring(tr, 'bir mil için en büyük çapa kadar uygun çap yok: 1. Baskın nedenin en iyi değeri: pervane mili, n_u = 0,5666 < 1.');
            tc.verifyTrue(endsWith(en, 'Allowed ratio range of M4: 2.566 – 10.'), en);
            c = gbd.arch.select.countCause(c, 'stage_L10', gbd.arch.select.reading({'L_10,mis', 11999.7, '>=', 12000, 'h'}));
            c = gbd.arch.select.countCause(c, 'stage_L10', gbd.arch.select.reading({'L_10,mis', 9000, '>=', 12000, 'h'}));
            [~, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            tc.verifySubstring(en, ['the stage passes with no module (planet bearing life): 2; a shaft finds no ' ...
                'diameter up to the largest one: 1. Best value of the dominant cause: L_10,mis = 11,999 h < 12,000 h.']);
            c = gbd.arch.select.countCause({'DN', 'stage_s0', 'stage_gap'});
            c = gbd.arch.select.countCause(c, 'DN', gbd.arch.select.reading({'DN', 2.1e6, '<=', 2e6, 'mm·rpm'; ...
                'DN', 2000000.4, '<=', 2e6, 'mm·rpm'}, {'in', 'mid'}));
            c = gbd.arch.select.countCause(c, 'stage_s0', gbd.arch.select.reading({'s_0', 1.9, '>=', 2, '–'}));
            c = gbd.arch.select.countCause(c, 'stage_gap', gbd.arch.select.reading({'g_post', 12.6, '>=', 15, 'mm'}));
            [tr, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            tc.verifySubstring(en, ['a main bearing exceeds the DN limit: 1; the stage passes with no module (planet ' ...
                'bearing static safety): 1; the stage passes with no module (planet gap): 1. Best value of the ' ...
                'dominant cause: input shaft, DN = 2,100,000 mm·rpm > 2,000,000 mm·rpm.']);
            tc.verifySubstring(tr, ['kademe hiçbir modülle geçmiyor (planet rulmanı statik emniyeti): 1; kademe ' ...
                'hiçbir modülle geçmiyor (planet boşluğu): 1. Baskın nedenin en iyi değeri: giriş mili, ' ...
                'DN = 2.100.000 mm·rpm > 2.000.000 mm·rpm.']);
            c = gbd.arch.select.countCause({'DN'});
            c = gbd.arch.select.countCause(c, 'DN', gbd.arch.select.reading({'DN', 2000000.4, '<=', 2e6, 'mm·rpm'}, 'mid'));
            [~, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            tc.verifySubstring(en, 'intermediate shaft, DN = 2,000,001 mm·rpm > 2,000,000 mm·rpm.');
            % a limit that is no round number is rounded away from the value as well:
            % 2060.42 rpm against 2060.44 rpm reads 2,060.4 against 2,060.5, not equal
            c = gbd.arch.select.countCause({'critical'});
            c = gbd.arch.select.countCause(c, 'critical', gbd.arch.select.reading({'n_crit', 2060.42, '>=', 2060.44, 'rpm'}, 'in'));
            [tr, en] = gbd.arch.select.causes('M4', c, [2.566 10]);
            tc.verifySubstring(en, 'input shaft, n_crit = 2,060.4 rpm < 2,060.5 rpm.');
            tc.verifySubstring(tr, 'giriş mili, n_crit = 2.060,4 rpm < 2.060,5 rpm.');
            tc.verifyError(@() gbd.arch.select.countCause(c, 'weather', c.critical.best), 'gbd:arch:cause');
            tc.verifyError(@() gbd.arch.select.causes('M1', struct('weather', struct('n', 1, 'best', [])), [1 2]), ...
                'gbd:arch:cause');
        end

        function testCausesOfTheOffsetLayout(tc)
            % the causes of M3's layout: offset_min_mm above the largest offset its rules
            % reach names the input by its label with its value, rounded up, and that
            % offset, the best of its pairs rounded down, as the value to decrease it to
            % (the dictionary row cause_offset), whichever cause is the most frequent, and
            % no best value of its own; an idler's tip nearer than c_min to a shaft
            % reads as the shaft in words and the nearer clearance
            noun = struct('tr', 'takım çifti', 'en', 'pairs of tooth sets', 'en_one', 'pair of tooth sets', ...
                'by_tr', 'çift sayısıyla', 'by_en', 'with the number of pairs');
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'offset_min_mm'));
            c = gbd.arch.select.countCause({'layout', 'offset', 'tip'});
            c = gbd.arch.select.countCause(c, 'offset', gbd.arch.select.reading({'e', 512.3456, '>=', 700, 'mm'}));
            c = gbd.arch.select.countCause(c, 'offset', gbd.arch.select.reading({'e', 699.999, '>=', 700, 'mm'}));
            c = gbd.arch.select.countCause(c, 'layout');
            [tr, en] = gbd.arch.select.causes('M3', c, [4 25], noun);
            tc.verifyEqual(en, ['M3: 3 pairs of tooth sets found, but none gives a valid design. Causes (with the ' ...
                'number of pairs): the axis offsets that meet the clearance, angle and phasing rules lie below ' ...
                'the minimum axis offset: 2; no axis offset meets the clearance, angle and phasing rules: ' ...
                '1. ' d.label_en ' = 700.00 mm → decrease it: at most 699.99 mm (the largest axis offset that ' ...
                'meets the clearance, angle and phasing rules). Allowed ratio range of M3: 4 – 25.']);
            tc.verifyEqual(tr, ['M3: 3 takım çifti bulundu, ancak hiçbiri geçerli bir tasarım vermedi. Nedenler ' ...
                '(çift sayısıyla): boşluk, açı ve fazlama kurallarını sağlayan eksen kaçıklıkları ' ...
                'en küçük eksen kaçıklığının altında: 2; boşluk, açı ve fazlama kurallarını sağlayan bir ' ...
                'eksen kaçıklığı yok: 1. ' d.label_tr ' = 700,00 mm → düşürün: en çok 699,99 mm (boşluk, açı ve ' ...
                'fazlama kurallarını sağlayan en büyük eksen kaçıklığı). İzinli oran aralığı (M3): 4 – 25.']);
            % another cause the most frequent: its best value, then the advice
            for k = 1:3
                c = gbd.arch.select.countCause(c, 'tip', gbd.arch.select.reading({'c_2,prop', 0.5 + k / 10, ...
                    '>=', 1, '–'; 'c_3,in', 1.4, '>=', 1, '–'}, {'prop'; 'in'}));
            end
            [tr, en] = gbd.arch.select.causes('M3', c, [4 25], noun);
            tc.verifySubstring(en, ['the axis offsets that meet the clearance, angle and phasing rules lie below ' ...
                'the minimum axis offset: 2; no axis offset meets the clearance, angle and phasing rules: ' ...
                '1. Best value of the dominant cause: propeller shaft, c_2,prop = 0.8 < 1. ' d.label_en ...
                ' = 700.00 mm']);
            tc.verifySubstring(en, ['Causes (with the number of pairs): a gear''s tip comes nearer than ' ...
                'c_min to a shaft or bearing that it passes: 3;']);
            tc.verifySubstring(tr, ['bir dişlinin diş başıyla yanından geçen mil ya da rulman arasında c_min ' ...
                'boşluk kalmıyor: 3;']);
            tc.verifySubstring(tr, 'Baskın nedenin en iyi değeri: pervane mili, c_2,prop = 0,8 < 1. ');
            % the pinion's clearance the nearer one: the input shaft
            c = gbd.arch.select.countCause({'tip'});
            c = gbd.arch.select.countCause(c, 'tip', gbd.arch.select.reading({'c_2,prop', 1.6, '>=', 1, '–'; ...
                'c_3,in', 0.25, '>=', 1, '–'}, {'prop'; 'in'}));
            [~, en] = gbd.arch.select.causes('M3', c, [4 25], noun);
            tc.verifySubstring(en, 'Best value of the dominant cause: input shaft, c_3,in = 0.25 < 1.');
        end

        function testReadingIsTheCheckNearestItsLimit(tc)
            % of the checks given, the one with the smallest margin: value/limit for a
            % lower limit, limit/value for an upper one; the first of equal ones; a shaft
            % for every check or one for each
            r = gbd.arch.select.reading({'S_H', 1.1, '>=', 1.2, '–'; 'S_F,1', 1.2, '>=', 1.5, '–'; ...
                'DN', 2.2e6, '<=', 2e6, 'mm·rpm'});
            tc.verifyEqual(r, struct('name', 'S_F,1', 'value', 1.2, 'op', '>=', 'limit', 1.5, 'unit', '–', ...
                'shaft', '', 'margin', 0.8), 'AbsTol', 1e-15);
            r = gbd.arch.select.reading({'DN', 2.4e6, '<=', 2e6, 'mm·rpm'; 'DN', 2.5e6, '<=', 2e6, 'mm·rpm'}, {'in', 'mid'});
            tc.verifyEqual({r.value, r.shaft, r.margin}, {2.5e6, 'mid', 0.8});
            r = gbd.arch.select.reading({'n_f', 1, '>=', 2, '–'; 'n_u', 0.5, '>=', 1, '–'}, 'prop');
            tc.verifyEqual({r.name, r.shaft}, {'n_f', 'prop'});
            tc.verifyError(@() gbd.arch.select.reading({'x', 1, '==', 1, '–'}), 'gbd:arch:reading');
        end

        function testStageSizingSaysWhyNoModulePasses(tc)
            % a stage no module passes: the cause, the first of the post gap, the gear
            % ratings and the planet bearing (its life or its static safety) that every
            % module fails, and the best value of it reached, each recounted here module
            % by module with the legacy functions; a stage that passes is legacy's and
            % has no cause
            in = rgb_inputs(); L = tc.Legacy.best;                                     % 31/112, 39/31/101
            Ts = in.T_PT * L.t.u1;  ns = in.n_PT / L.t.u1;
            [s, why] = gbd.arch.stage.planetarySize(L.t, Ts, ns, in);
            tc.verifyTrue(isequaln(s, size_stage2(L.t, in)));
            tc.verifyEmpty(why);
            [s, why] = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'helical');
            tc.verifyTrue(isequaln(s, size_stage1(31, 112, in)));
            tc.verifyEmpty(why);
            % gear ratings: safety factors of 10 that no module reaches
            hard = in; hard.SH_min = 10; hard.SF_min = 10;
            [s, why] = gbd.arch.stage.planetarySize(L.t, Ts, ns, hard);
            tc.verifyEmpty(s); tc.verifyEmpty(size_stage2(L.t, hard));
            tc.verifyEqual(why.cause, 'gears');
            tc.verifyEqual(why.reading, bestGearReading(L.t, Ts, ns, hard), 'RelTol', 1e-12);
            [s, why] = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, hard, 'helical');
            tc.verifyEmpty(s); tc.verifyEmpty(size_stage1(31, 112, hard));
            tc.verifyEqual(why.cause, 'gears');
            tc.verifyEqual(why.reading, bestParallelReading(31, 112, hard), 'RelTol', 1e-12);
            % the planet bearing: a life no bearing reaches, then a static safety
            long = in; long.L10_req = 1e7;
            [s, why] = gbd.arch.stage.planetarySize(L.t, Ts, ns, long);
            tc.verifyEmpty(s);
            tc.verifyEqual(why.cause, 'L10');
            [L10, ~] = bestBearing(L.t, Ts, ns, long);
            tc.verifyEqual(why.reading.name, 'L_10,mis');
            tc.verifyEqual([why.reading.value, why.reading.limit], [L10, 1e7], 'RelTol', 1e-12);
            safe = in; safe.s0_min = 1e3;
            [s, why] = gbd.arch.stage.planetarySize(L.t, Ts, ns, safe);
            tc.verifyEmpty(s);
            tc.verifyEqual(why.cause, 's0');
            [~, s0] = bestBearing(L.t, Ts, ns, safe);
            tc.verifyEqual([why.reading.value, why.reading.limit], [s0, 1e3], 'RelTol', 1e-12);
            % the post gap: no module leaves it; the best is that of the largest module
            wide = in; wide.post_gap_min = 1e3;
            [s, why] = gbd.arch.stage.planetarySize(L.t, Ts, ns, wide);
            tc.verifyEmpty(s);
            tc.verifyEqual(why.cause, 'gap');
            tc.verifyEqual({why.reading.name, why.reading.limit, why.reading.unit}, {'g_post', 1e3, 'mm'});
            tc.verifyEqual(why.reading.value, max(in.modules) * L.t.gap, 'RelTol', 1e-15);
        end

        function testShaftBlocksGiveTheirLargestDiameter(tc)
            % a shaft no diameter up to shaft_d_max carries: the block gives the check at
            % the largest diameter it tried, and its criterion nearest to its limit names
            % the shaft
            in = rgb_inputs();
            heavy = in; heavy.M_gyro = 1e6;
            [prop, top] = gbd.arch.layout.propShaft(heavy);
            tc.verifyEmpty(prop);
            M_lim = heavy.m_prop * heavy.nz_gyro * heavy.g * heavy.prop_overhang / 1e3 + heavy.M_gyro;
            M_alt = heavy.M_1P + heavy.m_prop * heavy.g * heavy.prop_overhang / 1e3;
            tc.verifyEqual(top, shaft_check(200, 120, heavy.T_prop, M_alt, heavy.thrust, ...
                heavy.K_over * heavy.T_prop, M_lim, heavy.thrust, heavy), 'RelTol', 1e-12);
            r = gbd.arch.layout.shaftReading(top, 'prop', heavy);
            tc.verifyEqual({r.name, r.op, r.limit, r.shaft}, {'n_u', '>=', 1, 'prop'});
            tc.verifyEqual(r.value, top.n_ult);
            tc.verifyLessThan(r.margin, 1);
            [prop, top] = gbd.arch.layout.propShaft(in);
            tc.verifyNotEmpty(prop); tc.verifyEmpty(top);
            [x, top] = gbd.arch.layout.quillShaft(1e7, 8000, 180, 2.5, in);
            tc.verifyEmpty(x);
            tc.verifyEqual(top, shaft_check(200, 120, 1e7, 0, 0, in.K_over * 1e7, 0, 0, in), 'RelTol', 1e-12);
            loads = struct('x', 50, 'F1', 1000, 'F2', 500, 'C1', 0, 'C2', 0);
            [x, top] = gbd.arch.layout.gearShaft(loads, 0, 1e7, 8000, 100, struct('x', 50, 'm', 1), in);
            tc.verifyEmpty(x);
            B = gbd.arch.layout.beam(100, loads);
            tc.verifyEqual(top, shaft_check(200, 120, 1e7, B.M, 0, in.K_over * 1e7, in.K_over * B.M, 0, in), 'RelTol', 1e-12);
        end

        % ---- trace entries
        function testStageEntriesCheckThePitchLineSpeed(tc)
            % the stage builders add v <= v_max as their last check, and it fails on a
            % design above the limit
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            lead = {'z_1', L.t.z1, '–', 'iz: select'};
            % the source of the limit, the one every run and the select entry give it,
            % and the English the English page shows for it
            tc.verifyEqual(gbd.arch.entries.plvSource(), 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a');
            tc.verifyEqual(gbd.arch.entries.plvSource(), gbd.ui.str('srcnote_32', 'tr'));
            tc.verifyEqual(gbd.ui.str('srcnote_32', 'en'), 'NASA RP-1152, Table 1, PDF p. 9, footnote a');
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', gbd.arch.entries.plvSource());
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
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, L.s2, L.mid.n, in, opt);
            row = e.inputs(end, :);
            tc.verifyEqual({row.name{1}, row.value{1}, row.unit{1}, row.source{1}}, ...
                {'v_max,2', 100, 'm/s', 'NASA RP-1152, Tablo 1, PDF s. 9, dipnot a'});
            c = e.checks(end);
            tc.verifyEqual({c.quantity, c.value, c.op, c.limit, c.pass}, {'v_sp', L.s2.r_sp.v, '<=', 100, true});
            opt.v_max = 1;
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, L.s2, L.mid.n, in, opt);
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'v_sp'});
        end

        function testStageEntriesStateTheirAssumptionsInTheGuide(tc)
            % a stage entry keeps the notes its architecture words; what the simplified
            % rating leaves out and the basis of its fixed K_v and K_Hβ are assumptions,
            % which its guide states (a planetary stage the basis of its K_Hβ in the
            % torsion of the sun); a stage on the floor of its search ranges (its tooth
            % count the smallest of its range, its module the smallest of the list) with
            % its safety factors above their minima says in its notes and in its guide that
            % the ranges set its size
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', 'Not.', 'note_en', 'Note.');
            lead = {'z_1', 25, '–', 'iz: select'};
            s = gbd.arch.stage.parallelSize(25, 92, in.T_PT / 2, in.n_PT, in, 'helical');   % half the study's torque
            tc.assertEqual(s.mn, in.modules(1));
            half = in; half.T_PT = in.T_PT / 2;
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, half, opt);
            tc.verifyEqual({e.note_tr, e.note_en}, {'Not.', 'Note.'});
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), ['K_v = 1,1 ve K_Hα = 1 sabit değerlerdir: ' ...
                'dişlilerin yaklaşık ISO 1328-1 4. hassasiyet sınıfında, tasarlanmış diş başı düzeltmesiyle (tip relief)']);
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), 'Yenme (scuffing), mikro çukurlaşma');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), ...
                'K_Hβ = 1.15 is a fixed value: it assumes a verified contact pattern, or crowning with a helix');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'Scuffing, micropitting and flank fracture');
            opt.floor = struct('name', 'z_1', 'value', 25, 'min', 25);
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, half, opt);
            tc.verifyEqual(e.note_tr, ['Not. Kademe arama aralıklarının tabanındadır: ' ...
                'z_1 = 25 aralığının, m_n = 2 mm modül listesinin en küçüğüdür ve emniyet katsayıları en düşük ' ...
                'değerlerinin üstündedir; kademenin boyutunu dayanımı değil arama aralıkları belirler.']);
            tc.verifyEqual(e.note_en, ['Note. The stage sits on the floor of the search ranges: ' ...
                'z_1 = 25 is the smallest of its range and m_n = 2 mm the smallest module of the list, while ' ...
                'its safety factors are above their minima; the search ranges, not its strength, set the size ' ...
                'of the stage.']);
            tc.verifyTrue(any(contains(e.guide_tr.meaning, 'arama aralıklarının tabanındadır')));
            tc.verifyTrue(any(contains(e.guide_en.meaning, 'floor of the search ranges')));
            % off the floor: a tooth count above the smallest of its range, a larger
            % module, or a safety factor at its minimum
            opt.floor.min = 24;
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, half, opt);
            tc.verifyEqual(e.note_tr, 'Not.');
            tc.verifyFalse(any(contains(e.guide_en.meaning, 'floor')));
            opt.floor.min = 25;
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, setfield(half, 'modules', [1.5 half.modules]), opt); %#ok<SFLD>
            tc.verifyEqual(e.note_en, 'Note.');
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, setfield(half, 'SH_min', s.r.S_H), opt); %#ok<SFLD>
            tc.verifyEqual(e.note_en, 'Note.');
            % a planetary stage: the basis of its K_Hβ, and its floor by the sun and the
            % module m; an empty note of the architecture stays empty off the floor
            txt.note_tr = '';  txt.note_en = '';
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, L.s2, L.mid.n, in, opt);
            tc.verifyEqual({e.note_tr, e.note_en}, {'', ''});
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), ...
                'güneşin burulmasına göre tasarlanmış bir helis (diş yönü) düzeltmesi');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'a near-ideal contact pattern');
            smallest = setfield(in, 'modules', [L.s2.m, in.modules(in.modules > L.s2.m)]); %#ok<SFLD> its module the smallest
            opt.floor = struct('name', 'z_s', 'value', L.t.zs, 'min', L.t.zs);
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, L.s2, L.mid.n, smallest, opt);
            tc.verifySubstring(e.note_tr, sprintf('z_s = %d aralığının, m = %s mm modül listesinin en küçüğüdür', ...
                L.t.zs, gbd.ui.fmt(L.s2.m, 'tr')));
            tc.verifySubstring(e.note_en, sprintf('z_s = %d is the smallest of its range and m = %s mm the smallest', ...
                L.t.zs, gbd.ui.fmt(L.s2.m, 'en')));
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, L.s2, L.mid.n, in, opt);
            tc.verifyFalse(contains(e.note_en, 'floor'));
        end

        function testCriticalEntryStatesWhatThePropellerModelLeavesOut(tc)
            % the bending critical speed of the propeller shaft leaves out the diametral
            % inertia of the propeller: the guide states it among the assumptions of the
            % model, and the notes keep the architecture's words
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kritik hızlar', 'title_en', 'Critical speeds', 'formula_tex', 'n \ge n_{lim}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', 'Not.', 'note_en', 'Note.');
            e = gbd.arch.entries.critical('layout.critical', txt, cell(0, 4), cell(0, 3), L.prop, in);
            tc.verifyEqual({e.note_tr, e.note_en}, {'Not.', 'Note.'});
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), ['Pervanenin çapsal atalet momenti dışarıda ' ...
                'bırakılır: jiroskopik etki ve yörünge dönmesi (whirl) modellenmez.']);
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), ['on flexible bearings the forward critical ' ...
                'speed is lower.']);
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'DYN-05');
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
            % the roller ratio of each stage's planet bearing, each bearing its own stage
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), ['(L_w,1/D_w,1 = 6.4, L_w,2/D_w,2 = 6.4 in ' ...
                'these bearings)']);
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), ['(bu rulmanlarda L_w,1/D_w,1 = 6,4; ' ...
                'L_w,2/D_w,2 = 6,4)']);
            tc.verifySubstring(strjoin(e.guide_en.next, ' '), ['The criteria of each planet bearing have already ' ...
                'entered the module choice of its planetary stage.']);
        end

        function testSharedGuidesSayOnlyWhatTheyAreGiven(tc)
            % a builder's guide says only what follows from what it is given: the bearings
            % without a planetary stage or a gear shaft, the selection of one parallel stage
            % without an axis offset and the mass without planetary parts name no planet,
            % carrier, ring, sun, offset or first stage, in any part, in either language
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Adım', 'title_en', 'Step', 'formula_tex', 'x \le 1', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            none = struct('t', {}, 's', {}, 'stage', {}, 'id', {}, 'tag', {});
            E = gbd.arch.entries.bearings('layout.bearings', txt, none, cell(0, 4), cell(0, 2), L.prop, in);
            key = @(m, hunt) struct('mass', m, 'ratio', 12.9, 'ratio_err', 0.001, 'hunt', hunt, 'v', 40, ...
                'v_max', 100, 'offset', NaN);
            D = struct('key', {key(50, false), key(50.3, true), key(53, true)});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            [best, best_N, keep, why] = gbd.arch.select.pick(D, [1 1 1], lim, 1);
            sel = struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why);
            rows = {'z_1', 30, '–'; 'z_2', 100, '–'};
            E(2) = gbd.arch.entries.select('select', txt, 'geçerli tasarımlar', D, [1 1 1], {'N=1'}, lim, sel, rows, in);
            parts = {'m_pinion', 0.99, 'kg'; 'm_gear', 7.8, 'kg'};
            m = struct('shafts', 15, 'bearings', 7, 'housing', 15, 'accessory', 6, 'misc', 5.2, 'total', 57);
            E(3) = gbd.arch.entries.mass('mass', txt, {'d_1', 64, 'mm', 'iz: stage1'}, parts, m, ...
                {'a_1', 148, 'mm'}, in);
            banned = struct('tr', {{'planet', 'taşıyıcı', 'çember', 'güneş', 'kaçıklı', 'birinci kademe', ...
                'pimi', 'pimler', 'gruplar arasındaki'}}, 'en', {{'\<planet', '\<carrier', '\<rings?\>', ...
                '\<sun\>', '\<offset', 'first.stage', '\<pins?\>', 'between groups'}});
            for e = E
                for lang = {'tr', 'en'}
                    g = e.(['guide_' lang{1}]);
                    words = lower(strjoin(cellfun(@(p) strjoin(g.(p), ' '), fieldnames(g)', 'UniformOutput', false), ' '));
                    for w = banned.(lang{1})
                        tc.verifyEmpty(regexp(words, w{1}, 'match', 'once'), [e.id ' ' lang{1} ': ' w{1}]);
                    end
                end
            end
            % the bearings without a gear shaft say nothing of a gear shaft's reactions
            for lang = {'tr', 'en'}
                g = E(1).(['guide_' lang{1}]);
                words = strjoin(cellfun(@(p) strjoin(g.(p), ' '), fieldnames(g)', 'UniformOutput', false), ' ');
                for w = {'gear shaft', 'dişli mil', 'R_x', 'K_tr·R', 'F_a,x'}
                    tc.verifyFalse(contains(words, w{1}, 'IgnoreCase', true), [lang{1} ': ' w{1}]);
                end
            end
            % the selection of one stage names one pitch line speed limit; without the
            % hunting meshes of an architecture it names none: the designs in the band
            % differ in the hunting flag of the design key, which then decides; one group
            % gives no group sentence, a heavier design within the band its lever
            tc.verifySubstring(E(2).guide_en.purpose{1}, 'the pitch line speed limit of the stage');
            tc.verifySubstring(strjoin(E(2).guide_en.meaning, ' '), ['The band Δm = 0.5 kg and the hunting flag ' ...
                'of the design key decide the choice']);
            tc.verifySubstring(strjoin(E(2).guide_en.method, ' '), 'arg min (1 − h_k, |i_k/i_target − 1|, m_k)');
            tc.verifyFalse(contains(strjoin(E(2).guide_en.meaning, ' '), 'hunting preference'));
            % the same flag on every design in the band: hunting is not named
            D2 = struct('key', {key(50, true), key(50.3, true), key(53, false)});
            [best, best_N, keep, why] = gbd.arch.select.pick(D2, [1 1 1], lim, 1);
            sel2 = struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why);
            e = gbd.arch.entries.select('select', txt, 'geçerli tasarımlar', D2, [1 1 1], {'N=1'}, lim, sel2, rows, in);
            tc.verifyFalse(contains(strjoin([e.guide_en.purpose, e.guide_en.meaning], ' '), 'hunting'));
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), ['every design has the same hunting flag, so ' ...
                'that key does not separate them']);
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'arg min (|i_k/i_target − 1|, m_k)');
            tc.verifySubstring(strjoin(e.guide_tr.method, ' '), ['her tasarımın hunting bayrağı aynı olduğundan ' ...
                'bu anahtar tasarımları ayırmaz']);
            tc.verifySubstring(strjoin(E(2).guide_en.next, ' '), 'This is the last step of the run');
            % the hunting meshes the architecture names, each with its role
            txt.guide = struct('hunt', struct('symbol', {'', 'h_sp'}, 'tr', {'birinci kademe', 'güneş-planet'}, ...
                'en', {'first-stage', 'sun-planet'}, 'role', {'rule', 'preference'}), 'ranked', true);
            e = gbd.arch.entries.select('select', txt, 'geçerli tasarımlar', D, [1 1 1], {'N=1'}, lim, sel, rows, in);
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), ['Hunting teeth in the sun-planet mesh are a ' ...
                'preference, not a rule; in the first-stage mesh they are a rule (tooth-count rules).']);
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'arg min (1 − h_sp,k, |i_k/i_target − 1|, m_k)');
            tc.verifySubstring(strjoin(e.guide_tr.method, ' '), 'arg min (1 − h_sp,k; |i_k/i_target − 1|; m_k)');
            tc.verifySubstring(strjoin(e.guide_en.next, ' '), 'arch.select (Architecture selection)');
        end

        function testSelectionSaysWhatDecided(tc)
            % the lever of the selection names what decided: the hunting preference when a
            % preferred mesh separates the designs, the ratio error when it does; a rule
            % mesh alone gives the method no hunting key and states the rule; a preferred
            % mesh needs its symbol; the offset filter only with an offset limit
            in = rgb_inputs();
            txt = struct('title_tr', 'Seçim', 'title_en', 'Selection', 'formula_tex', 'x \le 1', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            key = @(m, hunt, err, a) struct('mass', m, 'ratio', 12.9, 'ratio_err', err, 'hunt', hunt, 'v', 40, ...
                'v_max', 100, 'offset', a);
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            prefer = struct('symbol', 'h_sp', 'tr', 'güneş-planet', 'en', 'sun-planet', 'role', 'preference');
            txt.guide = struct('hunt', prefer);
            lever = @(e, lang) e.(['guide_' lang]).meaning(contains(e.(['guide_' lang]).meaning, ...
                {'The band Δm', 'Seçimi bant'}));
            % the hunting branch
            e = selectOf(struct('key', {key(50, false, 0.001, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            tc.verifyEqual(lever(e, 'en'), {['The band Δm = 0.5 kg and the hunting preference decide the choice: ' ...
                'as the band narrows, the selected design approaches the lightest one.']});
            tc.verifyEqual(lever(e, 'tr'), {['Seçimi bant Δm = 0,5 kg ve hunting tercihi belirler: bant daraldıkça ' ...
                'seçilen tasarım en hafif tasarıma yaklaşır.']});
            % the ratio branch: both have hunting teeth, the heavier the smaller ratio error
            e = selectOf(struct('key', {key(50, true, 0.004, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            tc.verifyEqual(lever(e, 'en'), {['The band Δm = 0.5 kg and the ratio error decide the choice: as the ' ...
                'band narrows, the selected design approaches the lightest one.']});
            tc.verifyEqual(lever(e, 'tr'), {['Seçimi bant Δm = 0,5 kg ve oran hatası belirler: bant daraldıkça ' ...
                'seçilen tasarım en hafif tasarıma yaklaşır.']});
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['The selected design (50.3 kg) is heavier than ' ...
                'the lightest one (50 kg) but within the band, with a smaller ratio error: 0.1 % instead of 0.4 %.']);
            % "X yerine Y" is "Y instead of X": the lightest one's error first in Turkish
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['Seçilen tasarım (50,3 kg) en hafif tasarımdan ' ...
                '(50 kg) ağırdır, ama bant içindedir ve oran hatası daha küçüktür: %0,4 yerine %0,1.']);
            % ratio errors that print alike are said to print alike
            e = selectOf(struct('key', {key(50, true, 0.00100002, NaN), key(50.3, true, 0.00100001, NaN)}), ...
                lim, txt, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['to the printed digits their ratio errors are ' ...
                'the same (0.1 %), and the selection compares the unrounded values, in which that of the ' ...
                'selected one is smaller.']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['oran hataları yazılan basamaklarda aynıdır ' ...
                '(%0,1), seçim yuvarlanmamış değerleri karşılaştırır ve seçilenin oran hatası daha küçüktür.']);
            % a rule mesh alone: one parallel stage with hunting teeth as a rule
            txt.guide = struct('hunt', struct('symbol', '', 'tr', 'birinci kademe', 'en', 'first-stage', 'role', 'rule'));
            e = selectOf(struct('key', {key(50, true, 0.002, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            method = strjoin(e.guide_en.method, ' ');
            tc.verifySubstring(method, ['every design meets the hunting rule of its meshes, so the hunting key does ' ...
                'not separate them']);
            tc.verifySubstring(method, 'k* = arg min (|i_k/i_target − 1|, m_k), k ∈ K');
            tc.verifyFalse(contains(method, {'1 − ,k', '1 − h'}));
            tc.verifySubstring(strjoin(e.guide_tr.method, ' '), 'k* = arg min (|i_k/i_target − 1|; m_k), k ∈ K');
            tc.verifySubstring(e.guide_en.purpose{1}, 'a small ratio error first, then a low mass');
            tc.verifyEqual(e.guide_en.assumptions(end), {'Hunting teeth in the first-stage mesh are a rule (tooth-count rules).'});
            tc.verifyEqual(e.guide_tr.assumptions(end), {'Birinci kademe kavramasında hunting diş bir kuraldır (diş sayısı kuralları).'});
            tc.verifyFalse(contains(strjoin(e.guide_en.meaning, ' '), 'hunting'));
            % a rule mesh with designs whose flags differ: the key stays in the rule and
            % its flag decides
            e = selectOf(struct('key', {key(50, false, 0.001, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'arg min (1 − h_k, |i_k/i_target − 1|, m_k)');
            tc.verifyFalse(contains(strjoin(e.guide_en.method, ' '), 'every design meets the hunting rule'));
            tc.verifyTrue(any(contains(e.guide_en.meaning, 'and the hunting flag of the design key decide the choice')));
            % two rule meshes in one clause, the Turkish name capitalised the Turkish way
            rules = struct('symbol', '', 'tr', {'ikinci kademe', 'birinci kademe'}, 'en', {'second-stage', ...
                'first-stage'}, 'role', 'rule');
            txt.guide = struct('hunt', rules);
            e = selectOf(struct('key', {key(50, true, 0.002, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            tc.verifyEqual(e.guide_en.assumptions(end), {['Hunting teeth in the second-stage and first-stage ' ...
                'meshes are a rule (tooth-count rules).']});
            tc.verifyEqual(e.guide_tr.assumptions(end), {['İkinci kademe ve birinci kademe kavramalarında ' ...
                'hunting diş bir kuraldır (diş sayısı kuralları).']});
            txt.guide = struct('hunt', [prefer, rules]);
            e = selectOf(struct('key', {key(50, false, 0.001, NaN), key(50.3, true, 0.001, NaN)}), lim, txt, in);
            tc.verifyEqual(e.guide_en.assumptions(end), {['Hunting teeth in the sun-planet mesh are a ' ...
                'preference, not a rule; in the second-stage and first-stage meshes they are a rule (tooth-count ' ...
                'rules).']});
            tc.verifyEqual(e.guide_tr.assumptions(end), {['Güneş-planet kavramasında hunting diş bir kural değil, ' ...
                'bir tercihtir; ikinci kademe ve birinci kademe kavramalarında ise bir kuraldır (diş sayısı ' ...
                'kuralları).']});
            % a preferred mesh without the symbol of its row
            txt.guide = struct('hunt', setfield(prefer, 'symbol', '')); %#ok<SFLD>
            tc.verifyError(@() selectOf(struct('key', {key(50, true, 0.001, NaN)}), lim, txt, in), 'gbd:arch:hunt');
            % an axis offset: the offset filter only when its limit is given
            txt.guide = struct('hunt', prefer);
            D = struct('key', {key(50, true, 0.001, 120), key(50.3, true, 0.001, 140)});
            e = selectOf(D, lim, txt, in);
            method = strjoin(e.guide_en.method, ' ');
            tc.verifySubstring(method, 'no smallest axis offset is given, so no offset limit applies, n_offset = 0');
            tc.verifyFalse(contains([method e.guide_en.purpose{1}], {'D_e', 'a_1,min'}));
            lim.offset_min = 100;
            e = selectOf(D, lim, txt, in);
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'D_e = {k ∈ D_v: a_1,k ≥ a_1,min}');
            tc.verifySubstring(e.guide_en.purpose{1}, 'and the smallest axis offset');
        end

        function testMassEntryWithTwoTaggedPlanetaryStages(tc)
            % the parts of two planetary stages carry their stage tags (m_ring,2): each is
            % known by its name before the tag, so the method names the gears, the ring
            % and the carrier and the reading what drives each heaviest part, its tag kept,
            % with the symbols of its stage (d_s,2, d_pin,2, the plate t_c,2 of the face
            % width b_2 the architecture names); the share m_shaft,prop is no part, and the
            % breakdown of gbd.report.figures keeps every tagged part, sums to m_total and
            % ticks each part with the label of its name before the tag and its tagged name
            % once
            in = rgb_inputs();
            in.m_max = 200;
            txt = struct('title_tr', 'Kütle', 'title_en', 'Mass', 'formula_tex', 'm \le m_{max}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            txt.guide = struct('envelope', 'ring', 'propShaft', [gbd.trace.check('n_f,prop', 1.8, '>=', 1.5), ...
                gbd.trace.check('n_y,prop', 3, '>=', 1), gbd.trace.check('n_u,prop', 4, '>=', 1)], ...
                'faces', [gbd.arch.entries.planetaryMass('b_1', '1').face, gbd.arch.entries.planetaryMass('b_2', '2').face]);
            parts = {'m_sun,1', 1.9, 'kg'; 'm_planets,1', 5, 'kg'; 'm_ring,1', 5.5, 'kg'; 'm_carrier,1', 7.5, 'kg'
                'm_sun,2', 4, 'kg'; 'm_planets,2', 9, 'kg'; 'm_ring,2', 15.5, 'kg'; 'm_carrier,2', 16, 'kg'};
            sub = sum([parts{:, 2}]) + 15 + 7 + 14 + 6;
            m = struct('shafts', 15, 'prop_shaft', 12, 'bearings', 7, 'housing', 14, 'accessory', 6, ...
                'misc', 0.1 * sub, 'total', 1.1 * sub);
            e = gbd.arch.entries.mass('mass', txt, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in);
            method = strjoin(e.guide_en.method, ' ');
            for w = {'the gears as a share of a solid cylinder', 'the ring with a rim of 3.5 modules', ...
                    'the carrier as two plates and N pins'}
                tc.verifySubstring(method, w{1});
            end
            reading = strjoin(e.guide_en.meaning, ' ');
            tc.verifySubstring(reading, ['The three heaviest parts: m_carrier,2 = 16 kg (14 %); m_ring,2 = ' ...
                '15.5 kg (13 %); m_shafts = 15 kg (13 %).']);
            tc.verifySubstring(reading, ['m_carrier,2 grows with the planet circle ((d_s,2 + 2·d_p,2)²), the face ' ...
                'width (plate t_c,2 = 0.25·b_2) and the pin diameter d_pin,2 the planet bearing sets']);
            tc.verifySubstring(reading, 'm_ring,2 grows with the ring diameter d_r,2 and the face width');
            tc.verifySubstring(reading, 'Its diameter is set by the fatigue check n_f,prop (margin 20 %)');
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['m_carrier,2 planet dairesiyle ((d_s,2 + ' ...
                '2·d_p,2)²), diş genişliğiyle (plaka t_c,2 = 0,25·b_2) ve planet rulmanının belirlediği pim çapı ' ...
                'd_pin,2 ile büyür']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), 'm_ring,2 çember çapı d_r,2 ve diş genişliğiyle büyür');
            tc.verifyEmpty(regexp(reading, '\<(d_pin|d_s|d_p|d_r|t_c)(?![,\w])', 'match'), reading);
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), 'The drive spline of the sun');
            % without the face width of its stage the carrier names its plate alone
            alone = rmfield(txt, 'guide');
            alone.guide = rmfield(txt.guide, 'faces');
            e2 = gbd.arch.entries.mass('mass', alone, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in);
            tc.verifySubstring(strjoin(e2.guide_en.meaning, ' '), 'the face width (plate t_c,2) and the pin diameter d_pin,2');
            res = struct('trace', e, 'R', [], 'mode', 'forced', 'candidates', [], 'ok', true);
            [~, shown] = gbd.report.figures(res);
            names = {shown.mass_breakdown.name};
            tc.verifyTrue(all(ismember(parts(:, 1), names)), strjoin(names, ', '));
            tc.verifyFalse(any(strcmp(names, 'm_shaft,prop')));
            tc.verifyEqual(sum([shown.mass_breakdown.mass]), m.total, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.arch.entries.massShares(), {'m_shaft,prop'});
            % each part labelled by its name before the tag; the drawn tick, label and
            % tagged name, names it once
            labels = {shown.mass_breakdown.label};
            tc.verifyEqual(labels(strcmp(names, 'm_sun,2')), {'Güneş dişlisi'});
            tc.verifyEqual(labels(strcmp(names, 'm_sun,1')), {'Güneş dişlisi'});
            ticks = drawnMassTicks(tc, res);
            % the symbol in its plain form (gbd.ui.sym), as every plain text writes it
            tc.verifyEqual(ticks(strcmp(names, 'm_sun,2')), {'Güneş dişlisi (msun,2)'}, strjoin(ticks, ' | '));
            tc.verifyEqual(ticks(strcmp(names, 'm_carrier,1')), {'Taşıyıcı (mcarrier,1)'}, strjoin(ticks, ' | '));
            tc.verifyEqual(ticks(strcmp(names, 'm_shafts')), {'Miller ve pervane flanşı (mshafts)'});
            tc.verifyTrue(all(cellfun(@(t, n) numel(strfind(t, gbd.ui.sym(n, 'plain'))) == 1, ticks, names)), ...
                strjoin(ticks, ' | '));
            % the outer diameter of a tagged ring sets the envelope
            txt.guide.envelope = 'D_h,2';
            [m.shafts, m.housing] = deal(17, 16.5);   % the shafts and the housing among the heaviest
            e = gbd.arch.entries.mass('mass', txt, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['m_housing grows with the envelope diameter ' ...
                'D_z, which the outer diameter of the ring (D_h,2) sets, and the length L_g']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['m_housing, çemberin dış çapının (D_h,2) ' ...
                'belirlediği zarf çapı D_z ve boy L_g']);
            % the tip of the largest gear sets it
            txt.guide.envelope = 'gear';
            e = gbd.arch.entries.mass('mass', txt, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['m_housing grows with the envelope diameter ' ...
                'D_z, which the tip diameter of the largest gear sets, and the length L_g']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['m_housing, en büyük dişlinin diş başı ' ...
                'çapının belirlediği zarf çapı D_z ve boy L_g']);
            % a limit-load check governs the propeller shaft: its loads, not the fatigue ones
            txt.guide.propShaft = [gbd.trace.check('n_f,prop', 1.8, '>=', 1.5), ...
                gbd.trace.check('n_y,prop', 1.1, '>=', 1), gbd.trace.check('n_u,prop', 4, '>=', 1)];
            e = gbd.arch.entries.mass('mass', txt, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['Its diameter is set by the limit-load check ' ...
                'n_y,prop (margin 10 %): the limit moment M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro at the outer ' ...
                'bearing, the limit torque K_tr·T_prop,design and the thrust F_thrust; the stages do not size it']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['Çapını sınır yük kontrolü n_y,prop belirler ' ...
                '(pay %10): dış rulmandaki sınır momenti M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro, sınır tork ' ...
                'K_tr·T_prop,design ve itki F_thrust; kademeler onu boyutlandırmaz']);
            tc.verifyFalse(contains(strjoin([e.guide_en.meaning, e.guide_tr.meaning], ' '), {'fatigue', 'yorulma'}));
            % the propeller shaft's share without the checks of that shaft
            txt.guide = rmfield(txt.guide, 'propShaft');
            tc.verifyError(@() gbd.arch.entries.mass('mass', txt, {'d_s,1', 80, 'mm', 'iz: stage1'}, parts, m, ...
                {'D_z', 300, 'mm'}, in), 'gbd:arch:propShaft');
        end

        function testTwoTaggedPlanetaryStagesInTheirRulesAndBearings(tc)
            % the tooth-count rules of two planetary stages in one call: each rule once, in
            % plain symbols, applied to both stages; each assumption once, naming both
            % stages in words with their tagged teeth (the stage number as a subscript), no
            % slash that would read as a quotient, no raw id and no word for the tag; the
            % bearings name each stage's pin and DN row, and each bearing's relations by its
            % stage in words
            for lang = {'tr', 'en'}
                g = gbd.arch.entries.planetaryRules(lang{1}, {'1', '2'});
                tc.verifyNumElements(g.method, 2);
                tc.verifyNumElements(g.assumptions, 2);
                method = strjoin(g.method, ' ');
                tc.verifySubstring(method, '(z_s + z_r)/N');
                tc.verifySubstring(method, '(z_s + z_p)·sin(π/N) − (z_p + 2) ≥ c_min');
                tc.verifySubstring(method, gbd.ui.byLang(lang{1}, 'iki kademeye de uygulanır', 'applied to both stages'));
                tc.verifyFalse(contains(method, {',1', ',2'}), lang{1});
                tc.verifyFalse(any(contains(g.assumptions, {'/z_p', 'etiket', ' tag', 'stage1', 'stage2'})), lang{1});
                g0 = gbd.arch.entries.planetaryRules(lang{1});
                tc.verifyFalse(any(contains([g0.method, g0.assumptions], {',1', ',2', 'kademe', 'stage'})), lang{1});
            end
            g = gbd.arch.entries.planetaryRules('tr', {'1', '2'});
            tc.verifyEqual(g.assumptions{1}, ['Birinci (z_s,1, z_p,1) ve ikinci kademede (z_s,2, z_p,2) profil ' ...
                'kaydırması yoktur (x = 0); çemberlerin diş sayıları z_r,1 = z_s,1 + 2·z_p,1 ve z_r,2 = ' ...
                'z_s,2 + 2·z_p,2 ile bağlıdır, çemberlere fazladan diş eklenmez.']);
            tc.verifyEqual(g.assumptions{2}, ['İki kademede de planetlerin kavrama fazı değerlendirilmez; ' ...
                'hunting diş, seçim adımında (select) ele alınır.']);
            g = gbd.arch.entries.planetaryRules('en', {'1', '2'});
            tc.verifyEqual(g.assumptions{1}, ['The first (z_s,1, z_p,1) and the second stage (z_s,2, z_p,2) have ' ...
                'no profile shift (x = 0); the ring tooth counts are tied by z_r,1 = z_s,1 + 2·z_p,1 and ' ...
                'z_r,2 = z_s,2 + 2·z_p,2, no extra tooth is added to the rings.']);
            tc.verifyEqual(g.assumptions{2}, ['The mesh phasing of the planets is not assessed in either stage; ' ...
                'hunting teeth are dealt with in the selection (select).']);
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Rulmanlar', 'title_en', 'Bearings', 'formula_tex', 'DN \le DN_{max}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            two = struct('t', L.t, 's', L.s2, 'stage', {'1', '2'}, 'id', {'stage1', 'stage2'}, 'tag', {'1', '2'});
            e = gbd.arch.entries.bearings('layout.bearings', txt, two, cell(0, 4), {'in', L.inp}, L.prop, in);
            tc.verifySubstring(strjoin(e.guide_en.next, ' '), 'd_pin,1 and d_pin,2 enter the masses of the carrier pins');
            tc.verifySubstring(strjoin(e.guide_tr.next, ' '), 'd_pin,1 ve d_pin,2 taşıyıcıların pimlerinin kütlesine');
            tc.verifySubstring(strjoin(e.guide_en.assumptions, ' '), ['The DN values of the planet bearings ' ...
                '(DN_planet,1 and DN_planet,2) are shown but not checked against DN_max.']);
            tc.verifySubstring(strjoin(e.guide_tr.assumptions, ' '), ['Planet rulmanlarının DN değerleri ' ...
                '(DN_planet,1 ve DN_planet,2) gösterilir ama DN_max ile denetlenmez.']);
            heads = cellfun(@(c) extractBefore(c, newline), e.guide_en.design, 'UniformOutput', false);
            tc.verifyEqual(heads(1:4), {'Planet bearing of the first stage: geometry and load ratings.', ...
                'Planet bearing of the first stage: loads, life, static safety and DN.', ...
                'Planet bearing of the second stage: geometry and load ratings.', ...
                'Planet bearing of the second stage: loads, life, static safety and DN.'});
            tc.verifyTrue(startsWith(e.guide_tr.design{3}, 'İkinci kademenin planet rulmanı: geometri ve yük sayıları.'));
            tc.verifyFalse(any(contains([e.guide_tr.design, e.guide_en.design], {'etiket', 'tag ,'})));
            % both bearings pass only thanks to the mission profile: one sentence names both
            % (the study's planet bearing twice: L_10,100 below L_10,req, L_10,mis above)
            tc.assertLessThan(L.s2.brg.L10_100, in.L10_req);
            tc.assertGreaterThanOrEqual(L.s2.brg.L10_mission, in.L10_req);
            n = @(x, lang) gbd.ui.fmt(x, lang);
            full = e.guide_en.meaning(contains(e.guide_en.meaning, 'At full torque'));
            tc.assertNumElements(full, 1);
            tc.verifyEqual(full{1}, sprintf(['At full torque L_10,100,1 = %s h and L_10,100,2 = %s h are below ' ...
                'L_10,req = %s h: both planet bearings pass only thanks to the mission profile (A-05); another ' ...
                'profile changes the result.'], n(L.s2.brg.L10_100, 'en'), n(L.s2.brg.L10_100, 'en'), ...
                n(in.L10_req, 'en')));
            full = e.guide_tr.meaning(contains(e.guide_tr.meaning, 'Tam torkta'));
            tc.assertNumElements(full, 1);
            tc.verifyEqual(full{1}, sprintf(['Tam torkta L_10,100,1 = %s h ve L_10,100,2 = %s h, L_10,req = %s h ' ...
                'değerinin altındadır: iki planet rulmanı da ancak görev profili (A-05) sayesinde geçer; profil ' ...
                'değişirse sonuç da değişir.'], n(L.s2.brg.L10_100, 'tr'), n(L.s2.brg.L10_100, 'tr'), ...
                n(in.L10_req, 'tr')));
            % three such bearings: all of them
            three = struct('t', L.t, 's', L.s2, 'stage', {'1', '2', '3'}, 'id', {'stage1', 'stage2', 'stage3'}, ...
                'tag', {'1', '2', '3'});
            e = gbd.arch.entries.bearings('layout.bearings', txt, three, cell(0, 4), {'in', L.inp}, L.prop, in);
            tc.verifyTrue(any(contains(e.guide_en.meaning, ['and L_10,100,3 = ' n(L.s2.brg.L10_100, 'en') ' h are ' ...
                'below L_10,req = ' n(in.L10_req, 'en') ' h: all these planet bearings pass only thanks to the ' ...
                'mission profile (A-05)'])), strjoin(e.guide_en.meaning, newline));
            tc.verifyTrue(any(contains(e.guide_tr.meaning, ['değerinin altındadır: bu planet rulmanlarının hepsi ' ...
                'ancak görev profili (A-05) sayesinde geçer'])), strjoin(e.guide_tr.meaning, newline));
        end

        function testPlanetaryMassOfATaggedStage(tc)
            % the part masses of a tagged planetary stage name the planet count with its
            % tag, in the prose as in the relations, the stage in words and its face width;
            % an untagged stage keeps N and the plain names
            for lang = {'tr', 'en'}
                g = gbd.arch.entries.planetaryMass('b_2', '2');
                method = g.(['method_' lang{1}]){1};
                prose = extractBefore(method, newline);
                tc.verifySubstring(prose, gbd.ui.byLang(lang{1}, 'makaralarıyla N,2 planet', 'the planets as N,2 planets'));
                tc.verifySubstring(prose, gbd.ui.byLang(lang{1}, 've N,2 pim', 'and N,2 pins'));
                tc.verifyTrue(startsWith(prose, gbd.ui.byLang(lang{1}, 'İkinci kademenin parçaları: ', ...
                    'The parts of the second stage: ')), prose);
                tc.verifyFalse(contains(method, {'etiket', '(tag '}), lang{1});
                tc.verifyEmpty(regexp(method, '\<N(?!,2)\>', 'match', 'once'), method);
                g = gbd.arch.entries.planetaryMass('b_1');
                prose = extractBefore(g.(['method_' lang{1}]){1}, newline);
                tc.verifySubstring(prose, gbd.ui.byLang(lang{1}, 'makaralarıyla N planet', 'the planets as N planets'));
                tc.verifyTrue(startsWith(prose, gbd.ui.byLang(lang{1}, 'Planet kademesinin parçaları: ', ...
                    'The parts of the planetary stage: ')), prose);
            end
            g = gbd.arch.entries.planetaryMass('b_2', '2');
            tc.verifyEqual(g.face, struct('tag', '2', 'b', 'b_2'));
            tc.verifyEqual(g.design{2}, 'Second stage: sun, planets, ring and carrier.');
            tc.verifyEqual(g.design{1}, 'İkinci kademe: güneş, planetler, çember ve taşıyıcı.');
            tc.verifyEqual(g.design{4}{2}, 'N,2·m_planet,2');
            tc.verifyEqual(gbd.arch.entries.planetaryMass('b_2').design{2}, 'Planetary stage: sun, planets, ring and carrier.');
        end

        function testStageEntryNeedsTheRowsOfItsCycles(tc)
            % the load cycles of a planetary stage's static check read its own rows N, n_s,
            % n_c and n_p,rel (gearAssumptions): a stage entry without the row N, or with a
            % tagged N,2 in its place, is error gbd:arch:cycles naming the row
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource());
            lead = {'z_1', L.t.z1, '–', 'iz: select'};
            build = @(rows) gbd.arch.entries.planetaryStage('stage2', txt, rows, L.t, L.s2, L.mid.n, in, opt);
            e = build([lead; {'N', L.t.N, '–', 'iz: select'}]);       % with its row: built
            tc.verifyEqual(valueOf(e.inputs, 'N'), L.t.N);
            tc.verifyError(@() build(lead), 'gbd:arch:cycles');
            tc.verifyError(@() build([lead; {'N,2', L.t.N, '–', 'iz: select'}]), 'gbd:arch:cycles');
            try
                build([lead; {'N,2', L.t.N, '–', 'iz: select'}]);
            catch err
                tc.verifySubstring(err.message, 'N');
                tc.verifyFalse(contains(err.message, 'n_c'), err.message);
            end
        end

        function testStageSizedAtOtherValuesThanItsDrive(tc)
            % a planetary stage sized at a sun torque and speed of its lead rows other than
            % those of its drive (opt.sizing): its guide gives T_s and n_s as these rows,
            % and its force and speeds follow from them; its drive stays named
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            [T, ns] = deal(1.004 * in.T_PT * L.t.u1, 1.006 * L.mid.n);   % above those of the drive
            s = gbd.arch.stage.planetarySize(L.t, T, ns, in);
            tc.assertNotEmpty(s);
            lead = {'z_s', L.t.zs, '–', 'iz: select'; 'z_p', L.t.zp, '–', 'iz: select'; 'z_r', L.t.zr, '–', 'iz: select'
                'N', L.t.N, '–', 'iz: select'; 'u_1', L.t.u1, '–', 'iz: select'; 'T_design', in.T_PT, 'N·m', 'iz: select'
                'n_out', in.n_PT, 'rpm', 'iz: select'; 'T_s2', T, 'N·m', 'iz: select'; 'n_s2', ns, 'rpm', 'iz: select'};
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource(), 'ratio', 'u_1', ...
                'sizing', struct('T', 'T_s2', 'n', 'n_s2'));
            e = gbd.arch.entries.planetaryStage('stage2', txt, lead, L.t, s, ns, in, opt);
            design = strjoin(e.guide_en.design, newline);
            tc.verifySubstring(design, [newline 'T_s = T_s2 = ']);
            tc.verifySubstring(design, [newline 'n_s = n_s2 = ']);
            tc.verifySubstring(design, [newline 'F_t2 = 2000·T_s/(N·d_s) = 2000·']);
            tc.verifySubstring(design, [newline 'n_c = n_s/(1 + z_r/z_s) = ']);
            tc.verifyFalse(contains(design, 'T_design·u_1'));
            method = strjoin(e.guide_en.method, newline);
            tc.verifySubstring(method, ['The stage before drives the sun (its ratio u_1); the stage is sized at ' ...
                'the torque T_s2 and the speed n_s2 of its inputs:' newline 'T_s = T_s2,  n_s = n_s2']);
            tc.verifySubstring(strjoin(e.guide_tr.method, newline), ['Güneşi önceki kademe sürer (oranı u_1); ' ...
                'kademe, girdilerindeki T_s2 torku ve n_s2 devriyle boyutlandırılır:']);
            % without it, the stage at its drive's torque and speed, as before
            opt = rmfield(opt, 'sizing');
            e = gbd.arch.entries.planetaryStage('stage2', txt, lead, L.t, L.s2, L.mid.n, in, opt);
            tc.verifySubstring(strjoin(e.guide_en.design, newline), [newline 'T_s = T_design·u_1 = ']);
        end

        function testSelectionReadsTheGroupsOfTwoPlanetCounts(tc)
            % a group named by two planet counts, 'N1=3,N2=5' in the names of its rows, is
            % read with a space after its comma: 'N1 = 3, N2 = 5'
            in = rgb_inputs();
            txt = struct('title_tr', 'Seçim', 'title_en', 'Selection', 'formula_tex', 'x \le 1', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            key = @(m) struct('mass', m, 'ratio', 12.9, 'ratio_err', 0.001, 'hunt', true, 'v', [40 40], ...
                'v_max', [100 100], 'offset', NaN);
            D = struct('key', {key(50), key(53)});
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            [best, best_N, keep, why] = gbd.arch.select.pick(D, [1 2], lim, 2);
            sel = struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why);
            e = gbd.arch.entries.select('select', txt, 'geçerli tasarımlar', D, [1 2], {'N1=3,N2=4', 'N1=3,N2=5'}, ...
                lim, sel, {'z_s,1', 30, '–'}, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['The selected design of each group: ' ...
                'N1 = 3, N2 = 4: 50 kg; N1 = 3, N2 = 5: 53 kg.']);
            tc.verifyEqual(valueOf(e.outputs, 'm_total,N1=3,N2=5'), 53);
        end

        function testPrunedSearchIsExact(tc)
            % stand-in candidates with a lower bound of their mass, in two groups: the
            % pruned search evaluates them in ascending bound and leaves out those that can
            % change neither the selection, nor a group's selection, nor the lightest valid
            % design; pick then selects as from every valid design. Without pruning every
            % candidate is evaluated
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            mass = [60 52 50.3 50 51 70 55 80 49.9];
            LB = mass - [5 1 0.1 0.2 1 20 3 10 3];                    % below each mass
            gp = [1 1 1 1 2 2 2 2 1];
            hunt = logical([1 0 1 0 1 1 0 1 0]);
            valid = [true true true true true true true true false];   % the last gives no design
            evaluate = @(k) standIn(k, mass, hunt, valid);
            [D0, g0, p0] = gbd.arch.select.prunedSearch(LB, gp, 2, evaluate, lim, false);
            tc.verifyEqual(p0, [0 0]);
            tc.verifyEqual([D0.id], find(valid));                     % every valid one, in the order of k
            tc.verifyEqual(g0, gp(valid));
            [D, g, n_pruned] = gbd.arch.select.prunedSearch(LB, gp, 2, evaluate, lim, true);
            % in ascending bound: 9 (no design), 4 (50 kg, its group's lightest), 5 (51 kg,
            % its group's), 6 and 3, whose bounds lie within the band of their groups; then
            % 2, 7, 1 and 8, whose bounds exceed the lightest of their group by more than
            % the band: pruned
            tc.verifyEqual([D.id], [3 4 5 6]);
            tc.verifyEqual(g, gp([D.id]));
            tc.verifyEqual(n_pruned, [2 2]);
            [b0, bN0] = gbd.arch.select.pick(D0, g0, lim, 2);
            [b, bN] = gbd.arch.select.pick(D, g, lim, 2);
            tc.verifyEqual(b.id, b0.id);
            tc.verifyEqual(b.id, 3);                                  % hunting teeth within the band
            tc.verifyEqual(cellfun(@(x) x.id, bN), cellfun(@(x) x.id, bN0));
            % a mass limit below every design: the lightest valid design is still evaluated,
            % the candidates above it are pruned
            lim.m_max = 10;
            [D, g, n_pruned] = gbd.arch.select.prunedSearch(LB, gp, 2, evaluate, lim, true);
            [~, ~, ~, ~, shown] = gbd.arch.select.pick(D, g, lim, 2);
            tc.verifyEqual(D(shown).id, 4);                           % 50 kg, the lightest valid
            tc.verifyEqual([D.id], [4 5 6]);
            tc.verifyEqual(n_pruned, [3 2]);
        end

        function testPrunedSearchKeepsEachGroupsSelection(tc)
            % the bound of the band is each group's own, and only a design that passes
            % pick's filters sets it. (a) a group whose lightest design lies more than the
            % band above the other group's best is still evaluated and selected (a bound
            % shared by the groups would prune it); (b) a group whose lightest valid design
            % fails the pitch line speed limit still has its heavier designs evaluated within
            % the band of a design that passes (a bound set by every valid design would
            % prune the hunting design the rule selects). Each against the search without
            % pruning
            lim = struct('m_max', 100, 'select_band', 0.5, 'offset_min', NaN);
            % (a) group 1: 50 kg; group 2: 55 kg and 56 kg, both above 50 + 0.5
            mass = [50 55 56];
            evaluate = @(k) standIn(k, mass, false(1, 3), true(1, 3));
            [D0, g0] = gbd.arch.select.prunedSearch(mass - 1, [1 2 2], 2, evaluate, lim, false);
            [D, g, n_pruned] = gbd.arch.select.prunedSearch(mass - 1, [1 2 2], 2, evaluate, lim, true);
            tc.verifyEqual([D.id], [1 2 3]);                          % 56 kg: bound 55 within 55 + 0.5
            tc.verifyEqual(n_pruned, [0 0]);
            [~, bN0] = gbd.arch.select.pick(D0, g0, lim, 2);
            [~, bN] = gbd.arch.select.pick(D, g, lim, 2);
            tc.verifyEqual(cellfun(@(x) x.id, bN), cellfun(@(x) x.id, bN0));
            tc.verifyEqual(bN{2}.id, 2);
            % (b) one group: 50 kg above the speed limit, 50.4 kg, and 50.8 kg with hunting
            % teeth: the band is that of 50.4 kg (50.9 kg), so the hunting design is evaluated
            % and selected
            mass = [50 50.4 50.8];
            LB = [49 49.5 50.7];
            evaluate = @(k) standIn(k, mass, [false false true], true(1, 3), [150 40 40]);
            D0 = gbd.arch.select.prunedSearch(LB, [1 1 1], 1, evaluate, lim, false);
            [D, ~, n_pruned] = gbd.arch.select.prunedSearch(LB, [1 1 1], 1, evaluate, lim, true);
            tc.verifyEqual([D.id], [1 2 3]);
            tc.verifyEqual(n_pruned, 0);
            b0 = gbd.arch.select.pick(D0, ones(1, 3), lim, 1);
            b = gbd.arch.select.pick(D, ones(1, numel(D)), lim, 1);
            tc.verifyEqual([b.id, b0.id], [3 3]);
        end

        function testWindowWrittenInwardWithWholeEndsBare(tc)
            % a window with three decimals rounded inward (the lower end up, the upper end
            % down), in the number format of each language; a whole end without decimals
            tc.verifyEqual(gbd.arch.windowText([6.587 100], 'tr'), '6,587 – 100');
            tc.verifyEqual(gbd.arch.windowText([6.587 100], 'en'), '6.587 – 100');
            tc.verifyEqual(gbd.arch.windowText([2.566 10], 'tr'), '2,566 – 10');
            tc.verifyEqual(gbd.arch.windowText([6.93349 37.15649], 'en'), '6.934 – 37.156');
            tc.verifyEqual(gbd.arch.windowText([2 9.99999], 'en'), '2 – 9.999');
        end

        function testMessagesCountTheirOwnUnit(tc)
            % a two-stage search counts pairs of tooth sets: the messages say so, and a
            % cause of one stage adds the distinct sets of that stage it stopped
            noun = struct('tr', 'takım çifti', 'en', 'pairs of tooth sets', 'en_one', 'pair of tooth sets', ...
                'by_tr', 'çift sayısıyla', 'by_en', 'with the number of pairs');
            c = gbd.arch.select.countCause({'stage1_L10', 'stage1_gap'});
            for k = 1:5
                c = gbd.arch.select.countCause(c, 'stage1_L10', ...
                    gbd.arch.select.reading({'L_10,mis,1', 500 + k, '>=', 12000, 'h'}));
            end
            c = gbd.arch.select.countCause(c, 'stage1_gap', gbd.arch.select.reading({'g_post', 12.6, '>=', 15, 'mm'}));
            c.stage1_L10.sets = 2;
            c.stage1_gap.sets = 1;
            [tr, en] = gbd.arch.select.causes('M2', c, [6.587 100], noun);
            tc.verifyEqual(en, ['M2: 6 pairs of tooth sets found, but none gives a valid design. Causes (with the ' ...
                'number of pairs): the first stage passes with no module (planet bearing life): 5 (2 first-stage ' ...
                'sets); the first stage passes with no module (planet gap): 1 (1 first-stage set). Best value of ' ...
                'the dominant cause: L_10,mis,1 = 505 h < 12,000 h. Allowed ratio range of M2: 6.587 – 100.']);
            tc.verifyEqual(tr, ['M2: 6 takım çifti bulundu, ancak hiçbiri geçerli bir tasarım vermedi. Nedenler ' ...
                '(çift sayısıyla): birinci kademe hiçbir modülle geçmiyor (planet rulmanı ömrü): 5 (birinci ' ...
                'kademenin 2 takımı); birinci kademe hiçbir modülle geçmiyor (planet boşluğu): 1 (birinci kademenin ' ...
                '1 takımı). Baskın nedenin en iyi değeri: L_10,mis,1 = 505 h < 12.000 h. İzinli oran aralığı (M2): ' ...
                '6,587 – 100.']);
            % one pair, or one tooth set, in the singular
            c = gbd.arch.select.countCause({'stage1_L10', 'critical'});
            c = gbd.arch.select.countCause(c, 'critical', gbd.arch.select.reading({'n_crit', 900, '>=', 1000, 'rpm'}, 'mid'));
            [tr, en] = gbd.arch.select.causes('M2', c, [6.587 100], noun);
            tc.verifyTrue(startsWith(en, ['M2: 1 pair of tooth sets found, but none gives a valid design. Causes ' ...
                '(with the number of pairs): a shaft misses the critical speed margin: 1.']), en);
            tc.verifyTrue(startsWith(tr, ['M2: 1 takım çifti bulundu, ancak hiçbiri geçerli bir tasarım vermedi. ' ...
                'Nedenler (çift sayısıyla): bir milde kritik hız payı sağlanmıyor: 1.']), tr);
            [~, en] = gbd.arch.select.causes('M1', c, [6.934 37.156]);
            tc.verifyTrue(startsWith(en, 'M1: 1 tooth set found, but none gives a valid design.'), en);
            % no pair: the sets that pass each rule of a stage, then the pairs
            rules = struct('set_tr', '(z_s, z_p, N)', 'set_en', '(z_s, z_p, N)', ...
                'tr', {{'kademe oran aralığından', 'planet boşluğu kuralından', 'toplam oran penceresinden'}}, ...
                'en', {{'the stage ratio range', 'the planet gap rule', 'the overall ratio window'}});
            [tr, en] = gbd.arch.select.noSetMessage('M2', 99, 5, rules, [1234 269 0], [6.587 100], noun);
            tc.verifyEqual(tr, ['Hedef oran i = 99,00 için M2''de bütün diş sayısı kurallarını sağlayan takım çifti ' ...
                'yok. Planet sayıları 5; her planet sayısı için ayrı sayılan (z_s, z_p, N) takımlarından kademe ' ...
                'oran aralığından 1.234, planet boşluğu kuralından 269 takım geçti; bunlardan toplam oran ' ...
                'penceresinden 0 takım çifti geçti. Planet sayılarını ya da hedef oranı değiştirin. M2''nin izinli ' ...
                'oran aralığı: 6,587 – 100.']);
            tc.verifyEqual(en, ['No pair of tooth sets of M2 meets every tooth-count rule for the target ratio ' ...
                'i = 99.00. Planet counts 5; of the (z_s, z_p, N) sets, counted once for each planet count, 1,234 ' ...
                'pass the stage ratio range and 269 the planet gap rule; of these, 0 pairs of tooth sets pass the ' ...
                'overall ratio window. Change the planet counts or the target ratio. Allowed ratio range of M2: ' ...
                '6.587 – 100.']);
        end

        function testEmptyMessageNamesThePairsNotEvaluated(tc)
            % with pruning, the counts of the message are over the designs evaluated, and
            % the message names the pairs left unevaluated and why
            lim = struct('m_max', 10, 'select_band', 0.5, 'offset_min', NaN);
            D = arrayfun(@(k) standIn(k, [60 52 50], false(1, 3), true(1, 3)), 1:3);
            noun = struct('tr', 'takım çifti', 'en', 'pairs of tooth sets', 'en_one', 'pair of tooth sets', ...
                'by_tr', 'çift sayısıyla', 'by_en', 'with the number of pairs');
            [~, ~, ~, empty] = gbd.arch.select.apply(D, ones(1, 3), 1, lim, 'label_lightest_plv', ...
                struct('n', 17, 'noun', noun));
            [tr, en] = empty();
            tc.verifySubstring(en, 'it removed all 3 valid designs evaluated (the gearbox mass limit m_max = 10.00 kg; the lightest valid design is 50.00 kg)');
            tc.verifySubstring(en, ['17 pairs of tooth sets were not evaluated: the lower bound of the mass of each ' ...
                'lay above the larger of the mass limit and the mass of the lightest valid design found so far, or ' ...
                'above the band of its group']);
            tc.verifySubstring(tr, 'sınır değerlendirilen 3 geçerli tasarımın hepsini eledi (dişli kutusu kütle üst sınırı m_max = 10,00 kg; en hafif geçerli tasarım 50,00 kg)');
            tc.verifySubstring(tr, ['17 takım çifti değerlendirilmedi: her birinin kütle alt sınırı kütle sınırının ' ...
                've o ana dek bulunan en hafif geçerli tasarımın kütlesinin büyüğünü ya da grubunun bandını aşıyordu']);
            % one evaluated design, above the pitch line speed limit too: the later limit
            % worded for that design, as for one valid design without pruning
            one = standIn(1, 50, false, true, 120);
            [~, ~, ~, empty] = gbd.arch.select.apply(one, 1, 1, lim, 'label_lightest_plv', struct('n', 17, 'noun', noun));
            [tr, en] = empty();
            tc.verifyEqual(en, ['The mass limit cannot be met: it removed the one valid design evaluated ' ...
                '(the gearbox mass limit m_max = 10.00 kg; the lightest valid design is 50.00 kg); the design also exceeds the pitch line ' ...
                'speed limit; 17 pairs of tooth sets were not evaluated: the lower bound of the mass of each lay ' ...
                'above the larger of the mass limit and the mass of the lightest valid design found so far, or ' ...
                'above the band of its group. No valid design is within the limit; raise the gearbox mass limit or change the ' ...
                'inputs (the mass model is rough, see the mass step).']);
            tc.verifyEqual(tr, ['Kütle sınırı sağlanamıyor: sınır değerlendirilen tek geçerli tasarımı eledi ' ...
                '(dişli kutusu kütle üst sınırı m_max = 10,00 kg; en hafif geçerli tasarım 50,00 kg); tasarım çevre hızı sınırını da aşıyor; ' ...
                '17 takım çifti değerlendirilmedi: her birinin kütle alt sınırı kütle sınırının ve o ana dek bulunan ' ...
                'en hafif geçerli tasarımın kütlesinin büyüğünü ya da grubunun bandını aşıyordu. Sınırın altında ' ...
                'geçerli tasarım yok; dişli kutusu kütle üst sınırını artırın ya da girdileri değiştirin (kütle modeli kabadır, ' ...
                'mass adımına bakın).']);
            % without pruning (or none pruned) the message is that of every valid design
            [~, ~, ~, empty] = gbd.arch.select.apply(D, ones(1, 3), 1, lim, 'label_lightest_plv');
            [tr0, en0] = empty();
            [~, ~, ~, empty] = gbd.arch.select.apply(D, ones(1, 3), 1, lim, 'label_lightest_plv', ...
                struct('n', 0, 'noun', noun));
            [tr, en] = empty();
            tc.verifyEqual({tr, en}, {tr0, en0});
            tc.verifySubstring(en0, 'it removed all 3 valid designs (the gearbox mass limit m_max');
        end

        function testFunnelWithTheWindowOnThePairs(tc)
            % a funnel whose sets are not filtered by the ratio window: its set item has the
            % sets that pass by planet count, without the window
            V = gbd.trace.guideValues({'i_target', 15, '–', 'iz: a'; 'i_tol', 0.005, '–', 'iz: a'}, ...
                {'n_space', 100, '–'; 'n_gap', 30, '–'; 'n_sets,N=3', 20, '–'; 'n_sets,N=4', 10, '–'});
            steps = struct('name', {'n_space', 'n_gap'}, 'symbol', {'n_space', 'n_gap'}, 'tr', {'', 'boşluk'}, ...
                'en', {'', 'the gap'}, 'lever_tr', {'', 'c_min'}, 'lever_en', {'', 'c_min'});
            design = gbd.arch.entries.teethFunnel(V, steps, 'en', 'Window', false);
            tc.verifyEqual(design{2}, ['The sets that pass, by planet count.' newline ...
                'n_gap = n_sets,N=3 + n_sets,N=4 = 20 + 10 = 30']);
            design = gbd.arch.entries.teethFunnel(V, steps, 'tr', 'Window', false);
            tc.verifyTrue(startsWith(design{2}, 'Geçen takımlar, planet sayısına göre.'));
            design = gbd.arch.entries.teethFunnel(V, steps, 'en');      % the default keeps the window
            tc.verifyTrue(startsWith(design{2}, ['Ratio window and the sets that pass.' newline 'i_low']));
        end

        function testSharedBlocksOfAnArchitecture(tc)
            % the blocks two planetary architectures share: the count rows of teeth.rules,
            % the references of the shared steps (those of the study's trace), the first
            % failing check of the shafts of a design, and the mass tail of the rough model
            in = rgb_inputs();
            counts = struct('space', 100, 'window', 50, 'published', 40, 'assembly', 30, 'gap', 20);
            sets = struct('N', {3, 3, 4});
            rows = gbd.arch.entries.planetaryCounts(counts, sets, [3 4 5]);
            tc.verifyEqual(rows, {'n_space', 100, '–'; 'n_ratio', 50, '–'; 'n_published', 40, '–'; ...
                'n_assembly', 30, '–'; 'n_gap', 20, '–'; 'n_sets,N=3', 2, '–'; 'n_sets,N=4', 1, '–'; ...
                'n_sets,N=5', 0, '–'});
            E = gbd.run(gbd.lib.studyCase()).trace;
            for id = {'layout.shafts', 'layout.bearings', 'layout.critical', 'mass'}
                [tr, en] = gbd.arch.entries.stepReference(id{1});
                tc.verifyEqual({tr, en}, {entryOf(E, id{1}).reference_tr, entryOf(E, id{1}).reference_en}, id{1});
            end
            tc.verifyError(@() gbd.arch.entries.stepReference('select'), 'gbd:arch:step');
            % the shafts in order: the first without a diameter, then DN, then the margins
            ok = struct('n_cr', 9000, 'n', 1000, 'ncr_ok', true);
            prop = struct('QJ', struct('DN', 1e6), 'n_cr', 5000, 'ncr_ok', true);
            top = struct('n_f', 1, 'n_yield', 0.9, 'n_ult', 2);
            tc.verifyEmpty(gbd.arch.layout.shaftFailure(struct('name', {'in', 'mid'}, 'x', {ok, ok}, ...
                'top', {[], []}), prop, [], in));
            why = gbd.arch.layout.shaftFailure(struct('name', {'in', 'mid'}, 'x', {ok, []}, 'top', {[], top}), ...
                prop, [], in);
            tc.verifyEqual(why{1}, 'shaft');
            tc.verifyEqual(why{2}.shaft, 'mid');
            why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', ok, 'top', []), ...
                setfield(prop, 'QJ', struct('DN', 3e6)), [], in); %#ok<SFLD>
            tc.verifyEqual([why(1), {why{2}.value}], {'DN', 3e6});
            slow = setfield(ok, 'ncr_ok', false); %#ok<SFLD>
            why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', slow, 'top', []), prop, [], in);
            tc.verifyEqual(why{1}, 'critical');
            % the second shaft the slow one: its reading names it, with its critical speed
            % against its margin k_cr·n
            k_cr = in.ncr_margin * in.n_cont_max;
            slow = struct('n_cr', 0.9 * k_cr * 2000, 'n', 2000, 'ncr_ok', false);
            why = gbd.arch.layout.shaftFailure(struct('name', {'in', 'mid'}, 'x', {ok, slow}, 'top', {[], []}), ...
                prop, [], in);
            tc.verifyEqual(why{1}, 'critical');
            tc.verifyEqual({why{2}.shaft, why{2}.name, why{2}.op}, {'mid', 'n_crit', '>='});
            tc.verifyEqual([why{2}.value, why{2}.limit], [slow.n_cr, k_cr * slow.n], 'RelTol', 1e-15);
            % each gear on its shaft, checked last: a root circle (d - 2.5 m) inside the
            % shaft fails, the gear furthest inside named with its shaft; a rim under the
            % root s_R = (d_f - d_o)/2 between 0 and 1.2 h_t = 2.7 m passes as an integral
            % pinion (gbd.arch.layout.gearFit); without gears there is no such check
            onIn = setfield(ok, 'sh', struct('d_o', 60)); %#ok<SFLD>
            pr = setfield(prop, 'sh', struct('d_o', 80)); %#ok<SFLD>
            m = 3;
            gears = struct('name', {'1', '2'}, 'shaft', {'in', 'prop'}, ...
                'd', {60 + 2.5 * m, 400}, 'm', m);              % d_f,1 = d_o,in: s_R,1 = 0
            shaftIn = struct('name', 'in', 'x', onIn, 'top', []);
            tc.verifyEmpty(gbd.arch.layout.shaftFailure(shaftIn, pr, [], in, gears));
            tight = gears;
            tight(1).d = tight(1).d - 1;
            why = gbd.arch.layout.shaftFailure(shaftIn, pr, [], in, tight);
            tc.verifyEqual({why{1}, why{2}.shaft, why{2}.name, why{2}.op}, {'fit', 'in', 'd_f,1', '>='});
            tc.verifyEqual([why{2}.value, why{2}.limit], [59, 60], 'RelTol', 1e-12);
            tc.verifyEmpty(gbd.arch.layout.shaftFailure(shaftIn, pr, [], in));
            why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', setfield(onIn, 'ncr_ok', false), ...
                'top', []), pr, [], in, tight); %#ok<SFLD>
            tc.verifyEqual(why{1}, 'critical');                        % a shaft's cause comes first
            w = gbd.arch.layout.gearFit(tight, struct('in', 60, 'prop', 80));
            [tr, en] = gbd.arch.select.causes('M0', gbd.arch.select.countCause( ...
                gbd.arch.select.countCause({'fit'}), w{:}), [3 4]);
            tc.verifySubstring(en, 'a gear''s root circle lies inside its shaft');
            tc.verifySubstring(tr, 'bir dişlinin dip dairesi milinin içinde kalıyor');
            tc.verifySubstring(en, 'input shaft, d_f,1 = 59 mm < 60 mm');
            % the rims: s_R,1 = 0 is an integral pinion (below 1.2·2.25·3 = 8.1 mm), the
            % gear's s_R,2 = (400 - 7.5 - 80)/2 is not; 8.1 mm is the first rim that is not
            [w, rims] = gbd.arch.layout.gearFit(gears, struct('in', 60, 'prop', 80));
            tc.verifyEmpty(w);
            tc.verifyEqual({rims.name; rims.shaft}, {'1', '2'; 'in', 'prop'});
            tc.verifyEqual([rims.d_f; rims.d_o; rims.s_R; rims.s_min], [60, 392.5; 60, 80; 0, 156.25; 8.1, 8.1], ...
                'AbsTol', 1e-12);
            tc.verifyEqual([rims.integral], [true, false]);
            at = gears;
            at(1).d = 60 + 2.5 * m + 2 * 1.2 * 2.25 * m;
            [~, rims] = gbd.arch.layout.gearFit(at, struct('in', 60, 'prop', 80));
            tc.verifyEqual([rims.integral], [false, false]);
            at(1).d = at(1).d - 0.01;
            [~, rims] = gbd.arch.layout.gearFit(at, struct('in', 60, 'prop', 80));
            tc.verifyEqual([rims.integral], [true, false]);
            % the mass tail: the propeller shaft and flange, its three bearings, the housing,
            % the accessory drives and the misc share on the subtotal, in that order
            parts = struct('a', 3, 'b', 4);
            sh = struct('d_o', 60, 'd_i', 40);
            env = struct('a', 0, 'D_z', 300, 'L_g', 400);
            m = gbd.arch.layout.boxMass(parts, [1.5 0.5], struct('sh', sh), env, in);
            [p, s, f] = gbd.arch.layout.propShaftMass(sh, in);
            bearings = 2 * rgb_mass('bearing', in, 60, 1) + rgb_mass('bearing', in, 60, 1.2);
            housing = rgb_mass('housing', in, 0, 300, 400);
            sub = 3 + 4 + (1.5 + 0.5 + s + f) + bearings + housing + in.m_accessory;
            tc.verifyEqual(fieldnames(m)', {'a', 'b', 'prop_shaft', 'shafts', 'bearings', 'housing', ...
                'accessory', 'misc', 'total'});
            tc.verifyEqual([m.prop_shaft, m.shafts, m.bearings, m.housing, m.misc, m.total], ...
                [p, 1.5 + 0.5 + s + f, bearings, housing, in.misc_share * sub, sub * (1 + in.misc_share)], ...
                'RelTol', 1e-15);
            lb = gbd.arch.layout.boxMass(parts, [], struct('sh', sh), env, in);
            tc.verifyEqual(m.total - lb.total, (1 + in.misc_share) * 2, 'AbsTol', 1e-12);
        end

        function testBlocksOfShaftsOnBearings(tc)
            % the blocks an architecture with own shafts on bearings uses (M0): the DN of
            % those shafts among the failing checks, the masses of their bearings, the
            % bearings reference without the planet bearing; and the propeller shaft that
            % carries a gear, which without the gear's forces and with a vanishing gear disc
            % is the carrier-driven shaft of the same inputs
            in = gbd.arch.baseInputs(studyRegistry().toStruct());
            ok = struct('n_cr', 9000, 'n', 1000, 'ncr_ok', true, 'roller', struct('DN', 1e6));
            prop = struct('QJ', struct('DN', 1e6), 'n_cr', 5000, 'ncr_ok', true);
            tc.verifyEmpty(gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', ok, 'top', []), prop, [], in));
            fast = setfield(ok, 'roller', struct('DN', 2.5e6)); %#ok<SFLD>
            why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', fast, 'top', []), prop, [], in);
            tc.verifyEqual({why{1}, why{2}.shaft, why{2}.value, why{2}.limit}, {'DN', 'in', 2.5e6, in.DN_max});
            why = gbd.arch.layout.shaftFailure(struct('name', 'in', 'x', fast, 'top', []), ...
                setfield(prop, 'QJ', struct('DN', 3e6)), [], in); %#ok<SFLD>
            tc.verifyEqual({why{2}.shaft, why{2}.value}, {'prop', 3e6});   % the one furthest above the limit
            % the bearings of each own shaft on bearings first: two rollers and a QJ of width 1
            parts = struct('pinion', 3, 'gear', 4);
            sh = struct('d_o', 60, 'd_i', 36);
            env = struct('a', 150, 'D_z', 300, 'L_g', 400);
            m = gbd.arch.layout.boxMass(parts, 1.5, struct('sh', sh), env, in, 45);
            m0 = gbd.arch.layout.boxMass(parts, 1.5, struct('sh', sh), env, in);
            tc.verifyEqual(m.bearings - m0.bearings, 3 * rgb_mass('bearing', in, 45, 1), 'RelTol', 1e-12);
            tc.verifyEqual(m0, gbd.arch.layout.boxMass(parts, 1.5, struct('sh', sh), env, in, []));
            % the bearings reference of an architecture without planets
            [tr, en] = gbd.arch.entries.stepReference('layout.bearings', 'parallel');
            tc.verifyFalse(contains([tr en], {'planet', 'gezegen'}));
            tc.verifySubstring(en, 'bearing_req.m and rgb_layout.m');
            for id = {'layout.shafts', 'layout.critical', 'mass'}
                [a, b] = gbd.arch.entries.stepReference(id{1}, 'parallel');
                [c, d] = gbd.arch.entries.stepReference(id{1});
                tc.verifyEqual({a, b}, {c, d}, id{1});
            end
            tc.verifyError(@() gbd.arch.entries.stepReference('mass', 'spur'), 'gbd:arch:kind');
            % the gear-driven propeller shaft against the carrier-driven one
            none = struct('F1', 0, 'F2', 0, 'C1', 0, 'C2', 0);
            [x, top] = gbd.arch.layout.gearPropShaft(none, 0, 1e-12, in);
            p = gbd.arch.layout.propShaft(in);
            tc.verifyEmpty(top);
            for f = {'M_lim', 'M_alt', 'R_out_lim', 'R_in_lim', 'R_out_1', 'R_in_1'}
                tc.verifyEqual(x.(f{1}), p.(f{1}), 'RelTol', 1e-12, f{1});
            end
            tc.verifyEqual(x.sh, p.sh);
            tc.verifyEqual([x.QJ.P_eq, x.QJ.C_req, x.QJ.C0_req], [p.QJ.P_eq, p.QJ.C_req, p.QJ.C0_req], 'RelTol', 1e-12);
            for b = {'roller_out', 'roller_in'}
                tc.verifyEqual([x.(b{1}).P_eq, x.(b{1}).C_req, x.(b{1}).C0_req], ...
                    [p.(b{1}).P_eq, p.(b{1}).C_req, p.(b{1}).C0_req], 'RelTol', 1e-12, b{1});
            end
            tc.verifyEqual(x.n_cr, p.n_cr, 'RelTol', 1e-6);
            tc.verifyEqual(sort(fieldnames(x))', sort([fieldnames(p)', {'gear'}]));
            % a shaft no diameter carries gives its check at the largest diameter
            huge = struct('F1', 5e6, 'F2', 0, 'C1', 0, 'C2', 0);
            [x, top] = gbd.arch.layout.gearPropShaft(huge, 0, 10, in);
            tc.verifyEmpty(x);
            tc.verifyLessThan(min([top.n_f / in.nf_min, top.n_yield, top.n_ult]), 1);
            % the QJ takes the thrust and the gear's axial force step by step only when the
            % mission and the thrust spectrum share their time shares
            other = in;
            other.thrust_spectrum(:, 1) = [0.1; 0.8; 0.1];
            tc.verifyError(@() gbd.arch.layout.gearPropShaft(none, 0, 10, other), 'gbd:arch:spectrum');
            % the critical speeds of a propeller shaft that carries a gear need its disc
            gear = struct('F1', 1e4, 'F2', 4e3, 'C1', 0, 'C2', 500);
            x = gbd.arch.layout.gearPropShaft(gear, 3e3, 20, in);
            txt = gbd.arch.entries.texts('Kritik', 'Critical', 'n \ge n_{lim}', 'NASA RP-1152', 'NASA RP-1152', '', '');
            tc.verifyError(@() gbd.arch.entries.critical('layout.critical', txt, cell(0, 4), cell(0, 3), x, in), ...
                'gbd:arch:disc');
            e = gbd.arch.entries.critical('layout.critical', txt, {'m_d,prop', 20, 'kg', 'rgb_mass(''gear2'')'}, ...
                cell(0, 3), x, in);
            tc.verifyTrue(any(contains(e.guide_en.design, 'ω_crit,prop = 1/√(1/ω_p,prop² + 1/ω_d,prop²) = ')));
            tc.verifyTrue(any(contains(e.guide_en.design, [newline 'n_crit,prop = 60·ω_crit,prop/(2·π) = '])));
            % the mass reading of a propeller shaft that carries a gear, sized by a limit-load
            % check (a stand-in: the shaft of M0's runs is sized in fatigue): the gear's
            % forces at limit load with the propeller's, never that the stages do not size it
            txt = gbd.arch.entries.texts('Kütle', 'Mass', 'm \le m_{max}', 'ISO 281:2007', 'ISO 281:2007', '', '');
            txt.guide = struct('envelope', 'gear', 'propGear', true, 'propShaft', [ ...
                gbd.trace.check('n_f,prop', 1.8, '>=', 1.5), gbd.trace.check('n_y,prop', 1.1, '>=', 1), ...
                gbd.trace.check('n_u,prop', 4, '>=', 1)]);
            sub = 3 + 4 + 15 + 7 + 14 + 6;
            m = struct('shafts', 15, 'prop_shaft', 12, 'bearings', 7, 'housing', 14, 'accessory', 6, ...
                'misc', 0.1 * sub, 'total', 1.1 * sub);
            e = gbd.arch.entries.mass('mass', txt, {'d_1', 80, 'mm', 'iz: stage1'}, ...
                {'m_pinion', 3, 'kg'; 'm_gear', 4, 'kg'}, m, {'D_z', 300, 'mm'}, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['Its diameter is set by the limit-load check ' ...
                'n_y,prop (margin 10 %): the limit moment M_lim,prop at its most loaded section, from K_tr times the ' ...
                'forces of the gear it carries and n_z times the propeller weight with M_gyro; the limit torque ' ...
                'K_tr·T_prop,design and the thrust with the gear''s axial force at limit load F_thrust + ' ...
                'K_tr·F_a,gear. The gear brings the forces of the stage onto this shaft']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['Çapını sınır yük kontrolü n_y,prop belirler ' ...
                '(pay %10): en yüklü kesitindeki sınır momenti M_lim,prop']);
            tc.verifyFalse(contains(strjoin([e.guide_en.meaning, e.guide_tr.meaning], ' '), ...
                {'do not size it', 'boyutlandırmaz'}));
        end

        function testParallelStageWordsItsPowerPaths(tc)
            % K_γ of a parallel stage: in the words of a first stage before a planetary stage
            % when the architecture names no power paths (M1), of one power path when it
            % names one, of two paths sharing the load equally when it names two (M3), whose
            % stage then feeds its shafts the torque of the paths through them and the housing
            % only through the axis offset; more paths are not worded by this builder
            in = gbd.arch.m1.toLegacyInputs(studyRegistry().toStruct());
            s = gbd.arch.stage.parallelSize(31, 112, in.T_PT, in.n_PT, in, 'helical');
            txt = gbd.arch.entries.texts('Kademe', 'Stage', 'v \le v_{max}', 'NASA RP-1152', 'NASA RP-1152', '', '');
            lead = {'z_1', 31, '–', 'iz: select'; 'z_2', 112, '–', 'iz: select'};
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', 15, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', gbd.arch.entries.plvSource());
            source = @(e) e.inputs.source{strcmp(e.inputs.name, 'K_γ')};
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, in, opt);
            tc.verifyEqual(source(e), 'varsayım: rgb_inputs.f.Kgam (birinci kademede planet yok)');
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'load sharing between planets (K_γ, here 1)');
            opt.paths = 1;
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, in, opt);
            tc.verifyEqual(source(e), 'varsayım: rgb_inputs.f.Kgam (tek güç yolu)');
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), ['load sharing between planets or power paths ' ...
                '(K_γ; with one power path there is no load to share, 1)']);
            tc.verifySubstring(strjoin(e.guide_tr.method, ' '), 'tek güç yolunda paylaşılacak yük yoktur, 1)');
            opt.paths = 2;
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, in, opt);
            tc.verifyEqual(source(e), 'uygulamanın varsayımı: rgb_inputs.f.Kgam (iki güç yolu, eşit paylaşım)');
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), ['(K_γ; the app assumes that the two power ' ...
                'paths share the load equally, the input pinion floating between them: US 4,312,244; the split ' ...
                'is exactly equal when the idlers face each other across the pinion, and a K_γ above 1 covers an ' ...
                'unequal split; the torque of the stage is that of one path, 1)']);
            tc.verifySubstring(strjoin(e.guide_tr.method, ' '), ['uygulama iki güç yolunun yükü eşit ' ...
                'paylaştığını varsayar, giriş pinyonu aralarında yüzer']);
            next = strjoin(e.guide_en.next, ' ');
            tc.verifySubstring(next, 'the torque of each shaft is that of the power paths through it.');
            tc.verifySubstring(next, 'mass (Mass breakdown): d_1, d_2 and b_1 give the gear masses.');
            tc.verifyFalse(contains(next, 'the section of the housing'), next);
            tc.verifySubstring(strjoin(e.guide_tr.next, ' '), 'her milin torku içinden geçen güç yollarınınkidir.');
            opt.paths = 3;
            tc.verifyError(@() gbd.arch.entries.parallelStage('stage1', txt, lead, s, in, opt), 'gbd:arch:paths');
        end

        function testTeethFunnelWithoutPlanetCounts(tc)
            % a funnel of sets without planet counts (M0): its last count is the sets that
            % pass, and the item of the part 'design' is the ratio window alone
            V = gbd.trace.guideValues(gbd.trace.inTable({'i_target', 3.04, '–', 'iz: derived.ratio'; ...
                'i_tol', 0.005, '–', 'varsayım: rgb_inputs.i_tol'}), ...
                gbd.trace.outTable({'n_space', 100, '–'; 'n_ratio', 3, '–'}));
            steps = struct('name', {'n_space', 'n_ratio'}, 'symbol', {'n_space', 'n_ratio'}, ...
                'tr', {'', 'oran penceresi'}, 'en', {'', 'the ratio window'}, 'lever_tr', {'', 'b'}, ...
                'lever_en', {'', 'b'});
            design = gbd.arch.entries.teethFunnel(V, steps, 'en');
            tc.verifyEqual(numel(design), 2);
            tc.verifyEqual(strsplit(design{2}, newline), {'Ratio window.', ...
                'i_low = (1 − i_tol)·i_target = (1 − 0.005)·3.04 = 3.0248', ...
                'i_high = (1 + i_tol)·i_target = (1 + 0.005)·3.04 = 3.0552'});
        end

        function testUndercutGroupsRangesByStartAndLimit(tc)
            % the limit of each helix angle with its source; the low ranges grouped by their
            % start and largest undercut count, three names joined; the design's teeth
            u = @(lang, ranges, design) gbd.arch.entries.undercut(lang, 20, ranges, design);
            none = cell(0, 3);
            % a helical and a spur range of the same start: two sentences, each its limit
            c = u('en', {'z_1', 15, 15; 'z_p', 15, 0}, none);
            tc.verifyEqual(numel(c), 4);
            tc.verifyTrue(any(strcmp(c, 'The range of z_1 starts at 15, which is marginal; the search accepts it.')));
            tc.verifyTrue(any(strcmp(c, ['The range of z_p starts at 15: those of 15–17 teeth are undercut; the ' ...
                'search still accepts them.'])));
            tc.verifyTrue(any(contains(c, '(Dudley''s Handbook of Practical Gear Design and Manufacture, section 9.1.2)')));
            c = u('tr', {'z_1', 15, 15; 'z_p', 15, 0}, none);
            tc.verifyTrue(any(strcmp(c, 'z_1 aralığının alt ucu 15: 15 diş alttan kesilmenin sınırındadır; arama onu kabul eder.')));
            tc.verifyTrue(any(contains(c, 'alın kesitindeki eşdeğer düz dişliyle')));
            % three ranges of the same start and limit
            c = u('en', {'z_s', 16, 0; 'z_p', 16, 0; 'z_r', 16, 0}, none);
            tc.verifyEqual(c{end}, ['The ranges of z_s, z_p and z_r start at 16: those of 16–17 teeth are ' ...
                'undercut; the search still accepts them.']);
            c = u('tr', {'z_s', 16, 0; 'z_p', 16, 0; 'z_r', 16, 0}, none);
            tc.verifyEqual(c{end}, ['z_s, z_p ve z_r aralıklarının alt ucu 16: 16–17 dişi olanlar alttan ' ...
                'kesiktir; arama onları yine de kabul eder.']);
            % a design of mixed helix angles, and three spur teeth
            c = u('en', none, {'z_1', 16, 15; 'z_s', 18, 0});
            tc.verifyEqual(c, {'This design has z_1 = 16, z_s = 18: none is undercut.'});
            c = u('en', none, {'z_1', 15, 15; 'z_s', 17, 0});
            tc.verifyEqual(c, {'This design has z_1 = 15, z_s = 17; undercut: z_1 and z_s.'});
            c = u('tr', none, {'z_1', 15, 15; 'z_s', 17, 0});
            tc.verifyEqual(c, {'Bu tasarımda z_1 = 15, z_s = 17; alttan kesik olanlar: z_1 ve z_s.'});
            c = u('tr', none, {'z_1', 15, 15; 'z_s', 18, 0});
            tc.verifyEqual(c, {'Bu tasarımda z_1 = 15, z_s = 18; alttan kesik olan: z_1.'});
            c = u('en', none, {'z_s', 20, 0; 'z_p', 30, 0; 'z_r', 80, 0});
            tc.verifyEqual(c, {'This design has z_s = 20, z_p = 30, z_r = 80: all have at least 18 teeth, free of undercut.'});
            c = u('tr', none, {'z_s', 20, 0; 'z_p', 30, 0; 'z_r', 80, 0});
            tc.verifyEqual(c, {'Bu tasarımda z_s = 20, z_p = 30, z_r = 80: hepsi en az 18 dişlidir, alttan kesilmez.'});
        end

        function testCriticalSupportsFollowTheSpans(tc)
            % spans without a support name none; an unknown support is an error
            in = rgb_inputs(); L = tc.Legacy.best;
            txt = struct('title_tr', 'Kritik hızlar', 'title_en', 'Critical speeds', 'formula_tex', 'n \ge n_{lim}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            txt.guide = struct('spans', struct('name', 'in', 'L', 'L_1', 'disc', 'm_d,in'));
            e = gbd.arch.entries.critical('layout.critical', txt, cell(0, 4), cell(0, 3), L.prop, in);
            for lang = {'tr', 'en'}
                m = e.(['guide_' lang{1}]).method;
                m = m{startsWith(m, gbd.ui.byLang(lang{1}, 'Diskli miller', 'Shafts with a disc'))};
                tc.verifyFalse(contains(m, {'spline', 'yiv', 'bearings', 'rulmanlar'}), lang{1});
            end
            tc.verifySubstring(strjoin(e.guide_en.method, ' '), 'a hollow beam on two simple supports with the disc');
            txt.guide.spans.support = 'bolts';
            tc.verifyError(@() gbd.arch.entries.critical('layout.critical', txt, cell(0, 4), cell(0, 3), L.prop, in), ...
                'gbd:arch:support');
            txt.guide.spans.support = [];
            tc.verifyError(@() gbd.arch.entries.critical('layout.critical', txt, cell(0, 4), cell(0, 3), L.prop, in), ...
                'gbd:arch:support');
        end

        function testBearingReadingWhenThePlanetBearingFails(tc)
            % a planet bearing that fails its life even with the mission profile says so,
            % in both languages
            in = rgb_inputs(); L = tc.Legacy.best;
            in.L10_req = 1e9;
            txt = struct('title_tr', 'Rulmanlar', 'title_en', 'Bearings', 'formula_tex', 'DN \le DN_{max}', ...
                'reference_tr', 'ISO 281:2007', 'reference_en', 'ISO 281:2007', 'note_tr', '', 'note_en', '');
            one = struct('t', L.t, 's', L.s2, 'stage', '2', 'id', 'stage2', 'tag', '');
            e = gbd.arch.entries.bearings('layout.bearings', txt, one, cell(0, 4), {'in', L.inp}, L.prop, in);
            tc.verifySubstring(strjoin(e.guide_en.meaning, ' '), ['h is below L_10,req = 1,000,000,000 h: the ' ...
                'planet bearing fails even with the mission profile (A-05).']);
            tc.verifySubstring(strjoin(e.guide_tr.meaning, ' '), ['h değerinin altındadır: planet rulmanı görev ' ...
                'profiliyle (A-05) de geçmez.']);
        end

        function testModuleReadingNamesWhatFailsBelowIt(tc)
            % the reading of a planetary stage's module names what fails at the next
            % smaller module the post gap allows, sized at the stage's torque and speed:
            % the study's planetary stage (39/31/101, N = 5, 2.25 mm) under changed limits;
            % at 2 mm it has S_H,sp = 1.026, S_F,1,sp = 1.642, L_10,mis = 7,376 h and
            % s_0 = 6.215. A gear check furthest below its limit there that is not the one
            % nearest its limit at the stage's module is named beside it. Where the gears
            % pass there and the planet bearing does not, the levers follow the criterion
            % that fails, its life or its static safety; the speed of the carrier is named
            % only for a carrier that is not the output, and the bearing's symbol carries
            % the stage's number when the stage has one
            in0 = rgb_inputs(); L = tc.Legacy.best; t = L.t;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            lead = {'z_s', t.zs, '–', 'iz: select'; 'z_p', t.zp, '–', 'iz: select'; 'z_r', t.zr, '–', 'iz: select'
                'N', t.N, '–', 'iz: select'; 'u_1', t.u1, '–', 'iz: select'
                'T_design', in0.T_PT, 'N·m', 'iz: derived.torque'; 'n_out', in0.n_PT, 'rpm', 'parametre: n_out_rpm'};
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource(), 'ratio', 'u_1');
            stage = @(in, o) gbd.arch.entries.planetaryStage('stage2', txt, lead, t, L.s2, in0.n_PT / t.u1, in, o);
            text = @(e, lang) strjoin(e.(['guide_' lang]).meaning, newline);
            x = planet_stage(t.zs, t.zp, t.zr, t.N, 2, ceil(in0.psi2 * min(t.zs, t.zp) * 2), in0.T_PT * t.u1, ...
                in0.n_PT / t.u1, in0);                     % the stage at 2 mm
            tc.assertEqual(L.s2.m, 2.25);
            % S_F,1,sp falls furthest below its limit at 2 mm, S_H,sp is nearest at 2.25 mm
            in = in0;  in.SF_min = 2;
            e = stage(in, opt);
            tc.verifySubstring(text(e, 'en'), sprintf(['m = 2.25 mm is the first module that meets every criterion: ' ...
                'the smaller ones of the list (the nearest 2 mm) fail at least one. At 2 mm, the nearest smaller ' ...
                'module the post gap allows, the gear check furthest below its limit is S_F,1,sp (S_F,1,sp = %s < 2), ' ...
                'not S_H,sp, the check nearest its limit at 2.25 mm.'], gbd.ui.fmt(x.r_sp.S_F1, 'en', 'Round', 'down')));
            tc.verifySubstring(text(e, 'tr'), sprintf(['m = 2,25 mm, bütün ölçütleri sağlayan ilk modüldür: listede ' ...
                'ondan küçük olanlar (en yakını 2 mm) en az bir ölçütü sağlamaz. Planet boşluğunun izin verdiği en ' ...
                'yakın küçük modül 2 mm''de sınırının en çok altında kalan dişli kontrolü, 2,25 mm''de sınırına en ' ...
                'yakın kontrol olan S_H,sp değil, S_F,1,sp olur (S_F,1,sp = %s < 2).'], ...
                gbd.ui.fmt(x.r_sp.S_F1, 'tr', 'Round', 'down')));
            % the study's limits: S_H,sp both, and no such sentence
            e = stage(in0, opt);
            tc.verifyTrue(any(startsWith(e.guide_en.meaning, 'The check that governs is S_H,sp')));
            tc.verifyFalse(contains([text(e, 'en') text(e, 'tr')], {'furthest below its limit', 'en çok altında'}));
            % the gears pass at 2 mm (S_H,min = 1), the planet bearing's life does not
            life = ['Its life grows with its load rating C, which a wider face (longer rollers) or a larger planet ' ...
                '(larger rollers) raises, and falls with its load P and with the planet''s speed relative to the ' ...
                'carrier n_p,rel; more planets lower the gear load on each bearing.'];
            in = in0;  in.SH_min = 1;
            e = stage(in, opt);
            tc.verifySubstring(text(e, 'en'), sprintf(['the gears pass but the planet bearing does not ' ...
                '(L_10,mis = %s h < 12,000 h): the planet bearing (layout.bearings) sets the module of this stage. %s'], ...
                gbd.ui.fmt(x.brg.L10_mission, 'en', 'Decimals', 0, 'Round', 'down'), life));
            tc.verifyFalse(contains(text(e, 'en'), {'carrier speed', 'F_c', 'C_0'}));
            tc.verifyFalse(contains(text(e, 'tr'), {'taşıyıcı devri', 'F_c', 'C_0'}));
            % its static safety (L_10,req = 5,000 h, s_0,min = 7)
            in.L10_req = 5000;  in.s0_min = 7;
            e = stage(in, opt);
            static = ['Its static safety grows with its static load rating C_0, which a wider face (longer rollers) ' ...
                'or a larger planet (larger rollers) raises, and falls with its static load, from K_tr·F_gear and ' ...
                'k_os²·F_c; more planets lower the gear load on each bearing.'];
            tc.verifySubstring(text(e, 'en'), sprintf(['the gears pass but the planet bearing does not (s_0 = %s < 7): ' ...
                'the planet bearing (layout.bearings) sets the module of this stage. %s'], ...
                gbd.ui.fmt(x.brg.s0, 'en', 'Round', 'down'), static));
            tc.verifySubstring(text(e, 'tr'), sprintf(['dişliler geçer ama planet rulmanı geçmez (s_0 = %s < 7): bu ' ...
                'kademenin modülünü planet rulmanı (layout.bearings) belirler. Statik emniyeti, daha geniş bir ' ...
                'dişin (daha uzun makaralar) ya da daha büyük bir planetin (daha büyük makaralar) büyüttüğü statik ' ...
                'yük sayısı C_0 ile büyür; K_tr·F_gear ve k_os²·F_c''den gelen statik yüküyle düşer; daha çok planet ' ...
                'her rulmanın dişli yükünü düşürür.'], gbd.ui.fmt(x.brg.s0, 'tr', 'Round', 'down')));
            tc.verifyFalse(contains(text(e, 'en'), {'Its life grows', 'carrier speed'}));
            % the first of two stages, whose carrier drives the next: its tag and its carrier
            o = opt;  o.tag = '1';  o.output = false;
            e = stage(in, o);
            tc.verifySubstring(text(e, 'en'), sprintf(['(s_0,1 = %s < 7): the planet bearing (layout.bearings) sets ' ...
                'the module of this stage. %s Its centrifugal load F_c,1 = m_planet,1·r_c,1·ω_c,1²/1000 (r_c,1 in mm) ' ...
                'grows with the speed of this stage''s carrier, which is not the output: at a given sun a larger ' ...
                'share of the ratio in this stage slows the carrier but raises F_c,1 through the larger planet and ' ...
                'r_c,1; the planet''s larger rollers raise C_0 too, and a smaller share lowers both (layout.bearings).'], ...
                gbd.ui.fmt(x.brg.s0, 'en', 'Round', 'down'), static));
            tc.verifySubstring(text(e, 'tr'), ['her rulmanın dişli yükünü düşürür. Merkezkaç yükü F_c,1 = ' ...
                'm_planet,1·r_c,1·ω_c,1²/1000 (r_c,1 mm cinsinden) çıkış olmayan bu taşıyıcının devriyle büyür: ' ...
                'belli bir güneşte oranın bu kademedeki payı büyüdükçe taşıyıcı yavaşlar ama daha büyük planet ve ' ...
                'r_c,1 ile F_c,1 büyür; planetin daha büyük makaraları C_0''ı da büyütür, daha küçük bir pay ikisini ' ...
                'de küçültür (layout.bearings).']);
            % the static safety grows with a wider face whatever the centrifugal load: no
            % condition on the face width
            tc.verifyFalse(contains(text(e, 'en'), 'A wider face raises the centrifugal load too'));
            % its life: a wider face raises C as b^(7/9) and F_c as b, so it lengthens the
            % life only while F_c stays below about 1.87 τ_j F_gear; the reading says which
            % way it goes at the smaller module, by the loads of its planet bearing
            in = in0;  in.SH_min = 1;
            way = @(tag, lang, verdict) sprintf(gbd.ui.byLang(lang, ...
                '%s mm''de F_c%s = %s N ve F_gear%s = %s N; görev boyunca daha geniş bir diş burada ömrü %s.', ...
                'At %s mm F_c%s = %s N and F_gear%s = %s N: over the mission a wider face %s the life here.'), ...
                gbd.ui.fmt(2, lang), tag, gbd.ui.fmt(x.brg.F_c, lang), tag, gbd.ui.fmt(x.brg.F_gear, lang), verdict);
            e = stage(in, o);
            tc.verifySubstring(text(e, 'en'), ['A wider face raises the centrifugal load too, as the planet''s ' ...
                'mass grows with the face width b: C grows as b^(7/9), F_c,1 as b. So in a step j of the mission a ' ...
                'wider face lengthens the life only while F_c,1 < √3.5·τ_j·F_gear,1 ≈ 1.87·τ_j·F_gear,1. ' ...
                way(',1', 'en', 'lengthens')]);
            tc.verifySubstring(text(e, 'tr'), ['Daha geniş bir diş merkezkaç yükünü de büyütür, çünkü planetin ' ...
                'kütlesi diş genişliği b ile büyür: C, b^(7/9) ile, F_c,1 ise b ile büyür. Bu yüzden görevin bir j ' ...
                'adımında daha geniş bir diş ömrü ancak F_c,1 < √3,5·τ_j·F_gear,1 ≈ 1,87·τ_j·F_gear,1 oldukça ' ...
                'uzatır. ' way(',1', 'tr', 'uzatır')]);
            % a mission of one step whose torque share leaves F_c at twice τ·F_gear: a wider
            % face shortens the life, which the reading says for this carrier and for an
            % output carrier as well (the life limit raised so that the bearing still fails)
            in.mission = [1, x.brg.F_c / (2 * x.brg.F_gear)];
            in.L10_req = 1e12;
            e = stage(in, o);
            tc.verifySubstring(text(e, 'en'), way(',1', 'en', 'shortens'));
            tc.verifySubstring(text(e, 'tr'), way(',1', 'tr', 'kısaltır'));
            e = stage(in, opt);
            tc.verifySubstring(text(e, 'en'), way('', 'en', 'shortens'));
            tc.verifyFalse(contains(text(e, 'en'), 'carrier, which is not the output'));
            verifyTraceTexts(tc, e);
        end

        function testStaticCheckGoverningNamesItsTorque(tc)
            % with a large K_tr the static check governs: the reading names the short-time
            % torque of the stage, K_tr·T_design for a parallel and K_tr·T_s for a
            % planetary stage
            in = rgb_inputs(); L = tc.Legacy.best;
            in.K_over = 4;
            txt = struct('title_tr', 'Kademe', 'title_en', 'Stage', 'formula_tex', 'v \le v_{max}', ...
                'reference_tr', 'NASA RP-1152', 'reference_en', 'NASA RP-1152', 'note_tr', '', 'note_en', '');
            lead = {'z_1', L.t.z1, '–', 'iz: select'};
            s = gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT, in.n_PT, in, 'helical');
            opt = struct('stage', '1', 'gear', {{'1', '2'}}, 'beta', in.beta1, 'beta_src', 'varsayım: rgb_inputs.beta1', ...
                'v_max', 200, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.parallelStage('stage1', txt, lead, s, in, opt);
            tc.verifyTrue(any(startsWith(e.guide_en.meaning, ['The check that governs is S_H,st (margin 15 %): the ' ...
                'static check at the short-time torque K_tr·T_design; '])), strjoin(e.guide_en.meaning, newline));
            tc.verifyTrue(any(startsWith(e.guide_tr.meaning, ['Belirleyici kontrol S_H,st (pay %15): kısa süreli ' ...
                'tork K_tr·T_design ile statik kontrol; '])));
            Ts = in.T_PT * L.t.u1;  ns = in.n_PT / L.t.u1;
            s2 = gbd.arch.stage.planetarySize(L.t, Ts, ns, in);
            opt = struct('stage', '2', 'v_max', 100, 'v_max_src', gbd.arch.entries.plvSource());
            e = gbd.arch.entries.planetaryStage('stage2', txt, [lead; {'N', L.t.N, '–', 'iz: select'}], L.t, s2, ns, in, opt);
            tc.verifyTrue(any(startsWith(e.guide_en.meaning, ['The check that governs is S_H,sp,st (margin 12 %): ' ...
                'the static check at the short-time torque K_tr·T_s; '])), strjoin(e.guide_en.meaning, newline));
            tc.verifyTrue(any(startsWith(e.guide_tr.meaning, ['Belirleyici kontrol S_H,sp,st (pay %12): kısa ' ...
                'süreli tork K_tr·T_s ile statik kontrol; '])));
        end

        function testTeethFunnelWithAnEmptyStep(tc)
            % a rule that leaves no set: no division by zero, the strongest filter at 0 %
            V = gbd.trace.guideValues({'i_target', 12.94, '–', 'iz: derived.ratio'; 'i_tol', 0.02, '–', 'varsayım'}, ...
                {'n_space', 1000, '–'; 'n_ratio', 0, '–'; 'n_gap', 0, '–'; 'n_sets,N=3', 0, '–'});
            steps = struct('name', {'n_space', 'n_ratio', 'n_gap'}, 'symbol', {'n_space', 'n_ratio', 'n_gap'}, ...
                'tr', {'', 'oran penceresi', 'planet boşluğu kuralı'}, 'en', {'', 'the ratio window', ...
                'the planet gap rule'}, 'lever_tr', {'', 'i_tol onu gevşetir', 'c_min onu değiştirir'}, ...
                'lever_en', {'', 'i_tol loosens it', 'c_min moves it'});
            for lang = {'tr', 'en'}
                [design, meaning] = gbd.arch.entries.teethFunnel(V, steps, lang{1});
                tc.verifyFalse(contains(strjoin([design, meaning], ' '), {'NaN', 'Inf'}), lang{1});
            end
            [design, meaning] = gbd.arch.entries.teethFunnel(V, steps, 'en');
            tc.verifySubstring(design{1}, 'The ratio window leaves n_ratio = 0 sets (0 %); the planet gap rule n_gap = 0 (0 %).');
            tc.verifyEqual(meaning, {'The strongest filter is the ratio window: it leaves 0 % of the sets before it; i_tol loosens it.'});
            [~, meaning] = gbd.arch.entries.teethFunnel(V, steps, 'tr');
            tc.verifyEqual(meaning, {'En güçlü süzgeç: oran penceresi (önündeki takımların %0 kadarını bırakır); i_tol onu gevşetir.'});
            % a Turkish rule name that begins with i or ı takes the Turkish capital
            steps(2).tr = 'iç dişli kuralı';
            design = gbd.arch.entries.teethFunnel(V, steps, 'tr');
            tc.verifySubstring(design{1}, 'İç dişli kuralı n_ratio = 0 takım bırakır');
            steps(2).tr = 'ısıl sınır';
            design = gbd.arch.entries.teethFunnel(V, steps, 'tr');
            tc.verifySubstring(design{1}, 'Isıl sınır n_ratio = 0 takım bırakır');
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
            % an entry whose failure does not stop the run (false): the entries after it
            % are built and added, and the first one that fails and stops gives the
            % message; without such a later one, the first failed check is named
            rec = gbd.trace.Recorder();
            [ok, tr, en] = gbd.arch.entries.record(rec, {@() entry('a', 0), false
                                                         @() entry('b', 2), []
                                                         @() entry('c', 0), @() deal('neden', 'cause')
                                                         never, []});
            tc.verifyEqual({ok, tr, en}, {false, 'neden', 'cause'});
            tc.verifyEqual(rec.ids()', {'a', 'b', 'c'});
            rec = gbd.trace.Recorder();
            [ok, tr, en] = gbd.arch.entries.record(rec, {@() entry('d', 0), false; @() entry('e', 2), []});
            [tr_d, en_d] = gbd.trace.checkMessage(entry('d', 0));
            tc.verifyEqual({ok, tr, en}, {false, tr_d, en_d});
            tc.verifyEqual(rec.ids()', {'d', 'e'});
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
            [sel, L, source, empty, speed] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            [best, best_N, keep, why] = gbd.arch.select.pick(D, [1 1 2], lim, 2);
            tc.verifyEqual(sel, struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why));
            tc.verifyEqual({L.id, source}, {3, T.label_selected});        % the 50 kg design runs too fast
            [tr, en] = empty();
            [tr_e, en_e] = gbd.arch.select.emptyMessage(D, why, lim);
            tc.verifyEqual({tr, en}, {tr_e, en_e});
            tc.verifyEqual(func2str(speed), func2str(empty));             % the speed check stops as the others
            lim.m_max = 40;                                               % the mass limit removes all
            [~, L, source, ~, speed] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            tc.verifyEqual({L.id, source}, {2, T.label_lightest});
            % the lightest valid design, which the mass entry stops on, runs too fast as
            % well: its speed check does not stop the run before the mass entry
            tc.verifyEqual(speed, false);
            lim.m_max = 100;
            for plv = {'label_lightest_plv', 'label_lightest_plv_stage1'}  % the speed removes the rest
                [~, L, source, empty, speed] = gbd.arch.select.apply(D(2), 1, 1, lim, plv{1});
                tc.verifyEqual({L.id, source}, {2, T.(plv{1})});
                tc.verifyEqual(func2str(speed), func2str(empty));
            end
            tc.verifySubstring(T.label_lightest_plv_stage1, 'iz: stage1)');
            lim.offset_min = 130;                                         % the offset removes the rest
            [sel, L, source] = gbd.arch.select.apply(D, [1 1 2], 2, lim, 'label_lightest_plv');
            tc.verifyEqual(sel.why, struct('mass', 0, 'plv', 1, 'offset', 2));
            tc.verifyEqual({L.id, source}, {3, T.label_lightest_offset});
        end
    end
end

function L = standIn(k, mass, hunt, valid, v)
% A stand-in design of candidate k for gbd.arch.select.prunedSearch: its id and its key
% (pitch line speed v(k), 40 m/s when v is left out, against 100 m/s), or [] when the
% candidate gives no valid design.
L = [];
if nargin < 5
    v = 40 * ones(size(mass));
end
if valid(k)
    L = struct('id', k, 'key', struct('mass', mass(k), 'ratio', 8, 'ratio_err', 0.001, 'hunt', hunt(k), ...
        'v', v(k), 'v_max', 100, 'offset', NaN));
end
end

function ticks = drawnMassTicks(tc, res)
% The tick labels of the mass figure as gbd.report.figures draws them into a temporary
% folder, read from its axes when the figure closes (a default DeleteFcn of the axes,
% restored afterwards); a cell row in the order of the parts.
seen = containers.Map({'ticks'}, {{}});
old = get(groot, 'defaultAxesDeleteFcn');
set(groot, 'defaultAxesDeleteFcn', @(ax, ~) keepTicks(seen, ax));
restore = onCleanup(@() set(groot, 'defaultAxesDeleteFcn', old));
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
gbd.report.figures(res, folder);
clear restore
ticks = seen('ticks');
end

function keepTicks(seen, ax)
% The tick labels of the axes ax with text, kept in seen (a handle the caller reads).
labels = cellstr(get(ax, 'YTickLabel'));
if ~isempty(labels) && ~all(cellfun(@isempty, labels))
    seen('ticks') = reshape(labels, 1, []); %#ok<NASGU> a handle: the caller reads it
end
end

function e = selectOf(D, lim, txt, in)
% The select entry of the designs D, one group, with the limits lim and the texts txt.
group = ones(1, numel(D));
[best, best_N, keep, why] = gbd.arch.select.pick(D, group, lim, 1);
sel = struct('best', best, 'best_N', {best_N}, 'keep', keep, 'why', why);
e = gbd.arch.entries.select('select', txt, 'geçerli tasarımlar', D, group, {'N=1'}, lim, sel, ...
    {'z_1', 30, '–'; 'z_2', 100, '–'}, in);
end

function r = bestGearReading(t, Ts, ns, in)
% The gear rating of the planetary stage of set t nearest to its minimum at the module
% where it comes nearest, over the modules that leave the post gap: the twelve rating
% checks of the stage entry (both meshes, rated and static), each as value/minimum.
r = [];
for m = in.modules
    if m * t.gap < in.post_gap_min, continue, end
    s = planet_stage(t.zs, t.zp, t.zr, t.N, m, ceil(in.psi2 * min(t.zs * m, t.zp * m)), Ts, ns, in);
    rows = cell(0, 3);
    for mesh = {'sp', s.r_sp, s.rs_sp; 'pr', s.r_pr, s.rs_pr}.'
        [k, x, xs] = mesh{:};
        rows = [rows; {['S_H,' k], x.S_H, in.SH_min; ['S_F,1,' k], x.S_F1, in.SF_min; ...
            ['S_F,2,' k], x.S_F2, in.SF_min; ['S_H,' k ',st'], xs.S_H, in.SH_min; ...
            ['S_F,1,' k ',st'], xs.S_F1, in.SF_min; ['S_F,2,' k ',st'], xs.S_F2, in.SF_min}]; %#ok<AGROW>
    end
    r = nearer(r, rows);
end
end

function r = bestParallelReading(z1, z2, in)
% The gear rating of the parallel stage z1/z2 nearest to its minimum at the module where
% it comes nearest: the six rating checks of the stage entry, rated and static.
fs = in.f;  fs.ZNT = in.ZNT_static;  fs.YNT = in.YNT_static;
r = [];
for mn = in.modules
    d1 = z1 * mn / cos(deg2rad(in.beta1));
    g = gear_geometry(z1, z2, mn, in.beta1, ceil(in.psi1 * d1), false, in.alpha_n);
    x = iso6336_lite(g, in.T_PT, in.n_PT, in.f);
    xs = iso6336_lite(g, in.K_over * in.T_PT, in.n_PT, fs);
    r = nearer(r, {'S_H', x.S_H, in.SH_min; 'S_F,1', x.S_F1, in.SF_min; 'S_F,2', x.S_F2, in.SF_min; ...
        'S_H,st', xs.S_H, in.SH_min; 'S_F,1,st', xs.S_F1, in.SF_min; 'S_F,2,st', xs.S_F2, in.SF_min});
end
end

function r = nearer(r, rows)
% Of the rows {name, value, minimum} of one module, the one with the smallest
% value/minimum; it replaces r when that is larger than r's.
[margin, k] = min(cell2mat(rows(:, 2)) ./ cell2mat(rows(:, 3)));
if isempty(r) || margin > r.margin
    r = struct('name', rows{k, 1}, 'value', rows{k, 2}, 'op', '>=', 'limit', rows{k, 3}, ...
        'unit', '–', 'shaft', '', 'margin', margin);
end
end

function [L10, s0] = bestBearing(t, Ts, ns, in)
% The largest mission life and static safety of the planet bearing of set t over the
% modules that leave the post gap and at which the gears pass.
[L10, s0] = deal(0);
for m = in.modules
    if m * t.gap < in.post_gap_min, continue, end
    s = planet_stage(t.zs, t.zp, t.zr, t.N, m, ceil(in.psi2 * min(t.zs * m, t.zp * m)), Ts, ns, in);
    if s.gears_ok
        [L10, s0] = deal(max(L10, s.brg.L10_mission), max(s0, s.brg.s0));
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
