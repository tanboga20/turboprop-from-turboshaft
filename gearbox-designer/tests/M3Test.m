classdef M3Test < matlab.unittest.TestCase
%M3TEST M3, the offset compound gearbox with two power paths: its catalog entry, its offset, its run and its views.
%   The class setup runs the CT7-like case once, ct7Like() (i = 22000/1384 = 15.9, the
%   study's propeller, an input torque of about 0.57 kN·m), and times it.
%   The tests cover the window of M3, computed again from its search ranges and the
%   published limits, and the rest of its catalog entry; the offset e of the two idler
%   shafts for random tooth sets and modules: the phasing of the four meshes counted
%   independently of the code under test (the phase equations of the meshes), the
%   clearances and the angles, and no smaller offset that meets them; a set whose idlers
%   cannot clear; a set whose first phased offset would put its idlers behind the input
%   pinion; the smallest offset that offset_min_mm gives, and an offset_min_mm above
%   every offset the layout reaches; a run whose designs all exceed the pitch line speed
%   limit; the torque of each path; the run (its time, its trace and its guides, the
%   drawing of its two idler shafts); the loads of the idler, input and propeller shafts
%   from the forces of the meshes written out here as vectors; the clearance of an
%   idler's tips to the shafts that pass it; the message at the ends of the window; the
%   labels of the mass figure and the reading of the housing envelope; the search that
%   prunes against the one that does not; the description.

    properties
        CT7       % gbd.run(ct7Like()): the CT7-like case, a forced M3 run
        CT7Time   % its run time [s]
    end

    methods (TestClassSetup)
        function runTheCT7LikeCase(tc)
            t0 = tic;
            tc.CT7 = gbd.run(ct7Like());
            tc.CT7Time = toc(t0);
        end
    end

    methods (Test)
        % ---- the catalog entry
        function testWindow(tc)                                % as M4Test.testWindow, two stages
            % the product over the stages of max(search_lo, published_lo) and of
            % min(search_hi, published_hi), the stage ratio z_gear/z_pinion of each stage
            % from the smallest to the largest over every pinion count of
            % gbd.arch.m3.ranges(), the published limits from catalog().stages, rounded
            % outward to 0.001, is catalog().window; then the window itself
            C = gbd.arch.catalog(); m3 = C(strcmp({C.code}, 'M3'));
            r = gbd.arch.m3.ranges();
            [lo, hi] = deal(1, 1);
            pinions = {r.z1, r.z3};
            for k = 1:2
                u = arrayfun(@(z) [ceil(r.u(1) * z), floor(r.u(2) * z)] / z, pinions{k}, 'UniformOutput', false);
                u = vertcat(u{:});
                pub = m3.stages(k).published;
                lo = lo * max(min(u(:, 1)), pub(1));
                hi = hi * min(max(u(:, 2)), pub(2));
            end
            tc.verifyEqual(m3.window, [floor(1000 * lo), ceil(1000 * hi)] / 1000, 'AbsTol', 1e-12);
            tc.verifyEqual(m3.window, [4 25]);
        end

        function testCatalogEntry(tc)
            % an offset axis, the propeller turning the same way as the engine output shaft
            % (two external meshes), two power paths and two stages of the catalog's
            % parallel spur type (its published limits and their sources) with the stage
            % ratios of the search ranges; the input it reads and its three handles; the
            % ranges: both pinions from 17 to 40 teeth, each stage ratio from 2 to 5; M3
            % between M2 and M4 in code order
            [C, types] = gbd.arch.catalog();
            m3 = C(strcmp({C.code}, 'M3'));
            tc.assertNumElements(m3, 1);
            tc.verifyEqual({m3.axis, m3.rotation, m3.paths}, {'offset', 'same', 2});
            spur = types(strcmp({types.kind}, 'parallel') & strcmp({types.tooth}, 'spur'));
            tc.verifyEqual(rmfield(m3.stages, 'search'), [spur, spur]);
            tc.verifyEqual({m3.stages.search}, {[2 5], [2 5]});
            r = gbd.arch.m3.ranges();
            tc.verifyEqual({r.z1, r.z3, r.u}, {17:40, 17:40, [2 5]});
            tc.verifyEqual(m3.reads, {'offset_min_mm'});
            tc.verifyEqual(cellfun(@func2str, {m3.run, m3.describe, m3.draw}, 'UniformOutput', false), ...
                {'gbd.arch.m3.run', 'gbd.arch.m3.describe', 'gbd.viz.drawM3'});
            tc.verifyEqual({C.code}, {'M0', 'M1', 'M2', 'M3', 'M4'});
        end

        % ---- the offset of the idler shafts
        function testPhasingHoldsIndependently(tc)             % counted independently of the code under test
            % five random tooth sets and modules (rng(7)) with an offset: at the offset e of
            % gbd.arch.m3.offset the phase residual of the four meshes (phaseResidual: the
            % phase equation of each mesh, the rotations of the idlers and of the output
            % gear and the angle δ between the teeth of an idler's gear and pinion by least
            % squares, the lower idler's n = 0 ... z2 - 1 scanned) is at most 1e-9; at some of
            % the offsets 0.01 to 0.37 mm above it, every 0.01 mm, it is above 1e-3 (a fixed
            % step can be a whole number of periods of the phasing): the phasing holds only
            % at chosen offsets
            for s = drawSets(tc)
                what = sprintf('z = %s, m = %s, e = %.6f', mat2str(s.z), mat2str(s.m), s.e);
                tc.verifyLessThanOrEqual(phaseResidual(s.z, s.a1, s.a2, s.e), 1e-9, what);
                tc.assertLessThan(s.e + 0.37, s.a1 + s.a2, what);
                above = arrayfun(@(d) phaseResidual(s.z, s.a1, s.a2, s.e + d), (1:37) / 100);
                tc.verifyGreaterThan(max(above), 1e-3, what);
                tc.verifyEqual([s.g.e, s.g.k], [s.e, round(s.g.H)], what);
            end
        end

        function testOffsetIsTheSmallestThatMeetsTheRules(tc)
            % the same five sets: at e the idlers clear each other in both planes
            % (2y >= d_a2 + c_min m1 and 2y >= d_a3 + c_min m2, y = a1 sin α), the input
            % and propeller shafts pass (e >= (d_a1 + d_a4)/2 + c_min m2) and the idlers
            % lie between the two axes (α and β at most 90°), α, β and y from the
            % triangle of a1, a2 and e; on a grid of 20,000 offsets of the triangle below
            % e, the phase mismatch of the output gear (wrapped, for every n of the lower
            % idler) changes sign at no offset where these rules hold: no smaller offset
            % meets the rules
            for s = drawSets(tc)
                what = sprintf('z = %s, m = %s, e = %.6f', mat2str(s.z), mat2str(s.m), s.e);
                [ok, y] = clears(s, s.e);
                tc.verifyTrue(ok, what);
                tc.verifyEqual(s.g.y, y, 'RelTol', 1e-12, what);
                E = linspace(abs(s.a1 - s.a2), s.e, 20000);
                E = E(2:end - 1);
                keep = arrayfun(@(x) clears(s, x), E);
                for n = 0:s.z(2) - 1
                    w = mismatch(s.z, s.a1, s.a2, E, n);
                    flip = sign(w(1:end - 1)) ~= sign(w(2:end)) & abs(w(1:end - 1)) + abs(w(2:end)) < pi ...
                        & keep(1:end - 1) & keep(2:end);
                    tc.verifyFalse(any(flip), sprintf('%s, n = %d', what, n));
                end
            end
        end

        function testNoOffsetWhenTheIdlersCannotClear(tc)
            % z = [17 85 17 34], m = [2 2]: the idler gears (d_a2 = 174 mm) need 2y >= 176 mm,
            % but y <= a2 = 51 mm: no offset, NaN
            z = [17 85 17 34];  m = [2 2];
            [e, g] = gbd.arch.m3.offset(z, m(1) * (z(1) + z(2)) / 2, m(2) * (z(3) + z(4)) / 2, ...
                [z(1:2) * m(1), z(3:4) * m(2)] + 2 * [m(1) m(1) m(2) m(2)], m, 1, NaN);
            tc.verifyTrue(isnan(e));
            tc.verifyTrue(isnan(g.e));
        end

        function testIdlersStayBetweenTheAxes(tc)
            % z = [17 34 40 200], m = [2 2], c_min 1 (a1 = 51 mm, a2 = 240 mm): the input
            % shaft passes the output gear from e_3 = (d_a1 + d_a4)/2 + c_min m2 = 223 mm,
            % where α = acos((a1² + e² − a2²)/(2 a1 e)) is above 90°: the idlers would sit
            % behind the input pinion. Between e_3 and e_4 = √(a2² − a1²) (α = 90°) the
            % idlers clear each other and the four meshes phase (the mismatch of the output
            % gear changes sign for some n of the lower idler), yet the offset is at or
            % above e_4: α and β at most 90°, every rule met (clears), the meshes phased,
            % and no smaller offset that meets the rules
            s = struct('z', [17 34 40 200], 'm', [2 2], 'c', 1);
            s.a1 = s.m(1) * (s.z(1) + s.z(2)) / 2;
            s.a2 = s.m(2) * (s.z(3) + s.z(4)) / 2;
            s.da = [s.z(1:2) * s.m(1), s.z(3:4) * s.m(2)] + 2 * [s.m(1) s.m(1) s.m(2) s.m(2)];
            e3 = (s.da(1) + s.da(4)) / 2 + s.c * s.m(2);
            e4 = sqrt(s.a2^2 - s.a1^2);
            tc.assertGreaterThan(acosd((s.a1^2 + e3^2 - s.a2^2) / (2 * s.a1 * e3)), 90);
            E = linspace(e3, e4, 2000);
            y = s.a1 * sin(acos((s.a1^2 + E.^2 - s.a2^2) ./ (2 * s.a1 * E)));
            tc.assertTrue(all(2 * y >= max(s.da(2) + s.c * s.m(1), s.da(3) + s.c * s.m(2))));
            phased = false;
            for n = 0:s.z(2) - 1
                w = mismatch(s.z, s.a1, s.a2, E, n);
                phased = phased || any(sign(w(1:end - 1)) ~= sign(w(2:end)) ...
                    & abs(w(1:end - 1)) + abs(w(2:end)) < pi);
            end
            tc.assertTrue(phased, 'no phased offset below e_4: the set does not try the rule');
            [s.e, g] = gbd.arch.m3.offset(s.z, s.a1, s.a2, s.da, s.m, s.c, NaN);
            tc.verifyGreaterThanOrEqual(s.e, e4);
            tc.verifyLessThanOrEqual([g.alpha, g.beta], [pi pi] / 2);
            tc.verifyTrue(clears(s, s.e));
            tc.verifyLessThanOrEqual(phaseResidual(s.z, s.a1, s.a2, s.e), 1e-9);
            E = linspace(abs(s.a1 - s.a2), s.e, 20000);
            E = E(2:end - 1);
            keep = arrayfun(@(x) clears(s, x), E);
            for n = 0:s.z(2) - 1
                w = mismatch(s.z, s.a1, s.a2, E, n);
                flip = sign(w(1:end - 1)) ~= sign(w(2:end)) & abs(w(1:end - 1)) + abs(w(2:end)) < pi ...
                    & keep(1:end - 1) & keep(2:end);
                tc.verifyFalse(any(flip), sprintf('n = %d', n));
            end
        end

        function testOffsetRespectsTheMinimum(tc)
            % offset_min_mm 5 mm above the offset of the CT7-like run: the run passes, and
            % the offset of its design is at least that
            tc.assertTrue(tc.CT7.ok, tc.CT7.message_en);
            e0 = tc.CT7.R.best.g.e;
            res = gbd.run(ct7Like('offset_min_mm', ceil(e0) + 5));
            tc.verifyTrue(res.ok, res.message_en);
            tc.verifyGreaterThanOrEqual(res.R.best.g.e, ceil(e0) + 5);
            tc.verifyEqual(res.R.best.key.offset, res.R.best.g.e);
        end

        function testOffsetMinAboveEveryDesign(tc)
            % offset_min_mm = 2000 mm, above every offset the layout of the CT7-like case
            % reaches: the run stops, and its message names the input by its label (the
            % parameter definitions) with its value and X, the largest offset that meets the
            % rules of the layout, as the value to decrease it to, in both languages (the
            % second stages stepped up to the heaviest module); offset_min_mm = X + 0.01 mm
            % stops the run with the same X
            defs = gbd.params.definitions();
            d = defs(strcmp({defs.id}, 'offset_min_mm'));
            res = gbd.run(ct7Like('offset_min_mm', 2000));
            tc.verifyFalse(res.ok);
            verifySays(tc, res.message_en, {2000.00, 'mm', 'decrease', d.label_en});
            verifySays(tc, res.message, {2000.00, 'mm', 'azalt', d.label_tr});
            X = regexp(res.message_en, 'at most ([\d,]+\.\d\d) mm', 'tokens', 'once');
            tc.assertNotEmpty(X, res.message_en);
            X = gbd.ui.parseNum(X{1}, 'en');
            tc.verifySubstring(res.message, ['en çok ' gbd.ui.fmt(X, 'tr', 'Decimals', 2) ' mm']);
            above = gbd.run(ct7Like('offset_min_mm', X + 0.01));
            tc.verifyFalse(above.ok);
            tc.verifySubstring(above.message_en, ['at most ' gbd.ui.fmt(X, 'en', 'Decimals', 2) ' mm']);
            % 500 mm, above every offset of the second stages at their smallest passing
            % module (the run without it has 278.6 mm): the second stage is sized from a
            % tail of the module list, from the next heavier module up until an offset
            % reaches it (a larger a_2 widens the triangle of the axes), which stage2
            % lists; the first stage keeps its smallest passing module
            at = gbd.run(ct7Like('offset_min_mm', 500));
            tc.assertTrue(at.ok, at.message_en);
            tc.verifyGreaterThanOrEqual(at.R.best.g.e, 500);
            L = at.R.best;
            in = at.R.in;
            tc.verifyLessThan(numel(L.modules2), numel(in.modules));
            tc.verifyEqual(L.modules2, in.modules(end - numel(L.modules2) + 1:end));
            [T, ns] = gbd.arch.stage.sizingPoint(in, L.t.u2, 2);
            list = in;
            list.modules = L.modules2;
            tc.verifyEqual(L.s2, gbd.arch.stage.parallelSize(L.t.z3, L.t.z4, T, ns, list, 'spur', NaN, [1 2]));
            tc.verifyEqual(valueOf(entryOf(at.trace, 'stage2').inputs, '{m_n}'), L.modules2);
            % the input pinion meets two idler gears in a turn, the propeller gear two idler pinions
            tc.verifyEqual(L.s1, gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT / 2, in.n_PT, in, ...
                'spur', NaN, [2 1]));
        end

        function testPitchLineSpeedRemovesEveryDesign(tc)
            % 4000 kW at 34,000 rpm: every valid design runs its first stage above the 100
            % m/s of a spur stage. Nothing is pruned, so the search evaluates every pair;
            % the entries describe the lightest valid design, the run stops at stage1 on its
            % check v_1 <= v_max,1, and the message counts the valid designs and names the
            % speed of the one nearest to the limit
            S = archCase('M3', 34000, 1384, 'P_TO_kW', 4000, 'P_MC_kW', 4000);
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifyEmpty(res.R);
            e = res.trace(end);
            tc.verifyEqual(e.id, 'stage1');
            tc.verifyEqual({e.checks(~[e.checks.pass]).quantity}, {'v_1'});
            tc.verifyEqual(e.inputs.source{1}, gbd.ui.str('label_lightest_plv', 'tr'));
            x = regexp(res.message_en, ['([\d,]+) valid designs were found.* above its limit in all of them\. ' ...
                'In the one nearest to the limit it is ([\d.]+) m/s and may be at most 100 m/s'], ...
                'tokens', 'once');
            tc.assertNotEmpty(x, res.message_en);
            tc.verifyGreaterThan(gbd.ui.parseNum(x{1}, 'en'), 1);
            tc.verifyGreaterThan(valueOf(e.outputs, 'v_1'), 100);
            tc.verifyGreaterThan(gbd.ui.parseNum(x{2}, 'en'), 100);
            tc.verifyLessThanOrEqual(gbd.ui.parseNum(x{2}, 'en'), valueOf(e.outputs, 'v_1') + 0.005);
            verifySays(tc, res.message, {'seçilen', 'sınır', 'tasarım', 'yok'});
            tc.verifySubstring(res.message, 'çevre hızı sınırı');
            tc.verifyFalse(contains(res.message_en, 'Relax the limit'));   % it is no input
            tc.verifySubstring(res.message_en, 'Reduce the output speed or the power of the engine. Both lower the pitch line speed.');
            verifyTraceTexts(tc, res.trace);
        end

        function testOffsetMinBelowEveryOffsetChangesNothing(tc)
            % offset_min_mm = 1 mm, below every offset, changes nothing: a pair whose
            % layout has offsets, all below offset_min_mm, is tried again with a heavier
            % second stage, but a pair whose layout has no offset at all stays a layout
            % failure, as without offset_min_mm (gbd.arch.m3.run, search). Stepped up too,
            % such pairs gave other designs and another selection at 50 kW and i = 24
            % (33,216/1384 rpm); and with the propeller of 1500 kg and 5000 kg·m², which
            % stops every pair, the 767 pairs without a layout counted as pairs whose shaft
            % finds no diameter. Both runs give the same designs and counts with and
            % without it, and the same message, the counts of the causes in it
            low = {'M3', 33216, 1384, 'P_TO_kW', 50, 'P_MC_kW', 50};
            a = gbd.run(archCase(low{:}));
            b = gbd.run(archCase(low{:}, 'offset_min_mm', 1));
            tc.assertTrue(a.ok, a.message_en);
            tc.assertTrue(b.ok, b.message_en);
            tc.verifyEqual([b.R.n_sets, b.R.n_designs, b.R.n_pruned], [a.R.n_sets, a.R.n_designs, a.R.n_pruned]);
            tc.verifyEqual(b.R.best.key, a.R.best.key);
            tc.verifyTrue(isequaln(b.R.best, a.R.best));
            % the search passes over the heavier pairs and keeps those it may weigh, and what its proof adds
            tc.verifyEqual(a.R.n_designs, gbd.arch.select.weighTries('first') + a.R.weighed.added);
            heavy = [low, {'prop_mass_kg', 1500, 'prop_Ip_kgm2', 5000}];
            a = gbd.run(archCase(heavy{:}));
            b = gbd.run(archCase(heavy{:}, 'offset_min_mm', 1));
            tc.verifyFalse(a.ok);
            tc.verifyFalse(b.ok);
            verifySays(tc, a.message_en, {767, 'none', 'offset', 'gap'});
            tc.verifyEqual({b.message_en, b.message}, {a.message_en, a.message});
        end

        function testGuideStatesTheFirstStageLimit(tc)
            % with offset_min_mm given only the second stage is stepped up to heavier
            % modules, the first keeping its smallest passing module, so that a minimum
            % offset only a heavier first stage could reach is not searched: a limit of
            % the app the guide of select states in both languages, as it does for M1's
            % (the dictionary row m3_limit_stage1_step); the guide of layout.shafts states
            % the rule of a gear on its shaft (fit_rule), the same in every architecture
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            e = entryOf(res.trace, 'select');
            for lang = {'tr', 'en'}
                g = e.(['guide_' lang{1}]);
                tc.verifyTrue(any(strcmp(g.assumptions, gbd.ui.str('m3_limit_stage1_step', lang{1}))), lang{1});
                g = entryOf(res.trace, 'layout.shafts').(['guide_' lang{1}]);
                tc.verifyTrue(any(strcmp(g.method, gbd.ui.str('fit_rule', lang{1}))), lang{1});
            end
            verifySays(tc, gbd.ui.str('m3_limit_stage1_step', 'en'), {'stage', 'module'});
            verifySays(tc, gbd.ui.str('m3_limit_stage1_step', 'tr'), {'kademe', 'modül'});
        end

        function testOneBearingOfTheInputShaft(tc)
            % the output gear's tips clear the input shaft's front bearing, of outer diameter
            % 1.6 d_o,in + 20: an offset found with d_a1 that leaves it too little room is
            % found again with it and the input shaft sized again. The bearing of a design is
            % that of its input shaft as sized last, whether it moved the offset or not: of
            % every design of the search without pruning at 100 kW and i = 24, and of the
            % selected design of that case, whose offset it moves, and of the lightest design of
            % a case of 2500 kW and i = 12.5 whose offset it does not, opened by its choice (that
            % case has designs of both kinds). The rows of layout.offset and layout.shafts then show
            % one D_brg,in, and c_14 takes the larger of it and d_a1. A larger bearing only
            % narrows the offsets that meet the rules, so the offset of a design is the
            % smallest one with its own bearing
            S = archCase('M3', 33216, 1384, 'P_TO_kW', 100, 'P_MC_kW', 100);
            R = gbd.arch.m3.run(S, gbd.trace.Recorder(), 'Prune', false);
            tc.assertNotEmpty(R);
            tc.verifyEqual(arrayfun(@(L) L.g.D_in, R.designs), ...
                arrayfun(@(L) 1.6 * L.inp.sh.d_o + 20, R.designs), 'AbsTol', 1e-9);
            r = gbd.arch.m3.ranges();
            bearing = @(L) 1.6 * L.inp.sh.d_o + 20;
            offset = @(L, D_in) gbd.arch.m3.offset([L.t.z1, L.t.z2, L.t.z3, L.t.z4], L.s1.g.a, L.s2.g.a, ...
                [L.s1.g.da1, L.s1.g.da2, L.s2.g.da1, L.s2.g.da2], [L.s1.mn, L.s2.mn], r.c_min, NaN, D_in);
            isMoved = @(L) offset(L, NaN) < L.g.e - 1e-6;       % against the offset found with d_a1
            large = gbd.run(archCase('M3', 15000, 1200, 'P_TO_kW', 2500, 'P_MC_kW', 2500));
            tc.assertTrue(large.ok, large.message_en);
            stays = large.R.designs(~arrayfun(isMoved, large.R.designs));
            tc.assertNotEmpty(stays);
            [~, light] = min(arrayfun(@(L) L.key.mass, stays));
            runs = {gbd.run(S), gbd.run(large.params, 'Choice', gbd.arch.choice(large, stays(light), 'mass'))};
            moved = [true, false];
            for k = 1:2
                tc.assertTrue(runs{k}.ok, runs{k}.message_en);
                L = runs{k}.R.best;
                D = bearing(L);
                off = entryOf(runs{k}.trace, 'layout.offset');
                sh = entryOf(runs{k}.trace, 'layout.shafts');
                tc.verifyEqual([L.g.D_in, valueOf(off.inputs, 'D_brg,in'), valueOf(sh.outputs, 'D_brg,in')], ...
                    [D, D, D], 'AbsTol', 1e-9);
                tc.verifyEqual(valueOf(off.outputs, 'c_14'), ...
                    (2 * L.g.e - max(L.s1.g.da1, D) - L.s2.g.da2) / (2 * L.s2.mn), 'RelTol', 1e-12);
                tc.verifyEqual(isMoved(L), moved(k));
                tc.verifyEqual(offset(L, D), L.g.e, 'RelTol', 1e-12);
            end
        end

        % ---- the CT7-like case
        function testSplitTorque(tc)                           % T_path = T_design/2 among the inputs of stage1
            % the torque of each path is half the design torque, a row of stage1 with the
            % source that says it is an assumption of the app (the 50/50 split with a
            % floating input pinion, US 4,312,244); the first stage of the design is the one
            % parallelSize gives at that torque, and its tangential force follows from it
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            st = entryOf(res.trace, 'stage1');
            T = valueOf(st.inputs, 'T_design');
            tc.verifyEqual(valueOf(st.inputs, 'T_path'), T / 2, 'RelTol', 1e-12);
            src = st.inputs.source{strcmp(st.inputs.name, 'T_path')};
            tc.verifyTrue(startsWith(src, 'uygulamanın varsayımı'), src);
            tc.verifySubstring(src, 'US 4,312,244');
            % the two paths share the load by assumption: not the choice of a single path
            src = st.inputs.source{strcmp(st.inputs.name, 'K_γ')};
            tc.verifyEqual(src, 'uygulamanın varsayımı: iki güç yolu, eşit paylaşım');
            tc.verifyEqual(gbd.report.sourceText(src, 'en'), 'assumption of the app: two power paths, equal sharing');
            L = res.R.best;  in = res.R.in;
            % the input pinion meets two idler gears in a turn, the propeller gear two idler pinions
            tc.verifyEqual(L.s1, gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT / 2, in.n_PT, in, ...
                'spur', NaN, [2 1]));
            tc.verifyEqual(valueOf(st.outputs, 'F_t1'), 2000 * (T / 2) / valueOf(st.outputs, 'd_1'), 'RelTol', 1e-12);
        end

        function testCT7LikeRun(tc)
            % the run within its time limit, ok, the entries of M3 after the shared ones, every
            % text and guide of the trace (verifyTraceTexts, verifyGuide), and the drawing of
            % the selected design: two identical idler shafts, each with a gear and a pinion
            res = tc.CT7;
            % The time holds the search, the weighing of the designs and the proof that none is
            % lighter; 24 Dec 2026: 79.6 s on GitHub, 84.2 s on a cold start; only a runaway trips the limit
            tc.verifyLessThan(tc.CT7Time, 1250);
            tc.verifyTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'forced', 'M3'});
            tc.verifyEqual({res.trace(5:end).id}, withSizes({'teeth.rules', 'stage1', 'stage2', 'layout.offset', ...
                'layout.shafts', 'layout.bearings', 'layout.critical', 'mass', 'select'}, res));
            verifyTraceTexts(tc, res.trace);
            verifyGuide(tc, res.trace);
            ax = drawn(res);
            tc.addTeardown(@close, ancestor(ax, 'figure'));
            tc.verifyNumElements(findobj(ax, 'Tag', 'idler_gear', 'Type', 'surface'), 2);
            tc.verifyNumElements(findobj(ax, 'Tag', 'idler_pinion', 'Type', 'surface'), 2);
            tc.verifyNumElements(findobj(ax, 'Tag', 'pinion', 'Type', 'surface'), 1);
            tc.verifyNumElements(findobj(ax, 'Tag', 'gear', 'Type', 'surface'), 1);
        end

        function testIdlerShaftIndependent(tc)                 % the shaft loads from the mesh forces as vectors
            % the forces of the meshes written out here as vectors in the plane of the axes,
            % from the rows of the trace and the places of the axes: O = (0, 0), P = (e, 0),
            % each idler where the circles of radii a_1 about O and a_2 about P meet (no
            % angle of the code). The input pinion turns one way (the other way mirrors the
            % gearbox, so both idlers Q± are taken and the more heavily loaded one kept);
            % on an idler's gear F_t1 acts along the turn of the pinion and F_r1 away from
            % O; on its pinion the output gear's reaction, F_t2 against the turn of the
            % pinion and F_r2 away from P. An idler shaft carries its gear at x_2 and its
            % pinion at x_3 between two bearings L_mid apart (the layout of the trace:
            % ΔL_1/2 beyond each face, the faces ΔL_23 apart; ΔL_1 the span1_extra of
            % rgb_inputs, ΔL_23 an assumption of the app); its reactions from the moments
            % about the other bearing, its largest moment at its gear or its pinion. The
            % input shaft carries the pinion midway between its bearings L_1 = b_1 + ΔL_1
            % apart, loaded by the reactions of both idler gears, and the propeller shaft
            % its gear midway between its bearings L_p apart (the prop_span of
            % rgb_inputs), loaded by those of both idler pinions
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            sh = entryOf(res.trace, 'layout.shafts');
            v = @(name) valueOf(sh.inputs, name);
            [Ft1, Fr1, b1, Ft2, Fr2, b2] = deal(v('F_t1'), v('F_r1'), v('b_1'), v('F_t2'), v('F_r2'), v('b_2'));
            [a1, a2, e] = deal(v('a_1'), v('a_2'), valueOf(entryOf(res.trace, 'layout.offset').outputs, 'e'));
            in0 = exampleInputs();
            tc.verifyEqual([v('ΔL_1'), v('L_p')], [in0.span1_extra, in0.prop_span]);
            src = sh.inputs.source{strcmp(sh.inputs.name, 'ΔL_23')};
            tc.verifyTrue(startsWith(src, 'uygulamanın varsayımı'), src);
            Lm = v('ΔL_1') / 2 + b1 + v('ΔL_23') + b2 + v('ΔL_1') / 2;
            x2 = v('ΔL_1') / 2 + b1 / 2;
            x3 = Lm - v('ΔL_1') / 2 - b2 / 2;
            perp = @(u) [-u(2), u(1)];                  % a quarter turn the way the pinion turns
            x = (a1^2 - a2^2 + e^2) / (2 * e);           % the idlers on the circles about O and P
            h = sqrt(a1^2 - x^2);
            [M, R, Fin, Fout] = deal(0, 0, [0 0], [0 0]);
            for Q = [x, h; x, -h].'
                u = Q.' / norm(Q);                       % from O to the idler
                w = ([e, 0] - Q.') / norm([e, 0] - Q.'); % from the idler to P
                Fg = Ft1 * perp(u) + Fr1 * u;            % on the idler's gear
                Fp = Ft2 * perp(w) - Fr2 * w;            % on the idler's pinion
                RB = (Fg * x2 + Fp * x3) / Lm;
                RA = Fg + Fp - RB;
                M = max([M, norm(RA) * x2 / 1e3, norm(RB) * (Lm - x3) / 1e3]);
                R = max([R, norm(RA), norm(RB)]);
                Fin = Fin - Fg;
                Fout = Fout - Fp;
            end
            L = res.R.best;
            tc.verifyEqual(L.idler.M, M, 'RelTol', 1e-9);
            tc.verifyEqual(L.idler.R, R, 'RelTol', 1e-9);
            tc.verifyEqual(valueOf(sh.outputs, 'M_mid'), L.idler.M);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'layout.bearings').outputs, 'R_mid'), L.idler.R);
            tc.verifyEqual(L.inp.M, norm(Fin) * (b1 + v('ΔL_1')) / 4 / 1e3, 'RelTol', 1e-9);
            tc.verifyEqual(L.inp.R, norm(Fin) / 2, 'RelTol', 1e-9);
            tc.verifyEqual(hypot(valueOf(sh.outputs, 'M_gear,1'), valueOf(sh.outputs, 'M_gear,2')), ...
                norm(Fout) * v('L_p') / 4 / 1e3, 'RelTol', 1e-9);
        end

        function testIdlerTipsClearTheShafts(tc)
            % the clearance of an idler's tips to the shafts that pass it, from the rows of
            % the trace and the places of the axes (O = (0, 0), P = (e, 0), the idler at
            % a_1 (cos α, sin α)): its gear (tip diameter d_a2, in the plane of the first
            % stage) passes the propeller shaft (d_o,prop), its pinion (d_a3, in the plane
            % of the second) the input shaft (d_o,in); the gap between each tip circle and
            % the shaft, in modules of its stage, is a row of layout.shafts, c_2,prop and
            % c_3,in, each with its check against c_min, the tip clearance of rgb_inputs,
            % which the design passes
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            sh = entryOf(res.trace, 'layout.shafts');
            off = entryOf(res.trace, 'layout.offset').outputs;
            v = @(name) valueOf(sh.inputs, name);
            o = @(name) valueOf(sh.outputs, name);
            Q = v('a_1') * [cosd(valueOf(off, 'α')), sind(valueOf(off, 'α'))];
            P = [valueOf(off, 'e'), 0];
            tc.verifyEqual(norm(Q - P), v('a_2'), 'RelTol', 1e-9);   % the triangle of the axes
            c = [(norm(Q - P) - v('d_a2') / 2 - o('d_o,prop') / 2) / v('m_n,1'), ...
                (norm(Q) - v('d_a3') / 2 - o('d_o,in') / 2) / v('m_n,2')];
            tc.verifyEqual([o('c_2,prop'), o('c_3,in')], c, 'RelTol', 1e-9);
            % the output gear's tips (d_a4) pass the input shaft's front bearing, its outer
            % diameter that of the mass model, e away: c_4,in
            tc.verifyEqual(o('D_brg,in'), 1.6 * o('d_o,in') + 20, 'RelTol', 1e-12);
            tc.verifyEqual(v('e'), valueOf(off, 'e'));
            tc.verifyEqual(o('c_4,in'), (2 * v('e') - v('d_a4') - o('D_brg,in')) / (2 * v('m_n,2')), 'RelTol', 1e-9);
            in0 = exampleInputs();
            tc.verifyEqual(v('c_min'), in0.tip_clear_min);
            for name = {'c_2,prop', 'c_3,in', 'c_4,in'}
                k = strcmp({sh.checks.quantity}, name{1});
                tc.assertEqual(nnz(k), 1, name{1});
                tc.verifyEqual({sh.checks(k).value, sh.checks(k).op, sh.checks(k).limit, sh.checks(k).pass}, ...
                    {o(name{1}), '>=', v('c_min'), true}, name{1});
            end
        end

        function testHuntingRuleAtTheWindowEnds(tc)
            % the hunting sets of the ranges (gcd(z_p, z_g) = 1, which leaves out the stage
            % ratios 2 and 5 at the ends of the range) make pairs whose overall ratios run
            % from the square of their smallest stage ratio to that of their largest, within
            % the window: a target ratio between an end of the window and an end of that
            % range (4.05, 24.95) finds no pair, and the message names the hunting rule as
            % the cause with that range and the number of pairs of all the sets of the
            % ranges, counted here, that the window would take, in both languages
            r = gbd.arch.m3.ranges();
            [u, every] = deal([]);
            for zp = r.z1
                zg = ceil(r.u(1) * zp):floor(r.u(2) * zp);
                u = [u, zg(gcd(zg, zp) == 1) / zp]; %#ok<AGROW>
                every = [every, zg / zp];           %#ok<AGROW>
            end
            ends = [min(u), max(u)] .^ 2;
            C = gbd.arch.catalog();
            win = C(strcmp({C.code}, 'M3')).window;
            for i = [4.05, 24.95]
                S = archCase('M3', i * 1384, 1384);
                in = gbd.arch.baseInputs(S);
                tc.assertTrue(i > win(1) && i < win(2), sprintf('i = %g', i));
                tc.assertTrue(in.i_target * (1 + in.i_tol) < ends(1) || in.i_target * (1 - in.i_tol) > ends(2), ...
                    sprintf('i = %g meets a pair of hunting sets', i));
                n = nnz(abs(every(:) * every(:).' / in.i_target - 1) <= in.i_tol);
                res = gbd.run(S);
                tc.verifyFalse(res.ok);
                f = @(x, lang) gbd.ui.fmt(x, lang);
                verifySays(tc, res.message_en, {'z_p', 'z_g', 1, 'none', 'hunting', 'ratio', 'range', ...
                    f(n, 'en'), f(ends(1), 'en'), f(ends(2), 'en')});
                verifySays(tc, res.message, {'z_p', 'z_g', 1, 'hunting', 'oran', 'aralık', f(n, 'tr'), ...
                    f(ends(1), 'tr'), f(ends(2), 'tr')});
            end
        end

        function testMassLabelsAndEnvelope(tc)
            % the parts of M3 in the mass figure carry the dictionary rows of M3
            % (part_M3_m_pinion_1 for m_pinion,1); the same names under another
            % architecture take the rows of the name before the tag (part_m_pinion,
            % part_m_gear); the idlers on either side of the plane of the axes,
            % 2y + max(d_a2, d_a3) above d_a4, set the envelope diameter of the housing,
            % and the reading of the mass says so in both languages
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            T = gbd.ui.str('tr');
            names = {'m_pinion,1', 'm_gear,2', 'm_pinion,3', 'm_gear,4'};
            [~, shown] = gbd.report.figures(res);
            [found, k] = ismember(names, {shown.mass_breakdown.name});
            tc.assertTrue(all(found), strjoin({shown.mass_breakdown.name}, ', '));
            tc.verifyEqual({shown.mass_breakdown(k).label}, {T.part_M3_m_pinion_1, T.part_M3_m_gear_2, ...
                T.part_M3_m_pinion_3, T.part_M3_m_gear_4});
            other = res;
            other.arch = 'M2';
            [~, shown] = gbd.report.figures(other);
            [~, k] = ismember(names, {shown.mass_breakdown.name});
            tc.verifyEqual({shown.mass_breakdown(k).label}, {T.part_m_pinion, T.part_m_gear, T.part_m_pinion, ...
                T.part_m_gear});
            m = entryOf(res.trace, 'mass');
            v = @(name) valueOf(m.inputs, name);
            tc.assertGreaterThan(2 * v('y') + max(v('d_a2'), v('d_a3')), v('d_a4'));
            verifySays(tc, strjoin(m.guide_en.meaning, ' '), {'D_z', 'd_a2', 'd_a3', 'intermediate shaft', ...
                'gear', 'pinion'});
            verifySays(tc, strjoin(m.guide_tr.meaning, ' '), {'d_a2', 'd_a3', 'D_z', 'iki', 'ara mil'});
        end

        function testTheOffsetStepShowsTheTriangle(tc)
            % the sketch of layout.offset stands above the formula, its caption names the three
            % points in words, and the points are the shaft centres to scale; no other step has one
            T = tc.CT7.trace;
            e = entryOf(T, 'layout.offset');
            for lang = {'tr', 'en'}
                html = gbd.report.entryHtml(e, 1, lang{1}, struct('src', 'f.png', 'width', 10));
                caption = gbd.ui.esc(gbd.ui.str('m3_sketch_caption', lang{1}));
                at = [strfind(html, '<svg'), strfind(html, caption), strfind(html, 'f.png')];
                tc.verifyNumElements(at, 3, lang{1});
                tc.verifyTrue(issorted(at), lang{1});
                p = regexp(html, 'class="skp" cx="([\d.]+)" cy="([\d.]+)"', 'tokens');
                p = reshape(str2double([p{:}]), 2, []).';           % O, P, Q and Q′
                tc.assertSize(p, [4 2]);
                far = @(i, j) norm(p(i, :) - p(j, :));
                sides = [valueOf(e.inputs, 'a_1'), valueOf(e.inputs, 'a_2')] / valueOf(e.outputs, 'e');
                tc.verifyEqual([far(1, 3), far(3, 2); far(1, 4), far(4, 2)] / far(1, 2), [sides; sides], 'AbsTol', 2e-3);
            end
            for k = find(~strcmp({T.id}, 'layout.offset'))
                tc.verifyEmpty(gbd.report.stepSketch(T(k), 'en'), T(k).id);
            end
        end

        function testPruningKeepsTheSelection(tc)
            % i = 4.4 (6090/1384): the selection of the search that prunes is that of the
            % search without pruning, the pairs are the same, and the flag really prunes
            S = archCase('M3', 6090, 1384);
            a = gbd.arch.m3.run(S, gbd.trace.Recorder(), 'Prune', false);
            b = gbd.arch.m3.run(S, gbd.trace.Recorder());
            tc.assertNotEmpty(a, 'the search without pruning gives no design');
            tc.assertNotEmpty(b);
            tc.verifyEqual(b.best.key, a.best.key);
            tc.verifyEqual([b.best.t.z1, b.best.t.z2, b.best.t.z3, b.best.t.z4], ...
                [a.best.t.z1, a.best.t.z2, a.best.t.z3, a.best.t.z4]);
            tc.verifyEqual(b.n_sets, a.n_sets);
            tc.verifyEqual(a.n_pruned, 0);
            tc.verifyGreaterThan(b.n_pruned, 0);
            tc.verifyLessThanOrEqual(b.n_designs + b.n_pruned, a.n_sets);
            tc.verifyLessThanOrEqual(b.n_designs, a.n_designs);
        end

        function testDescription(tc)
            % the name and short name from the dictionary, the teeth of both stages in
            % symbols, the modules of both stages in the number format of the language,
            % the offset e, the ratio and the line
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;
            for lang = {'tr', 'en'}
                d = gbd.arch.m3.describe(L, lang{1});
                T = gbd.ui.str(lang{1});
                tc.verifyEqual({d.name, d.short}, {T.arch_M3_name, T.arch_M3_short});
                teeth = sprintf('z_1/z_2 = %d/%d · z_3/z_4 = %d/%d', L.t.z1, L.t.z2, L.t.z3, L.t.z4);
                modules = sprintf('m_1 = %s mm · m_2 = %s mm', gbd.ui.fmt(L.s1.mn, lang{1}, 'Decimals', 2), ...
                    gbd.ui.fmt(L.s2.mn, lang{1}, 'Decimals', 2));
                line = sprintf([T.arch_line_pair_stage ' · ' T.arch_line_pair_stage], ...
                    '1', sprintf('%d/%d', L.t.z1, L.t.z2), gbd.ui.fmt(L.s1.mn, lang{1}, 'Decimals', 2), ...
                    '2', sprintf('%d/%d', L.t.z3, L.t.z4), gbd.ui.fmt(L.s2.mn, lang{1}, 'Decimals', 2));
                tc.verifyEqual({d.teeth, d.modules, d.line}, {teeth, modules, line});
                tc.verifyEqual([d.offset, d.ratio], [L.g.e, L.t.i]);
            end
            tc.verifyEqual(L.t.i, L.t.z2 / L.t.z1 * L.t.z4 / L.t.z3, 'RelTol', 1e-12);
        end
    end
end

function S = ct7Like(varargin)
% The CT7-like case: n_out 22,000 rpm, n_prop 1384 rpm, 1305 kW, the study's propeller.
S = archCase('M3', 22000, 1384, 'P_TO_kW', 1305, 'P_MC_kW', 1305, 'T_lim_Nm', 692, 'K_transient', 1.1763, varargin{:});
end

function sets = drawSets(tc)
% Five random tooth sets and modules with an offset (rng(7), the generator restored
% after): pinions of 17 to 40 teeth, stage ratios 2 to 5, modules of the app's list,
% c_min of the ranges, no offset_min. Each with z, m, a1, a2, da, c, and e and g of
% gbd.arch.m3.offset.
old = rng(7);
restore = onCleanup(@() rng(old));
mods = gbd.arch.baseInputs(archCase('M3', 22000, 1384)).modules;
c = gbd.arch.m3.ranges().c_min;
sets = struct('z', {}, 'm', {}, 'a1', {}, 'a2', {}, 'da', {}, 'c', {}, 'e', {}, 'g', {});
tries = 0;
while numel(sets) < 5
    tries = tries + 1;
    tc.assertLessThan(tries, 500, 'too few random sets have an offset');
    m = mods(randi(numel(mods), 1, 2));
    z1 = randi([17 40]);  z3 = randi([17 40]);
    z = [z1, randi([2 * z1, 5 * z1]), z3, randi([2 * z3, 5 * z3])];
    a1 = m(1) * (z(1) + z(2)) / 2;  a2 = m(2) * (z(3) + z(4)) / 2;
    da = [z(1:2) * m(1), z(3:4) * m(2)] + 2 * [m(1) m(1) m(2) m(2)];
    [e, g] = gbd.arch.m3.offset(z, a1, a2, da, m, c, NaN);
    if ~isnan(e)
        sets(end + 1) = struct('z', z, 'm', m, 'a1', a1, 'a2', a2, 'da', da, 'c', c, 'e', e, 'g', g); %#ok<AGROW>
    end
end
end

function [ok, y] = clears(s, e)
% Whether the offset e meets the rules of set s but the phasing: the triangle of a1, a2
% and e, the two idlers in both planes, the input and propeller shafts, and the idlers
% between the two axes (α and β at most 90°: the cosines of the triangle at O and at P
% not negative); y = a1 sin α.
y = NaN;
ok = e > abs(s.a1 - s.a2) && e < s.a1 + s.a2;
if ok
    y = s.a1 * sin(acos((s.a1^2 + e^2 - s.a2^2) / (2 * s.a1 * e)));
    ok = 2 * y >= s.da(2) + s.c * s.m(1) && 2 * y >= s.da(3) + s.c * s.m(2) ...
        && e >= (s.da(1) + s.da(4)) / 2 + s.c * s.m(2) ...
        && s.a1^2 + e^2 - s.a2^2 >= 0 && s.a2^2 + e^2 - s.a1^2 >= 0;
end
end

function r = phaseResidual(z, a1, a2, e)
% The phase residual of the four meshes at the offset e [rad of a mesh's phase, 2π one
% pitch], from the phase equations of the meshes (mismatch): the least-squares value of
% c leaves each output mesh half the mismatch of the two, the smallest over the n of the
% lower idler.
r = Inf;
for n = 0:z(2) - 1
    r = min(r, abs(mismatch(z, a1, a2, e, n)) / 2);
end
end

function w = mismatch(z, a1, a2, E, n)
% The phase mismatch of the two output meshes at the offsets E, wrapped to (-π, π], for
% the lower idler n pitches of its gear from the rotation its first mesh gives. The input
% pinion at O = (0, 0), the output gear at P = (e, 0), the idlers at Q± = a1 (cos α,
% ±sin α), α and β the angles of the triangle at O and P. An external mesh of gears A and
% B with rotations φ_A and φ_B (a tooth of A at φ_A + 2πj/z_A) holds a tooth of one in a
% space of the other on their line of centres when z_A (θ_AB − φ_A) + z_B (θ_BA − φ_B)
% ≡ π (mod 2π), θ_AB the direction from A to B. The pinion at φ_1 = 0 (the meshes roll
% together); its two meshes fix the rotation of the upper idler and that of the lower
% one up to n pitches of its gear; each idler pinion has the rotation of its idler plus
% δ, the same for both (identical idlers); δ and the output gear's rotation φ_4 enter
% the two output meshes only as c = z3 δ + z4 φ_4, so both hold when the c each asks for
% is the same: w is the difference of the two.
[z1, z2, z3, z4] = deal(z(1), z(2), z(3), z(4));
al = acos((a1^2 + E.^2 - a2^2) ./ (2 * a1 * E));
be = acos((a2^2 + E.^2 - a1^2) ./ (2 * a2 * E));
up = (z1 * al + z2 * (al + pi) - pi) / z2;                  % mesh O-Q+: θ = α, π + α
low = (-z1 * al + z2 * (pi - al) - pi + 2 * pi * n) / z2;    % mesh O-Q-: θ = -α, π - α
cUp = z3 * (-be - up) + z4 * (pi - be) - pi;                % mesh Q+-P: θ = -β, π - β
cLow = z3 * (be - low) + z4 * (pi + be) - pi;               % mesh Q--P: θ = β, π + β
w = mod(cUp - cLow + pi, 2 * pi) - pi;
end
