classdef M0Test < matlab.unittest.TestCase
%M0TEST M0, the single offset helical stage: its catalog entry, its tooth sets, its run and its views.
%   The class setup runs the offset case once, archCase('M0', 4560, 1500) (i = 3.04, an
%   input torque of about 1.9 kN·m), and times it. An integer ratio such as 3 has no tooth
%   set: within i_target (1 ± i_tol) and z1 up to 40 its only gear count is z2 = 3 z1,
%   which shares the divisor z1, and hunting teeth are a rule of M0 (a test pins it); at
%   the same propeller speed the case turns the input at 4560 rpm, where many sets pass.
%   The tests cover the window of M0, computed again from its search ranges and the
%   published limits, and the rest of its catalog entry; the counts and the sets of its
%   tooth-count rules against a recount independent of the code under test; that run (its
%   time, its trace and its guides, the drawing of its two gears), the result and the
%   design key, the blocks each design is built from, its masses and housing against an
%   independent computation, the propeller shaft that carries the gear (its bearing
%   reactions and largest moments from equilibrium written out here, its QJ loaded by the
%   thrust and the gear's axial force), its description, summary and drawing; the runs
%   that stop: no tooth set at an integer ratio and at the lower end of its window, no
%   valid design, the mass limit and the smallest axis offset; and the ratio between the
%   windows of M0 and M1 that no architecture turning the propeller opposite to the
%   engine reaches.

    properties
        Res     % gbd.run(archCase('M0', 4560, 1500)): the offset case, a forced M0 run
        Time    % its run time [s]
    end

    methods (TestClassSetup)
        function runTheOffsetCase(tc)
            S = archCase('M0', 4560, 1500);                     % i = 3.04; input torque about 1.9 kN·m
            t0 = tic;
            tc.Res = gbd.run(S);
            tc.Time = toc(t0);
        end
    end

    methods (Test)
        % ---- the catalog entry
        function testWindow(tc)                                % computed again from its own ranges
            % the stage ratio u = z2/z1 the search ranges give, from the smallest to the
            % largest over every pinion count, within the published limits of the stage
            % type, rounded outward to 0.001: the window of the catalog
            C = gbd.arch.catalog(); m0 = C(strcmp({C.code}, 'M0'));
            r = gbd.arch.m0.ranges();
            u = arrayfun(@(z) [ceil(r.u(1) * z), floor(r.u(2) * z)] / z, r.z1, 'UniformOutput', false);
            u = vertcat(u{:});
            srch = [min(u(:, 1)), max(u(:, 2))];
            pub = m0.stages(1).published;
            w = [floor(1000 * max(srch(1), pub(1))), ceil(1000 * min(srch(2), pub(2)))] / 1000;
            tc.verifyEqual(m0.window, w, 'AbsTol', 1e-12);
            tc.verifyEqual(m0.window, [2 4]);
        end

        function testCatalogEntry(tc)
            % an offset axis, the propeller turning opposite to the engine output shaft (one
            % external mesh), one power path and one stage of the catalog's parallel
            % helical type (its published limits and their sources) with the stage ratios of
            % the search ranges; the input it reads and its three handles; the ranges: the
            % pinion from 17 to 40 teeth, the stage ratio from 2 to 4; M0 first in code order
            [C, types] = gbd.arch.catalog();
            m0 = C(strcmp({C.code}, 'M0'));
            tc.assertNumElements(m0, 1);
            tc.verifyEqual({m0.axis, m0.rotation, m0.paths}, {'offset', 'opposite', 1});
            tc.verifyNumElements(m0.stages, 1);
            tc.verifyEqual(rmfield(m0.stages, 'search'), ...
                types(strcmp({types.kind}, 'parallel') & strcmp({types.tooth}, 'helical')));
            r = gbd.arch.m0.ranges();
            tc.verifyEqual({r.z1, r.u}, {17:40, [2 4]});
            tc.verifyEqual(m0.stages.search, [2 4]);
            tc.verifyEqual(m0.reads, {'offset_min_mm'});
            tc.verifyEqual(cellfun(@func2str, {m0.run, m0.describe, m0.draw}, 'UniformOutput', false), ...
                {'gbd.arch.m0.run', 'gbd.arch.m0.describe', 'gbd.viz.drawM0'});
            tc.verifyEqual({C.code}, {'M0', 'M1', 'M2', 'M4'});
        end

        % ---- the offset case
        function testCountsEqualAnIndependentRecount(tc)
            % the (z1, z2) sets recounted here with nested loops over the ranges of M0 (z1
            % 17 to 40, z2 from 2 z1 to 4 z1), each rule applied in turn: hunting teeth
            % (no common divisor, found by trial division), then the ratio window
            % i_target (1 ± i_tol); the counts after each rule equal those of teeth.rules,
            % and the sets left, set for set and in order, those of the run (every set of
            % this case gives a valid design, so the designs list them)
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            in = res.R.in;
            n = [0 0 0];
            list = zeros(0, 2);
            for z1 = 17:40
                for z2 = 2 * z1 : 4 * z1
                    n(1) = n(1) + 1;
                    common = false;
                    for k = 2:z1
                        common = common || (mod(z1, k) == 0 && mod(z2, k) == 0);
                    end
                    if common
                        continue
                    end
                    n(2) = n(2) + 1;
                    u = z2 / z1;
                    if u < in.i_target * (1 - in.i_tol) || u > in.i_target * (1 + in.i_tol)
                        continue
                    end
                    n(3) = n(3) + 1;
                    list(end + 1, :) = [z1, z2]; %#ok<AGROW>
                end
            end
            out = entryOf(res.trace, 'teeth.rules').outputs;
            tc.verifyEqual(cellfun(@(id) valueOf(out, id), {'n_space', 'n_hunt', 'n_ratio'}), n);
            tc.verifyEqual(res.R.n_sets, n(3));
            tc.assertEqual(res.R.n_designs, res.R.n_sets);
            t = [res.R.designs.t];
            tc.verifyEqual([[t.z1]', [t.z2]'], list);
            tc.verifyGreaterThan(n(3), 0);
        end

        function testOffsetRun(tc)
            % the run within twice the budget of M0 (5 s), ok, the entries of M0 after the
            % shared ones, every text and guide of the trace (verifyTraceTexts,
            % verifyGuide), and the drawing of the selected design: one pinion and one gear
            res = tc.Res;
            tc.verifyLessThan(tc.Time, 10);
            tc.verifyTrue(res.ok, res.message_en);
            tc.verifyEqual({res.mode, res.arch}, {'forced', 'M0'});
            tc.verifyEqual({res.trace(5:end).id}, {'teeth.rules', 'stage1', 'layout.shafts', 'layout.bearings', ...
                'layout.critical', 'mass', 'select'});
            verifyTraceTexts(tc, res.trace);
            verifyGuide(tc, res.trace);
            ax = drawn(res);
            tc.addTeardown(@close, ancestor(ax, 'figure'));
            tc.verifyNumElements(findobj(ax, 'Tag', 'pinion', 'Type', 'surface'), 1);
            tc.verifyNumElements(findobj(ax, 'Tag', 'gear', 'Type', 'surface'), 1);
        end

        function testResultHoldsTheGroupAndTheDesignKey(tc)
            % the fields of an architecture result: one group ('—', M0 has no planets),
            % nothing pruned, the valid designs; the selected design with the fields of an
            % M0 design and its key: the ratio z2/z1, hunting teeth (a rule of the sets), the
            % pitch line speed of the stage against the limit of a helical stage and the
            % centre distance as the axis offset; the selection within the band of the
            % lightest
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            R = res.R;
            tc.verifyEqual(R.arch, 'M0');
            tc.verifyEqual(R.in, gbd.arch.baseInputs(res.params));
            tc.verifyEqual({R.groups.key, R.groups.label}, {1, '—'});
            tc.verifyEqual([R.n_pruned, R.n_designs], [0, numel(R.designs)]);
            tc.verifyEqual(R.best_N, {R.best});
            L = R.best;
            tc.verifyEqual(sort(fieldnames(L))', sort({'t', 's', 'inp', 'prop', 'mass', 'env', 'key'}));
            tc.verifyEqual(fieldnames(L.t)', {'z1', 'z2', 'u', 'hunt'});
            k = L.key;
            tc.verifyEqual(fieldnames(k)', {'mass', 'ratio', 'ratio_err', 'hunt', 'v', 'v_max', 'offset'});
            tc.verifyEqual(k.mass, L.mass.total);
            tc.verifyEqual(k.ratio, L.t.z2 / L.t.z1, 'RelTol', 1e-15);
            tc.verifyEqual(k.ratio_err, abs(k.ratio / R.in.i_target - 1), 'RelTol', 1e-12);
            tc.verifyTrue(k.hunt);
            tc.verifyEqual(gcd(L.t.z1, L.t.z2), 1);
            tc.verifyEqual([k.v, k.v_max], [L.s.r.v, 200]);
            tc.verifyEqual(k.offset, L.s.g.a);
            m = arrayfun(@(d) d.mass.total, R.designs);
            tc.verifyLessThanOrEqual(L.mass.total, min(m) + R.in.select_band);
        end

        function testDesignIsBuiltFromTheBlocks(tc)
            % the pinion driven by the engine output shaft: the stage sized at the design
            % torque and the output speed with the helical tooth, the input shaft a gear
            % shaft of span b + 50 mm with the pinion its disc, the propeller shaft the one
            % that carries the gear (its forces in two planes, the couple of the axial force
            % at the gear's pitch radius, the gear its disc); the stage entry names one power
            % path as the source of K_γ
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;  s = L.s;  r = s.r;
            tc.verifyTrue(isequaln(s, gbd.arch.stage.parallelSize(L.t.z1, L.t.z2, in.T_PT, in.n_PT, in, 'helical')));
            tc.verifyEqual(s.g.beta, deg2rad(15), 'AbsTol', 1e-15);
            L1 = s.b + 50;
            tc.verifyEqual(in.span1_extra, 50);
            loads = struct('x', L1 / 2, 'F1', r.Ft, 'F2', r.Fr, 'C1', 0, 'C2', r.Fa * s.g.d1 / 2e3);
            disc = struct('x', L1 / 2, 'm', rgb_mass('pinion', in, s.g.d1, s.b));
            tc.verifyEqual(L.inp, gbd.arch.layout.gearShaft(loads, r.Fa, in.T_PT, in.n_PT, L1, disc, in));
            gear = struct('F1', r.Ft, 'F2', r.Fr, 'C1', 0, 'C2', r.Fa * s.g.d2 / 2e3);
            tc.verifyEqual(L.prop, gbd.arch.layout.gearPropShaft(gear, r.Fa, rgb_mass('gear2', in, s.g.d2, s.b), in));
            tc.verifyEqual([in.T_PT, in.n_PT], [res.params.T_design_Nm, 4560]);
            st = entryOf(res.trace, 'stage1').inputs;
            tc.verifyEqual(st.source{strcmp(st.name, 'K_γ')}, 'varsayım: rgb_inputs.f.Kgam (tek güç yolu)');
            tc.verifySubstring(textOf(gbd.report.entryHtml(entryOf(res.trace, 'stage1'), 6, 'en', [], 'lang')), ...
                'assumption: rgb_inputs.f.Kgam (one power path)');
        end

        function testMassAndHousingEqualAnIndependentComputation(tc)
            % every part mass and the housing envelope of the selected design, from its
            % main dimensions with the formulas of the rough mass model written out here:
            % the pinion and the gear, the pinion shaft (b + 50 + 60 mm long) with two
            % rollers and a QJ, the propeller shaft with its flange (its share kept apart as
            % prop_shaft) with its two rollers and its QJ, a housing of stadium section
            % around the two axes
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;  s = L.s;  q = L.inp.sh;  p = L.prop.sh;
            rho = in.rho_steel;
            disc = @(d, b) rho * pi / 4 * d^2 * b;
            tube = @(d_o, d_i, len) rho * pi / 4 * (d_o^2 - d_i^2) * len;
            bearing = @(d, k) 0.55 * rho * pi / 4 * ((1.6 * d + 20)^2 - d^2) * 0.22 * (1.6 * d + 20) * k;
            m.pinion = 0.75 * disc(s.g.d1, s.b);
            m.gear = 0.45 * disc(s.g.d2, s.b);
            m.prop_shaft = tube(p.d_o, p.d_i, in.prop_span + 0.5 * in.prop_overhang + 50) + 0.7 * disc(2 * p.d_o, 20);
            m.shafts = tube(q.d_o, q.d_i, s.b + 50 + 60) + m.prop_shaft;
            m.bearings = 3 * bearing(q.d_o, 1) + 2 * bearing(p.d_o, 1) + bearing(p.d_o, 1.2);
            a = s.g.a;
            D_z = s.g.d2 + 2 * s.mn + 30;
            L_g = (s.b + 60) + 200;
            m.housing = in.rho_al * ((2 * a + pi * D_z) * L_g + 2 * (pi / 4 * D_z^2 + a * D_z)) ...
                * in.housing_wall * in.housing_factor;
            m.accessory = in.m_accessory;
            subtotal = m.pinion + m.gear + m.shafts + m.bearings + m.housing + m.accessory;
            m.misc = in.misc_share * subtotal;
            m.total = subtotal + m.misc;
            for f = reshape(fieldnames(m), 1, [])
                tc.verifyEqual(L.mass.(f{1}), m.(f{1}), 'RelTol', 1e-12, f{1});
            end
            tc.verifyEqual(sort(fieldnames(L.mass)), sort(fieldnames(m)));
            tc.verifyEqual([L.env.a, L.env.D_z, L.env.L_g], [a, D_z, L_g], 'RelTol', 1e-12);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'mass').outputs, 'm_total'), m.total, 'RelTol', 1e-12);
        end

        % ---- the propeller shaft that carries the gear
        function testPropShaftReactionsIndependent(tc)
            % the bearing reactions and the largest bending moment of the propeller shaft of
            % the selected design, from its gear's forces and the propeller loads with the
            % equilibrium of each load written out here: the inner bearing at x = 0, the
            % outer at x = L_p, the gear at L_p/2 (its tangential force in the first plane,
            % its separating force and the couple of its axial force at its pitch radius in
            % the second), the propeller weight and its moment at x = L_p + a_p; each
            % reaction from the moments about the other bearing. In the second plane the
            % gear's and the propeller's shares add (the propeller loads in the plane of the
            % separating force, in its direction, the couple on its more loaded side), at
            % limit load (K_tr times the gear's forces, n_z times the weight, M_gyro) and at
            % the rated torque and 1 g (M_1P); the load steps of the rollers take tau_j
            % times the gear's forces at 1 g
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;  r = L.s.r;  d2 = L.s.g.d2;
            Lp = in.prop_span;  a = in.prop_overhang;
            C = r.Fa * d2 / 2;                                  % the couple of the axial force [N·mm]
            % the gear alone, each reaction from the moments about the other bearing; the
            % couple has the sense of either hand of the helix, the larger reaction taken
            out1 = r.Ft * (Lp / 2) / Lp;          in1 = r.Ft * (Lp - Lp / 2) / Lp;
            out2 = max(abs([r.Fr * (Lp / 2) + C, r.Fr * (Lp / 2) - C])) / Lp;
            in2 = max(abs([r.Fr * (Lp - Lp / 2) - C, r.Fr * (Lp - Lp / 2) + C])) / Lp;
            % its moments at its section [N·mm], on both sides of the couple's step, either hand
            Mg1 = in1 * Lp / 2;
            left = [r.Fr * (Lp / 2) - C, r.Fr * (Lp / 2) + C] / Lp * (Lp / 2);   % R_in L_p/2, each hand
            Mg2 = max(abs([left, left + [C, -C]]));
            for case_ = {'lim', '1'}
                if strcmp(case_{1}, 'lim')
                    [k, Fw, M] = deal(in.K_over, in.nz_gyro * in.m_prop * in.g, in.M_gyro);
                else
                    [k, Fw, M] = deal(1, in.m_prop * in.g, in.M_1P);
                end
                % the propeller alone: R_out L_p = F_w (L_p + a_p) + 1000 M, R_in = R_out − F_w
                pOut = (Fw * (Lp + a) + 1e3 * M) / Lp;
                pIn = pOut - Fw;
                R_out = hypot(k * out1, k * out2 + abs(pOut));
                R_in = hypot(k * in1, k * in2 + abs(pIn));
                tc.verifyEqual([L.prop.(['R_out_' case_{1}]), L.prop.(['R_in_' case_{1}])], [R_out, R_in], ...
                    'RelTol', 1e-12, case_{1});
                % the largest moment: at the gear (the propeller's half there) or at the
                % outer bearing (the propeller's whole, the gear's none)
                Mp = abs(pIn) * Lp;
                M_max = max(hypot(k * Mg1, k * Mg2 + Mp / 2), Mp) / 1e3;
                if strcmp(case_{1}, 'lim')
                    tc.verifyEqual(L.prop.M_lim, M_max, 'RelTol', 1e-12);
                else
                    tc.verifyEqual(L.prop.M_alt, M_max, 'RelTol', 1e-12);
                end
            end
            Fw = in.m_prop * in.g;
            pOut = (Fw * (Lp + a) + 1e3 * in.M_1P) / Lp;
            tau = in.mission(:, 2);
            tc.verifyEqual(L.prop.roller_out.P, hypot(tau * out1, tau * out2 + pOut), 'RelTol', 1e-12);
            tc.verifyEqual(L.prop.roller_in.P, hypot(tau * in1, tau * in2 + abs(pOut - Fw)), 'RelTol', 1e-12);
            % the trace shows the same numbers
            e = entryOf(res.trace, 'layout.bearings');
            tc.verifyEqual(valueOf(e.outputs, 'R_prop,outer,lim'), L.prop.R_out_lim);
            tc.verifyEqual(valueOf(entryOf(res.trace, 'layout.shafts').outputs, 'M_alt,prop'), L.prop.M_alt);
        end

        function testQJCarriesThrustAndGearAxialForce(tc)
            % the equivalent load of each step of the propeller QJ, read from the output of
            % bearing_req, is 1.07 times the thrust of the spectrum and the gear's axial
            % force at the torque share of the step (the two spectra have the same time
            % shares), its static rating that of the limit thrust with the gear's axial
            % force at limit load
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  in = res.R.in;  Fa = L.s.r.Fa;
            th = in.thrust_spectrum;  mis = in.mission;
            tc.verifyEqual(th(:, 1), mis(:, 1));
            tc.verifyGreaterThan(Fa, 0);
            tc.verifyEqual(L.prop.QJ.P, 1.07 * (th(:, 2) + mis(:, 2) * Fa), 'RelTol', 1e-12);
            tc.verifyEqual(L.prop.QJ.C0_req, in.s0_min * (in.thrust + in.K_over * Fa), 'RelTol', 1e-12);
            e = entryOf(res.trace, 'layout.bearings');
            tc.verifyEqual(valueOf(e.outputs, 'P_j,prop,QJ'), L.prop.QJ.P.');
            tc.verifyTrue(any(contains(e.guide_en.design, 'P_1,prop,QJ = 1.07·(F_thrust,1 + τ_1·F_a,gear) = ')), ...
                strjoin(e.guide_en.design, newline));
        end

        function testGuideOfTheGearDrivenPropellerShaft(tc)
            % the shared steps read the propeller shaft as one that carries the gear: its
            % moments at the gear or at the outer bearing, its reactions with the gear's
            % share, its critical speed with the gear disc, and the mass reading names the
            % gear's loads instead of saying that the stages do not size it
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            g = @(id, lang, p) strjoin(entryOf(res.trace, id).(['guide_' lang]).(p), newline);
            tc.verifySubstring(g('layout.shafts', 'en', 'design'), ...
                'M_alt,prop = max(√(M_gear,1² + (M_gear,2 + (m_p·g·a_p/1000 + M_1P)/2)²), m_p·g·a_p/1000 + M_1P) = ');
            tc.verifySubstring(g('layout.shafts', 'en', 'design'), 'σ_m,prop = √(((F_thrust + F_a,gear)/A_prop)² + ');
            tc.verifySubstring(g('layout.bearings', 'en', 'design'), ...
                'R_prop,outer,lim = √((K_tr·R_gear,1)² + (K_tr·R_gear,2 + F_w,lim·(1 + a_p/L_p) + 1000·M_gyro/L_p)²) = ');
            tc.verifySubstring(g('layout.critical', 'en', 'design'), 'ω_crit,prop = 1/√(1/ω_p,prop² + 1/ω_d,prop²) = ');
            for lang = {'en', 'tr'}
                tc.verifyFalse(contains(g('layout.critical', lang{1}, 'method'), {'nokta kütle taşıyan bir kiriştir', ...
                    'carrying a point mass at its end'}), lang{1});
                mass = g('mass', lang{1}, 'meaning');
                tc.verifyFalse(contains(mass, {'do not size it', 'boyutlandırmaz'}), lang{1});
                tc.verifySubstring(mass, gbd.ui.byLang(lang{1}, 'Çark kademenin kuvvetlerini bu mile getirir', ...
                    'The gear brings the forces of the stage onto this shaft'));
            end
            tc.verifySubstring(g('stage1', 'en', 'method'), 'with one power path there is no load to share');
            tc.verifySubstring(g('stage1', 'en', 'assumptions'), sprintf(['This design has z_1 = %d, z_2 = %d: ' ...
                'both have at least 16 teeth, free of undercut.'], res.R.best.t.z1, res.R.best.t.z2));
            tc.verifySubstring(g('teeth.rules', 'en', 'assumptions'), ['A helical gear (β = 15°) is judged by the ' ...
                'spur gear of its transverse section']);
            tc.verifySubstring(g('select', 'en', 'assumptions'), 'Hunting teeth in the pinion-gear mesh are a rule');
        end

        % ---- the views
        function testDescriptionAndSummary(tc)
            % the name and short name from the dictionary, the tooth counts as the first
            % stage of M1 writes them, the normal module in the number format of the
            % language, the centre distance as the axis offset; the summary shows the
            % offset, the lowest gear safety factors of the stage and the one group
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  t = L.t;
            for lang = {'tr', 'en'}
                T = gbd.ui.str(lang{1});
                d = gbd.arch.m0.describe(L, lang{1});
                tc.verifyEqual({d.name, d.short}, {T.arch_M0_name, T.arch_M0_short}, lang{1});
                tc.verifyEqual(d.teeth, sprintf('z₁/z₂ = %d/%d', t.z1, t.z2));
                tc.verifyEqual(d.modules, ['m_n = ' gbd.ui.fmt(L.s.mn, lang{1}, 'Decimals', 2) ' mm']);
                tc.verifyEqual([d.offset, d.ratio], [L.s.g.a, t.u]);
                tc.verifyEqual(d.line, [d.teeth ' · ' d.modules]);
                [~, rows] = gbd.report.summaryText(res, lang{1});
                tc.verifyEqual(rows(1:8, 1)', {T.sum_architecture, T.sum_teeth, T.sum_modules, T.sum_offset, ...
                    T.sum_mass, T.sum_safety, T.sum_shaft_safety, T.sum_per_group}, lang{1});
                tc.verifyEqual(rows{1, 2}, [d.name ' · ' T.arch_label_experimental], lang{1});
                tc.verifyEqual(rows(9, :), {'  —', [gbd.ui.fmt(L.mass.total, lang{1}, 'Decimals', 2) ' kg']}, lang{1});
            end
            tc.verifySubstring(gbd.arch.m0.describe(L, 'tr').modules, ',');
            tc.verifyEqual(gbd.arch.m0.describe(L, 'en').name, 'M0, single offset helical stage');
            tc.verifyEqual(gbd.arch.genericName('M0', 'tr'), 'M0 · kaçık helisel kademe');
            tc.verifyError(@() gbd.arch.m0.describe(L, 'de'), 'gbd:ui:lang');
        end

        function testDrawM0UsesDesignDimensions(tc)
            % the parts in legend order, one object of each with its part as the Tag, no
            % count, the label points with their margins (8 mm above the free end of the
            % input shaft, 15 mm below the bottom of the propeller flange rim); the pinion
            % on its axis the centre distance above the propeller axis, the gear on the
            % propeller axis, each with its tip diameter, over the face width of the stage
            res = tc.Res;
            tc.assertTrue(res.ok, res.message_en);
            L = res.R.best;  s = L.s;  g = s.g;
            fig = figure('Visible', 'off');
            tc.addTeardown(@close, fig);
            ax = axes(fig);
            p = gbd.viz.drawM0(ax, L);
            tc.verifyEqual(p.parts, {'pinion', 'gear', 'shaft'});
            tc.verifyEqual(arrayfun(@(h) h.Tag, p.h, 'UniformOutput', false), p.parts);
            tc.verifyEqual(p.counts, struct());
            tc.verifyEqual(p.input, [-60, 0, g.a + L.inp.sh.d_o / 2 + 8], 'AbsTol', 1e-9);
            tc.verifyEqual(p.output, [L.env.L_g + 40, 0, -L.prop.sh.d_o - 15], 'AbsTol', 1e-9);
            pinion = findobj(ax, 'Tag', 'pinion', 'Type', 'surface');
            gear = findobj(ax, 'Tag', 'gear', 'Type', 'surface');
            tc.assertNumElements([pinion; gear], 2);
            tc.verifyEqual(max(hypot(pinion.YData(:), pinion.ZData(:) - g.a)), g.d1 / 2 + s.mn, 'AbsTol', 0.05 * s.mn);
            tc.verifyEqual(max(hypot(gear.YData(:), gear.ZData(:))), g.d2 / 2 + s.mn, 'AbsTol', 0.05 * s.mn);
            tc.verifyEqual([min(gear.XData(:)), max(gear.XData(:))], 30 + [0, s.b], 'AbsTol', 1e-9);
            tc.verifyEqual(numel(gbd.viz.partTexts(p, 'en')), 3);
        end

        % ---- the runs that stop
        function testNoHuntingSetAtAnIntegerRatio(tc)
            % i = 3: within i_target (1 ± i_tol) the gear count of a pinion of 17 to 40 teeth
            % is z2 = 3 z1 alone (z2 = 3 z1 ± 1 is 1/z1 away, above 3 i_tol for z1 below 67),
            % which shares the divisor z1; the hunting rule leaves sets, the ratio window
            % none of them
            res = gbd.run(archCase('M0', 4500, 1500));
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            out = res.trace(end).outputs;
            tc.verifyEqual(valueOf(out, 'n_ratio'), 0);
            tc.verifyGreaterThan(valueOf(out, 'n_hunt'), 0);
            tc.verifySubstring(res.message_en, 'target ratio i = 3.00');
            tc.verifySubstring(res.message_en, 'pass the hunting rule and 0 the ratio window');
            tc.verifySubstring(res.message, 'hunting kuralından');
        end

        function testNoSetAtTheLowerEndOfTheWindow(tc)
            % i = 2, the lower end of the window: a set within i_target (1 ± i_tol) has
            % z2 = 2 z1, which shares the divisor z1, or z2 = 2 z1 + 1, whose ratio
            % 2 + 1/z1 is above the window for z1 up to 40; the message counts the sets of
            % each rule and gives the window as the screening writes it; the trace ends at
            % the rules
            res = gbd.run(archCase('M0', 3000, 1500));
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            out = res.trace(end).outputs;
            tc.verifyEqual(valueOf(out, 'n_ratio'), 0);
            tc.verifyEqual(res.message_en, sprintf(['No tooth set of M0 meets every tooth-count rule for the ' ...
                'target ratio i = 2.00. Of the (z_1, z_2) sets, %s pass the hunting rule and 0 the ratio window. ' ...
                'Change the target ratio. Allowed ratio range of M0: 2 – 4.'], gbd.ui.fmt(valueOf(out, 'n_hunt'), 'en')));
            tc.verifySubstring(res.message, 'i = 2,00 için M0''da');
            tc.verifySubstring(res.message, 'M0''ın izinli oran aralığı: 2 – 4.');
            verifyTraceTexts(tc, res.trace);
        end

        function testNoValidDesignNamesTheCauses(tc)
            % a gyroscopic moment no propeller shaft up to 200 mm carries: tooth sets
            % exist, valid designs do not; the message counts the sets each cause stops,
            % which add up to the sets of teeth.rules, the most frequent first with its best
            % value, here the propeller shaft (the gear's forces differ from set to set, so
            % its best reading is that of one of them); the trace ends at the rules
            res = gbd.run(archCase('M0', 4560, 1500, 'prop_Ip_kgm2', 5000));
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.R);
            tc.verifyEqual(res.trace(end).id, 'teeth.rules');
            n = valueOf(res.trace(end).outputs, 'n_ratio');
            tc.verifyGreaterThan(n, 0);
            tc.verifySubstring(res.message_en, sprintf('M0: %d tooth sets found, but none gives a valid design.', n));
            tc.verifySubstring(res.message, sprintf('M0: %d diş takımı bulundu', n));
            causes = extractBetween(res.message_en, 'Causes (with the number of sets): ', '. Best value');
            tc.assertNumElements(causes, 1);
            counts = regexp(causes{1}, ': (\d+)', 'tokens');
            tc.verifyEqual(sum(cellfun(@(c) str2double(c{1}), counts)), n);
            tc.verifyTrue(startsWith(causes{1}, 'a shaft finds no diameter up to the largest one: '), causes{1});
            tc.verifySubstring(res.message_en, '. Best value of the dominant cause: propeller shaft, ');
            tc.verifySubstring(res.message_en, 'Allowed ratio range of M0: 2 – 4.');
        end

        function testMassLimitStopsTheRun(tc)
            % a mass limit below the lightest valid design: the entries describe the
            % lightest valid design and the run stops at the mass entry with the message of
            % the mass limit (shared with the other architectures)
            lightest = min(arrayfun(@(d) d.mass.total, tc.Res.R.designs));
            res = gbd.run(archCase('M0', 4560, 1500, 'm_max_kg', floor(lightest) - 1));
            tc.verifyFalse(res.ok); tc.verifyEmpty(res.R);
            tc.verifyEqual(res.trace(end).id, 'mass');
            tc.verifyEqual(valueOf(res.trace(end).outputs, 'm_total'), lightest);
            tc.verifyEqual(entryOf(res.trace, 'stage1').inputs.source{1}, gbd.ui.str('label_lightest', 'tr'));
            tc.verifySubstring(res.message_en, sprintf('it removed all %d valid designs', numel(tc.Res.R.designs)));
            verifyTraceTexts(tc, res.trace);
        end

        function testOffsetMinimumStopsTheRun(tc)
            % M0 reads offset_min_mm: a smallest axis offset above the centre distance of
            % every design leaves none; the entries describe the lightest within the other
            % limits, whose offset select checks, and the run stops at select (n_keep >= 1)
            a = arrayfun(@(d) d.key.offset, tc.Res.R.designs);
            res = gbd.run(archCase('M0', 4560, 1500, 'offset_min_mm', ceil(max(a)) + 10));
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.trace(end).id, 'select');
            e = res.trace(end);
            tc.verifyEqual(valueOf(e.outputs, 'n_offset'), numel(a));
            tc.verifyEqual(valueOf(e.outputs, 'n_keep'), 0);
            tc.verifyEqual(entryOf(res.trace, 'stage1').inputs.source{1}, gbd.ui.str('label_lightest_offset', 'tr'));
            tc.verifySubstring(res.message_en, 'offset_min_mm');
            verifyGuide(tc, res.trace);
            verifyTraceTexts(tc, res.trace);
        end

        function testGapBetweenM0AndM1(tc)
            % i = 5 with the propeller turning opposite to the engine: the window of M0 ends
            % at 4 and that of M1 starts at 6.933, and the architectures that turn it the
            % same way (M2, M4) do not serve this rotation. The parameter model, which bounds
            % the propeller speed by the hull of the windows of the selectable architectures
            % (2 to 37.156), has no conflict, and the run stops at the screening, which names
            % both windows as it writes them. M3 turns the propeller the same way as the
            % engine (two external meshes), so this gap stays when M3 is in the catalog.
            S = gbd.lib.studyCase();
            S.architecture = 'auto';
            S.prop_rotation = 'opposite';
            S.n_out_rpm = 7500;
            S.n_prop_rpm = 1500;                                % i = 5
            reg = studyRegistry();
            for id = {'architecture', 'prop_rotation', 'n_out_rpm', 'n_prop_rpm'}
                reg.set(id{1}, S.(id{1}));
            end
            tc.verifyEmpty(reg.conflicts());
            tc.verifyEqual([gbd.arch.hull('auto', 'offset', 'opposite', 'lo'), ...
                gbd.arch.hull('auto', 'offset', 'opposite', 'hi')], [2 37.156]);
            res = gbd.run(S);
            tc.verifyFalse(res.ok);
            tc.verifyEqual(res.trace(end).id, 'arch.screen');
            tc.verifySubstring(res.message, '- M0: hedef oran 5,00, penceresi 2 – 4 dışında');
            tc.verifySubstring(res.message, '- M1: hedef oran 5,00, penceresi 6,933 – 37,156 dışında');
            tc.verifySubstring(res.message_en, '- M0: target ratio 5.00, outside its window 2 – 4');
            tc.verifySubstring(res.message_en, '- M1: target ratio 5.00, outside its window 6.933 – 37.156');
            tc.verifyEqual({res.candidates.status}, repmat({'screened'}, 1, numel(res.candidates)));
        end
    end
end
