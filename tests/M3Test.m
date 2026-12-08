classdef M3Test < matlab.unittest.TestCase
%M3TEST M3, the offset compound gearbox with two power paths: its catalog entry, its offset, its run and its views.
%   The class setup runs the CT7-like case once, ct7Like() (i = 22000/1384 = 15.9, the
%   study's propeller, an input torque of about 0.57 kN·m), and times it.
%   The tests cover the window of M3, computed again from its search ranges and the
%   published limits, and the rest of its catalog entry; the offset e of the two idler
%   shafts for random tooth sets and modules: the phasing of the four meshes counted
%   independently of the code under test (the phase equations of the meshes), the
%   clearances, and no smaller offset that meets them; a set whose idlers cannot clear;
%   the smallest offset that offset_min_mm gives; the torque of each path; the run (its
%   time, its trace and its guides, the drawing of its two idler shafts); the loads of an
%   idler shaft and of the input shaft from equilibrium written out here; the search that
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
            % squares, the lower idler's n = 0 ... z2 - 1 scanned) is at most 1e-9; 0.37 mm
            % further it is above 1e-3: the phasing holds only at chosen offsets
            for s = drawSets(tc)
                what = sprintf('z = %s, m = %s, e = %.6f', mat2str(s.z), mat2str(s.m), s.e);
                tc.verifyLessThanOrEqual(phaseResidual(s.z, s.a1, s.a2, s.e), 1e-9, what);
                tc.assertLessThan(s.e + 0.37, s.a1 + s.a2, what);
                tc.verifyGreaterThan(phaseResidual(s.z, s.a1, s.a2, s.e + 0.37), 1e-3, what);
                tc.verifyEqual([s.g.e, s.g.k], [s.e, round(s.g.H)], what);
            end
        end

        function testOffsetIsTheSmallestThatMeetsTheRules(tc)
            % the same five sets: at e the idlers clear each other in both planes
            % (2y >= d_a2 + c_min m1 and 2y >= d_a3 + c_min m2, y = a1 sin α) and the
            % input and propeller shafts pass (e >= (d_a1 + d_a4)/2 + c_min m2), α and y
            % from the triangle of a1, a2 and e; on a grid of 20,000 offsets of the
            % triangle below e, the phase mismatch of the output gear (wrapped, for every
            % n of the lower idler) changes sign at no offset where the clearances hold:
            % no smaller offset meets the rules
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
            L = res.R.best;  in = res.R.in;
            tc.verifyEqual(L.s1, gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT / 2, in.n_PT, in, 'spur'));
            tc.verifyEqual(valueOf(st.outputs, 'F_t1'), 2000 * (T / 2) / valueOf(st.outputs, 'd_1'), 'RelTol', 1e-12);
        end

        function testCT7LikeRun(tc)
            % the run within twice its budget (30 s), ok, the entries of M3 after the shared
            % ones, every text and guide of the trace (verifyTraceTexts, verifyGuide), and
            % the drawing of the selected design: two identical idler shafts, each with a
            % gear and a pinion
            res = tc.CT7;
            tc.verifyLessThan(tc.CT7Time, 60);
            tc.verifyTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'forced', 'M3'});
            tc.verifyEqual({res.trace(5:end).id}, {'teeth.rules', 'stage1', 'stage2', 'layout.offset', ...
                'layout.shafts', 'layout.bearings', 'layout.critical', 'mass', 'select'});
            verifyTraceTexts(tc, res.trace);
            verifyGuide(tc, res.trace);
            ax = drawn(res);
            tc.addTeardown(@close, ancestor(ax, 'figure'));
            tc.verifyNumElements(findobj(ax, 'Tag', 'idler_gear', 'Type', 'surface'), 2);
            tc.verifyNumElements(findobj(ax, 'Tag', 'idler_pinion', 'Type', 'surface'), 2);
            tc.verifyNumElements(findobj(ax, 'Tag', 'pinion', 'Type', 'surface'), 1);
            tc.verifyNumElements(findobj(ax, 'Tag', 'gear', 'Type', 'surface'), 1);
        end

        function testIdlerShaftIndependent(tc)                 % idler reactions by equilibrium written out here
            % from the rows of the trace: an idler shaft on two bearings L_mid = b_1 + b_2 + 70
            % apart, its gear at x_2 = 25 + b_1/2 with the input pinion's tangential and
            % separating forces in the planes of its own line of centres, its pinion at
            % x_3 = L_mid - 25 - b_2/2 with those of the output mesh turned into these planes
            % by the angle γ = 180° - α - β at the idler; each reaction from the moments
            % about the other bearing, the largest moment at a gear. The input shaft
            % carries the resultant of its two meshes, 2 cos α times its forces, at the
            % middle of its span b_1 + 50
            res = tc.CT7;
            tc.assertTrue(res.ok, res.message_en);
            s1 = entryOf(res.trace, 'stage1').outputs;
            s2 = entryOf(res.trace, 'stage2').outputs;
            off = entryOf(res.trace, 'layout.offset').outputs;
            [Ft1, Fr1, b1] = deal(valueOf(s1, 'F_t1'), valueOf(s1, 'F_r1'), valueOf(s1, 'b_1'));
            [Ft2, Fr2, b2] = deal(valueOf(s2, 'F_t2'), valueOf(s2, 'F_r2'), valueOf(s2, 'b_2'));
            [al, be] = deal(valueOf(off, 'α'), valueOf(off, 'β'));
            ga = 180 - al - be;
            Lm = b1 + b2 + 70;  x2 = 25 + b1 / 2;  x3 = Lm - 25 - b2 / 2;
            F = [Ft1, Fr2 * sind(ga) - Ft2 * cosd(ga)       % plane 1: the tangent of the input mesh
                 Fr1, Fr2 * cosd(ga) + Ft2 * sind(ga)];     % plane 2: its line of centres
            RL = (F(:, 1) * x2 + F(:, 2) * x3) / Lm;
            R0 = sum(F, 2) - RL;
            M = max(norm(R0 * x2), norm(RL * (Lm - x3))) / 1e3;
            L = res.R.best;
            tc.verifyEqual(L.idler.M, M, 'RelTol', 1e-9);
            tc.verifyEqual(L.idler.R, max(norm(R0), norm(RL)), 'RelTol', 1e-9);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'layout.shafts').outputs, 'M_mid'), L.idler.M);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'layout.bearings').outputs, 'R_mid'), L.idler.R);
            L1 = b1 + 50;
            tc.verifyEqual(L.inp.M, 2 * abs(cosd(al)) * hypot(Ft1, Fr1) * L1 / 4 / 1e3, 'RelTol', 1e-9);
            tc.verifyEqual(L.inp.R, abs(cosd(al)) * hypot(Ft1, Fr1), 'RelTol', 1e-9);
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
                teeth = sprintf('z₁/z₂ = %d/%d · z₃/z₄ = %d/%d', L.t.z1, L.t.z2, L.t.z3, L.t.z4);
                modules = sprintf('m₁ = %s mm · m₂ = %s mm', gbd.ui.fmt(L.s1.mn, lang{1}, 'Decimals', 2), ...
                    gbd.ui.fmt(L.s2.mn, lang{1}, 'Decimals', 2));
                tc.verifyEqual({d.teeth, d.modules, d.line}, {teeth, modules, [teeth ' · ' modules]});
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
restore = onCleanup(@() rng(old)); %#ok<NASGU>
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
% Whether the offset e meets the clearances of set s: the triangle of a1, a2 and e, the
% two idlers in both planes and the input and propeller shafts; y = a1 sin α.
y = NaN;
ok = e > abs(s.a1 - s.a2) && e < s.a1 + s.a2;
if ok
    y = s.a1 * sin(acos((s.a1^2 + e^2 - s.a2^2) / (2 * s.a1 * e)));
    ok = 2 * y >= s.da(2) + s.c * s.m(1) && 2 * y >= s.da(3) + s.c * s.m(2) ...
        && e >= (s.da(1) + s.da(4)) / 2 + s.c * s.m(2);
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
