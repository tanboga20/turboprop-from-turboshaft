classdef ManualExamplesTest < matlab.unittest.TestCase
    %MANUALEXAMPLESTEST The worked examples in the chapters of the calculators
    %   (manual/tr/calc_*.md, manual/examples/calc_*.csv) against the calculators.
    %   The numbers of a chapter are filled in from the app; the sentences around them are
    %   not. So a changed result fails here: read the example of that chapter again, correct
    %   what no longer holds, then write the reference numbers anew with
    %       ManualExamplesTest.writeNumbers()
    %   Checked are the state, the findings and the warnings of each example the sentences
    %   speak of, every number the chapters name, the inputs one example takes from another
    %   (the examples follow one gearbox), and what the sentences compare.

    properties (Constant)
        NUMBERS = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'manual_example_numbers.csv')
        % chapter, example, state of the main result, the checks with a finding, the warnings
        STATES = {
            'calc_gearpair',     'narrow',     'finding',       {'S_H'},                         {'gearpair_strength_H'}
            'calc_gearpair',     'stage1',     'pass',          {},                              {}
            'calc_planetary',    'first',      'finding',       {'S_H_sp'},                      {'planetary_strength'}
            'calc_planetary',    'stage2',     'pass',          {},                              {}
            'calc_bearing',      'roller',     'pass',          {},                              {}
            'calc_bearing',      'ball',       'pass',          {},                              {}
            'calc_bearing',      'fast',       'not_evaluated', {},                              {'bearing_order'}
            'calc_plainbearing', 'trial',      'finding',       {'hmin'},                        {'plainbearing_hmin'}
            'calc_plainbearing', 'wider',      'pass',          {},                              {}
            'calc_shaft',        'thin',       'finding',       {'n_f'},                         {'shaft_fatigue'}
            'calc_shaft',        'seat50',     'pass',          {},                              {}
            'calc_shafthub',     'key',        'finding',       {'key_hub', 'key_shaft'},        {'shafthub_key_load'}
            'calc_shafthub',     'press',      'finding',       {'press_slip'},                  {'shafthub_slip'}
            'calc_shafthub',     'spline',     'pass',          {},                              {}
            'calc_bolt',         'bolts24',    'finding',       {'slip'},                        {'bolt_slip'}
            'calc_bolt',         'bolts28',    'pass',          {},                              {}
            'calc_efficiency',   'gearbox',    'pass',          {},                              {}
            'calc_efficiency',   'half',       'pass',          {},                              {}
            'calc_efficiency',   'pumps',      'pass',          {},                              {}
            'calc_lube',         'gearbox',    'pass',          {},                              {}
            'calc_lube',         'narrowline', 'finding',       {'v_pressure'},                  {'lube_v_pressure'}
            'calc_lube',         'lessair',    'not_evaluated', {},                              {'lube_cooler_none'}
            'calc_thermal',      'hotoil',     'finding',       {'scuffing'},                    {'thermal_scuffing'}
            'calc_thermal',      'noliner',    'finding',       {'outer_fit'},                   {'thermal_outer_fit'}
            'calc_film',         'sharp',      'finding',       {'contact'},                     {'film_scuffing'}
            'calc_noise',        'cruise',     'pass',          {},                              {}
            'calc_noise',        'norelief',   'pass',          {},                              {}
            'calc_blade',        'default',    'finding',       {'stress'},                      {'blade_stress'}
            'calc_blade',        'glass',      'pass',          {},                              {}
            'calc_blade',        'tested',     'pass',          {},                              {}
            'calc_blade',        'small',      'finding',       {'width', 'stress'},             {'blade_width', 'blade_stress'}
            'calc_special',      'bigfault',   'finding',       {'overtorque', 'prop_fault', 'prop_fault_ultimate'}, {'special_overtorque', 'special_prop_fault', 'special_prop_fault_ultimate'}
            'calc_special',      'wish',       'finding',       {'oil_loss', 'overtorque'},      {'special_oil_loss', 'special_overtorque'}
            'calc_fits',         'inner',      'pass',          {},                              {}
            'calc_fits',         'housing',    'finding',       {'ring_play'},                   {'fits_ring_play'}
            'calc_fits',         'sleeve',     'pass',          {},                              {}
            'calc_gdt',          'rfs',        'finding',       {'deviation'},                   {'gdt_deviation'}
            'calc_gdt',          'mmc',        'pass',          {},                              {}
            'calc_gdt',          'seat',       'pass',          {},                              {}
            'calc_stack',        'bench',      'pass',          {},                              {}
            'calc_stack',        'warm',       'pass',          {},                              {}
            'calc_stack',        'cold',       'finding',       {'lower'},                       {'stack_low'}
            'calc_stack',        'thinner',    'pass',          {},                              {}
            'calc_stack',        'shim',       'pass',          {},                              {}
            }
    end

    methods (TestClassSetup)
        function useTheManual(tc)
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(manualFolder()));
        end
    end

    methods (Test)
        function testAnExampleFromTheDesignHasAllItsInputs(tc)
            % once only the first input came from the design and the others stayed defaults
            E = gbman.example('advanced_torsion', 'line');
            v = gbd.calc.torsion.designSets(gbman.design('study')).values;
            ids = {E.spec.inputs.id};
            tc.verifyEqual(E.changed, ids(ismember(ids, fieldnames(v))));
            tc.verifyGreaterThan(numel(E.changed), 1);
            for id = E.changed
                tc.verifyEqual(E.in.(id{1}), v.(id{1}), id{1});
            end
        end

        function testStatesOfTheExamples(tc)
            % the findings and warnings the sentences speak of; an information row is no warning
            for k = 1:size(tc.STATES, 1)
                [chapter, name, state, found, warned] = tc.STATES{k, :};
                out = gbman.example(chapter, name).out;
                at = [chapter ' ' name];
                tc.verifyEqual(out.headline.state, state, at);
                tc.verifyEqual(sorted({out.checks(strcmp({out.checks.state}, 'finding')).id}), sorted(found), at);
                tc.verifyEqual(sorted({out.warnings(~strcmp({out.warnings.severity}, 'info')).code}), sorted(warned), at);
            end
        end

        function testEveryExampleIsListed(tc)
            F = dir(fullfile(manualFolder(), 'examples', 'calc_*.csv'));
            listed = strcat(tc.STATES(:, 1), {' '}, tc.STATES(:, 2));
            for f = reshape(F, 1, [])
                T = gbd.lib.readLibrary(fullfile(f.folder, f.name), {});
                names = strcat(erase(f.name, '.csv'), {' '}, cellstr(unique(T.example)));
                tc.verifyEmpty(setdiff(names, listed), f.name);
            end
        end

        function testNumbersOfTheChapters(tc)
            % every number the chapters name, to five digits
            [names, x] = ManualExamplesTest.numbers();
            R = gbd.lib.readLibrary(tc.NUMBERS, {'number'});
            tc.verifyEqual(names, cellstr(R.value), 'the names of the numbers');
            if isequal(names, cellstr(R.value))
                for k = find(abs(x - R.number) > 5e-5 * abs(R.number)).'
                    tc.verifyFail(sprintf('%s is %.6g, the text was written for %.6g', names{k}, x(k), R.number(k)));
                end
            end
        end

        function testTheExamplesFollowOneGearbox(tc)
            % an input typed in one example is the rounded result of the one before it
            g = ex('calc_gearpair', 'stage1');
            p = ex('calc_planetary', 'stage2');
            T2 = g.in.T1_Nm * g.in.z2 / g.in.z1;
            n2 = g.in.n1_rpm * g.in.z1 / g.in.z2;
            F = hypot(g.row.Ft, g.row.Fr);
            peak = g.in.Kst;
            for name = {'first', 'stage2'}
                e = ex('calc_planetary', name{1});
                near(e.in.Ts_Nm, T2, 1, 'torque of the sun');
                near(e.in.ns_rpm, n2, 1, 'speed of the sun');
            end
            s = ex('calc_shaft', 'seat50');
            b = ex('calc_bearing', 'roller');
            near(b.in.load_spectrum.Fr_N, F / 2, 10, 'roller, radial load');
            near(b.in.Fr0_N, peak * F / 2, 10, 'roller, peak load');
            near(b.in.n_rpm, n2, 1, 'roller, speed');
            near(b.in.d_mm, s.in.do_mm, 0, 'roller, bore');
            q = ex('calc_bearing', 'ball');
            near(q.in.load_spectrum.Fa_N, g.row.Fa, 10, 'ball, axial load');
            near(q.in.Fa0_N, peak * g.row.Fa, 10, 'ball, peak load');
            near(q.in.d_mm, s.in.do_mm, 0, 'ball, bore');
            f = ex('calc_bearing', 'fast');
            near(f.in.load_spectrum.Fr_N, F / 2, 10, 'input shaft, radial load');
            near(f.in.n_rpm, g.in.n1_rpm, 0, 'input shaft, speed');

            for name = {'thin', 'seat50'}
                e = ex('calc_shaft', name{1});
                near(e.in.Fr_N, F, 10, 'shaft, transverse load');
                near(e.in.T_Nm, T2, 1, 'shaft, torque');
                near(e.in.Malt_Nm, F * e.in.L_mm / 4000, 1, 'shaft, bending moment F L/4');
                near(e.in.Fa_N, g.row.Fa, 10, 'shaft, axial force');
                near(e.in.Tlim_Nm, peak * T2, 1, 'shaft, limit torque');
                near(e.in.Mlim_Nm, peak * e.in.Malt_Nm, 1, 'shaft, limit moment');
                near(e.in.Falim_N, peak * g.row.Fa, 10, 'shaft, limit axial force');
                near(e.in.n_rpm, n2, 1, 'shaft, speed');
            end

            h = struct('key', ex('calc_shafthub', 'key'), 'press', ex('calc_shafthub', 'press'), ...
                'spline', ex('calc_shafthub', 'spline'));
            for name = {'key', 'press', 'spline'}
                near(h.(name{1}).in.T_Nm, peak * T2, 1, [name{1} ', peak torque']);
            end
            near(h.key.in.dk_mm, s.in.do_mm, 0, 'key, shaft diameter');
            near(h.press.in.DF_mm, s.in.do_mm, 0, 'press fit, shaft diameter');
            near(h.spline.row.D_ee, s.in.do_mm, 1e-6, 'spline, major diameter');
            near([h.press.in.DIi_mm, h.spline.in.dis_mm], s.in.di_mm * [1 1], 0, 'bore of the shaft');

            t = ex('calc_plainbearing', 'trial');
            w = ex('calc_plainbearing', 'wider');
            near([t.in.F_N, w.in.F_N], p.row.P100 * [1 1], 10, 'plain bearing, load');
            near([t.in.nB_rpm, w.in.nB_rpm], p.row.n_p_rel * [1 1], 1, 'plain bearing, speed');
            near(t.in.D_mm, p.row.d_pin, 1, 'plain bearing, pin diameter');
            near(t.in.B_mm, p.row.L_w, 1, 'plain bearing, roller length');
            near(w.in.B_mm, p.in.b_mm, 0, 'plain bearing, face width');

            for name = {'bolts24', 'bolts28'}
                e = ex('calc_bolt', name{1});
                near(e.in.Tf_Nm, peak * T2 * (p.row.i - 1), 1, 'reaction torque of the ring');
                tc.verifyGreaterThan(e.in.Dt_mm, p.row.d_r, 'the bolt circle lies outside the ring');
            end

            z = ex('calc_efficiency', 'gearbox');
            M = z.in.eff_mesh;
            near(z.in.P_kW, g.in.T1_Nm * g.in.n1_rpm * pi / 30 / 1000, 1, 'input power');
            near(M{1, :}, [g.in.z1, g.in.z2, g.in.mn_mm, g.in.beta_deg, g.in.b_mm, 0, g.in.T1_Nm, g.in.n1_rpm, 1], 0, 'first mesh');
            Tp = p.row.F_t * p.row.d_p / 2000;
            near(M{2, :}, [p.in.zp, p.in.zs, p.in.m_mm, 0, p.in.b_mm, 0, Tp, p.row.n_p_rel, p.in.Np], 1, 'sun meshes');
            near(M{3, :}, [p.in.zp, p.in.zr, p.in.m_mm, 0, p.in.b_mm, 1, Tp, p.row.n_p_rel, p.in.Np], 1, 'ring meshes');
            B = z.in.eff_brg;
            C = gbd.calc.bearing.catalog();
            C = C(arrayfun(@(d) contains(gbman.example('calc_bearing', 'roller').out.headline.label_en, d), C.designation), :);
            tc.assertEqual(height(C), 1, 'the bearing chosen in the example');
            near(B.dm_mm(3:4).', (C.d + C.D) / 2 * [1 1], 1, 'mean diameter of the chosen bearing');
            near(B.Ft_N([1 3]).', F / 2 * [1 1], 10, 'rollers, load');
            near(B.Ft_N([2 4]).', 1.5 * q.in.load_spectrum.Fa_N * [1 1], 1, 'ball bearings, 1.5 times the axial load');
            near(B.n_rpm(1:4).', [g.in.n1_rpm * [1 1], n2 * [1 1]], 1, 'speeds of the bearings');
            near(B{5, {'dm_mm', 'n_rpm'}}, [p.row.D_pw, p.row.n_p_rel], 1, 'planet bearings');
            near(B{5, {'Ft_N', 'F0_N'}}, [p.row.F_gear, p.row.F_c], 10, 'planet bearings, loads');
            D = z.in.eff_disc;
            near(D{1:4, 'd_mm'}.', [g.row.d1, g.row.d2, p.row.d_s, p.row.d_p], 1, 'diameters of the gears');
            near(D.n_rpm.', [g.in.n1_rpm, n2, n2, abs(p.row.n_p_abs), p.row.n_c], 1, 'speeds of the gears');
            for name = {'half', 'pumps'}
                e = ex('calc_efficiency', name{1});
                tc.verifyEqual({e.in.eff_mesh{:, :}, e.in.eff_brg{:, :}, e.in.eff_disc{:, :}}, ...
                    {M{:, :}, B{:, :}, D{:, :}}, name{1});
            end

            l = ex('calc_lube', 'gearbox');
            r = z.row;
            near(l.in.lube_heat.heat_W.', [r.P_1 + r.P_9 + r.P_10, r.P_2 + r.P_3 + r.P_11 + r.P_12 + r.P_13, ...
                r.P_4, r.P_5, r.P_6, r.P_7, r.P_8], 10, 'heat items');
            tc.verifyEqual(l.in.lube_heat.count.', [1 p.in.Np 2 1 2 1 p.in.Np]);
            for name = {'narrowline', 'lessair'}
                tc.verifyEqual(ex('calc_lube', name{1}).in.lube_heat{:, :}, l.in.lube_heat{:, :}, name{1});
            end
            near(ex('calc_efficiency', 'pumps').in.Pextra_W, 1000 * l.row.P_pumps, 10, 'power of the pumps');

            i = ex('calc_fits', 'inner');
            near(i.in.D_mm, C.d, 0, 'bearing seat on the shaft');
            near(i.in.PC, b.in.load_spectrum.Fr_N / C.C, 1e-3, 'load ratio');
            for name = {'housing', 'sleeve'}
                e = ex('calc_fits', name{1});
                near(e.in.D_mm, C.D, 0, 'bearing seat in the housing');
                near(e.in.PC, i.in.PC, 0, 'load ratio in the housing');
            end

            m = ex('calc_gdt', 'mmc');
            Th = gbd.calc.bolt.tables();
            Th = Th(Th.size == ex('calc_bolt', 'bolts28').in.thread, :);
            near(m.in.gdt_dmin_mm, Th.Dh_medium, 0, 'clearance hole of the bolt');
            near(m.in.gdt_t_mm, (Th.Dh_medium - Th.d) / 2, 1e-9, 'half of the clearance');
            a = ex('calc_gdt', 'seat');
            near([a.in.gdt_dmin_mm, a.in.gdt_dmax_mm], i.in.D_mm + [i.row.ei, i.row.es] / 1000, 1e-6, 'limits of the seat');

            for name = {'bench', 'warm', 'cold', 'thinner'}
                e = ex('calc_stack', name{1});
                near([e.in.z1, e.in.z2, e.in.mn_mm, e.in.beta_deg], [g.in.z1, g.in.z2, g.in.mn_mm, g.in.beta_deg], 0, 'the pair of the chain');
            end
            k = ex('calc_stack', 'shim');
            near(k.in.B_mm, C.B, 0, 'width of the bearing');
            near(k.in.LS_mm + k.in.B_mm, s.in.L_mm, 1, 'bearing span');

            function near(typed, exact, step, what)
                tc.verifyLessThanOrEqual(abs(typed - exact), step / 2 * (1 + 1e-9) + 1e-12, what);
            end
        end

        function testWhatTheSentencesCompare(tc)
            n = ex('calc_gearpair', 'narrow');
            g = ex('calc_gearpair', 'stage1');
            tc.verifyEqual([n.row.Ft, n.row.Fr, n.row.Fa], [g.row.Ft, g.row.Fr, g.row.Fa], 'RelTol', 1e-12);

            % about 1.7 times the width with the face width alone; the planet slightly above its limit
            f = ex('calc_planetary', 'first');
            tc.verifyEqual((f.limit.S_H_sp / f.check.S_H_sp)^2, 1.7, 'AbsTol', 0.05);
            tc.verifyGreaterThan(f.check.S_F2_sp, f.limit.S_F2_sp);
            tc.verifyLessThan(f.check.S_F2_sp / f.limit.S_F2_sp, 1.1);
            p = ex('calc_planetary', 'stage2');
            tc.verifyGreaterThan(p.check.L10_mis, 5 * p.limit.L10_mis);
            % a wider planet with a shorter bearing life
            wide = p.in;
            wide.m_mm = 5;
            narrower = rowValue(gbd.calc.planetary.compute(wide), 'L10_mis');
            wide.b_mm = 80;
            tc.verifyLessThan(rowValue(gbd.calc.planetary.compute(wide), 'L10_mis'), narrower);

            b = ex('calc_bearing', 'roller');
            tc.verifyGreaterThan(b.row.Lnm_h, b.row.L10h);
            tc.verifyLessThan(b.row.kappa, 1);
            tc.verifyGreaterThan(ex('calc_bearing', 'ball').check.life, 20 * b.limit.life);
            q = ex('calc_bearing', 'fast');
            tc.verifyLessThan(q.in.d_mm, b.in.d_mm, 'a thinner shaft');
            tc.verifyLessThan(q.check.DN, q.limit.DN);

            t = ex('calc_plainbearing', 'trial');
            w = ex('calc_plainbearing', 'wider');
            e = ex('calc_efficiency', 'gearbox');
            tc.verifyGreaterThan(t.row.eps, 0.9);
            tc.verifyLessThan(w.in.psi_pm, t.in.psi_pm);
            tc.verifyGreaterThan([w.in.B_mm, w.in.D_mm], [t.in.B_mm, t.in.D_mm]);
            tc.verifyGreaterThan(3 * w.row.Pf, 2 * e.row.P_8, 'three plain bearings lose clearly more than three rolling ones');

            s = ex('calc_shaft', 'seat50');
            tc.verifyGreaterThan(s.check.critical, 5 * s.limit.critical);
            thin = ex('calc_shaft', 'thin');
            half = thin.in;
            half.di_mm = half.do_mm / 2;
            half.Fa_N = 0;
            solid = half;
            solid.di_mm = 0;
            tc.verifyEqual(rowValue(gbd.calc.shaft.compute(solid), 'sigma_a') / rowValue(gbd.calc.shaft.compute(half), 'sigma_a'), ...
                0.94, 'AbsTol', 0.005, 'a bore of half the diameter takes six per cent of the bending strength');

            k = ex('calc_shafthub', 'key');
            r = ex('calc_shafthub', 'press');
            v = ex('calc_shafthub', 'spline');
            tc.verifyGreaterThan(k.check.key_hub / k.limit.key_hub * k.row.l_tr + k.row.b, 3 * k.in.dk_mm);
            tc.verifyLessThan(v.in.Ls_mm, min(r.in.LF_mm, k.in.lk_mm), 'the spline is the shortest');
            tc.verifyGreaterThan(k.row.p_hub, k.row.p_shaft);
            tc.verifyGreaterThan(r.row.T_max, 1.5 * r.row.T_min);

            c = ex('calc_bolt', 'bolts24');
            d = ex('calc_bolt', 'bolts28');
            need = ceil(c.in.nb * c.limit.slip / c.check.slip);
            tc.verifyEqual(d.in.nb, 4 * ceil(need / 4), 'the next multiple of four');

            h = ex('calc_efficiency', 'half');
            items = arrayfun(@(j) e.row.(sprintf('P_%d', j)), 1:13);
            [~, top] = max(items);
            tc.verifyEqual(top, 2, 'the sun meshes are the largest item');
            tc.verifyGreaterThan(e.row.P_10, e.row.P_wind / 2, 'most of the windage is that of the large gear');
            tc.verifyLessThan(1 - h.row.P_loss / e.row.P_loss, 0.5);
            tc.verifyEqual(h.row.P_wind, e.row.P_wind, 'RelTol', 1e-12);
            tc.verifyLessThan(h.row.eta, e.row.eta);
            l = ex('calc_lube', 'gearbox');
            tc.verifyGreaterThan(1000 * l.row.P_pumps, e.row.P_wind, 'the pumps against the windage');

            a = ex('calc_lube', 'lessair');
            tc.verifyGreaterThan(a.in.Tair_C + 1000 * a.row.Q_cool / (a.in.mair_kgs * 1006), l.row.T_hot, ...
                'air that takes all of the heat comes out hotter than the oil');

            i = ex('calc_fits', 'inner');
            tc.verifyLessThan([i.row.Pmax, i.row.PHmin, -i.row.PHmax], [0 0 0]);
            m = ex('calc_fits', 'sleeve');
            tc.verifyEqual(m.row.dP, 0);
            tc.verifyLessThan(m.check.ring_play, m.limit.ring_play / 2);

            z = ex('calc_gdt', 'mmc');
            tc.verifyGreaterThan(z.row.virtual, 10, 'an M10 bolt goes into the worst hole');

            y = ex('calc_stack', 'bench');
            shares = cellfun(@(f) y.row.(f), {'share_Esn1', 'share_Esn2', 'share_a', 'share_Fr1', 'share_Fr2'});
            tc.verifyEqual(max(shares), y.row.share_Esn2);
            u = ex('calc_stack', 'warm');
            tc.verifyGreaterThan([u.in.TG_C - u.in.TH_C, u.row.thermal], [0 0]);
            tc.verifyLessThan(ex('calc_stack', 'cold').row.thermal, 0);
        end
    end

    methods (Static)
        function [names, x] = numbers()
            % the names of the numbers in the Turkish chapters ('calc_bolt bolts28.headline'),
            % sorted, and their values; the value of a choice is no number
            names = {};
            x = [];
            for c = unique(ManualExamplesTest.STATES(:, 1)).'
                text = fileread(fullfile(manualFolder(), 'tr', [c{1} '.md']), 'Encoding', 'UTF-8');
                for v = unique(regexp(text, '(?<=\{\{value )[^{}]+(?=\}\})', 'match'))
                    [~, y] = gbman.values(v{1}, 'tr', c{1});
                    if isnumeric(y)
                        names{end + 1, 1} = [c{1} ' ' v{1}]; %#ok<AGROW>
                        x(end + 1, 1) = y; %#ok<AGROW>
                    end
                end
            end
        end

        function writeNumbers()
            % the reference numbers as the app gives them now
            addpath(manualFolder());
            [names, x] = ManualExamplesTest.numbers();
            f = fopen(ManualExamplesTest.NUMBERS, 'w', 'n', 'UTF-8');
            fprintf(f, 'value;number\n');
            for k = 1:numel(names)
                fprintf(f, '%s;%.6g\n', names{k}, x(k));
            end
            fclose(f);
        end
    end
end

function p = manualFolder()
p = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'manual');
end

function s = sorted(c)
s = sort(reshape(c, 1, []));
end

function e = ex(chapter, name)
% An example: its inputs, and its rows, checks and limits by their ids.
E = gbman.example(chapter, name);
e = struct('in', E.in, 'row', struct(), 'check', struct(), 'limit', struct());
for r = reshape(E.out.rows, 1, [])
    e.row.(r.id) = r.value;
end
for c = reshape(E.out.checks, 1, [])
    e.check.(c.id) = c.value;
    e.limit.(c.id) = c.limit;
end
end
