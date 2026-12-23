classdef M2Test < matlab.unittest.TestCase
%M2TEST M2, two planetary stages in series: its catalog entry, its pairs, its pruned search, its runs and its views.
%   The class setup runs the lower-speed case once (lowSpeedCase below: the PT6A-like
%   case at 15,000 rpm, where the roller planet bearings of the first stage pass) and
%   times it. The tests cover the window of M2, computed again from its search ranges
%   and the published limits, and the rest of its catalog entry; its pairs against a
%   recount independent of the code under test; the exactness of the pruned search
%   against the search without pruning, also with a speed limit the lightest designs fail;
%   the PT6A-like run, which stops on the life of the first stage's roller planet
%   bearings (plain ones: PlainDesignTest); the lower-speed run (its
%   time, its trace, its guides and texts, the second stage sized at the largest sun
%   torque and speed of its pairs), the second stage's reading at its own pair's load
%   where the planet bearing sets its module, the groups without a pair of tooth sets
%   and what stops the pairs of the others, the texts of a run that pairs the sets of
%   two stages, its result and design key, the blocks each design is built from, its
%   masses and housing against an independent computation, the lower bound of the
%   pruning against every design, the pruned search against the search without pruning
%   over several groups, the reading of a stage whose module the planet bearing sets,
%   its description and summary, its drawing and figures; a run without a pair of tooth
%   sets.

    properties
        Res     % gbd.run(lowSpeedCase()): a forced M2 run whose roller planet bearings pass
        Time    % its run time [s]
        Full    % the result of the same case's search without pruning (gbd.arch.m2.run, 'Prune', false)
    end

    methods (TestClassSetup)
        function runTheLowerSpeedCase(tc)
            t0 = tic;
            tc.Res = gbd.run(lowSpeedCase());
            tc.Time = toc(t0);
            tc.Full = gbd.arch.m2.run(lowSpeedCase(), gbd.trace.Recorder(), 'Prune', false);
        end
    end

    methods (Test)
        % ---- the catalog entry
        function testWindow(tc)                                % as M4Test.testWindow, two stages
            % the product over the stages of max(search_lo, published_lo) and of
            % min(search_hi, published_hi), the search ranges from gbd.arch.m2.ranges(),
            % the published limits from catalog().stages, rounded outward to 0.001, is
            % catalog().window; then the window itself. The window of a stage, the one
            % its sets are searched in, is the same range rounded outward
            C = gbd.arch.catalog(); m2 = C(strcmp({C.code}, 'M2'));
            r = gbd.arch.m2.ranges();                          % i = 1 + z_r/z_s, z_r = z_s + 2 z_p
            srch = 2 + 2 * [min(r.zp) / max(r.zs), max(r.zp) / min(r.zs)];
            tc.assertNumElements(m2.stages, 2);
            [lo, hi] = deal(1);
            for st = m2.stages
                lo = lo * max(srch(1), st.published(1));
                hi = hi * min(srch(2), st.published(2));
            end
            w = [floor(1000 * lo), ceil(1000 * hi)] / 1000;    % rounded outward
            tc.verifyEqual(m2.window, w, 'AbsTol', 1e-12);
            tc.verifyEqual(m2.window, [6.587 100]);
            pub = m2.stages(1).published;
            tc.verifyEqual(r.win, [floor(1000 * max(srch(1), pub(1))), ceil(1000 * min(srch(2), pub(2)))] / 1000);
            tc.verifyEqual(r.win, [2.566 10]);
        end

        function testCatalogEntry(tc)
            % a coaxial axis, the propeller turning the same way as the engine output
            % shaft, one power path and two planetary stages of the catalog's planetary
            % type with the stage ratios of the search ranges of M4; the input it reads
            % and its three handles
            [C, types] = gbd.arch.catalog();
            m2 = C(strcmp({C.code}, 'M2'));
            tc.assertNumElements(m2, 1);
            tc.verifyEqual({m2.axis, m2.rotation, m2.paths}, {'coaxial', 'same', 1});
            tc.verifyEqual({C.code}, {'M0', 'M1', 'M2', 'M3', 'M4'});  % code order
            planetary = types(strcmp({types.kind}, 'planetary'));
            for k = 1:2
                tc.verifyEqual(rmfield(m2.stages(k), 'search'), planetary);
                tc.verifyEqual(m2.stages(k).search, 2 + 2 * [17 / 60, 70 / 17], 'RelTol', 1e-15);
            end
            r = gbd.arch.m2.ranges();
            m4 = gbd.arch.m4.ranges();
            tc.verifyEqual({r.zs, r.zp, r.c_min}, {m4.zs, m4.zp, m4.c_min});
            tc.verifyEqual(m2.reads, {'planet_counts', 'planet_bearing', 'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C', ...
                'planet_play_um'});
            tc.verifyEqual(cellfun(@func2str, {m2.run, m2.describe, m2.draw}, 'UniformOutput', false), ...
                {'gbd.arch.m2.run', 'gbd.arch.m2.describe', 'gbd.viz.drawM2'});
        end

        % ---- the pairs and the pruned search
        function testPairsEqualAnIndependentRecount(tc)
            % the pairs of the lower-speed case, counted independently of the code under
            % test: the sets of a stage from countPlanetary (array operations), then
            % every pair of them with nested loops, compared with gbd.arch.m2.pairs list
            % for list; and the counts of teeth.rules, the sets passing each rule and the
            % pairs of each group (N1, N2), with the result's counts
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            in = res.R.in;
            r = gbd.arch.m2.ranges();
            [n, list] = countPlanetary(struct('zs', r.zs, 'zp', r.zp), r.win, in.N_list, r.c_min);
            sets = gbd.arch.stage.planetarySets(r, r.win, in.N_list, r.c_min);
            tc.assertEqual([[sets.N]', [sets.zs]', [sets.zp]'], list);   % the same sets, the same order
            i = 1 + (list(:, 2) + 2 * list(:, 3)) ./ list(:, 2);
            want = zeros(numel(i)^2, 2);
            k = 0;
            for k1 = 1:numel(i)
                for k2 = 1:numel(i)
                    if abs(i(k1) * i(k2) / in.i_target - 1) <= in.i_tol
                        k = k + 1;
                        want(k, :) = [k1 k2];
                    end
                end
            end
            want = want(1:k, :);
            tc.verifyEqual(gbd.arch.m2.pairs(sets, sets, in.i_target, in.i_tol), want);
            out = entryOf(res.trace, 'teeth.rules').outputs;
            tc.verifyEqual(cellfun(@(id) valueOf(out, id), {'n_space', 'n_ratio', 'n_published', ...
                'n_assembly', 'n_gap'}), n);
            tc.verifyEqual(valueOf(out, 'n_pairs'), size(want, 1));
            N = list(:, 1);
            for g = 1:numel(res.R.groups)
                key = res.R.groups(g).key;
                count = nnz(N(want(:, 1)) == key(1) & N(want(:, 2)) == key(2));
                tc.verifyEqual(valueOf(out, sprintf('n_pairs,N1=%d,N2=%d', key)), count);
                tc.verifyEqual(res.R.n_sets(g), count);
            end
            % none for a window no product reaches, one pair at its single product
            S1 = struct('i', {2.5, 4});
            tc.verifyEqual(gbd.arch.m2.pairs(S1, S1, 100, 0.005), zeros(0, 2));
            tc.verifyEqual(gbd.arch.m2.pairs(S1, S1, 16, 0), [2 2]);
        end

        function testPruningIsExact(tc)
            % i = 8 with three planets, at 5,000 rpm: at 12,000 rpm no first-stage set
            % has roller planet bearings that pass (rollers are the default); here a few hundred pairs, their masses spread over
            % kilograms. The pruned search gives the selection, the group selections
            % and the counts of the pairs of the search without pruning, which has a
            % valid design, and the flag really prunes
            S = archCase('M2', 5000, 625, 'planet_counts', 3);   % i = 8
            a = gbd.arch.m2.run(S, gbd.trace.Recorder(), 'Prune', false);
            b = gbd.arch.m2.run(S, gbd.trace.Recorder());
            tc.assertNotEmpty(a, 'the search without pruning gives no design');
            tc.assertNotEmpty(a.best);
            tc.assertNotEmpty(b);
            tc.verifyGreaterThan(sum(a.n_sets), 100);                   % hundreds of pairs
            m = arrayfun(@(d) d.mass.total, a.designs);
            tc.verifyGreaterThan(max(m) - min(m), 5);                   % spread over kilograms
            tc.verifyEqual(b.best.key, a.best.key);
            tc.verifyEqual(cellfun(@massOrNaN, b.best_N), cellfun(@massOrNaN, a.best_N), 'AbsTol', 1e-12);
            tc.verifyEqual(b.n_sets, a.n_sets);
            tc.verifyEqual(sum(a.n_pruned), 0); tc.verifyGreaterThan(sum(b.n_pruned), 0);   % the flag really prunes
            tc.verifyLessThanOrEqual(sum(b.n_designs), sum(a.n_designs));
            % a pruned pair might have given no valid design: the difference is at most
            % the number pruned
            tc.verifyLessThanOrEqual(sum(a.n_designs) - sum(b.n_designs), sum(b.n_pruned));
            % every design the pruned search evaluates is one of the search without
            % pruning, in the same order
            ka = arrayfun(@(d) d.key.mass, a.designs);
            kb = arrayfun(@(d) d.key.mass, b.designs);
            [found, at] = ismember(kb, ka);
            tc.verifyTrue(all(found));
            tc.verifyTrue(issorted(at));
        end

        function testPitchLineSpeedLimitOfTheDesigns(tc)
            % the pitch line speed is the one limit of the selection in M2. The designs of
            % the case of testPruningIsExact, all of them, with the limit of their keys
            % lowered: just below the lightest design's speed, the pruned search over them
            % gives the selection of the search without pruning, a heavier design; below
            % every design no design is left, nothing is pruned, and the design shown is the
            % lightest valid one, named after the limit in stage1 and stage2. No input of the
            % app brings a design of M2 there: the planet bearings stop its stages first
            R = gbd.arch.m2.run(archCase('M2', 5000, 625, 'planet_counts', 3), gbd.trace.Recorder(), 'Prune', false);
            D = R.designs;
            m = arrayfun(@(d) d.mass.total, D);
            u = arrayfun(@(d) max(d.key.v), D);
            [~, light] = min(m);
            tc.assertTrue(any(u < u(light)), 'no design slower than the lightest');
            lim = struct('select_band', R.in.select_band, 'offset_min', NaN);
            group = ones(1, numel(D));
            LB = m - 0.3;                                               % a bound below each mass
            for v_max = [u(light) * (1 - 1e-6), 0.5 * min(u)]
                for k = 1:numel(D)
                    D(k).key.v_max = [v_max v_max];
                end
                [D1, g1, n1] = gbd.arch.select.prunedSearch(LB, group, 1, @(k) D(k), lim, true);
                [a, L] = gbd.arch.select.apply(D, group, 1, lim, 'label_lightest_plv');
                [b, L1, source, empty] = gbd.arch.select.apply(D1, g1, 1, lim, 'label_lightest_plv');
                tc.verifyEqual(L1.key, L.key);
                if any(u <= v_max)
                    tc.verifyEqual(b.best.key, a.best.key);
                    tc.verifyGreaterThan(b.best.mass.total, m(light));
                    tc.verifyEqual(source, gbd.ui.str('label_selected', 'tr'));
                else
                    tc.verifyEmpty(a.best); tc.verifyEmpty(b.best);
                    tc.verifyEqual(n1, 0);
                    tc.verifyEqual(L1.mass.total, m(light));
                    tc.verifyEqual(source, gbd.ui.str('label_lightest_plv', 'tr'));
                    [tr, en] = empty();
                    n = gbd.ui.fmt(numel(D), 'en');
                    verifySays(tc, en, {'valid', 'design', 'pitch line speed', 'limit', n});
                    n = gbd.ui.fmt(numel(D), 'tr');
                    verifySays(tc, tr, {'geçerli', 'tasarım', 'çevre hızı', 'sınır', n});
                end
            end
        end

        % ---- the PT6A-like run and the lower-speed run
        function testPT6ALikeRun(tc)
            % the PT6A's speeds and power (i = 15; n_prop,max 2,265.5 rpm): the planets of
            % the first stage turn fast on a fast carrier and the centrifugal load leaves
            % no first-stage set whose roller planet bearing reaches L10_req. The run gives no design and names
            % the planet bearing life of the first stage as the dominant cause, by its row
            % L_10,mis,1, its best value below the required life, in both languages; the
            % message counts pairs of tooth sets, as the trace does, and the first-stage
            % sets behind each cause, which together are the first-stage sets of the pairs
            S = archCase('M2', 33000, 2200, 'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, ...
                'n_cruise_pct', 85);
            % twice the M2 budget (30 s) on the computer the app is made on, on another machine as
            % many times that as a fixed calculation takes there (0.367 s at home)
            t0 = tic; res = gbd.run(S); took = toc(t0);
            tc.verifyLessThan(took, 60 * max(1, referenceSeconds() / 0.367));
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.R);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            n = valueOf(res.trace(end).outputs, 'n_pairs');
            verifySays(tc, res.message_en, {'M2', 'none', 'valid', 'design', gbd.ui.fmt(n, 'en')});
            verifySays(tc, res.message, {'M2', gbd.ui.fmt(n, 'tr')});
            causes = {extractAfter(res.message_en, 'Most frequent cause: ')};     % with the other causes
            tc.assertNotEmpty(causes{1});
            verifySays(tc, causes{1}, {'stage', 'none', 'module', 'planet', 'bearing', 'life'});
            count = @(x) str2double(strrep(x, ',', ''));
            pairs = regexp(causes{1}, '\(([\d,]+) combinations?', 'tokens');
            tc.verifyEqual(sum(cellfun(@(c) count(c{1}), pairs)), n);
            sets = regexp(causes{1}, ', ([\d,]+) (?:different ones|single one) in the first stage\)', 'tokens');
            tc.assertNumElements(sets, numel(pairs));
            in = gbd.arch.baseInputs(res.params);
            r = gbd.arch.m2.ranges();
            all1 = gbd.arch.stage.planetarySets(r, r.win, in.N_list, r.c_min);
            P = gbd.arch.m2.pairs(all1, all1, in.i_target, in.i_tol);
            tc.verifyEqual(sum(cellfun(@(c) count(c{1}), sets)), numel(unique(P(:, 1))));
            L10 = regexp(res.message_en, 'nearest to the limit has L_nm,1 = ([\d,.]+) h, but it must be at least ([\d,]+) h\.', ...
                'tokens', 'once');
            tc.assertNumElements(L10, 2, res.message_en);
            [best, limit] = deal(count(L10{1}), count(L10{2}));
            tc.verifyEqual(limit, res.params.L10_req_h);
            tc.verifyLessThan(best, limit);
            verifySays(tc, extractAfter(res.message, 'En sık neden: '), {'kademe', 'yok', ...
                'modül', 'planet', 'rulman', 'ömür'}, res.message);
            tc.verifySubstring(res.message, 'birinci kademede ');
            verifySays(tc, res.message, {'L_nm,1', 12000, gbd.ui.fmt(best, 'tr', 'Round', 'down')});
            verifySays(tc, res.message_en, {'M2', 6.587, 100, 'ratio', 'range'});
            verifyTraceTexts(tc, res.trace);
        end

        function testLowerSpeedRun(tc)
            % the PT6A-like case at 15,000 rpm and 1,000 rpm (lowSpeedCase): the ratio 15
            % and the power of the PT6A kept, at about half its input speed, where the
            % roller planet bearings of the first stage pass in a part of its sets (none
            % does at 33,000 rpm). A design, nine groups (N1, N2); the second stage sized
            % at the largest sun torque and speed of its pairs (the torque at the upper end
            % of the ratio window, the speed at its lower end), its torque at least that of
            % the selected pair; the trace's texts and guides
            res = tc.Res;
            tc.verifyLessThan(tc.Time, 60);                        % twice the M2 budget (30 s)
            tc.verifyTrue(res.ok, res.message_en); tc.verifyNumElements(res.R.groups, 9);
            tc.verifyEqual({res.mode, res.arch}, {'forced', 'M2'});
            tc.verifyEqual({res.trace(5:end).id}, withSizes({'teeth.rules', 'stage1', 'stage2', 'layout.shafts', ...
                'layout.bearings', 'layout.critical', 'mass', 'select'}, res));
            s2 = entryOf(res.trace, 'stage2');
            T = res.params.T_design_Nm;
            tc.verifyEqual(valueOf(s2.inputs, 'T_s2'), T * 15 * 1.005 / res.R.best.t2.i, 'RelTol', 1e-12);
            tc.verifyEqual(valueOf(s2.inputs, 'n_s2'), 15000 * res.R.best.t2.i / (15 * 0.995), 'RelTol', 1e-12);
            tc.verifyEqual(valueOf(s2.inputs, 'T_s2,i1'), T * res.R.best.t1.i, 'RelTol', 1e-12);
            tc.verifyLessThanOrEqual(valueOf(s2.inputs, 'T_s2,i1'), valueOf(s2.inputs, 'T_s2'));
            tc.verifyLessThanOrEqual(valueOf(s2.inputs, 'T_s2'), valueOf(s2.inputs, 'T_s2,i1') * 1.005 / 0.995 * (1 + 1e-12));
            tc.verifyEqual(valueOf(s2.outputs, 'n_s'), valueOf(s2.inputs, 'n_s2'));
            verifyTraceTexts(tc, res.trace);
            verifyGuide(tc, res.trace);
        end

        function testSecondStageBoundsEachResultByItsRelation(tc)
            % the second stage is sized at the largest sun torque and speed of its pairs:
            % torque and speed at most (1 + i_tol)/(1 − i_tol) times the selected pair's,
            % the two factors multiplying to that value, and each result conservative by
            % at most what its relation gives, in the assumptions of stage2 and of
            % layout.bearings and in the note of stage2, in both languages; the meaning
            % sizes the selected design's second stage again at its own pair's torque and
            % speed (same module and face width) and prints its planet bearing life and
            % governing check at both loads, each value labelled
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;
            s2 = entryOf(res.trace, 'stage2');
            b = entryOf(res.trace, 'layout.bearings');
            tc.verifySubstring(s2.note_en, ['T_s2 and n_s2 are not below them and at most (1 + i_tol)/(1 − i_tol) ' ...
                'times them, and the two factors multiply to that value, so the torque and the speed are not both ' ...
                'at that bound in the same pair (gbd.arch.m2.run).']);
            tc.verifySubstring(s2.note_tr, ['T_s2 ve n_s2 bunlardan küçük değildir ve en çok (1 + i_tol)/(1 − i_tol) ' ...
                'katlarıdır; iki katsayının çarpımı bu değerdir, bu yüzden tork ve devir aynı çiftte birlikte bu ' ...
                'sınırda olamaz (gbd.arch.m2.run).']);
            verifySays(tc, strjoin(s2.guide_en.assumptions, ' '), {'T_s2', 'n_s2', 'i_tol', 'S_H', 'S_H,st', ...
                'S_F', 'S_F,st', 'v_sp', 's_0', 'F_c', 'n_c', 'n_p,rel', 1, 1.0101, -1, 2, 0.5, -10, 3, 3.4, ...
                8, 'stage', 'sun', 'torque', 'speed', 'none', 'selected'});
            verifySays(tc, strjoin(s2.guide_tr.assumptions, ' '), {'T_s2', 'n_s2', 'i_tol', 'S_H', 'S_H,st', ...
                'S_F', 'S_F,st', 'v_sp', 'n_c', 'F_c', 's_0', 'n_p,rel', 1, 1.0101, -1, 2, 0.5, -10, 3, 3.4, ...
                8, 'kademe', 'seçilen', 'yok', 'güneş', 'tork', 'iki'});
            verifySays(tc, strjoin(b.guide_en.assumptions, ' '), {'n_c', 's_0', 1, 2, 3.4, 8, 'planet', ...
                'bearing', 'stage', 'rated', 'sun', 'torque'});
            verifySays(tc, strjoin(b.guide_tr.assumptions, ' '), {'n_c', 's_0', 1, 2, 3.4, 8, 'kademe', ...
                'planet', 'rulman', 'güneş', 'tork', 'devir'});
            % the selected design's second stage at its own pair's torque and speed; its
            % module is the smallest of the list, so a gear check governs it
            t = L.t2;
            tc.assertEqual(L.s2.m, min(in.modules));
            own = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, L.s2.m, L.s2.b, in.T_PT * L.t1.i, in.n_PT / L.t1.i, in);
            [life, own.h, h] = shorterLife(gbd.arch.stage.rollerLife(own, t, in), L.s2);
            tc.verifyGreaterThan(own.brg.L10_mission, L.s2.brg.L10_mission);
            tc.verifyGreaterThan(own.r_sp.S_H, L.s2.r_sp.S_H);
            f5 = @(x, lang) gbd.ui.fmt(x, lang, 'Significant', 5);
            en = strjoin(s2.guide_en.meaning, newline);
            verifySays(tc, en, {'T_s2,i1', 'n_out', 'i_1', [life ',2'], 'S_H,sp', 'torque', 'speed', ...
                'module', 'face width', 'stage', 'conservative', gbd.ui.fmt(own.h, 'en'), ...
                gbd.ui.fmt(h, 'en'), f5(own.r_sp.S_H, 'en'), f5(L.s2.r_sp.S_H, 'en')});
            tr = strjoin(s2.guide_tr.meaning, newline);
            verifySays(tc, tr, {'T_s2,i1', 'n_out', 'i_1', [life ',2'], 'S_H,sp', 'modül', 'diş genişliği', ...
                'tork', 'kademe', 'iki', 'devir', gbd.ui.fmt(own.h, 'tr'), ...
                gbd.ui.fmt(h, 'tr'), f5(own.r_sp.S_H, 'tr'), f5(L.s2.r_sp.S_H, 'tr')});
            % the window and the band: 'pencere/window' names the ratio range, 'bant/band'
            % only the selection band Δm
            texts = allTexts(res.trace(5:end));
            tc.verifyFalse(contains(texts, {'upper end of the band', 'bandın üst uc', 'ratio band', 'oran bandı'}));
        end

        function testOwnLoadReadingWhereThePlanetBearingSetsTheModule(tc)
            % with L10_req_h = 30,000 h the lower-speed case's second stage takes
            % m = 3.5 mm: at 3 mm, the nearest smaller module, its gears pass at the
            % stage's sizing point but its planet bearing does not. The stage reading says
            % so, by the stage's row L_nm,2 and with no carrier speed among the levers
            % (the second carrier is the output), and the own-load sentence gives the
            % planet bearing's life at both loads as what sets the module and S_H,sp only
            % as the gear check nearest its limit, both values labelled in Turkish
            res = gbd.run(archCase('M2', 15000, 1000, 'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, ...
                'n_cruise_pct', 85, 'L10_req_h', 30000));
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;  t = L.t2;
            tc.assertEqual(L.s2.m, 3.5);
            T = in.T_PT * in.i_target * (1 + in.i_tol) / t.i;
            ns = in.n_PT * t.i / (in.i_target * (1 - in.i_tol));
            below = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, 3, ceil(in.psi2 * min(t.zs, t.zp) * 3), T, ns, in);
            below = gbd.arch.stage.rollerLife(below, t, in);
            tc.assertTrue(below.gears_ok && ~below.bearing_ok);
            e = entryOf(res.trace, 'stage2');
            en = strjoin(e.guide_en.meaning, newline);
            tr = strjoin(e.guide_tr.meaning, newline);
            verifySays(tc, en, {'L_nm,2', 'n_p,rel', 3.5, 'mm', 3, 30000, 'module', 'decrease', 'gap', ...
                'gear', 'planet', 'bearing', ...
                gbd.ui.fmt(below.brg.L_nm, 'en', 'Decimals', 0, 'Round', 'down')});
            verifySays(tc, tr, {'L_nm,2', 'n_p,rel', 3.5, 'mm', 3, 30000, 'modül', 'planet boşlu', ...
                'planet', 'rulman', 'kademe', 'ömür', ...
                gbd.ui.fmt(below.brg.L_nm, 'tr', 'Decimals', 0, 'Round', 'down')});
            tc.verifyFalse(contains([en tr], {'The carrier of this stage', 'centrifugal load', ...
                'Bu kademenin taşıyıcısı', 'Merkezkaç yükü'}));
            own = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, L.s2.m, L.s2.b, in.T_PT * L.t1.i, in.n_PT / L.t1.i, in);
            own = gbd.arch.stage.rollerLife(own, t, in);
            checks = gbd.arch.entries.planetaryChecks(L.s2, in, 100);
            [~, k] = gbd.trace.guideChecks(checks, 'en');
            q = checks(k).quantity;
            mine = gbd.arch.entries.planetaryChecks(own, in, 100);
            f5 = @(x, lang) gbd.ui.fmt(x, lang, 'Significant', 5);
            verifySays(tc, en, {'T_s2,i1', 'n_out', 'i_1', 'L_nm,2', 'torque', 'speed', 'module', ...
                'face width', 'stage', 'planet', gbd.ui.fmt(own.brg.L_nm, 'en'), ...
                gbd.ui.fmt(L.s2.brg.L_nm, 'en'), q, f5(mine(k).value, 'en'), ...
                f5(checks(k).value, 'en')});
            verifySays(tc, tr, {'T_s2,i1', 'n_out', 'i_1', 'L_nm,2', 'modül', 'diş genişliği', 'tork', ...
                'kademe', 'planet', 'rulman', gbd.ui.fmt(own.brg.L_nm, 'tr'), ...
                gbd.ui.fmt(L.s2.brg.L_nm, 'tr'), q, f5(mine(k).value, 'tr'), ...
                f5(checks(k).value, 'tr')});
            tc.verifyFalse(contains(en, 'its governing check'));
            tc.verifyFalse(contains(tr, 'belirleyici kontrolü'));
        end

        function testGroupsWithoutAPairAndWhatStopsTheOthers(tc)
            % a group without a pair of tooth sets is named as such, never as a group whose
            % pairs a shaft stops: at 3,310 rpm and 500 rpm (i = 6.62, at the lower end of
            % M2's window) only N_1 = 4, N_2 = 4 has a pair; at 15,000 rpm and 500 rpm
            % (i = 30) three groups have none, four give designs and two are stopped by
            % what the search records. A run that prunes nothing says that every candidate
            % pair was evaluated, in both languages. The bearings run in cool oil here: hot, the
            % planet bearing of the only pair lives 5,403 h instead of 12,000
            pt6 = {'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, 'n_cruise_pct', 85, 'T_brg_C', 70};
            res = gbd.run(archCase('M2', 3310, 500, pt6{:}));
            tc.assertTrue(res.ok, res.message_en);
            R = res.R;
            tc.assertEqual(nnz(R.n_sets), 1);
            labels = arrayfun(@(g) sprintf('N,1 = %d, N,2 = %d', g.key), R.groups(R.n_sets == 0), 'UniformOutput', false);
            sel = entryOf(res.trace, 'select');
            en = strjoin(sel.guide_en.meaning, newline);
            tr = strjoin(sel.guide_tr.meaning, newline);
            verifySays(tc, en, {'none', strjoin(labels(1:end - 1), '; '), labels{end}});
            verifySays(tc, tr, {'yok', strjoin(labels(1:end - 1), '; '), labels{end}});
            tc.verifyFalse(contains(en, 'N,1 = 4, N,2 = 4'));
            tc.verifyFalse(contains([en tr], {'a shaft, the DN limit', 'bir mil, DN sınırı'}));
            verifySays(tc, en, {'two', 'stage', 'none'});
            verifySays(tc, tr, {'iki', 'kademe', 'yok'});
            tc.verifyFalse(contains([en tr], 'n_pruned = 0'));
            % beside groups that have designs
            res = gbd.run(archCase('M2', 15000, 500, pt6{:}));
            tc.assertTrue(res.ok, res.message_en);
            R = res.R;
            none = R.groups(R.n_sets == 0);
            tc.assertNumElements(none, 3);
            sel = entryOf(res.trace, 'select');
            en = strjoin(sel.guide_en.meaning, newline);
            tr = strjoin(sel.guide_tr.meaning, newline);
            labels = arrayfun(@(g) sprintf('N,1 = %d, N,2 = %d', g.key), none, 'UniformOutput', false);
            tc.verifySubstring(en, sprintf('The groups %s; %s and %s have no pair of tooth sets.', labels{:}));
            tc.verifySubstring(tr, sprintf('%s; %s ve %s gruplarında takım çifti yok.', labels{:}));
            empty = cellfun(@isempty, R.best_N);
            for g = find(~empty)                        % a group with a design is in no such reading
                tc.verifyFalse(contains(en, sprintf('N,1 = %d, N,2 = %d have', R.groups(g).key)) || ...
                    contains(en, sprintf('N,1 = %d, N,2 = %d;', R.groups(g).key)) || ...
                    contains(en, sprintf('N,1 = %d, N,2 = %d and', R.groups(g).key)), R.groups(g).label);
            end
            for g = find(empty & R.n_sets > 0)          % a group with pairs: named with what stopped them
                tc.verifyTrue(contains(en, sprintf('N,1 = %d, N,2 = %d', R.groups(g).key)), R.groups(g).label);
            end
            tc.verifyFalse(contains(en, 'none of their pairs gives a valid design (a shaft'));
            % the mass step's difference is the difference of the masses it prints
            verifyPrintedDifference(tc, entryOf(res.trace, 'mass'));
        end

        function testGroupsWithoutADesignNameWhatStopsThem(tc)
            % the reading of the groups without a selected design, from stand-ins of what
            % the search records: a group without a pair of tooth sets; one with valid
            % designs, none within the limits; one whose pairs
            % stages alone stop (the first stage, the second, one or the other in each
            % pair); one whose pairs a shaft, the DN limit or a critical speed stops among
            % others, named with what stops them. Groups read the same way share an item,
            % in the plural forms of both languages
            labels = arrayfun(@(a, b) sprintf('N,1 = %d, N,2 = %d', a, b), [3 3 3 4 4 4 5 5 5], ...
                [3 4 5 3 4 5 3 4 5], 'UniformOutput', false);
            stops = false(9, 5);
            stops(4, 1) = true;  stops(5, 2) = true;  stops(7, 1:2) = true;
            stops(8, [1 5]) = true;  stops(9, 3:5) = true;
            [tr, en] = gbd.arch.m2.emptyGroups(labels, [true false(1, 8)], [2 1 3 0 0 0 0 0 0], ...
                [10 4 6 7 8 0 9 5 6], stops);
            tc.verifyEqual(en, {
                'The group N,1 = 4, N,2 = 3 has no valid design: its first stage passes with no module.'
                'The group N,1 = 4, N,2 = 4 has no valid design: its second stage passes with no module.'
                ['The group N,1 = 5, N,2 = 3 has no valid design: in each of its pairs one stage passes with no ' ...
                 'module.']
                'The group N,1 = 4, N,2 = 5 has no pair of tooth sets.'
                ['The group N,1 = 5, N,2 = 4 has no valid design: none of its pairs gives a valid design (what stops ' ...
                 'them: the first stage or a critical speed).']
                ['The group N,1 = 5, N,2 = 5 has no valid design: none of its pairs gives a valid design (what stops ' ...
                 'them: a shaft, the DN limit or a critical speed).']
                'The groups N,1 = 3, N,2 = 4 and N,1 = 3, N,2 = 5 have no design within the limits.'}');
            tc.verifyEqual(tr, {
                'N,1 = 4, N,2 = 3 grubunda geçerli tasarım yok: birinci kademesi hiçbir modülle geçmiyor.'
                'N,1 = 4, N,2 = 4 grubunda geçerli tasarım yok: ikinci kademesi hiçbir modülle geçmiyor.'
                'N,1 = 5, N,2 = 3 grubunda geçerli tasarım yok: her çiftinde kademelerden biri hiçbir modülle geçmiyor.'
                'N,1 = 4, N,2 = 5 grubunda takım çifti yok.'
                ['N,1 = 5, N,2 = 4 grubunda geçerli tasarım yok: hiçbir çifti geçerli tasarım vermiyor (onları ' ...
                 'durduran: birinci kademe ya da bir kritik hız).']
                ['N,1 = 5, N,2 = 5 grubunda geçerli tasarım yok: hiçbir çifti geçerli tasarım vermiyor (onları ' ...
                 'durduran: bir mil, DN sınırı ya da bir kritik hız).']
                'N,1 = 3, N,2 = 4 ve N,1 = 3, N,2 = 5 gruplarında sınırlar içinde tasarım yok.'}');
            % the plural forms of the causes
            stops = false(9, 5);
            stops(1:2, 1) = true;  stops(3:4, 2) = true;  stops(5:6, 1:2) = true;  stops(9, [2 5]) = true;
            [tr, en] = gbd.arch.m2.emptyGroups(labels, false(1, 9), zeros(1, 9), ...
                [3 3 3 3 3 3 0 0 3], stops);
            tc.verifyEqual(en, {
                ['The groups N,1 = 3, N,2 = 3 and N,1 = 3, N,2 = 4 have no valid design: their first stage passes ' ...
                 'with no module.']
                ['The groups N,1 = 3, N,2 = 5 and N,1 = 4, N,2 = 3 have no valid design: their second stage passes ' ...
                 'with no module.']
                ['The groups N,1 = 4, N,2 = 4 and N,1 = 4, N,2 = 5 have no valid design: in each of their pairs one ' ...
                 'stage passes with no module.']
                'The groups N,1 = 5, N,2 = 3 and N,1 = 5, N,2 = 4 have no pair of tooth sets.'
                ['The group N,1 = 5, N,2 = 5 has no valid design: none of its pairs gives a valid design (what stops ' ...
                 'them: the second stage or a critical speed).']}');
            tc.verifyEqual(tr, {
                ['N,1 = 3, N,2 = 3 ve N,1 = 3, N,2 = 4 gruplarında geçerli tasarım yok: birinci kademeleri hiçbir ' ...
                 'modülle geçmiyor.']
                ['N,1 = 3, N,2 = 5 ve N,1 = 4, N,2 = 3 gruplarında geçerli tasarım yok: ikinci kademeleri hiçbir ' ...
                 'modülle geçmiyor.']
                ['N,1 = 4, N,2 = 4 ve N,1 = 4, N,2 = 5 gruplarında geçerli tasarım yok: çiftlerinin her birinde ' ...
                 'kademelerden biri hiçbir modülle geçmiyor.']
                'N,1 = 5, N,2 = 3 ve N,1 = 5, N,2 = 4 gruplarında takım çifti yok.'
                ['N,1 = 5, N,2 = 5 grubunda geçerli tasarım yok: hiçbir çifti geçerli tasarım vermiyor (onları ' ...
                 'durduran: ikinci kademe ya da bir kritik hız).']}');
            % groups whose pairs the same things stop share an item, the others have theirs
            [tr, en] = gbd.arch.m2.emptyGroups(labels(1:3), false(1, 3), zeros(1, 3), [2 2 2], ...
                logical([0 0 0 0 1; 1 0 1 0 0; 0 0 0 0 1]));
            tc.verifyEqual(en, {
                ['The groups N,1 = 3, N,2 = 3 and N,1 = 3, N,2 = 5 have no valid design: none of their pairs gives a ' ...
                 'valid design (what stops them: a critical speed).']
                ['The group N,1 = 3, N,2 = 4 has no valid design: none of its pairs gives a valid design (what stops ' ...
                 'them: the first stage or a shaft).']}');
            verifySays(tc, tr{1}, {3, 5, 'geçerli', 'tasarım', 'yok', 'kritik hız'});
            [tr, en] = gbd.arch.m2.emptyGroups(labels(1:2), true(1, 2), [1 1], [2 2], false(2, 5));
            tc.verifyEqual({tr, en}, {cell(1, 0), cell(1, 0)});
            % a sixth column: a sun whose root circle lies inside its quill shaft
            [tr, en] = gbd.arch.m2.emptyGroups(labels(1), false, 0, 2, logical([0 0 0 0 1 1]));
            verifySays(tc, strjoin(en, ' '), {3, 'none', 'valid', 'design', 'critical speed', 'sun'});
            verifySays(tc, strjoin(tr, ' '), {3, 'geçerli', 'tasarım', 'yok', 'kritik hız', 'güneş'});
        end

        function testStepsSayWhatTheyAssumeAndWhatMovesThem(tc)
            % in both languages: the select step names the groups without a valid design
            % and why, and the pairs it pruned; the bearings step reads the centrifugal
            % load of a stage where it is comparable to the gear load at the step that does
            % most of the damage, with its numbers and the levers of F_c at a given sun and
            % face width, and names both planet bearings in one sentence where they pass
            % only thanks to the mission profile; the critical step says that the first
            % carrier floats and that each sun is taken at mid-span, the conservative
            % place; the mass step reads the lower bound against the mass, the difference
            % it prints that of the masses it prints, and names what the bound holds
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            sel = entryOf(res.trace, 'select');
            verifySays(tc, strjoin(sel.guide_en.meaning, ' '), {'none', 'valid', 'design', 'stage', ...
                'module'});
            tc.verifyTrue(any(contains(sel.guide_en.meaning, 'N,1 = 5, N,2 = 3')));
            verifySays(tc, strjoin(sel.guide_tr.meaning, ' '), {'geçerli', 'tasarım', 'yok', 'kademe', ...
                'modül'});
            tc.verifyFalse(contains(strjoin([sel.guide_en.meaning, sel.guide_tr.meaning], ' '), 'N1 = '));
            % the centrifugal item of the first stage, its numbers from the planet bearing
            % and the mission, and the levers of F_c,1 at a given sun and face width
            L = res.R.best;  in = res.R.in;  brg = L.s1.brg;
            [t, tau] = deal(in.mission(:, 1), in.mission(:, 2));
            d = t .* hypot(tau * brg.F_gear, brg.F_c).^(10/3);
            [~, j] = max(d);
            gear = tau(j) * brg.F_gear;
            more = {'burada daha küçük', 'here smaller'};
            if brg.F_c > gear
                more = {'burada daha büyük', 'here larger'};
            end
            f = @(x, lang) gbd.ui.fmt(x, lang);
            share = @(lang) gbd.ui.fmt(100 * d(j) / sum(d), lang, 'Significant', 2);
            b = entryOf(res.trace, 'layout.bearings');
            item = b.guide_en.meaning(contains(b.guide_en.meaning, 'centrifugal load F_c,1'));
            tc.assertNumElements(item, 1, strjoin(b.guide_en.meaning, newline));
            verifySays(tc, item{1}, {'τ_j', 't_j', 'F_c,1', 'F_gear,1', 'm_planet,1', 'r_c,1', 'ω_c,1', ...
                'n_out', 'i_1', 'F_c', 1000, 'stage', 'step', 'planet', 'bearing', 'gear', 'carrier', j, ...
                f(tau(j), 'en'), f(t(j), 'en'), share('en'), f(brg.F_c, 'en'), f(gear, 'en'), more{2}, ...
                f(L.t1.i, 'en')});
            item = b.guide_tr.meaning(contains(b.guide_tr.meaning, 'merkezkaç yükü F_c,1'));
            tc.assertNumElements(item, 1, strjoin(b.guide_tr.meaning, newline));
            verifySays(tc, item{1}, {'τ_j', 't_j', 'F_c,1', 'F_gear,1', 'm_planet,1', 'r_c,1', 'ω_c,1', ...
                'n_out', 'i_1', 'F_c', 1000, 'kademe', 'adım', 'planet', 'rulman', 'taşıyıcı', 'güneş', j, ...
                f(tau(j), 'tr'), f(t(j), 'tr'), share('tr'), f(brg.F_c, 'tr'), f(gear, 'tr'), more{1}, ...
                f(L.t1.i, 'tr')});
            tc.verifyFalse(any(contains([b.guide_en.meaning, b.guide_tr.meaning], 'F_c,2 =')));
            % both planet bearings pass only thanks to the mission profile: one sentence
            % names both, in each language
            tc.assertLessThan([L.s1.brg.L10_100, L.s2.brg.L10_100], in.L10_req);
            full = b.guide_en.meaning(startsWith(b.guide_en.meaning, 'If the torque were always full'));
            tc.assertNumElements(full, 1);
            verifySays(tc, full{1}, {'L_10,100,1', 'L_10,100,2', 'L_10,req', 'torque', 'Both', ...
                'planet', 'bearing', 'thanks to the mission profile', 'change', f(L.s1.brg.L10_100, 'en'), f(L.s2.brg.L10_100, 'en'), ...
                f(in.L10_req, 'en')});
            full = b.guide_tr.meaning(startsWith(b.guide_tr.meaning, 'Tork hep tam olsaydı'));
            tc.assertNumElements(full, 1);
            verifySays(tc, full{1}, {'L_10,100,1', 'L_10,100,2', 'L_10,req', 'görev profili sayesinde', 'tork', 'iki', 'planet', ...
                'rulman', f(L.s1.brg.L10_100, 'tr'), f(L.s2.brg.L10_100, 'tr'), f(in.L10_req, 'tr')});
            % the first carrier floats; each sun at mid-span, the conservative place, in
            % the method and the note
            c = entryOf(res.trace, 'layout.critical');
            verifySays(tc, strjoin(c.guide_en.assumptions, ' '), {'carrier', 'planet', 'ring', 'spline', ...
                'none', 'bearing'});
            verifySays(tc, strjoin(c.guide_tr.assumptions, ' '), {'taşıyıcı', 'yüzer', 'planet', 'çember', ...
                'yok', 'rulman'});
            verifySays(tc, strjoin(c.guide_en.method, ' '), {'m_d', 'd_s', 0.7, 4, 'sun', 'conservative'});
            verifySays(tc, strjoin(c.guide_tr.method, ' '), {'m_d', 'd_s', 0.7, 4, 'güneş', 'ihtiyat'});
            verifySays(tc, c.note_en, {'m_d,x', 'conservative', 'mass'});
            verifySays(tc, c.note_tr, {'m_d,x', 'güneş', 'ihtiyat', 'kütle'});
            % the mass step: the difference it prints is that of the masses it prints; the
            % lower bound holds the propeller shaft with its flange; the rows carry the
            % number of their stage
            m = entryOf(res.trace, 'mass');
            verifyPrintedDifference(tc, m);
            verifySays(tc, strjoin(m.guide_en.meaning, ' '), {'band', 'mass'});
            verifySays(tc, strjoin(m.guide_tr.meaning, ' '), {'bant', 'kütle'});
            verifySays(tc, strjoin(m.guide_en.method, ' '), {'two', 'stage', 'propeller shaft', 'bearing', ...
                'housing'});
            verifySays(tc, strjoin(m.guide_tr.method, ' '), {'iki', 'kademe', 'pervane mili', 'rulman', ...
                'gövde'});
            verifySays(tc, m.note_en, {'two', 'stage', 'propeller shaft', 'bearing', 'housing'});
            verifySays(tc, m.note_tr, {'iki', 'kademe', 'pervane mili', 'rulman', 'gövde'});
            verifySays(tc, m.note_tr, {'m_sun,1', 'd_pin,2', 'kademe'});
            % the select step: the pairs pruned, in both languages
            sel = entryOf(res.trace, 'select');
            n = sum(res.R.n_pruned);
            tc.assertGreaterThan(n, 1);
            verifySays(tc, strjoin(sel.guide_en.meaning, ' '), {'n_pruned', 'none', 'decrease', 'mass', ...
                f(n, 'en')});
            verifySays(tc, strjoin(sel.guide_tr.meaning, ' '), {'n_pruned', 'kütle', 'sınır', f(n, 'tr')});
            tc.verifyFalse(contains(strjoin([sel.guide_en.meaning, sel.guide_tr.meaning], ' '), ...
                {'Every candidate pair', 'aday çiftlerin hepsi'}));
            tc.verifyEmpty(m.checks);                                % the mass has no limit
        end

        function testTextsOfARunThatPairsTheSetsOfTwoStages(tc)
            % in a run that shows M2 the target ratio's meaning and its next item speak of
            % the two stages, whose ratio together the range bounds; a run of M4 speaks of
            % its tooth counts. The select step's count of
            % designs cites the evaluated valid designs, in both languages. The pairs item
            % of teeth.rules explains the stage number written as a subscript with an
            % example whose comma stays on the page
            r = entryOf(tc.Res.trace, 'derived.ratio');
            tc.verifyEmpty([r.note_tr r.note_en]);
            verifySays(tc, r.guide_tr.meaning{2}, {'i_low', 'i_high', 'oran', 'aralık', 'iki', 'kademe'});
            verifySays(tc, r.guide_en.meaning{2}, {'i_low', 'i_high', 'ratio', 'range', 'two', 'stage'});
            verifySays(tc, strjoin(r.guide_tr.next, ' '), {'i_low', 'i_high', 'oran', 'aralık'});
            verifySays(tc, strjoin(r.guide_en.next, ' '), {'i_low', 'i_high', 'ratio', 'range'});
            m4 = entryOf(gbd.run(archCase('M4', 9000, 1500)).trace, 'derived.ratio');
            verifySays(tc, m4.guide_en.meaning{2}, {'i_low', 'i_high', 'ratio', 'range'});
            verifySays(tc, m4.guide_tr.meaning{2}, {'i_low', 'i_high', 'oran', 'aralık'});
            tc.verifyFalse(contains(m4.guide_en.meaning{2}, 'two stages'));
            verifySays(tc, strjoin(m4.guide_en.next, ' '), {'i_low', 'i_high', 'ratio', 'range'});
            sel = entryOf(tc.Res.trace, 'select');
            tc.verifyEqual(sel.inputs.source{strcmp(sel.inputs.name, 'n_designs')}, ...
                'gbd.arch.m2.run (değerlendirilen geçerli tasarımlar)');
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            html = fileread(gbd.report.writeHtml(tc.Res, fullfile(folder, 'en'), 'en'), 'Encoding', 'UTF-8');
            verifySays(tc, html, {'valid', 'design'});
            tc.verifyFalse(contains(html, 'gbd.arch.m2.run'));
            teeth = entryOf(tc.Res.trace, 'teeth.rules');
            tc.verifyTrue(any(contains(teeth.guide_tr.method, ['(gbd.arch.m2.pairs). Kademe numarası alt indis ' ...
                'olarak yazılır: N,1 birinci, N,2 ikinci kademenin planet sayısıdır; iki parçalı bir alt indiste ' ...
                'virgülden sonra gelir (z_s,1, d_pin,2). Toplam oran iki oranın çarpımıdır ve hedefin bağıl ' ...
                'toleransı içinde, oran penceresinde kalmalıdır (SYS-02):'])), strjoin(teeth.guide_tr.method, newline));
            tc.verifyTrue(any(contains(teeth.guide_en.method, ['(gbd.arch.m2.pairs). The stage number is written as ' ...
                'a subscript: N,1 is the planet count of the first stage, N,2 that of the second; in a two-part ' ...
                'subscript it follows the comma (z_s,1, d_pin,2). The overall ratio is the product of the two and ' ...
                'must lie within the relative tolerance of the target, in the ratio window (SYS-02):'])), ...
                strjoin(teeth.guide_en.method, newline));
            tc.verifyFalse(contains(strjoin([teeth.guide_tr.method, teeth.guide_en.method], ' '), ...
                {'Virgülden sonraki sayı', 'The number after the comma'}));
        end

        function testResultHoldsTheGroupsAndTheDesignKey(tc)
            % the fields of an architecture result: one group per pair of planet counts,
            % the first stage's count first; the pairs, the valid designs and the pruned
            % candidates of each group; each selected design with the fields of an M2
            % design and its key: the sun-planet pitch line speed of each stage against
            % the limit of a spur stage, no axis offset (coaxial)
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            R = res.R;
            tc.verifyEqual(R.arch, 'M2');
            tc.verifyEqual(R.in, gbd.arch.baseInputs(res.params));
            N = R.in.N_list;
            [N2, N1] = meshgrid(N, N);
            tc.verifyEqual(vertcat(R.groups.key), [reshape(N1', [], 1), reshape(N2', [], 1)]);
            tc.verifyEqual({R.groups.label}, arrayfun(@(a, b) sprintf('N_1 = %d, N_2 = %d', a, b), ...
                reshape(N1', 1, []), reshape(N2', 1, []), 'UniformOutput', false));
            group = @(d) find(arrayfun(@(g) isequal(g.key, [d.t1.N, d.t2.N]), R.groups));
            tc.verifyEqual(R.n_designs, arrayfun(@(g) nnz(arrayfun(@(d) group(d) == g, R.designs)), 1:numel(R.groups)));
            tc.verifyEqual(numel(R.n_pruned), numel(R.groups));
            tc.verifyEqual(numel(R.best_N), numel(R.groups));
            designs = [{R.best}, R.best_N(~cellfun(@isempty, R.best_N))];
            for j = 1:numel(designs)
                L = designs{j};
                tc.verifyEqual(sort(fieldnames(L))', sort({'t1', 't2', 's1', 's2', 'quill', 'inter', 'prop', ...
                    'mass', 'env', 'key', 'bound'}));
                k = L.key;
                tc.verifyEqual(fieldnames(k)', {'mass', 'ratio', 'ratio_err', 'hunt', 'v', 'v_max', 'offset'});
                tc.verifyEqual(k.mass, L.mass.total);
                tc.verifyEqual(k.ratio, (1 + L.t1.zr / L.t1.zs) * (1 + L.t2.zr / L.t2.zs), 'RelTol', 1e-15);
                tc.verifyEqual(k.ratio_err, abs(k.ratio / R.in.i_target - 1), 'RelTol', 1e-12);
                tc.verifyLessThanOrEqual(k.ratio_err, R.in.i_tol);
                hunt = @(t) gcd(t.zs, t.zp) == 1 && gcd(t.zp, t.zs + 2 * t.zp) == 1;
                tc.verifyEqual(k.hunt, hunt(L.t1) && hunt(L.t2));
                tc.verifyEqual(k.v, [L.s1.r_sp.v, L.s2.r_sp.v]);
                tc.verifyEqual(k.v_max, [100 100]);
                tc.verifyTrue(isnan(k.offset));
            end
            m = arrayfun(@(d) d.mass.total, R.designs);
            tc.verifyLessThanOrEqual(R.best.mass.total, min(m) + R.in.select_band);
            % a group without a design names its cause: no valid design, or, when it has
            % valid designs, no design within the limits
            T = gbd.ui.str('en');
            empty = find(cellfun(@isempty, R.best_N));
            tc.assertNotEmpty(empty);
            for j = empty
                tc.verifyEqual(gbd.report.emptyGroupText(R, j, 'en'), T.sum_no_valid, R.groups(j).label);
            end
            outside = R;
            outside.n_designs(empty(1)) = 3;
            tc.verifyEqual(gbd.report.emptyGroupText(outside, empty(1), 'en'), T.sum_no_within);
            tc.verifyEqual(gbd.report.emptyGroupText(outside, empty(1), 'tr'), gbd.ui.str('sum_no_within', 'tr'));
        end

        function testDesignIsBuiltFromTheBlocks(tc)
            % the first sun driven by the engine output shaft: the first stage sized at the
            % design torque and the output speed; the second stage sized at the largest sun
            % torque and speed of its pairs; the input shaft a quill shaft b_1 + 60 mm long that
            % carries the first sun, the intermediate shaft a quill shaft b_2 + 0.25 b_2 +
            % 30 mm long at the torque and speed of the pair that carries the second sun;
            % the propeller shaft driven by the second carrier; the shafts as the search compares
            % them, before the app sizes them for more than strength
            res = gbd.run(lowSpeedCase(), 'OwnSizes', false);
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            in = res.R.in;
            r = gbd.arch.m2.ranges();
            for k = 1:2
                t = L.(sprintf('t%d', k));
                set = gbd.arch.stage.planetarySets(struct('zs', t.zs, 'zp', t.zp), r.win, t.N, r.c_min);
                tc.assertNumElements(set, 1);
                tc.verifyEqual(t, set);
            end
            tc.verifyTrue(isequaln(L.s1, gbd.arch.stage.planetarySize(L.t1, in.T_PT, in.n_PT, in)));
            T2 = in.T_PT * in.i_target * (1 + in.i_tol) / L.t2.i;
            n2 = in.n_PT * L.t2.i / (in.i_target * (1 - in.i_tol));
            tc.verifyTrue(isequaln(L.s2, gbd.arch.stage.planetarySize(L.t2, T2, n2, in)));
            m_sun1 = rgb_mass('sun', in, L.s1.ds, L.s1.b);
            m_sun2 = rgb_mass('sun', in, L.s2.ds, L.s2.b);
            tc.verifyEqual(L.quill.L - L.s1.b, 60);                    % the quill allowance of the app
            tc.verifyEqual(L.quill, gbd.arch.layout.quillShaft(in.T_PT, in.n_PT, L.quill.L, m_sun1, in));
            tc.verifyEqual(L.inter.L, L.s2.b + 0.25 * L.s2.b + 30);
            tc.verifyEqual(L.inter, gbd.arch.layout.quillShaft(in.T_PT * L.t1.i, in.n_PT / L.t1.i, L.inter.L, ...
                m_sun2, in));
            tc.verifyEqual(L.prop, gbd.arch.layout.propShaft(in));
            mass = entryOf(res.trace, 'mass').inputs;
            tc.verifyEqual([valueOf(mass, 'L_in'), valueOf(mass, 'L_mid')], [L.quill.L, L.inter.L]);
            tc.verifyEqual([in.T_PT, in.n_PT], [res.params.T_design_Nm, 15000]);
        end

        function testMassAndHousingEqualAnIndependentComputation(tc)
            % every part mass and the housing envelope of the selected design, from its
            % main dimensions with the formulas of the rough mass model written out here:
            % the parts of both planetary stages, the two quill shafts and the propeller
            % shaft with its flange (its share kept apart as prop_shaft), two rollers and a
            % QJ on the propeller shaft only, a cylindrical housing around the one axis over
            % the zones of the two stages; and the lower bound of the pruning below it
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            in = res.R.in;
            q = L.quill.sh;  x = L.inter.sh;  p = L.prop.sh;
            rho = in.rho_steel;
            disc = @(d, b) rho * pi / 4 * d^2 * b;
            tube = @(d_o, d_i, len) rho * pi / 4 * (d_o^2 - d_i^2) * len;
            bearing = @(d, k) 0.55 * rho * pi / 4 * ((1.6 * d + 20)^2 - d^2) * 0.22 * (1.6 * d + 20) * k;
            [D_h, t_c] = deal(zeros(1, 2));
            for k = 1:2
                s = L.(sprintf('s%d', k));  t = L.(sprintf('t%d', k));
                D_h(k) = s.dr + 2.5 * s.m + 7 * s.m;
                t_c(k) = 0.25 * s.b;
                d_c = s.ds + 2 * s.dp;
                m.(sprintf('sun%d', k)) = 0.7 * disc(s.ds, s.b);
                m.(sprintf('planets%d', k)) = t.N * s.m_planet;
                m.(sprintf('ring%d', k)) = 1.3 * rho * pi / 4 * (D_h(k)^2 - (s.dr - 2 * s.m)^2) * s.b;
                m.(sprintf('carrier%d', k)) = 2 * 0.55 * disc(d_c, t_c(k)) + t.N * tube(s.brg.d_pin, ...
                    0.5 * s.brg.d_pin, s.b + 2 * t_c(k));
            end
            prop = tube(p.d_o, p.d_i, in.prop_span + 0.5 * in.prop_overhang + 50) + 0.7 * disc(2 * p.d_o, 20);
            m.shafts = tube(q.d_o, q.d_i, L.quill.L) + tube(x.d_o, x.d_i, L.inter.L) + prop;
            m.prop_shaft = prop;
            m.bearings = 2 * bearing(p.d_o, 1) + bearing(p.d_o, 1.2);
            D_z = max(D_h) + 30;
            L_g = (L.s1.b + 2 * t_c(1) + 30) + (L.s2.b + 2 * t_c(2) + 30) + 200;
            m.housing = in.rho_al * (pi * D_z * L_g + 2 * pi / 4 * D_z^2) * in.housing_wall * in.housing_factor;
            m.accessory = in.m_accessory;
            stages = m.sun1 + m.planets1 + m.ring1 + m.carrier1 + m.sun2 + m.planets2 + m.ring2 + m.carrier2;
            subtotal = stages + m.shafts + m.bearings + m.housing + m.accessory;
            m.misc = in.misc_share * subtotal;
            m.total = subtotal + m.misc;
            for f = reshape(fieldnames(m), 1, [])
                tc.verifyEqual(L.mass.(f{1}), m.(f{1}), 'RelTol', 1e-12, f{1});
            end
            tc.verifyEqual(sort(fieldnames(L.mass)), sort(fieldnames(m)));
            tc.verifyEqual([L.env.a, L.env.D_h1, L.env.D_h2, L.env.D_z, L.env.L_g], [0, D_h, D_z, L_g], 'RelTol', 1e-12);
            e = entryOf(res.trace, 'mass');
            tc.verifyEqual(valueOf(e.outputs, 'm_total'), m.total, 'RelTol', 1e-12);
            % the lower bound of the pruning: every mass known before a pair is evaluated,
            % the parts of both stages, the propeller shaft and its bearings, the housing
            % and the accessory drives, with the misc share; only the input and
            % intermediate shafts are left out. The design keeps it, the guide gives it
            LB = (1 + in.misc_share) * (stages + prop + m.bearings + m.housing + m.accessory);
            tc.verifyEqual(L.bound, LB, 'RelTol', 1e-12);
            tc.verifyEqual(m.total - LB, (1 + in.misc_share) * (tube(q.d_o, q.d_i, L.quill.L) + ...
                tube(x.d_o, x.d_i, L.inter.L)), 'RelTol', 1e-9);
            tc.verifyTrue(any(contains(e.guide_en.design, ['LB = (1 + s_misc)·(m_stage,1 + m_stage,2 + ' ...
                'm_shaft,prop + m_bearings + m_housing + m_accessory) = (1 + 0.1)·'])), strjoin(e.guide_en.design, newline));
            tc.verifyTrue(any(contains(e.guide_en.meaning, ['LB = ' gbd.ui.fmt(LB, 'en', 'Decimals', 3) ...
                ' kg ≤ m_total = ' gbd.ui.fmt(m.total, 'en', 'Decimals', 3) ' kg'])), strjoin(e.guide_en.meaning, newline));
        end

        function testLowerBoundIsBelowEveryDesignByItsTwoShafts(tc)
            % the lower bound of every evaluated design of the search without pruning: never
            % above its mass, and below it by the input and intermediate shafts with the
            % misc share, to rounding
            D = tc.Full.designs;
            in = tc.Full.in;
            tc.assertNotEmpty(D);
            shaft = @(x) rgb_mass('shaft', in, x.sh.d_o, x.sh.d_i, x.L);
            total = arrayfun(@(d) d.mass.total, D);
            bound = [D.bound];
            gap = arrayfun(@(d) (1 + in.misc_share) * (shaft(d.quill) + shaft(d.inter)), D);
            tc.verifyTrue(all(bound <= total));
            tc.verifyEqual(total - bound, gap, 'AbsTol', 1e-9);
        end

        function testPrunedSearchEqualsTheFullSearchOverTheGroups(tc)
            % the lower-speed case over its nine groups: the pruned search selects the
            % same design, overall and in each group, from the same pairs, and it prunes in
            % at least two groups
            a = tc.Full;  b = tc.Res.R;
            tc.assertNotEmpty(a.best);
            tc.verifyEqual(b.best.key, a.best.key);
            tc.verifyEqual(cellfun(@massOrNaN, b.best_N), cellfun(@massOrNaN, a.best_N), 'AbsTol', 1e-12);
            tc.verifyEqual(b.n_sets, a.n_sets);
            tc.verifyEqual(sum(a.n_pruned), 0);
            tc.verifyGreaterThanOrEqual(nnz(b.n_pruned > 0), 2);
            tc.verifyTrue(all(b.n_designs <= a.n_designs));
            tc.verifyTrue(all(a.n_designs - b.n_designs <= b.n_pruned));     % a pruned pair might be invalid
        end

        function testPlanetBearingSetsTheModuleOfAStage(tc)
            % in the pruning case the first stage (56/24/104, N = 5) takes m = 2.75 mm: at
            % 2.5 mm its gears pass but its planet bearing's life does not, so the reading
            % names the planet bearing, by its row L_10,mis,1, as what sets the module,
            % with the levers of its life, the speed of its carrier among them (the first
            % carrier drives the second sun, not the propeller), and S_H,sp only as the gear
            % check nearest its limit. The second stage (57/23/103, N = 5) takes m = 3.5 mm:
            % at 3 mm S_H,sp fails, the check nearest its limit at 3.5 mm too, so it governs
            % and no other check is named. The bearings run in cool oil, so that the basic life
            % is the shorter one; the next test has the hot one
            res = gbd.run(archCase('M2', 5000, 625, 'planet_counts', 5, 'T_brg_C', 40));
            tc.assertTrue(res.ok, res.message_en);
            tc.assertEqual([res.R.best.t1.zs, res.R.best.t1.zp, res.R.best.s1.m], [56 24 2.75]);
            e = entryOf(res.trace, 'stage1');
            en = strjoin(e.guide_en.meaning, newline);
            tr = strjoin(e.guide_tr.meaning, newline);
            verifySays(tc, en, {'L_10,mis,1', 'n_p,rel', 'F_c,1', 'm_planet,1', 'r_c,1', 'ω_c,1', 2.5, 'mm', ...
                8607, 12000, 1000, 'decrease', 'module', 'gap', 'gear', 'planet', 'bearing'});
            % and says which way a wider face moves the life at 2.5 mm, by the loads of its
            % planet bearing there
            tc.verifyNotEmpty(regexp(en, ['At the module of 2\.5 mm F_c,1 = [\d,.]+ N and F_gear,1 = [\d,.]+ N\. ' ...
                'Over the whole mission profile a wider face (lengthens|shortens) the life here\.'], 'once'));
            verifySays(tc, en, {'S_H,sp', 'gear', 'limit'});
            tc.verifyFalse(contains(en, 'The check closest to its limit is'));
            verifySays(tc, tr, {'L_10,mis,1', 'n_p,rel', 'F_c,1', 'm_planet,1', 'r_c,1', 'ω_c,1', 2.5, 'mm', ...
                8607, 12000, 1000, 'planet boşlu', 'modül', 'planet', 'rulman', 'kademe', 'ömür'});
            verifySays(tc, tr, {'S_H,sp', 'sınır'});
            e = entryOf(res.trace, 'stage2');
            tc.assertEqual([res.R.best.t2.zs, res.R.best.t2.zp, res.R.best.s2.m], [57 23 3.5]);
            tc.verifyTrue(any(startsWith(e.guide_en.meaning, 'The check closest to its limit is S_H,sp (margin ')), ...
                strjoin(e.guide_en.meaning, newline));
            tc.verifyTrue(any(startsWith(e.guide_tr.meaning, 'Sınırına en yakın kontrol S_H,sp (pay %')), ...
                strjoin(e.guide_tr.meaning, newline));
            verifySays(tc, strjoin(e.guide_en.meaning, ' '), {3.5, 'mm', 3, 'module', 'decrease'});
            verifySays(tc, strjoin(e.guide_tr.meaning, ' '), {3.5, 'mm', 3, 'modül'});
            texts = strjoin([e.guide_en.meaning, e.guide_tr.meaning], newline);
            tc.verifyFalse(contains(texts, {'furthest below its limit', 'en çok eksik kalan', ...
                'The planet bearing sets the module', 'modülünü planet rulmanı belirler'}));
        end

        function testLifeWithTiltSetsTheModule(tc)
            % in hot oil the life with tilt, clearance and oil is the shorter one: it asks for a
            % larger module of the first stage, and the reading names it and what shortens it
            res = designCase('M2');
            [t, s, in] = deal(res.R.best.t1, res.R.best.s1, res.R.in);
            m = max(in.modules(in.modules < s.m));
            x = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, m, ceil(in.psi2 * min(t.zs * m, t.zp * m)), ...
                in.T_PT, in.n_PT, in);
            x = gbd.arch.stage.rollerLife(x, t, in);
            tc.assertTrue(x.gears_ok && ~x.bearing_ok);
            tc.assertLessThan(x.brg.L_nm, x.brg.L10_mission);
            e = entryOf(res.trace, 'stage1');
            for lang = {'tr', 'en'; 'eğikliği', 'tilt'}
                text = strjoin(e.(['guide_' lang{1}]).meaning, newline);
                verifySays(tc, text, {'L_nm,1', m, 'mm', 12000, 'layout.bearings', ...
                    gbd.ui.fmt(x.brg.L_nm, lang{1}, 'Decimals', 0, 'Round', 'down')});
                tc.verifySubstring(text, lang{2});
            end
        end

        function testDescriptionAndSummary(tc)
            % the name and short name from the dictionary, the tooth counts of each stage
            % with its planet count after them, the modules in the number format of the
            % language, no axis offset; the summary has no offset line, its lowest shaft
            % safety one of its three shafts
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  [t1, t2] = deal(L.t1, L.t2);
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                d = gbd.arch.m2.describe(L, lang{1});
                tc.verifyEqual({d.name, d.short}, {T.arch_M2_name, T.arch_M2_short}, lang{1});
                tc.verifyEqual(d.teeth, sprintf('z_s/z_p/z_r = %d/%d/%d · N_1 = %d · %d/%d/%d · N_2 = %d', ...
                    t1.zs, t1.zp, t1.zr, t1.N, t2.zs, t2.zp, t2.zr, t2.N));
                tc.verifyEqual(d.modules, ['m_1 = ' gbd.ui.fmt(L.s1.m, lang{1}, 'Decimals', 2) ' mm · m_2 = ' ...
                    gbd.ui.fmt(L.s2.m, lang{1}, 'Decimals', 2) ' mm']);
                tc.verifyTrue(isnan(d.offset));
                tc.verifyEqual(d.ratio, L.key.ratio);
                tc.verifyEqual(d.line, [d.teeth ' · ' d.modules]);
                [~, rows] = gbd.report.summaryText(res, lang{1});
                tc.verifyEqual(rows(1:8, 1)', {T.sum_architecture, T.sum_teeth, T.sum_modules, T.sum_mass, ...
                    T.sum_safety, T.sum_safety_full, T.sum_shaft_safety, T.sum_per_group}, lang{1});
                tc.verifyEqual(rows{1, 2}, [d.name ' · ' T.arch_label_experimental], lang{1});
                tc.verifyTrue(startsWith(rows{7, 2}, {T.sum_shaft_in, T.sum_shaft_mid, T.sum_shaft_prop}), rows{7, 2});
                k = find(strcmp(rows(:, 1), T.sum_per_group));
                tc.verifyEqual(strtrim(rows(k + 1:end, 1))', {res.R.groups.label}, lang{1});
            end
            verifySays(tc, gbd.arch.m2.describe(L, 'tr').name, {'M2', 'eş eksenli', 'iki', 'planet', ...
                'kademe'});
            verifySays(tc, gbd.arch.m2.describe(L, 'en').name, {'M2', 'two', 'coaxial', 'planet', 'stage'});
            tc.verifyEqual(gbd.arch.genericName('M2', 'en'), 'M2 · two planetary stages');
            tc.verifyError(@() gbd.arch.m2.describe(L, 'de'), 'gbd:ui:lang');
        end

        % ---- the views
        function testDrawM2UsesDesignDimensions(tc)
            % the parts in legend order, one object of each with its part as the Tag, the
            % planet counts of both stages, the label points with their margins (above the
            % free end of the input shaft, 8 mm above the larger outer diameter of the two
            % rings; 15 mm below the bottom of the propeller flange rim); N1 + N2 planets,
            % each stage's on its circle; the transparent rings with the outer diameters
            % of the mass model; the input shaft L.quill.L long to the far face of the
            % first sun, the intermediate shaft L.inter.L long from the output plate of the
            % first carrier to the far face of the second sun
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  [s1, s2] = deal(L.s1, L.s2);
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            ax = axes(fig);
            p = gbd.viz.drawM2(ax, L);
            tc.verifyEqual(p.parts, {'sun', 'planet', 'ring', 'carrier', 'shaft'});
            tc.verifyEqual(arrayfun(@(h) h.Tag, p.h, 'UniformOutput', false), p.parts);
            tc.verifyEqual(p.counts.planet, sprintf('%d + %d', L.t1.N, L.t2.N));
            x1 = 15 + 0.25 * s1.b;                                     % the face of the first planets
            x2 = (s1.b + 0.5 * s1.b + 30) + 15 + 0.25 * s2.b;          % the face of the second planets
            tc.verifyEqual(p.input, [x1 + s1.b - L.quill.L, 0, max(L.env.D_h1, L.env.D_h2) / 2 + 8], 'AbsTol', 1e-9);
            tc.verifyEqual(p.output, [L.env.L_g + 40, 0, -L.prop.sh.d_o - 15], 'AbsTol', 1e-9);
            planets = findobj(ax, 'Tag', 'planet', 'Type', 'surface');
            tc.verifyNumElements(planets, L.t1.N + L.t2.N);
            centre = @(h) norm([max(h.YData(:)) + min(h.YData(:)), max(h.ZData(:)) + min(h.ZData(:))]) / 2;
            first = arrayfun(@(h) min(h.XData(:)) < x2, planets);
            tc.verifyEqual(nnz(first), L.t1.N);
            tc.verifyEqual(arrayfun(centre, planets(first)), repmat((s1.ds + s1.dp) / 2, L.t1.N, 1), 'AbsTol', 0.05 * s1.m);
            tc.verifyEqual(arrayfun(centre, planets(~first)), repmat((s2.ds + s2.dp) / 2, L.t2.N, 1), 'AbsTol', 0.05 * s2.m);
            rings = findobj(ax, 'Tag', 'ring', 'Type', 'surface');
            tc.verifyTrue(all([rings.FaceAlpha] < 1));
            radius = arrayfun(@(h) max(hypot(h.YData(:), h.ZData(:))), rings);
            first = arrayfun(@(h) min(h.XData(:)) < x2 - 1e-9, rings);   % each stage's ring, by its place
            tc.verifyEqual(nnz(first), 2);                                 % its outer and its toothed surface
            tc.verifyEqual(nnz(~first), 2);
            tc.verifyEqual(max(radius(first)), L.env.D_h1 / 2, 'AbsTol', 1e-6);
            tc.verifyEqual(max(radius(~first)), L.env.D_h2 / 2, 'AbsTol', 1e-6);
            carrier = findobj(ax, 'Tag', 'carrier', 'Type', 'surface');
            tc.verifyNumElements(carrier, 4 + L.t1.N + L.t2.N);       % two plates per stage and the pins
            shafts = findobj(ax, 'Tag', 'shaft', 'Type', 'surface');
            span = sortrows(cell2mat(arrayfun(@(h) [min(h.XData(:)), max(h.XData(:))], shafts, 'UniformOutput', false)));
            tc.verifyEqual(span(1, :), [x1 + s1.b - L.quill.L, x1 + s1.b], 'AbsTol', 1e-9);   % the input shaft
            tc.verifyEqual(span(2, :), [x2 + s2.b - L.inter.L, x2 + s2.b], 'AbsTol', 1e-9);   % the intermediate shaft
            tc.verifyEqual(span(2, 1), 15 + 0.5 * s1.b + s1.b, 'AbsTol', 1e-9);              % at the first output plate
            % a longer intermediate shaft is drawn longer, toward the first stage
            longer = L;
            longer.inter.L = L.inter.L + 10;
            ax2 = axes(figure('Visible', 'off'));
            tc.addTeardown(@close, ancestor(ax2, 'figure'));
            gbd.viz.drawM2(ax2, longer);
            span2 = sortrows(cell2mat(arrayfun(@(h) [min(h.XData(:)), max(h.XData(:))], ...
                findobj(ax2, 'Tag', 'shaft', 'Type', 'surface'), 'UniformOutput', false)));
            tc.verifyEqual(span2(2, 1), span(2, 1) - 10, 'AbsTol', 1e-9);
        end

        function testFiguresAndReportOfTheRun(tc)
            % the result views read the run through the catalog: the three figures of a
            % forced run, the parts of both stages in the mass figure by their tagged
            % names, each stage under the heading its trace entry is titled with, and the
            % report naming M2 in both languages
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(gbd.report.figures(res), {'gearbox_3d.png', 'mass_breakdown.png', 'safety_factors.png'});
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            files = gbd.report.figures(res, fullfile(folder, 'fig'), 'en');
            tc.verifyTrue(all(isfile(files)));
            [~, shown] = gbd.report.figures(res);
            tc.verifyEqual({shown.mass_breakdown.name}, {'m_sun,1', 'm_planets,1', 'm_ring,1', 'm_carrier,1', ...
                'm_sun,2', 'm_planets,2', 'm_ring,2', 'm_carrier,2', 'm_shafts', 'm_bearings', 'm_housing', ...
                'm_accessory', 'm_misc'});
            tc.verifyEqual(sum([shown.mass_breakdown.mass]), res.R.best.mass.total, 'RelTol', 1e-12);
            tc.verifyEqual(unique({shown.safety_factors.group}, 'stable'), {'stage1', 'stage2', 'layout.shafts', ...
                'layout.bearings'});
            for lang = {'tr', 'en'}
                [~, shown] = gbd.report.figures(res, fullfile(folder, ['h' lang{1}]), lang{1});
                for id = {'stage1', 'stage2'}
                    rows = shown.safety_factors(strcmp({shown.safety_factors.group}, id{1}));
                    tc.verifyEqual(unique({rows.heading}), {extractBefore(entryOf(res.trace, id{1}).(['title_' lang{1}]), ':')}, ...
                        [id{1} ' ' lang{1}]);
                end
            end
            tc.verifyEqual(extractBefore(entryOf(res.trace, 'stage1').title_en, ':'), 'First stage (planetary)');
            tc.verifyEqual(extractBefore(entryOf(res.trace, 'stage2').title_tr, ':'), 'İkinci kademe (planet)');
            for lang = {'tr', 'en'}
                html = fileread(gbd.report.writeHtml(res, fullfile(folder, lang{1}), lang{1}), 'Encoding', 'UTF-8');
                tc.verifySubstring(html, gbd.ui.str('arch_M2_name', lang{1}), lang{1});
            end
        end

        % ---- a run without a pair
        function testNoPairWithFivePlanetsAtALargeRatio(tc)
            % five planets in each stage leave the planets small against the sun: no
            % stage ratio reaches 5, so no pair reaches i = 50; the message counts the sets
            % of a stage passing each rule and the pairs, in both languages; the trace ends
            % at the rules
            S = archCase('M2', 30000, 600, 'planet_counts', 5);       % i = 50
            res = gbd.run(S); tc.verifyFalse(res.ok);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            e = res.trace(end);
            tc.verifyEqual(valueOf(e.outputs, 'n_pairs'), 0);
            tc.verifyFalse(all([e.checks.pass]));
            tc.verifyGreaterThan(valueOf(e.outputs, 'n_gap'), 0);
            verifySays(tc, res.message_en, {'M2', 50.00, 'none', 'ratio'});
            verifySays(tc, res.message_en, {0, 'planet', 'gap', 'ratio', 'range', ...
                gbd.ui.fmt(valueOf(e.outputs, 'n_gap'), 'en')});
            verifySays(tc, res.message_en, {'M2', 6.587, 100, 'ratio', 'range'});
            verifySays(tc, res.message, {'M2', 50.00, 'yok'});
            verifySays(tc, res.message, {0, 'oran', 'aralık'});
            verifySays(tc, res.message, {'M2', 6.587, 100, 'oran', 'aralık'});
            verifyTraceTexts(tc, res.trace);
        end
    end
end

function [name, h1, h2] = shorterLife(s1, s2)
% The life of the planet bearing that is the shorter one in the stage s2, and its hours in
% both stages.
[name, field] = deal('L_10,mis', 'L10_mission');
if s2.brg.L_nm < s2.brg.L10_mission
    [name, field] = deal('L_nm');
end
[h1, h2] = deal(s1.brg.(field), s2.brg.(field));
end

function S = lowSpeedCase()
% The PT6A-like case (the PT6A's power, propeller and cruise, i = 15) at 15,000 rpm and
% 1,000 rpm instead of 33,000 and 2,200: the speed was found by running the app at
% 33,000, 15,000, 12,000, 10,500, 9,000, 7,500 and 6,000 rpm at the same ratio. At
% 33,000 rpm no first-stage set passes (the centrifugal load of the planets on the fast
% carrier, with roller planet bearings only); at 15,000 rpm the first stage passes in a
% part of its sets, the run gives a design and its first-stage planet bearing is the
% check that governs its bearings, while the run stays short (the more sets pass at a
% lower speed, the more pairs the search evaluates).
S = archCase('M2', 15000, 1000, 'P_TO_kW', 559.3, 'P_MC_kW', 559.3, 'D_prop_m', 2.362, 'n_cruise_pct', 85);
end

function s = allTexts(E)
% Every text of the entries E: the notes, every part of both guides and the sources of
% the inputs, one per line.
c = cell(1, 0);
for e = reshape(E, 1, [])
    c = [c, {e.note_tr, e.note_en}, reshape(e.inputs.source, 1, [])]; %#ok<AGROW>
    for g = {e.guide_tr, e.guide_en}
        for f = reshape(fieldnames(g{1}), 1, [])
            c = [c, reshape(cellstr(g{1}.(f{1})), 1, [])]; %#ok<AGROW>
        end
    end
end
s = strjoin(c, newline);
end

function verifyPrintedDifference(tc, m)
% The mass step's reading of the lower bound against the mass prints three numbers with
% three decimals, LB, m_total and the difference: the difference reads as the printed
% m_total minus the printed LB, in both languages.
for lang = {'en', 'tr'}
    text = strjoin(m.(['guide_' lang{1}]).meaning, ' ');
    if strcmp(lang{1}, 'en')
        x = regexp(text, 'LB = ([\d,.]+) kg ≤ m_total = ([\d,.]+) kg: the ([\d,.]+) kg', 'tokens', 'once');
        x = str2double(strrep(x, ',', ''));
    else
        x = regexp(text, 'LB = ([\d,.]+) kg ≤ m_total = ([\d,.]+) kg: aradaki ([\d,.]+) kg', 'tokens', 'once');
        x = str2double(strrep(strrep(x, '.', ''), ',', '.'));
    end
    tc.assertNumElements(x, 3, text);
    tc.verifyEqual(round(1000 * x(3)), round(1000 * x(2)) - round(1000 * x(1)), text);
end
end

function m = massOrNaN(L)
% The mass of the selected design of a group, NaN when the group has none.
m = NaN;
if ~isempty(L)
    m = L.mass.total;
end
end
