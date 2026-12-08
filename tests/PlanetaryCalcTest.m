classdef PlanetaryCalcTest < matlab.unittest.TestCase
%PLANETARYCALCTEST The planetary stage calculator (gbd.calc.planetary): its page and
%   output contract, the assembly, coaxiality and neighbour conditions, the Willis speeds
%   and the loads against Lynwander's worked examples, the design's load sharing table,
%   and the stages of the designs, which it gives again as the design stored them.

    methods (Test)
        function testBasics(tc)
            S = gbd.calc.planetary.spec();
            bad = struct('field', {'zs', 'Np', 'm_mm', 'Ts_Nm'}, 'value', {[], 0, NaN, -1});
            verifyCalcBasics(tc, S, @gbd.calc.planetary.compute, bad);
        end

        function testThreeStates(tc)
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'neighbour').state, 'pass');
            in.Np = 6;
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'neighbour').state, 'finding');
            in = gbd.calc.defaults(S);
            in.m_mm = [];
            c = checkOf(gbd.calc.planetary.compute(in), 'neighbour');
            tc.verifyEqual(c.state, 'not_evaluated');
            d = S.inputs(strcmp({S.inputs.id}, 'm_mm'));
            tc.verifySubstring(c.reason_tr, d.label_tr);
            tc.verifySubstring(c.reason_en, d.label_en);
        end

        function testWarningsPointToTheirFields(tc)
            S = gbd.calc.planetary.spec();
            % code, field, severity, inputs changed, direction (tr, en), limits in the action
            cases = {
                'planetary_coaxial',     'zr',   'error',   struct('zr', 95), {'artırın', 'increase'}, 96
                'planetary_neighbour',   'Np',   'warning', struct('Np', 6), {'azaltın', 'decrease'}, 3
                'planetary_kgam_needed', 'Kgam', 'warning', struct('zs', 56, 'zp', 28, 'zr', 112, 'Np', 7), ...
                    {}, [1 2]
                'planetary_undercut',    'zs',   'warning', struct('zs', 12), {'artırın', 'increase'}, 17
                };
            for k = 1:size(cases, 1)
                [code, field, severity, set, direction, limits] = cases{k, :};
                in = gbd.calc.defaults(S);
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                out = gbd.calc.planetary.compute(in);
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.code}, code));
                tc.verifyNumElements(w, 1, code);
                if numel(w) ~= 1
                    continue
                end
                tc.verifyEqual(w.field, field, code);
                tc.verifyEqual(w.severity, severity, code);
                if ~isempty(direction)
                    tc.verifySubstring(w.action_tr, direction{1}, code);
                    tc.verifySubstring(w.action_en, direction{2}, code);
                end
                for x = limits
                    tc.verifySubstring(w.action_tr, gbd.ui.fmt(x, 'tr'), code);
                    tc.verifySubstring(w.action_en, gbd.ui.fmt(x, 'en'), code);
                end
            end
        end

        function testNumbersFollowTheLanguage(tc)
            S = gbd.calc.planetary.spec();
            out = gbd.calc.planetary.compute(gbd.calc.defaults(S));
            tc.verifySubstring(out.summary_tr, gbd.ui.fmt(out.headline.value, 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmt(out.headline.value, 'en'));
        end

        function testCoverage(tc)
            % assembly, coaxiality, neighbour clearance and Willis speeds; load sharing;
            % gear strength; the cylindrical roller planet bearing; other planet bearings;
            % profile-shifted and double helical planet gears
            S = gbd.calc.planetary.spec();
            tc.verifyEqual({S.coverage.state}, {'supported', 'partial', 'partial', 'supported', ...
                'unsupported', 'unsupported'});
        end

        function testLynwanderSpeedsAndLoads(tc)
            % Lynwander, Gear Drive Systems (1983), Chapter 9: pp. 297-298 (speeds) and
            % pp. 321-322 with Figure 9.19 (loads). Sun and planets 3.5 in (88.9 mm), ring
            % 10.5 in, three planets, 1000 hp at 7200 rpm of the sun, a 5 lb planet.
            % Taken as zs = zp = 36, zr = 108 at m = 88.9/36 mm; Kgam 1 (the book shares the
            % load equally). The face width (50 mm, the app's assumption) changes neither
            % F_t nor F_c.
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.zs = 36;
            in.zp = 36;
            in.zr = 108;
            in.Np = 3;
            in.m_mm = 88.9 / 36;
            in.b_mm = 50;
            in.Kgam = 1;
            in.ns_rpm = 7200;
            in.Ts_Nm = 63025 * 1000 / 7200 * 0.1129848290276167;   % lbf·in to N·m
            in.mplanet_kg = 5 * 0.45359237;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            % p. 298: carrier 1800 rpm, ratio 4, planet 5400 rpm about the carrier
            tc.verifyEqual(rowValue(out, 'n_c'), 1800, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'i'), 4, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'n_p_rel'), 5400, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'n_p_abs'), -3600, 'RelTol', 1e-12);
            % p. 298: pitch line velocity 5400·3.5·π/12 = 4948 ft/min
            tc.verifyEqual(rowValue(out, 'v_sp'), 4948 * 0.00508, 'RelTol', 1e-3);
            % p. 322: tangential load per planet 1667 lb (2000 T_s/(N d_s) here)
            Ft = rowValue(out, 'F_t');
            tc.verifyEqual(Ft, 7416.645, 'RelTol', 1e-6);
            tc.verifyEqual(Ft, 1667 * 4.4482216152605, 'RelTol', 1e-3);
            % p. 322: centrifugal force 1611 lb (m_p r_c ω_c² here)
            Fc = rowValue(out, 'F_c');
            tc.verifyEqual(Fc, 7163.739, 'RelTol', 1e-6);
            tc.verifyEqual(Fc, 1611 * 4.4482216152605, 'RelTol', 1e-3);
            % Figure 9.19: the two mesh forces add on the planet bearing
            tc.verifyEqual(rowValue(out, 'F_gear'), 2 * Ft, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'm_planet'), 5 * 0.45359237, 'RelTol', 1e-12);
        end

        function testLynwanderAssemblyCondition(tc)
            % Lynwander, Gear Drive Systems (1983), pp. 312-313 (Figure 9.14): a six-tooth
            % sun, an 18-tooth ring and three planets assemble, (6 + 18)/3 = 8; with 19 ring
            % teeth they do not.
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.zs = 6;
            in.zp = 6;
            in.zr = 18;
            in.Np = 3;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'assembly').state, 'pass');
            tc.verifyEqual(rowValue(out, 'asm_q'), 8, 'AbsTol', 1e-12);
            tc.verifyEqual(checkOf(out, 'coaxial').state, 'pass');
            in.zr = 19;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'assembly').state, 'finding');
            tc.verifyEqual(checkOf(out, 'coaxial').state, 'finding');
            for id = [strengthIds(), {'L10_mis', 's0'}]
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifyNotEmpty(c.reason_tr, id{1});
            end
            tc.verifyNotEqual(out.headline.state, 'pass');
        end

        function testNeighbourClearance(tc)
            % by hand (no independent example): g = 2a sin(π/N) − d_ap, a = m (z_s + z_p)/2,
            % d_ap = m (z_p + 2); 24/36/96 at m 3: 3 (60 sin 60° − 38) and 3 (60 sin 30° − 38)
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.zs = 24;
            in.zp = 36;
            in.zr = 96;
            in.m_mm = 3;
            in.Np = 3;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(out, 'gap'), 41.8845726812, 'AbsTol', 1e-9);
            tc.verifyEqual(checkOf(out, 'neighbour').state, 'pass');
            in.Np = 6;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(out, 'gap'), -24, 'AbsTol', 1e-9);
            tc.verifyEqual(checkOf(out, 'neighbour').state, 'finding');
            tc.verifyEqual(checkOf(out, 'assembly').state, 'pass');
            tc.verifyEqual(rowValue(out, 'asm_q'), 20, 'AbsTol', 1e-12);
        end

        function testKgamFromTheDesignTable(tc)
            % an empty load sharing factor takes the design's table for 3, 4 and 5
            % planets (legacy rgb_inputs.Kgam); another planet count needs a value
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.Kgam = [];
            expected = [1.00, 1.15, 1.19];
            for N = 3:5
                in.Np = N;
                out = gbd.calc.planetary.compute(in);
                tc.verifyEqual(rowValue(out, 'Kgam_used'), expected(N - 2), 'AbsTol', 1e-12, sprintf('N = %d', N));
                tc.verifyEmpty(warningsOn(out, 'Kgam'), sprintf('N = %d', N));
            end
            in.Np = 6;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            w = warningsOn(out, 'Kgam');
            tc.verifyNumElements(w, 1);
            tc.verifyEqual(w(1).code, 'planetary_kgam_needed');
            d = S.inputs(strcmp({S.inputs.id}, 'Kgam'));
            for id = strengthIds()
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                tc.verifySubstring(c.reason_en, d.label_en, id{1});
            end
            % a value given is used at any planet count
            in.Kgam = 1.3;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(out, 'Kgam_used'), 1.3);
            tc.verifyEmpty(warningsOn(out, 'Kgam'));
        end

        function testLegacyInputsTakeEveryInput(tc)
            % every input of the page reaches its field of the legacy inputs; the time
            % shares of the mission are taken as parts of their sum
            S = gbd.calc.planetary.spec();
            p = gbd.calc.defaults(S);
            names = {'alphan_deg', 'Kst', 'KA', 'Kv', 'KHb', 'KHa', 'ZE', 'ZLvR', 'fZCa', ...
                'sHlim_MPa', 'sFlim_MPa', 'sHlimR_MPa', 'sFlimR_MPa', 'ZNT', 'YNT', 'ZNTst', ...
                'YNTst', 'ZNTstR', 'YNTstR', 'YMp', 'brgDw', 'brgPitch', 'brgLw', 'rim', ...
                'L10req_h', 's0min', 'kos', 'SHmin', 'SFmin', 'cmin', 'gpostmin_mm'};
            for k = 1:numel(names)
                p.(names{k}) = 1000 + k;          % a distinct value each
            end
            p.Np = 7;
            p.Kgam = 1.42;
            p.mission = p.mission([1 2], :);
            p.mission.share_pct = [20; 60];
            p.mission.torque_pct = [100; 40];
            in = gbd.calc.planetary.legacyInputs(p);
            fields = {'alpha_n', 'K_over', 'f.KA', 'f.Kv', 'f.KHb', 'f.KHa', 'f.ZE', 'f.ZLvR', ...
                'f.fZCa', 'f.sHlim1', 'f.sFlim1', 'ring_sHlim', 'ring_sFlim', 'f.ZNT', 'f.YNT', ...
                'ZNT_static', 'YNT_static', 'ring_ZNT_static', 'ring_YNT_static', 'YM_planet', ...
                'brg_Dw_ratio', 'brg_pitch', 'brg_Lw_ratio', 'rim', 'L10_req', 's0_min', ...
                'overspeed', 'SH_min', 'SF_min', 'tip_clear_min', 'post_gap_min'};
            for k = 1:numel(names)
                parts = strsplit(fields{k}, '.');
                x = in;
                for j = 1:numel(parts)
                    x = x.(parts{j});
                end
                tc.verifyEqual(x, 1000 + k, [names{k} ' -> ' fields{k}]);
            end
            tc.verifyEqual(in.f.sHlim2, p.sHlim_MPa);
            tc.verifyEqual(in.f.sFlim2, p.sFlim_MPa);
            tc.verifyEqual(in.N_list, 7);
            tc.verifyEqual(in.Kgam, 1.42);
            tc.verifyEqual(in.mission, [0.25 1; 0.75 0.4], 'AbsTol', 1e-15);
            % the one field the legacy stage reads that is not on the page, from the design
            base = rgb_inputs();
            tc.verifyEqual(in.rho_steel, base.rho_steel);
            % an empty factor takes the design's table, or none outside it
            p.Kgam = [];
            p.Np = 4;
            in = gbd.calc.planetary.legacyInputs(p);
            tc.verifyEqual(in.Kgam, base.Kgam(base.N_list == 4));
            p.Np = 7;
            in = gbd.calc.planetary.legacyInputs(p);
            tc.verifyTrue(isnan(in.Kgam));
        end

        function testStudyStageReproducesTheTrace(tc)
            res = designCase('M1');
            S = gbd.calc.planetary.spec();
            sets = gbd.calc.planetary.designSets(res);
            tc.verifyNumElements(sets, 1);
            set = sets(1);
            tc.verifyEqual(set.entry.zs, 'stage2');
            tc.verifyEqual(set.entry.brgDw, 'layout.bearings');
            out = gbd.calc.planetary.compute(withSet(S, set));
            gbd.calc.validateOut(out, S);
            map = {'n_c', 'n_c'; 'n_p_rel', 'n_p,rel'; 'd_s', 'd_s'; 'd_p', 'd_p'; 'd_r', 'd_r'; ...
                'gap', 'g_post'; 'F_t', 'F_t2'; 'v_sp', 'v_sp'};
            for k = {'sp', 'pr'}
                t = k{1};
                map = [map; {
                    ['S_H_' t],      ['S_H,' t]
                    ['S_F1_' t],     ['S_F,1,' t]
                    ['S_F2_' t],     ['S_F,2,' t]
                    ['S_H_' t '_st'],  ['S_H,' t ',st']
                    ['S_F1_' t '_st'], ['S_F,1,' t ',st']
                    ['S_F2_' t '_st'], ['S_F,2,' t ',st']}]; %#ok<AGROW>
            end
            for j = 1:size(map, 1)
                tc.verifyEqual(rowValue(out, map{j, 1}), traceValue(res, set.entry.zs, map{j, 2}), ...
                    'RelTol', 1e-9, map{j, 1});
            end
            bearing = {'C', 'C'; 'C0', 'C_0'; 'F_gear', 'F_gear'; 'F_c', 'F_c'; 'P100', 'P_100'; ...
                'L10_100', 'L_10,100'; 'L10_mis', 'L_10,mis'; 's0', 's_0'; 'DN', 'DN_planet'; ...
                'D_w', 'D_w'; 'd_pin', 'd_pin'; 'L_w', 'L_w'};
            for j = 1:size(bearing, 1)
                tc.verifyEqual(rowValue(out, bearing{j, 1}), traceValue(res, set.entry.brgDw, bearing{j, 2}), ...
                    'RelTol', 1e-9, bearing{j, 1});
            end
        end

        function testEveryPlanetaryStageOfEveryArchitecture(tc)
            S = gbd.calc.planetary.spec();
            for code = {'M2', 'M4'}
                res = designCase(code{1});
                P = gbd.arch.parts(res);
                sets = gbd.calc.planetary.designSets(res);
                tc.verifyNumElements(sets, numel(P.planetary), code{1});
                tc.verifyNotEmpty(sets, code{1});
                for k = 1:min(numel(sets), numel(P.planetary))
                    what = sprintf('%s %s', code{1}, P.planetary(k).key);
                    tc.verifyEqual(sets(k).label_tr, P.planetary(k).label_tr, what);
                    out = gbd.calc.planetary.compute(withSet(S, sets(k)));
                    gbd.calc.validateOut(out, S);
                    ref = P.planetary(k).ref;
                    tc.verifyEqual(rowValue(out, 'S_H_sp'), ref.r_sp.S_H, 'RelTol', 1e-9, [what ' S_H_sp']);
                    tc.verifyEqual(rowValue(out, 'S_F1_pr'), ref.r_pr.S_F1, 'RelTol', 1e-9, [what ' S_F1_pr']);
                    tc.verifyEqual(rowValue(out, 'L10_mis'), ref.brg.L10_mission, 'RelTol', 1e-9, ...
                        [what ' L10_mis']);
                end
            end
        end
    end
end

function ids = strengthIds()
% The twelve strength checks: both meshes, rated and static.
ids = {};
for k = {'sp', 'pr'}
    for q = {'S_H_', 'S_F1_', 'S_F2_'}
        ids = [ids, {[q{1} k{1}], [q{1} k{1} '_st']}]; %#ok<AGROW>
    end
end
end
