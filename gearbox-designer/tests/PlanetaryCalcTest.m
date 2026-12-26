classdef PlanetaryCalcTest < matlab.unittest.TestCase
%PLANETARYCALCTEST The planetary stage calculator (gbd.calc.planetary): its page and
%   output contract, the assembly, coaxiality and neighbour conditions, the Willis speeds
%   and the loads against Lynwander's worked examples, the ring's tip circle against its
%   base circle, the design's load sharing table, the load rating factor f_c against
%   check values of ISO 281:2007, Table 7, the advice of every warning, and the stages of
%   the designs, which it gives again as the design stored them (the bearing with f_c at
%   its own roller ratio in place of the design's flat 88).

    methods (Test)
        function testBasics(tc)
            S = gbd.calc.planetary.spec();
            % the last three: z_p not valid while 24 + 89 = 113 (a prime) assembles with no
            % planet count, so the assembly is a finding whose advice waits for coaxiality
            probe = struct('zs', 24, 'zr', 89, 'Np', 3);
            bad = struct('field', {'zs', 'Np', 'm_mm', 'Ts_Nm', 'zp', 'zp', 'zp'}, ...
                'value', {[], 0, NaN, -1, 24.5, 5, []}, 'set', {[], [], [], [], probe, probe, probe});
            verifyCalcBasics(tc, S, @gbd.calc.planetary.compute, bad);
        end

        function testAssemblyAdviceWaitsForCoaxiality(tc)
            % with z_p not valid, coaxiality is not evaluated: the assembly stays a finding
            % with its reason and gives no advice, as no planet count is known to fit
            S = gbd.calc.planetary.spec();
            for zp = {24.5, 5, []}
                in = gbd.calc.defaults(S);
                [in.zs, in.zr, in.Np] = deal(24, 89, 3);
                in.zp = zp{1};
                what = sprintf('z_p = %s', mat2str(zp{1}));
                try
                    out = gbd.calc.planetary.compute(in);
                catch err
                    tc.verifyFail(sprintf('%s: compute threw %s', what, err.message));
                    continue
                end
                gbd.calc.validateOut(out, S);
                c = checkOf(out, 'assembly');
                tc.verifyEqual(c.state, 'finding', what);
                tc.verifyNotEmpty(c.reason_tr, what);
                tc.verifyNotEmpty(c.reason_en, what);
                tc.verifyEqual(checkOf(out, 'coaxial').state, 'not_evaluated', what);
                tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_assembly')), what);
                tc.verifyNotEmpty(warningsOn(out, 'zp'), what);
            end
        end

        function testAssemblyAdviceKeepsTheNeighbourClearance(tc)
            % 30/51/132 at m 3: 162 teeth assemble with 2, 3, 6 or 9 planets, but 6 and 9
            % leave no tip clearance (51 teeth a planet), so the advice names 2 or 3 only;
            % without a module the clearance is not evaluated and all four are named.
            % 6/10/26 assembles with 2 planets, which lack the clearance: no count is named,
            % the advice is a larger sun (the least that gives two planets the clearance)
            % or a smaller planet
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            [in.zs, in.zp, in.zr, in.m_mm, in.Np] = deal(30, 51, 132, 3, 4);
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_assembly'));
            tc.assertNumElements(w, 1);
            tc.verifySubstring(w.action_tr, '2 ya da 3 yap');
            verifySays(tc, w.action_en, {2, 3});
            in.Np = 6;
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'neighbour').state, 'finding');
            in.Np = 4;
            in.m_mm = [];
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'neighbour').state, 'not_evaluated');
            tc.verifyEqual(checkOf(out, 'post_gap').state, 'not_evaluated');
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_assembly'));
            tc.assertNumElements(w, 1);
            tc.verifySubstring(w.action_tr, '2, 3, 6 ya da 9 yap');
            verifySays(tc, w.action_en, {2, 3, 6, 9});
            in = gbd.calc.defaults(S);
            [in.zs, in.zp, in.zr, in.Np, in.dar_mm] = deal(6, 10, 26, 3, []);
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'coaxial').state, 'pass');
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_assembly'));
            tc.assertNumElements(w, 1);
            % two planets keep the clearance from z_s = 2 + max(c_min m, g_post,min)/m on
            zsMin = ceil(2 + max(in.cmin * in.m_mm, in.gpostmin_mm) / in.m_mm);
            verifySays(tc, w.action_tr, {32, 'planet'});
            verifySays(tc, w.action_tr, {'güneş', 'artır', 'iki', 'planet', zsMin});
            verifySays(tc, w.action_tr, {'üç', 'azalt'});
            verifySays(tc, w.action_en, {32, 'none', 'planet', 'two', 'too close'});
            verifySays(tc, w.action_en, {'increase', 'sun', 'two', 'planet', zsMin});
            verifySays(tc, w.action_en, {'three', 'reduce', 'planet'});
            % the advice holds: that sun with two planets keeps the clearance, one tooth less does not
            [in.zs, in.zr, in.Np] = deal(zsMin, zsMin + 2 * in.zp, 2);
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual({checkOf(out, 'neighbour').state, checkOf(out, 'post_gap').state}, {'pass', 'pass'});
            [in.zs, in.zr] = deal(zsMin - 1, zsMin - 1 + 2 * in.zp);
            out = gbd.calc.planetary.compute(in);
            tc.verifyTrue(any(strcmp({checkOf(out, 'neighbour').state, checkOf(out, 'post_gap').state}, 'finding')));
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
            S0 = gbd.calc.defaults(S);
            zeroShares = S0.mission;
            zeroShares.share_pct(:) = 0;
            cases = {
                'planetary_coaxial',     'zr',   'error',   struct('zr', 95), {'artır', 'Raise'}, 96
                'planetary_neighbour',   'Np',   'warning', struct('Np', 6), {'azalt', 'Reduce'}, 3
                'planetary_kgam_needed', 'Kgam', 'warning', struct('zs', 56, 'zp', 28, 'zr', 112, 'Np', 7), ...
                    {}, [1 2]
                'planetary_undercut',    'zs',   'warning', struct('zs', 12), {'artır', 'Raise'}, 17
                'planetary_undercut',    'zp',   'warning', struct('zs', 40, 'zp', 14, 'zr', 68), ...
                    {'artır', 'Raise'}, 17
                % 25 + 97 = 122 = 2·61: only two planets assemble
                'planetary_assembly',    'Np',   'warning', struct('zs', 25, 'zr', 97), {'2 yap', 'to 2.'}, 122
                % a ring's tip given inside its base circle, 3 (18 − 2) < 54 cos 20°
                'planetary_ring_tip',    'dar_mm', 'warning', struct('zs', 6, 'zp', 6, 'zr', 18, 'dar_mm', 48), ...
                    {'artır', 'Raise'}, []
                % the design's full addendum meets the planet's root fillet; a tip past
                % 287.08 mm leaves a contact ratio below 1; one at the reference circle
                % leaves no addendum
                'planetary_ring_root_form', 'dar_mm', 'warning', struct('dar_mm', 282), {'artır', 'Raise'}, 282.5
                'planetary_ring_eps',    'dar_mm', 'warning', struct('dar_mm', 287.5), {'azalt', 'Reduce'}, [287 282.5]
                'planetary_dar_range',   'dar_mm', 'error',   struct('dar_mm', 290), {'azalt', 'Reduce'}, 288
                'calc_input_integer',    'zs',   'error',   struct('zs', 24.5), {'tam sayı', 'whole number'}, [24 25]
                'planetary_mission',     'mission', 'warning', struct('mission', zeroShares), ...
                    {'sıfırdan büyük', 'above zero'}, []
                'planetary_mission',     'mission', 'warning', struct('mission', table([1; 2], 'VariableNames', {'x'})), ...
                    {'sütunlarıyla', 'columns'}, []
                % a planet of 8 teeth at a rim of 3 modules: D_or = 3 (8 − 2.5 − 6) < 0
                'planetary_bearing_fit', 'zp',   'warning', struct('zs', 60, 'zp', 8, 'zr', 76), ...
                    {'artır', 'Raise'}, 9
                'planetary_strength',    'b_mm', 'warning', struct('Ts_Nm', 1500), {'artır', 'Raise'}, []
                % 120.64 m/s at m 3: at most 3·100/120.64 = 2.4868, rounded down to 2.48
                'planetary_v_sp',        'm_mm', 'warning', struct('ns_rpm', 40000), {'azalt', 'Reduce'}, 2.48
                % at the smallest module, 0.5 mm: 3.0159 m/s against 1 m/s would need a
                % module of 0.16 mm, so the advice turns to the speed, 6000/3.0159 = 1989.4,
                % 1980 in round numbers
                'planetary_v_sp',        'ns_rpm', 'warning', struct('m_mm', 0.5, 'vmax_ms', 1), ...
                    {'azalt', 'Reduce'}, 1980
                'planetary_bearing_life', 'b_mm', 'warning', struct('Ts_Nm', 2000), {'artır', 'Raise'}, []
                'planetary_bearing_centrifugal', 'mplanet_kg', 'warning', struct('Ts_Nm', 30, 'ns_rpm', 30000), ...
                    {'azalt', 'reduce'}, []
                'planetary_s0',          'b_mm', 'warning', struct('Ts_Nm', 2000, 's0min', 5), {'artır', 'Raise'}, []
                % on a design's own set: the load sharing factor of the design's table
                'planetary_fc_design',   'brgDw', 'info',   struct('Kgam', 1.05), {}, []
                };
            for k = 1:size(cases, 1)
                [code, field, severity, set, direction, limits] = cases{k, :};
                in = gbd.calc.defaults(S);
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                out = gbd.calc.planetary.compute(in);
                gbd.calc.validateOut(out, S);
                w = out.warnings(strcmp({out.warnings.code}, code) & strcmp({out.warnings.field}, field));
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
            life = checkOf(out, 'L10_mis').value;
            verifySays(tc, {out.summary_tr, out.summary_en}, {life, checkOf(out, 'S_H_sp').value});
            tc.verifySubstring(out.summary_tr, gbd.ui.fmtShort(life, 'tr'));
            tc.verifySubstring(out.summary_en, gbd.ui.fmtShort(life, 'en'));
        end

        function testSummaryNamesTheValueNearestToItsLimit(tc)
            % the verdict, then the value with the smallest margin and its limit: the pitting
            % safety with the defaults, the life of the bearing when much is asked of it, a
            % root safety when its limit is high; a failed check that is no strength is
            % said as such
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            out = gbd.calc.planetary.compute(in);
            tc.verifyTrue(startsWith(out.summary_tr, 'Planet kademesi bu yükü taşır.'));
            tc.verifyTrue(startsWith(out.summary_en, 'The planetary stage carries this load.'));
            cases = {
                struct('L10req_h', 1e6),        {'ömrü', 'life'},                       'L10_mis', false
                struct('YMp', 1, 'SFmin', 5),   {'güneşin diş dibi', 'root safety factor of the sun'}, 'S_F1_sp', true
                struct('SFmin', 5),             {'planetin diş dibi', 'root safety factor of the planet'}, 'S_F2_sp', false
                struct('YNTst', 0.5),           {'kısa süreli torkta', 'at the short-time torque'}, 'S_F2_sp_st', true
                struct('gpostmin_mm', 60),      {'başka bir kontrol', 'another check has failed'}, 'S_H_sp', true};
            for k = 1:size(cases, 1)
                [set, words, id, carries] = cases{k, :};
                in = gbd.calc.defaults(S);
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                out = gbd.calc.planetary.compute(in);
                H = out.checks(ismember({out.checks.id}, [strengthIds(), {'L10_mis'}]));
                [~, at] = min([H.value] ./ [H.limit]);
                tc.verifyEqual(H(at).id, id);
                tc.verifySubstring(out.summary_tr, words{1}, id);
                tc.verifySubstring(out.summary_en, words{2}, id);
                verifySays(tc, {out.summary_tr, out.summary_en}, {H(at).value, H(at).limit}, id);
                tc.verifyEqual(contains(out.summary_tr, 'yeterince güvenli taşımaz'), ~carries, id);
            end
        end

        function testTheWidthAdvisedMeetsTheLimit(tc)
            % the least face width of an advice: entered, its check passes; a tenth less, it
            % does not. Where no width the page takes is enough, the advice is the module
            S = gbd.calc.planetary.spec();
            cases = {
                'planetary_strength',     struct('Ts_Nm', 1500),              strengthIds()
                'planetary_strength',     struct('SFmin', 5, 'SHmin', 0.5),   strengthIds()
                'planetary_bearing_life', struct('Ts_Nm', 2000),              {'L10_mis'}
                'planetary_bearing_life', struct('Ts_Nm', 2000, 'mplanet_kg', 1.5), {'L10_mis'}
                'planetary_s0',           struct('Ts_Nm', 2000, 's0min', 5),  {'s0'}};
            for k = 1:size(cases, 1)
                [code, set, ids] = cases{k, :};
                in = gbd.calc.defaults(S);
                for f = reshape(fieldnames(set), 1, [])
                    in.(f{1}) = set.(f{1});
                end
                out = gbd.calc.planetary.compute(in);
                w = out.warnings(strcmp({out.warnings.code}, code));
                tc.assertNumElements(w, 1, code);
                tc.verifyEqual(w.field, 'b_mm', code);
                b = str2double(extractBetween(w.action_en, 'to at least ', ' mm'));
                tc.verifyGreaterThan(b, in.b_mm, code);
                tc.verifyEqual(b, round(b, 3, 'significant'), code);
                failed = @(b) any(strcmp({judged(S, in, b, ids).state}, 'finding'));
                tc.verifyFalse(failed(b), sprintf('%s: %g mm', code, b));
                tc.verifyTrue(failed(0.97 * b), sprintf('%s: %g mm', code, 0.97 * b));
            end
            in = gbd.calc.defaults(S);
            in.Ts_Nm = 20000;
            out = gbd.calc.planetary.compute(in);
            for code = {'planetary_strength', 'planetary_bearing_life'}
                w = out.warnings(strcmp({out.warnings.code}, code{1}));
                tc.verifyEqual(w.field, 'm_mm', code{1});
                verifySays(tc, {w.action_tr, w.action_en}, {500}, code{1});
            end
            % where the centrifugal force of the planet governs, a larger module makes it worse:
            % the advice is a lighter planet or a lower speed
            in = gbd.calc.defaults(S);
            in.ns_rpm = 40000;
            in.vmax_ms = 200;
            out = gbd.calc.planetary.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_s0'));
            tc.verifyEqual(w.field, 'mplanet_kg');
            s0 = @(field, x) checkOf(gbd.calc.planetary.compute(setfield(in, field, x)), 's0').value;
            tc.verifyLessThan(s0('m_mm', 1.2 * in.m_mm), checkOf(out, 's0').value);
            tc.verifyGreaterThan(s0('mplanet_kg', 1), checkOf(out, 's0').value);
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
            % the advice names a count that fits and assembles: 21/24/69 at N 5 fits up to
            % four planets, but 4 does not divide 90; three do
            [in.zs, in.zp, in.zr, in.Np] = deal(21, 24, 69, 5);
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(checkOf(out, 'neighbour').state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_neighbour'));
            tc.verifySubstring(w.action_en, 'for example to 3.');
            % planets that overlap are said to, with the overlap as a positive length
            w = gbd.calc.planetary.compute(withSet(S, struct('values', struct('Np', 6)))).warnings;
            w = w(strcmp({w.code}, 'planetary_neighbour'));
            verifySays(tc, {w.msg_tr, w.msg_en}, {24, 15});
            tc.verifyFalse(contains(w.msg_en, '-'));
            in.Np = 4;
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'post_gap').state, 'pass');
        end

        function testPostGapNeedsItsAllowance(tc)
            % the tips of neighbouring planets keep at least max(0.5 m, 2 mm), whatever
            % c_min is; the design's own rules, 1 module and 15 mm, are stricter
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            [in.cmin, in.gpostmin_mm] = deal(0, 0);
            for m = [1 3 5]
                in.m_mm = m;
                c = checkOf(gbd.calc.planetary.compute(in), 'neighbour');
                tc.verifyEqual(c.limit, max(0.5 * m, 2), 'AbsTol', 1e-12, sprintf('m = %g', m));
            end
            % 24/36/96 with four planets: g = m (60 sin 45° - 38) = 4.4264 m, 2.21 mm at
            % m 0.5, clears the 2 mm; 24/38/100 does not
            [in.Np, in.m_mm] = deal(4, 0.5);
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'neighbour').state, 'pass');
            [in.zs, in.zp, in.zr] = deal(24, 38, 100);       % (62 sin 45° - 40) 0.5 = 1.92 mm
            tc.verifyEqual(rem(in.zs + in.zr, 4), 0);
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(checkOf(out, 'neighbour').value, 0.5 * (62 * sind(45) - 40), 'AbsTol', 1e-9);
            tc.verifyEqual(checkOf(out, 'neighbour').state, 'finding');
            in = gbd.calc.defaults(S);
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'neighbour').limit, 3, 'AbsTol', 1e-12);
        end

        function testSweepFindsTheNeighbourCollision(tc)
            % 24/36/96 at m 3: five planets assemble (120/5) but overlap by 8.2 mm; three run
            % clear, well below the tolerance of the polygons
            stage = struct('zs', 24, 'zp', 36, 'zr', 96, 'N', 5, 'm', 3, 'alpha_n', 20);
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyEqual(fieldnames(r)', {'ok', 'area_mm2', 'angle_deg', 'pair', 'tol_mm2'});
            tc.verifyFalse(r.ok);
            tc.verifyEqual(r.pair, 'planet-planet');
            tc.verifyGreaterThan(r.area_mm2, 1000 * r.tol_mm2);
            tc.verifyGreaterThanOrEqual(r.angle_deg, 0);
            tc.verifyLessThan(r.angle_deg, 360 / 24);
            stage.N = 3;
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyTrue(r.ok);
            tc.verifyEqual(r.pair, '');
            tc.verifyLessThan(r.area_mm2, 1e-3);
            tc.verifyLessThan(r.area_mm2, 0.3 * r.tol_mm2);
            % the same stage on the page
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            c = checkOf(gbd.calc.planetary.compute(in), 'mesh_sweep');
            tc.verifyEqual({c.state, c.value, c.limit}, {'pass', r.area_mm2, r.tol_mm2});
            in.Np = 5;
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'mesh_sweep').state, 'finding');
            in.Np = 7;                                      % does not assemble: no sweep
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'mesh_sweep').state, 'not_evaluated');
        end

        function testSweepPassesEveryCorrectStage(tc)
            % stages that assemble and leave their planets apart: the overlap of touching
            % flanks stays clearly below the tolerance, at unequal phases of the planets
            % (25/35/95 with 4: a quarter pitch between their meshes with the sun), odd and
            % even planets, an undercut sun or planet, other modules and pressure angles
            cases = [27 45 117 3 3 20; 25 35 95 4 3 20; 26 37 100 3 3 20; 27 45 117 3 0.5 20; ...
                27 45 117 3 10 20; 39 31 101 5 2.25 20; 8 40 88 2 3 20; 6 6 18 3 3 20; ...
                40 14 68 3 3 20; 100 100 300 4 1 20; 36 24 84 3 4 25; 24 36 96 3 3 14.5; 24 36 96 3 3 30];
            for c = cases.'
                stage = struct('zs', c(1), 'zp', c(2), 'zr', c(3), 'N', c(4), 'm', c(5), 'alpha_n', c(6));
                r = gbd.calc.planetary.meshSweep(stage);
                what = mat2str(c.');
                tc.verifyTrue(r.ok, what);
                tc.verifyLessThan(r.area_mm2, 0.3 * r.tol_mm2, what);
            end
            % the phase matters: 25/36/97 with 3 planets, (25 + 97)/3 = 40 2/3, leaves the
            % planets a third of a pitch out of the ring's spaces
            r = gbd.calc.planetary.meshSweep(struct('zs', 25, 'zp', 36, 'zr', 97, 'N', 3, 'm', 3, 'alpha_n', 20));
            tc.verifyEqual(r.pair, 'planet-ring');
            tc.verifyGreaterThan(r.area_mm2, 100 * r.tol_mm2);
        end

        function testSweepFindsAWrongTooth(tc)
            % profile shifts that keep both meshes free of backlash, x_r - x_p = x_s + x_p, run
            % clear; a ring whose spaces are thinner by 0.05 module of shift does not
            stage = struct('zs', 24, 'zp', 36, 'zr', 96, 'N', 3, 'm', 3, 'alpha_n', 20, 'x', [0.2 0.1 0.4]);
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyTrue(r.ok);
            tc.verifyLessThan(r.area_mm2, 0.3 * r.tol_mm2);
            stage.x(3) = 0.35;
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyEqual(r.pair, 'planet-ring');
            tc.verifyGreaterThan(r.area_mm2, 100 * r.tol_mm2);
            % one tooth more on the ring than on a coaxial stage, 24/35/95: with x_s = x_p = 0
            % the centre distance of the sun mesh and the shift the ring needs for it
            p = struct('z1', 35, 'z2', 95, 'mn', 3, 'alpha_n', 20, 'beta', 0, 'b', 10, 'x1', 0, 'x2', 0, ...
                'internal', true, 'haP', 1, 'hfP', 1.25, 'rhofP', 0.38, 'aw', 88.5, 'da1', [], 'da2', []);
            G = gbd.calc.gearpair.geometry(p);
            stage = struct('zs', 24, 'zp', 35, 'zr', 95, 'N', 7, 'm', 3, 'alpha_n', 20, 'x', [0 0 G.xsum_aw]);
            stage.N = 1;                                    % one planet always assembles
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyTrue(r.ok);
            % shifts without a working centre distance: no numbers, not ok
            stage.x = [-3 -3 0];
            r = gbd.calc.planetary.meshSweep(stage);
            tc.verifyFalse(r.ok);
            tc.verifyTrue(isnan(r.area_mm2));
        end

        function testSweepOfTheDesignsSeesTheRingTipInTheRoot(tc)
            % the search takes rings with a full addendum, whose tip enters the planet's
            % root fillet a little: the ring_root_form check already finds it, and the sweep,
            % which builds the teeth, sees the overlap (that of M4, at m 2, is below its
            % tolerance); the sweep adds no finding to a design that has none, and the shorter
            % teeth of the ring that is made clear it
            S = gbd.calc.planetary.spec();
            for code = {'M1', 'M2', 'M4'}
                sets = gbd.calc.planetary.designSets(designCase(code{1}));
                for k = 1:numel(sets)
                    what = sprintf('%s %d', code{1}, k);
                    in = withSet(S, sets(k));
                    in.dar_mm = in.m_mm * (in.zr - 2);
                    out = gbd.calc.planetary.compute(in);
                    c = checkOf(out, 'mesh_sweep');
                    tc.verifyEqual(checkOf(out, 'ring_root_form').state, 'finding', what);
                    if ~strcmp(code{1}, 'M4')
                        tc.verifyEqual(c.state, 'finding', what);
                    end
                    tc.verifyLessThan(c.value, 1e-3 * in.m_mm^2, what);
                    tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_mesh_sweep')), what);
                    in.dar_mm = [];
                    out = gbd.calc.planetary.compute(in);
                    tc.verifyEmpty(out.checks(strcmp({out.checks.state}, 'finding')), what);
                    tc.verifyLessThan(checkOf(out, 'mesh_sweep').value, 0.3 * checkOf(out, 'mesh_sweep').limit, what);
                end
            end
        end

        function testSweepIsQuick(tc)
            stage = struct('zs', 39, 'zp', 31, 'zr', 101, 'N', 5, 'm', 2.25, 'alpha_n', 20);
            gbd.calc.planetary.meshSweep(stage);
            t = tic;
            gbd.calc.planetary.meshSweep(stage);
            tc.verifyLessThan(toc(t), 10);     % only a runaway trips it
        end

        function testKgamFromTheDesignTable(tc)
            % an empty load sharing factor takes the design's table for 3, 4 and 5
            % planets (gbd.arch.stage.loadSharing); another planet count needs a value
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.Kgam = [];
            expected = [1.05, 1.15, 1.19];
            for N = 3:5
                in.Np = N;
                out = gbd.calc.planetary.compute(in);
                tc.verifyEqual(rowValue(out, 'Kgam_used'), expected(N - 2), 'AbsTol', 1e-12, sprintf('N = %d', N));
                tc.verifyEmpty(warningsOn(out, 'Kgam'), sprintf('N = %d', N));
            end
            r = out.rows(strcmp({out.rows.id}, 'Kgam_used'));
            verifySays(tc, r.source, {'NASA TM-105651', 'AGMA 6123-C16'});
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
            % its source is then the standard's own, not the design's table
            r = out.rows(strcmp({out.rows.id}, 'Kgam_used'));
            tc.verifyEqual(r.source, 'ISO 6336-1:2019, 4.2.1');
        end

        function testRollerFcFollowsIsoTr1281(tc)
            % f_c of a radial roller bearing by ISO/TR 1281-1:2021, 6.5, (34) with λν = 0.83
            % (Table 2): against check values of ISO 281:2007, Table 7, which is computed
            % from it and rounds to 0.1 (the relation runs up to 0.09 below the table)
            S = gbd.calc.planetary.spec();
            check = [0.06 76.9; 0.10 84.2; 0.16 88.5; 0.19 88.8; 0.25 87.0; 0.29 84.5];
            for k = 1:size(check, 1)
                in = gbd.calc.defaults(S);
                in.brgDw = check(k, 1) / (1 + check(k, 1));       % γ = D_w/D_pw = r/(1 − r)
                out = gbd.calc.planetary.compute(in);
                gbd.calc.validateOut(out, S);
                tc.verifyEqual(rowValue(out, 'gamma_brg'), check(k, 1), 'RelTol', 1e-12);
                tc.verifyEqual(rowValue(out, 'fc'), check(k, 2), 'AbsTol', 0.1, sprintf('γ = %g', check(k, 1)));
            end
            % the range of D_w/D_or keeps γ inside Table 7 (0.01 to 0.3)
            d = S.inputs(strcmp({S.inputs.id}, 'brgDw'));
            tc.verifyGreaterThanOrEqual(d.lo / (1 - d.lo), 0.01);
            tc.verifyLessThanOrEqual(d.hi / (1 - d.hi), 0.3);
            % C scales by f_c/88 and both lives by (f_c/88)^(10/3) from the legacy model
            in = gbd.calc.defaults(S);
            out = gbd.calc.planetary.compute(in);
            st = planet_stage(in.zs, in.zp, in.zr, in.Np, in.m_mm, in.b_mm, in.Ts_Nm, in.ns_rpm, ...
                gbd.calc.planetary.legacyInputs(in));
            k = rowValue(out, 'fc') / 88;
            tc.verifyEqual(rowValue(out, 'C'), st.brg.C * k, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'L10_100'), st.brg.L10_100 * k^(10/3), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'L10_mis'), st.brg.L10_mission * k^(10/3), 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'C0'), st.brg.C0, 'RelTol', 1e-12);
            % the note on the design's flat 88 shows on a design's own set only (the load
            % sharing factor given, the design's table value, and the mass from the
            % geometry), not on a stage of the user's
            tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_fc_design')));
            for kgam = [1.3, 1.05]
                in.Kgam = kgam;
                out = gbd.calc.planetary.compute(in);
                w = out.warnings(strcmp({out.warnings.code}, 'planetary_fc_design'));
                tc.verifyNumElements(w, double(kgam == 1.05), sprintf('K_gamma = %g', kgam));
            end
            % it names both lives, that of this page and that of the design's trace, and why
            life = rowValue(out, 'L10_mis');
            verifySays(tc, {w.msg_tr, w.msg_en}, {life, life / (rowValue(out, 'fc') / 88)^(10/3), ...
                88, rowValue(out, 'fc'), 0.16});
            in.mplanet_kg = 2;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_fc_design')), 'mass given');
            % the f_c source stays on its row
            r = out.rows(strcmp({out.rows.id}, 'fc'));
            tc.verifySubstring(r.source, 'ISO/TR 1281-1:2021');
        end

        function testRingInsideItsBaseCircle(tc)
            % Lynwander's 6/6/18 stage (pp. 312-313) has a ring of 18 teeth. Cut with a full
            % addendum, its tip circle m (z_r − 2) = 16 m lies inside its base circle
            % m z_r cos α_n = 16.91 m, where no involute exists (ISO 21771-1:2024, 4.4.2):
            % z_r ≥ 2/(1 − cos α_n), 34 at 20° and 63 at 14.5°. The planet-ring mesh is then
            % not rated, no row carries a complex value, and the page shows the result.
            % The tip is given: left empty it is shortened from the full addendum to clear
            % the planet's root, which also puts it outside the base circle.
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.zs = 6;
            in.zp = 6;
            in.zr = 18;
            in.Np = 3;
            in.dar_mm = 3 * 16;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyTrue(all(arrayfun(@(r) isreal(r.value), out.rows)), 'complex row');
            c = checkOf(out, 'ring_tip');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.value, 3 * 16, 'AbsTol', 1e-12);
            tc.verifyEqual(c.limit, 3 * 18 * cosd(20), 'AbsTol', 1e-12);
            tc.verifyEqual(rowValue(out, 'd_br'), 3 * 18 * cosd(20), 'AbsTol', 1e-12);
            for id = strengthIds()
                if endsWith(id{1}, {'_pr', '_pr_st'})
                    c = checkOf(out, id{1});
                    tc.verifyEqual(c.state, 'not_evaluated', id{1});
                    tc.verifyEqual(c.reason_en, gbd.ui.str('planetary_reason_ring_tip', 'en'), id{1});
                end
            end
            tc.verifyFalse(any(strcmp({out.rows.id}, 'eps_alpha_pr')));
            % the advice: the ring's tip that clears the planet's root, d_Na,r = sqrt((2 a
            % sin α)² + d_b,r²) for an undercut planet (its involute reaches its base circle)
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_ring_tip'));
            tc.verifyEqual(w.field, 'dar_mm');
            dNa = sqrt((2 * 18 * sind(20))^2 + (54 * cosd(20))^2);
            tc.verifySubstring(w.action_en, gbd.ui.fmt(ceil(10 * dNa) / 10, 'en'));
            % an empty tip clears the planet's root too
            verifySays(tc, w.action_tr, {'planet', 'diş dibi'});
            verifySays(tc, w.action_en, {'planet', 'root'});
            in.dar_mm = [];
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'ring_tip').state, 'pass');
            in.dar_mm = 3 * 16;
            % at 14.5°
            in.zs = 18;
            in.zp = 18;
            in.zr = 54;
            in.alphan_deg = 14.5;
            in.dar_mm = 3 * 52;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyTrue(all(arrayfun(@(r) isreal(r.value), out.rows)), 'complex row at 14.5°');
            tc.verifyEqual(checkOf(out, 'ring_tip').state, 'finding');
            % with a full addendum 34 teeth pass at 20°, 33 do not
            in = gbd.calc.defaults(S);
            [in.zs, in.zp, in.zr, in.Np, in.dar_mm] = deal(10, 12, 34, 2, 3 * 32);
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'ring_tip').state, 'pass');
            [in.zs, in.zp, in.zr, in.Np, in.dar_mm] = deal(9, 12, 33, 3, 3 * 31);
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'ring_tip').state, 'finding');
            % the page builds and shows the 6/6/18 stage
            in = gbd.calc.defaults(S);
            [in.zs, in.zp, in.zr, in.Np, in.dar_mm] = deal(6, 6, 18, 3, 3 * 16);
            T = gbd.tools.catalog('All');
            ctx = StubContext();
            fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
            tc.addTeardown(@() delete(fig));
            g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
            P = gbd.tools.CalcPage(uipanel(g, 'BorderType', 'none'), ctx, T(strcmp({T.id}, 'calc.planetary')));
            setInputs(P, in);
            compute(P);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyNotEmpty(P.Out);
            tc.verifySize(P.ResultsTable.Data, [numel(P.Out.rows) 5]);
        end

        function testRingTipKeepsClearOfThePlanetRoot(tc)
            % The default stage, 24/36/96 at m 3: an unshifted ring with a full addendum,
            % d_a,r = 282 mm, meets the root fillet of the planet the ISO 53 A rack cut. On
            % the line of action from the planet's base tangent point (ISO 21771-1:2024):
            % a = 90 mm, T = a sin α; the root form point g_Ff = (d sin α − 2 m (h_fP −
            % ρ_fP (1 − sin α))/sin α)/2 ((256)); the start of contact g_f = e_r − T ((101));
            % the ring's tip that meets the root form point d_Na,r = sqrt((2 (T + g_Ff))² +
            % d_b,r²) ((82), (89)), 282.48 mm. The ring that is made starts the contact on a
            % radius 0.025 m larger than the planet's root form circle (Colbourne 1990, (12)):
            % 282.71 mm.
            S = gbd.calc.planetary.spec();
            T = 90 * sind(20);
            gFf = (108 * sind(20) - 6 * (1.25 - 0.38 * (1 - sind(20))) / sind(20)) / 2;
            dbr = 288 * cosd(20);
            dNa = sqrt((2 * (T + gFf))^2 + dbr^2);
            tc.verifyEqual(dNa, 282.48, 'AbsTol', 0.01);
            gf = @(da) sqrt((da / 2)^2 - (dbr / 2)^2) - T;
            rb = 54 * cosd(20);
            g1 = sqrt((hypot(rb, gFf) + 0.075)^2 - rb^2);
            % left empty: the full addendum shortened to that diameter, rounded up to 0.01 mm;
            % the stage passes, and the summary says how much shorter the teeth are
            in = gbd.calc.defaults(S);
            out = gbd.calc.planetary.compute(in);
            dar = ceil(sqrt((2 * (T + g1))^2 + dbr^2) * 100) / 100;
            tc.verifyEqual(dar, 282.71, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'd_ar'), dar, 'AbsTol', 1e-9);
            verifySays(tc, {out.summary_tr, out.summary_en}, {0.355, 282.71, 'planet', struct('tr', 'halka', 'en', 'ring')});
            tc.verifySubstring(out.summary_tr, 'kısa yapılır');
            tc.verifySubstring(out.summary_en, 'mm shorter');
            tc.verifyEqual(rowValue(out, 'dNa_r'), dNa, 'RelTol', 1e-9);
            c = checkOf(out, 'ring_root_form');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyEqual(c.value, gf(dar), 'AbsTol', 1e-9);
            tc.verifyEqual(c.limit, gFf, 'AbsTol', 1e-9);
            % the planet-ring mesh rated with that tip: its contact ratio by (94), (113)
            % and Z_eps = sqrt((4 − eps_alpha)/3) of a spur pair (ISO 6336-2:2019, (29))
            e1 = sqrt(57^2 - (108 * cosd(20) / 2)^2);
            eps = (e1 - sqrt((dar / 2)^2 - (dbr / 2)^2) + T) / (pi * 3 * cosd(20));
            tc.verifyEqual(rowValue(out, 'eps_alpha_pr'), eps, 'RelTol', 1e-9);
            tc.verifyEqual(rowValue(out, 'Z_eps_pr'), sqrt((4 - eps) / 3), 'RelTol', 1e-9);
            % the design's full addendum: a finding, the mesh's checks not evaluated, its
            % rows kept for information
            in.dar_mm = 282;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            c = checkOf(out, 'ring_root_form');
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.value, gf(282), 'AbsTol', 1e-9);
            for id = strengthIds()
                if endsWith(id{1}, {'_pr', '_pr_st'})
                    c = checkOf(out, id{1});
                    tc.verifyEqual(c.state, 'not_evaluated', id{1});
                    tc.verifyEqual(c.reason_en, gbd.ui.str('planetary_reason_ring_root_form', 'en'), id{1});
                    tc.verifyTrue(isfinite(rowValue(out, id{1})), [id{1} ': the row stays']);
                end
            end
            tc.verifyTrue(isnan(out.headline.value));
            tc.verifyEqual(out.headline.state, 'finding');
            w = warningsOn(out, 'dar_mm');
            tc.verifyEqual(w.code, 'planetary_ring_root_form');
            in.dar_mm = ceil(10 * dNa) / 10;
            tc.verifySubstring(w.action_en, gbd.ui.fmt(in.dar_mm, 'en'));
            tc.verifyEqual(checkOf(gbd.calc.planetary.compute(in), 'ring_root_form').state, 'pass');
            % the gear pair calculator gives the same limit for the same mesh
            G = gbd.calc.gearpair.spec();
            gin = gbd.calc.defaults(G);
            [gin.pair_type, gin.z1, gin.z2, gin.mn_mm, gin.beta_deg, gin.x1, gin.x2, gin.da2_mm] = ...
                deal('internal', 36, 96, 3, 0, 0, 0, 282);
            gout = gbd.calc.gearpair.compute(gin);
            gw = gout.warnings(strcmp({gout.warnings.code}, 'gearpair_interference'));
            tc.verifyNumElements(gw, 1);
            tc.verifySubstring(gw.action_en, gbd.ui.fmt(dNa, 'en', 'Round', 'up'));
        end

        function testTheStudysRingIsMadeWithShorterTeeth(tc)
            % A stage with 39/31/101 teeth at m 2.25, as the study had it before the bearing life
            % counted the tilt. By hand (ISO 21771-1:2024, (79), (82), (89), (101), (256)):
            % a = 78.75 mm, T = a sin α = 26.934 mm; with its full addendum, d_a,r = 222.75 mm,
            % the ring's tip starts the contact at g_f = 4.752 mm on the planet's flank, whose
            % involute starts at g_Ff = 5.350 mm: interference, cleared from d_Na,r = 223.09 mm
            % on. The ring that is made starts the contact 0.025 m above that point (Colbourne
            % 1990, (12)): 223.29 mm, 0.27 mm off the addendum, contact ratio 1.770 in place of
            % 1.911. Z_eps = sqrt((4 - eps)/3) lowers the pitting safety with it.
            res = designCase('M1');
            tc.verifyEqual(gbd.calc.planetary.ringTip(31, 101, 2.25, 20), 223.29, 'AbsTol', 1e-9);
            sets = gbd.calc.planetary.designSets(res);
            tc.verifyEmpty(sets(1).values.dar_mm);
            in = withSet(gbd.calc.planetary.spec(), sets(1));
            [in.zs, in.zp, in.zr, in.m_mm] = deal(39, 31, 101, 2.25);
            made = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(made, 'd_ar'), 223.29, 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(made, 'eps_alpha_pr'), 1.770, 'AbsTol', 1e-3);
            tc.verifySubstring(made.summary_en, 'The teeth of the ring are made 0.27 mm shorter');
            % the ring of the design, whatever its teeth: made without a finding, and the design
            % result says the same as the page
            own = withSet(gbd.calc.planetary.spec(), sets(1));
            made = gbd.calc.planetary.compute(own);
            tc.verifyEmpty(made.checks(strcmp({made.checks.state}, 'finding')));
            R = gbd.calc.planetary.madeRing(res);
            tc.verifyNumElements(R, 1);
            da = gbd.calc.planetary.ringTip(own.zp, own.zr, own.m_mm, own.alphan_deg);
            full = own.m_mm * (own.zr - 2);
            tc.verifyEqual([R.da_full, R.da, R.cut], [full, da, (da - full) / 2], 'AbsTol', 1e-9);
            tc.verifyEqual(rowValue(made, 'd_ar'), da, 'AbsTol', 1e-9);
            tc.verifyEqual([R.SH_full, R.SH, R.SF], [traceValue(res, 'stage2', 'S_H,pr'), ...
                checkOf(made, 'S_H_pr').value, min(rowValue(made, 'S_F1_pr'), rowValue(made, 'S_F2_pr'))], 'RelTol', 1e-12);
            own.dar_mm = full;
            eps = [rowValue(gbd.calc.planetary.compute(own), 'eps_alpha_pr'), rowValue(made, 'eps_alpha_pr')];
            tc.verifyEqual(R.SH / R.SH_full, sqrt((4 - eps(1)) / (4 - eps(2))), 'RelTol', 1e-9);
            tc.verifyEqual(gbd.report.ringText(res, 'tr'), sprintf(['Halka dişlinin dişleri %s mm kısa yapılır. ' ...
                'Tam boyda olsalar uçları planetin diş dibine sürterdi. ' ...
                'Bu dişlerle halkanın çukurlaşma emniyet katsayısı %s, en az 1,2 olmalı.'], ...
                gbd.ui.fmt(R.cut, 'tr'), gbd.ui.fmt(R.SH, 'tr', 'Significant', 3)));
            tc.verifySubstring(gbd.report.ringText(res, 'en'), ...
                sprintf('are made %s mm shorter', gbd.ui.fmt(R.cut, 'en')));
            % a ring entered with its full addendum: the page gives the size that clears it
            in.dar_mm = 222.75;
            out = gbd.calc.planetary.compute(in);
            c = checkOf(out, 'ring_root_form');
            tc.verifyEqual([c.value, c.limit], [4.752, 5.350], 'AbsTol', 1e-3);
            w = warningsOn(out, 'dar_mm');
            tc.verifyEqual(w.code, 'planetary_ring_root_form');
            tc.verifySubstring(w.action_en, 'to at least 223.1 mm. The teeth of the ring are then 0.175 mm shorter');
            tc.verifySubstring(w.action_tr, 'en az 223,1 mm olmalı. Halkanın dişleri o zaman 0,175 mm kısalır');
        end

        function testRingTextOnlyWhereARingIsMadeShorter(tc)
            % M0 and M3 have no ring gear; M2 has two, a line for each with its stage; no
            % result, no text
            for code = {'M0', 'M3'}
                tc.verifyEmpty(gbd.calc.planetary.madeRing(designCase(code{1})), code{1});
                tc.verifyEqual(gbd.report.ringText(designCase(code{1}), 'tr'), '', code{1});
            end
            tc.verifyEqual(gbd.report.ringText([], 'tr'), '');
            R = gbd.calc.planetary.madeRing(designCase('M2'));
            tc.verifyNumElements(R, 2);
            tc.verifyGreaterThan([R.SH], [R.SH_min]);
            tc.verifyLessThan([R.SH], [R.SH_full]);
            line = splitlines(string(gbd.report.ringText(designCase('M2'), 'en')));
            tc.verifyNumElements(line, 2);
            tc.verifyTrue(startsWith(line(2), R(2).label_en));
        end

        function testBearingLifeAdviceFollowsTheGoverningLoad(tc)
            % C grows with b^(7/9) and, with the mass from the geometry, F_c with b: when the
            % centrifugal load governs, a wider face shortens the life and the advice turns to
            % the planet's mass; when the gear load governs, a wider face helps
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            in.Ts_Nm = 30;
            in.ns_rpm = 30000;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(warningsOn(out, 'mplanet_kg').code, 'planetary_bearing_centrifugal');
            tc.verifyEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_bearing_life')));
            wider = in;
            wider.b_mm = 2 * in.b_mm;
            tc.verifyLessThan(rowValue(gbd.calc.planetary.compute(wider), 'L10_mis'), rowValue(out, 'L10_mis'));
            lighter = in;
            lighter.mplanet_kg = rowValue(out, 'm_planet') / 2;
            tc.verifyGreaterThan(rowValue(gbd.calc.planetary.compute(lighter), 'L10_mis'), rowValue(out, 'L10_mis'));
            in = gbd.calc.defaults(S);
            in.Ts_Nm = 2000;
            out = gbd.calc.planetary.compute(in);
            tc.verifyEqual(checkOf(out, 'L10_mis').state, 'finding');
            tc.verifyNotEmpty(out.warnings(strcmp({out.warnings.code}, 'planetary_bearing_life')));
            wider = in;
            wider.b_mm = 1.5 * in.b_mm;
            tc.verifyGreaterThan(rowValue(gbd.calc.planetary.compute(wider), 'L10_mis'), rowValue(out, 'L10_mis'));
        end

        function testLegacyInputsTakeEveryInput(tc)
            % every input of the page reaches its field of the legacy inputs; the time
            % shares of the mission are taken as parts of their sum
            S = gbd.calc.planetary.spec();
            p = gbd.calc.defaults(S);
            names = {'alphan_deg', 'Kst', 'KA', 'Kv', 'KHb', 'KHa', 'ZE', 'ZLvR', 'fZCa', ...
                'sHlim_MPa', 'sFlim_MPa', 'sHlimR_MPa', 'sFlimR_MPa', 'ZNTst', ...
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
                'f.fZCa', 'f.sHlim1', 'f.sFlim1', 'ring_sHlim', 'ring_sFlim', ...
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
            % a life factor given holds for all gears, an empty one is taken from the mission
            p.ZNT = 0.91;
            p.YNT = [];
            tc.verifyEqual(gbd.calc.planetary.legacyInputs(p).life_entered, [0.91 NaN]);
            tc.verifyEqual(in.N_list, 7);
            tc.verifyEqual(in.Kgam, 1.42);
            tc.verifyEqual(in.mission, [0.25 1; 0.75 0.4], 'AbsTol', 1e-15);
            % the one field the legacy stage reads that is not on the page, from the design
            base = exampleInputs();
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

        function testThinPlanetRimTakesTheRimFactor(tc)
            % the planet's bore is the bearing's outer race: its rim h_rim below the root
            % circle against the tooth depth 2.25 m gives Y_B = 1.6 ln(2.242 h_t/s_R) for
            % 0.5 <= s_R/h_t < 1.2 (ISO 6336-3:2019, (68)) on the planet's root stress in
            % both meshes, rated and static; the design's rim of 3 modules keeps Y_B = 1
            S = gbd.calc.planetary.spec();
            in = gbd.calc.defaults(S);
            base = gbd.calc.planetary.compute(in);
            tc.verifyEqual(rowValue(base, 'sR_ht'), 3 / 2.25, 'RelTol', 1e-12);
            tc.verifyEqual(rowValue(base, 'Y_B'), 1);
            tc.verifyEqual(checkOf(base, 'rim').state, 'pass');
            in.rim = 2;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            YB = 1.6 * log(2.242 * 2.25 / 2);
            tc.verifyEqual(rowValue(out, 'Y_B'), YB, 'RelTol', 1e-12);
            % 24 sun teeth, 36 planet teeth: the planet is gear 2 of the sun-planet mesh
            % and gear 1 of the planet-ring mesh; the sun and the ring keep their values
            for id = {'S_F2_sp', 'S_F2_sp_st', 'S_F1_pr', 'S_F1_pr_st'}
                tc.verifyEqual(rowValue(out, id{1}), rowValue(base, id{1}) / YB, 'RelTol', 1e-12, id{1});
            end
            for id = {'sigma_F2_sp', 'sigma_F1_pr'}
                tc.verifyEqual(rowValue(out, id{1}), rowValue(base, id{1}) * YB, 'RelTol', 1e-12, id{1});
            end
            for id = {'S_F1_sp', 'S_F1_sp_st', 'S_F2_pr', 'S_F2_pr_st', 'S_H_sp', 'S_H_pr'}
                tc.verifyEqual(rowValue(out, id{1}), rowValue(base, id{1}), id{1});
            end
            % a rim of 1 module, s_R/h_t = 0.44: outside (68), the planet's root is not rated
            in.rim = 1;
            out = gbd.calc.planetary.compute(in);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'rim').state, 'finding');
            for id = {'S_F2_sp', 'S_F2_sp_st', 'S_F1_pr', 'S_F1_pr_st'}
                c = checkOf(out, id{1});
                tc.verifyEqual(c.state, 'not_evaluated', id{1});
                verifySays(tc, c.reason_en, {68, 0.444, 0.5}, id{1});
            end
            tc.verifyEqual(checkOf(out, 'S_F1_sp').state, 'pass');
            w = out.warnings(strcmp({out.warnings.code}, 'planetary_rim'));
            tc.verifyNumElements(w, 1);
            tc.verifyEqual(w.field, 'rim');
            tc.verifySubstring(w.action_en, 'Raise');
            tc.verifySubstring(w.action_en, '1.13');                     % 1.125 rounded up
            % there the Y_B row and the planet's rows still show (68) outside its range:
            % the scope says so (a known limit), and that the rim check flags it
            tc.verifyEqual(rowValue(out, 'Y_B'), 1.6 * log(2.242 * 2.25), 'RelTol', 1e-12);
            verifySays(tc, strjoin(S.panels.scope_en, ' '), {'ISO 6336-3', 0.5, 68, 'none'});
            verifySays(tc, strjoin(S.panels.scope_tr, ' '), {'ISO 6336-3', 0.5, 68, 'geçerli', 'yok'});
        end

        function testFormulasRateTheRootAsTheCodeDoes(tc)
            % the formula panel has one S_F relation, with Y_X and without Y_B: Y_B is a
            % factor of the planet's σF (the σF row holds it), and Y_X has its floor 0.8
            % as gbd.calc.shared.sizeFactor
            S = gbd.calc.planetary.spec();
            for lang = {'tr', 'en'}
                F = S.panels.(['formulas_' lang{1}]);
                sf = F(contains(F, 'S_F ='));
                tc.verifyNumElements(sf, 1, lang{1});
                tc.verifySubstring(sf{1}, '\frac{2\,\sigma_{Flim} Y_{NT} Y_M Y_X}{\sigma_F}', lang{1});
                tc.verifyFalse(contains(sf{1}, '\sigma_F\,Y_{B'), lang{1});
                yx = struct('tr', 'Y_X = \max(1{,}05 - 0{,}01\,m,\ 0{,}8)', ...
                    'en', 'Y_X = \max(1.05 - 0.01\,m,\ 0.8)');
                tc.verifySubstring(sf{1}, yx.(lang{1}), lang{1});
                sigma = F(contains(F, '\sigma_F = '));
                tc.verifyNumElements(sigma, 1, lang{1});
                tc.verifySubstring(sigma{1}, 'Y_\varepsilon Y_B K_A', lang{1});
            end
        end

        function testStudyStageReproducesTheTrace(tc)
            res = designCase('M1');
            S = gbd.calc.planetary.spec();
            sets = gbd.calc.planetary.designSets(res);
            tc.verifyNumElements(sets, 1);
            set = sets(1);
            tc.verifyEqual(set.entry.zs, 'stage2');
            tc.verifyEqual(set.entry.brgDw, 'layout.bearings');
            set.values.dar_mm = set.values.m_mm * (set.values.zr - 2);     % the ring of the search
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
            bearing = {'C0', 'C_0'; 'F_gear', 'F_gear'; 'F_c', 'F_c'; 'P100', 'P_100'; ...
                's0', 's_0'; 'DN', 'DN_planet'; 'D_w', 'D_w'; 'd_pin', 'd_pin'; 'L_w', 'L_w'};
            for j = 1:size(bearing, 1)
                tc.verifyEqual(rowValue(out, bearing{j, 1}), traceValue(res, set.entry.brgDw, bearing{j, 2}), ...
                    'RelTol', 1e-9, bearing{j, 1});
            end
            % the design rates its planet bearing with a flat f_c = 88; this tool takes f_c at
            % the bearing's own γ = 0.138/0.862 = 0.16009, 88.4854 (Table 7: 88.5 at 0.16),
            % 0.55 % more: C × 1.005516, L_10 × 1.018505
            fc = rowValue(out, 'fc');
            tc.verifyEqual(fc, 88.485394, 'AbsTol', 1e-6);
            k = fc / 88;
            tc.verifyEqual(rowValue(out, 'C'), traceValue(res, set.entry.brgDw, 'C') * k, 'RelTol', 1e-9);
            for j = {'L10_100', 'L_10,100'; 'L10_mis', 'L_10,mis'}'
                tc.verifyEqual(rowValue(out, j{1}), traceValue(res, set.entry.brgDw, j{2}) * k^(10/3), ...
                    'RelTol', 1e-9, j{1});
            end
            tc.verifyEqual(warningsOn(out, 'brgDw').code, 'planetary_fc_design');
            % the how-to says that the bearing's C and lives differ from the trace
            line = S.panels.howto_en(contains(S.panels.howto_en, 'fc'));
            tc.verifyNumElements(line, 1);
            verifySays(tc, line{1}, {'Take from the design', 'planet', 'bearing', 'life', 88});
            line = S.panels.howto_tr(contains(S.panels.howto_tr, 'fc'));
            tc.verifyNumElements(line, 1);
            verifySays(tc, line{1}, {'Tasarımdan al', 'planet rulmanı', 'ömür', 88});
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
                    v = sets(k).values;
                    sets(k).values.dar_mm = v.m_mm * (v.zr - 2);           % the ring of the search
                    out = gbd.calc.planetary.compute(withSet(S, sets(k)));
                    gbd.calc.validateOut(out, S);
                    ref = P.planetary(k).ref;
                    tc.verifyEqual(rowValue(out, 'S_H_sp'), ref.r_sp.S_H, 'RelTol', 1e-9, [what ' S_H_sp']);
                    % both have the size factor Y_X, below 1 above a module of 5 mm
                    tc.verifyEqual(rowValue(out, 'S_F1_pr'), ref.r_pr.S_F1, 'RelTol', 1e-9, [what ' S_F1_pr']);
                    ratio = rowValue(out, 'fc') / 88;      % the design's flat f_c is 88
                    tc.verifyEqual(rowValue(out, 'L10_mis'), ref.brg.L10_mission * ratio^(10/3), 'RelTol', 1e-9, ...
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

function c = judged(S, in, b, ids)
% The checks ids of the stage in at the face width b.
in.b_mm = b;
out = gbd.calc.planetary.compute(in);
gbd.calc.validateOut(out, S);
c = out.checks(ismember({out.checks.id}, ids));
end
