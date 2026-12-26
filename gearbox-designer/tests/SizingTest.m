classdef SizingTest < matlab.unittest.TestCase
    %SIZINGTEST The sizes the app gives the parts around the gears (gbd.size): shafts, rings,
    %   clearance classes, oil. The expected values are worked out here by hand or with the
    %   closed formula, not with the functions under test. The oil lines are in LubeCalcTest, the
    %   propeller flange and the splined hubs in CadPartPlanTest.

    methods (Test)

        % ---- the shafts
        function testAShaftIsBuiltInTheDiametersItWasGiven(tc)
            in = struct('shaft_d0_stage1', 20, 'shaft_d0_prop', 40, 'shaft_bore', 0.6);
            tc.verifyEqual(gbd.arch.layout.forShaft(in, 'mid'), in);
            in.sized = struct('mid', [70 52]);
            out = gbd.arch.layout.forShaft(in, 'mid');
            tc.verifyEqual([out.shaft_d0_stage1, out.shaft_d0_prop, out.shaft_bore], [70, 70, 52 / 70]);
            tc.verifyEqual(gbd.arch.layout.forShaft(in, 'prop'), in);      % another shaft
        end

        function testTheDistanceOfANaturalFrequency(tc)
            % two rotors on a shaft: f = sqrt(k (1/J1 + 1/J2))/(2 pi). At 3,000 rpm the turbine and the
            % propeller turn 50 times a second: 45 Hz is 10 % below it, 57.5 Hz 15 % above
            [J1, J2] = deal(0.5, 2);
            in = struct('n1_rpm', 3000, 'blades', 4, 'nlo_pct', 100, 'nhi_pct', 100);
            for c = {45, 10; 57.5, 15}.'
                k = (2 * pi * c{1})^2 / (1 / J1 + 1 / J2);
                R = table({'turbine'; 'propeller'}, [J1; J2], 'VariableNames', {'name', 'J_kgm2'});
                L = table({'prop_shaft'}, {'shaft'}, 1, 2, 0, k, 0, 0, 'VariableNames', ...
                    {'name', 'kind', 'i', 'j', 'carrier', 'k', 'rb_i_mm', 'rb_j_mm'});
                r = gbd.calc.torsion.resonance(gbd.calc.torsion.assemble(R, L), in);
                tc.verifyEqual(r.margin, c{2}, 'RelTol', 1e-9);
            end
        end

        function testTheShaftsOfTheOffsetDesign(tc)
            % M3: the shaft of the idler bends too much. The deflection goes with 1/I,
            % I = pi/64 (d_o^4 - d_i^4). The torsional vibration takes less than the shafts stand
            res = designCase('M3');
            z = res.R.sized;
            limit = gbd.size.limits();
            tc.assertNotEmpty(z.table);
            bent = z.table(arrayfun(@(t) any(strcmp(t.causes, 'deflection')), z.table));
            tc.assertNotEmpty(bent);
            for t = reshape(bent, 1, [])
                y = t.values.deflection;
                I = [t.from(1)^4 - t.from(2)^4, t.to(1)^4 - t.to(2)^4];
                tc.verifyGreaterThan(y(1), limit.deflection);
                tc.verifyLessThanOrEqual(y(2), limit.deflection);
                tc.verifyEqual(y(2), y(1) * I(1) / I(2), 'RelTol', 0.02);
                tc.verifyLessThanOrEqual(t.to(2) / t.to(1), limit.thin);
                tc.verifyEqual([res.R.best.(t.key).sh.d_o, res.R.best.(t.key).sh.d_i], t.to);
            end
            tc.verifyLessThanOrEqual(z.torsion(2), z.torsion(3));
            tc.verifyEqual(z.mass_to, res.R.best.mass.total);
            tc.verifyGreaterThan(z.mass_to, z.mass_from);
            e = res.trace(strcmp({res.trace.id}, 'layout.sizes'));
            tc.verifyNumElements(e, 1);
            tc.verifyTrue(all([e.checks.pass]));
        end

        function testAShaftThatHoldsGetsTheLightestSection(tc)
            % the search gives every shaft one bore ratio; another diameter and bore together are
            % often lighter, and every condition still holds
            res = designCase('M1');
            z = res.R.sized;
            lighter = z.table(arrayfun(@(t) isequal(t.causes, {'lighter'}), z.table));
            tc.assertNotEmpty(lighter);
            limit = gbd.size.limits();
            for t = reshape(lighter, 1, [])
                tc.verifyLessThan(t.values.lighter(2), t.values.lighter(1), t.key);
                tc.verifyLessThanOrEqual(t.to(2) / t.to(1), limit.thin, t.key);
                for c = {'deflection', 'tilt', 'bearing'}
                    v = t.values.(c{1});
                    tc.verifyFalse(v(2) > v(3), [t.key ' ' c{1}]);
                end
                tc.verifyThat(gbd.size.why('lighter', t.values.lighter, 'en'), ...
                    matlab.unittest.constraints.ContainsSubstring('kg lighter'));
            end
            tc.verifyLessThanOrEqual(z.torsion(2), max(z.torsion([1 3])));
        end

        function testALeastDiameterIsHeldAndSaid(tc)
            % what gbd.size.settle asks for when a bearing does not last at its temperature
            res = designCase('M0');
            t = res.R.sized.table(strcmp({res.R.sized.table.key}, 'prop'));
            d = max([res.R.best.prop.sh.d_o, vertcat(t.from)]);     % the search began with a larger one
            least = struct('arch', 'M0', 'prop', [d + 5, 5000, 12000]);
            r = gbd.run(res.params, 'LeastBore', least);
            tc.assertTrue(r.ok, r.message_en);
            tc.verifyGreaterThanOrEqual(r.R.best.prop.sh.d_o, d + 5);
            tc.verifyEqual(r.R.best.inp.sh, res.R.best.inp.sh);
            tc.verifyFalse(isfield(r.params, 'least_bore'));
            t = r.R.sized.table(strcmp({r.R.sized.table.key}, 'prop'));
            tc.verifyEqual(t.causes, {'heat'});
            for c = {'tr', '5.000', '12.000'; 'en', '5,000', '12,000'}.'
                s = strjoin(gbd.size.sentences(r.R.sized, c{1}), ' ');
                tc.verifySubstring(s, c{2});
                tc.verifySubstring(s, c{3});
            end
            % the same for a warm inner ring that no fit held at the old diameter
            loose = gbd.run(res.params, 'LeastBore', struct('arch', 'M0', 'prop', [d + 5, -17.5, 0]));
            t = loose.R.sized.table(strcmp({loose.R.sized.table.key}, 'prop'));
            tc.verifyEqual(t.causes, {'seat'});
            tc.verifySubstring(strjoin(gbd.size.sentences(loose.R.sized, 'en'), ' '), 'was 17.5 µm loose');
            tc.verifySubstring(strjoin(gbd.size.sentences(loose.R.sized, 'tr'), ' '), '17,5 µm gevşiyordu');
            % meant for another arrangement: no change
            least.arch = 'M4';
            r = gbd.run(res.params, 'LeastBore', least);
            tc.verifyEqual(r.R.best.mass.total, res.R.best.mass.total);
            % the bearings of the propeller shaft need more room than the search gave them
            own = res.params;                      % this one has a given distance, which stays
            before = res.R.in.prop_span;
            least = struct('arch', 'M0', 'span', [before + 30, before]);
            r = gbd.run(own, 'LeastBore', least);
            tc.verifyEqual(r.R.in.prop_span, before);
            tc.verifyEmpty(r.R.sized.span);
            own.span_prop_mm = NaN;
            before = gbd.run(own).R.in.prop_span;
            least.span = [before + 30, before];
            r = gbd.run(own, 'LeastBore', least);
            tc.assertTrue(r.ok, r.message_en);
            tc.verifyEqual([r.R.in.prop_span, r.R.sized.span], [before + 30, before + 30, before]);
            said = strjoin(gbd.size.sentences(r.R.sized, 'en'), ' ');
            tc.verifySubstring(said, sprintf('propeller shaft grew from %g to %g mm', before, before + 30));
            L = gbd.size.list(r);
            tc.verifyTrue(any(contains({L.change_tr}, sprintf('%g → %g mm', before, before + 30))));
        end

        function testTheSentencesSayWhatChangedAndWhatItCured(tc)
            % the warm ring of this shaft stays loose: its new bore is there for the mass
            t = struct('key', 'inp', 'tag', '1', 'name', {{'Giriş mili', 'Input shaft'}}, 'from', [35 21], 'to', [35 23], ...
                'values', struct('seat', [-18.4 -18.4 0], 'lighter', [79.87 79.5 NaN]), 'causes', {{'seat', 'lighter'}});
            tc.verifyEqual(gbd.size.reasons(t), {'lighter'});
            sized = struct('table', t, 'torsion', [], 'mass_from', 79.87, 'mass_to', 79.5);
            tc.verifyEqual(gbd.size.sentences(sized, 'en'), { ...
                ['Input shaft: the outer diameter is still 35 mm, the bore is 23 mm instead of 21 mm. ' ...
                 'This diameter and bore make the design 0.37 kg lighter. All the conditions still hold.'], ...
                ['Input shaft: the warm inner ring of the bearing is 18.4 µm loose on the shaft. No diameter and no fit that was tried ' ...
                 'prevents this. Clamp the ring between a shoulder and a nut. That reduces the creep but does not always stop it.'], ...
                'The new sizes of the shafts make the design 0.37 kg lighter in all.'});
            % cured by the diameter, and nothing else is said
            [t.to, t.values.seat(2), t.causes] = deal([40 21], NaN, {'seat'});
            [sized.table, sized.mass_to] = deal(t, 81);
            tc.verifyEqual(gbd.size.sentences(sized, 'tr'), { ...
                ['Giriş mili: dış çap 35 mm yerine 40 mm oldu, delik 21 mm olarak kaldı. Rulman ısınınca iç bileziği milde ' ...
                 '18,4 µm gevşiyordu. Eski çapta bunu önleyen bir geçme yoktu.'], ...
                'Yeni mil ölçüleri tasarımı toplam 1,1 kg ağırlaştırdı.'});
            t.values.seat(2) = -18.4;               % nothing cured: what failed is all there is to say
            tc.verifyEqual(gbd.size.reasons(t), {'seat'});
        end

        function testThePublishedFlangeGoesRoundTheShaft(tc)
            % a bolt circle of 5.125 in with bolts of 9/16 in leaves 25.4 (5.125 - 2 x 0.5625) mm.
            % The bearings of M3 ask for a thicker shaft: it is turned down at the flange, and its
            % bore is small enough for the loads there
            res = designCase('M3');
            in = res.R.in;
            % The propeller of the example stands for a class: its flange follows the shaft
            tc.verifyEqual(gbd.cad.plan.flangeRoom(res.params), Inf);
            F = gbd.cad.partPlan(res).layout.prop_flange;
            tc.verifyTrue(any(strcmp(F.state, {'known', 'own'})) && F.dowels >= F.dowels_needed && ~isempty(F.class));
            S = res.params;
            [S.D_prop_m, S.prop_mass_kg] = deal(3.353, 76.2);             % the HC-E5B-5 brings its own
            room = gbd.cad.plan.flangeRoom(S);
            tc.verifyEqual(room, 101.6, 'AbsTol', 1e-9);
            nose = gbd.cad.plan.flangeNose(in, 105, 63, room);
            tc.verifyEqual(nose, 101);
            % a wider bore has no wall left for them there, a thin shaft needs no turning
            tc.verifyEqual(gbd.cad.plan.flangeNose(in, 105, 85, room), 105);
            tc.verifyEqual(gbd.cad.plan.flangeNose(in, 90, 50, room), 90);
            S.prop_blades = S.prop_blades + 1;
            tc.verifyEqual(gbd.cad.plan.flangeRoom(S), Inf);
        end

        function testNarrowAndWideGears(tc)
            % a design of a search, not of a run: its teeth with faces of 0.4 and of 1.0 pinion
            % diameters get shafts for the same conditions as the design a run shows
            for code = {'M0', 'M1', 'M2', 'M4', 'M3'}
                res = designCase(code{1});
                in = rmfield(res.R.in, intersect({'sized'}, fieldnames(res.R.in)));
                L = res.R.best;
                all_ = gbd.arch.catalog();
                A = all_(strcmp({all_.code}, code{1}));
                if strcmp(code{1}, 'M2')
                    t = struct('t1', L.t1, 't2', L.t2);
                else
                    t = L.t;
                end
                p = A.points(in, t);
                for psi = [0.4 1]
                    D = [];
                    for more = 0:4          % modules above the least one of each stage
                        [s, v] = stagesOf(p, in, psi, more);
                        if ~any(cellfun(@isempty, s))
                            D = A.build(in, t, s, res.params.offset_min_mm);
                        end
                        if ~isempty(D)
                            break
                        end
                    end
                    tc.assertNotEmpty(D, sprintf('%s %g', code{1}, psi));
                    [r, z] = gbd.size.candidate(code{1}, res.params, in, D, v);
                    what = sprintf('%s, b/d = %g', code{1}, psi);
                    for sh = reshape(z.table, 1, [])
                        for c = {'deflection', 'tilt', 'bearing', 'core', 'nose'}
                            if isfield(sh.values, c{1}) && isfinite(sh.values.(c{1})(2))
                                tc.verifyLessThanOrEqual(sh.values.(c{1})(2), sh.values.(c{1})(3), [what ' ' sh.key ' ' c{1}]);
                            end
                        end
                    end
                    if ~any(isnan(z.torsion)) && z.torsion(2) > z.torsion(3)
                        % no shaft cures the narrow stages of M1: the record says it
                        tc.verifyTrue(any(strcmp({z.records.cond}, 'torsion')), what);
                    end
                    tc.verifyEqual(r.arch, code{1});
                    if gbd.cad.plan.hubsHold(D, in)
                        tc.verifyTrue(gbd.cad.plan.hubsHold(r.R.best, in), what);
                    end
                end
            end
            % a propeller shaft wider than the circle between the planet pins has no hub round it
            res = designCase('M4');
            L = res.R.best;
            tc.verifyTrue(gbd.cad.plan.hubsHold(L, res.R.in));
            L.prop.sh.d_o = ceil(L.s.ds + L.s.dp - L.s.brg.d_pin);
            tc.verifyFalse(gbd.cad.plan.hubsHold(L, res.R.in));
            % without the sizes the design comes back as the search built it
            res = designCase(code{1});
            S = res.params;
            S.own_sizes = false;
            r = gbd.size.candidate(code{1}, S, in, D, v);
            tc.verifyEqual(r.R.best, D);
        end

        % ---- the rings on a shaft
        function testOnlyTheChangedLayoutIsSearchedAgain(tc)
            % the least diameters are for one layout: the others come from the run before, and
            % the comparison is the one of a run that searches them all
            reg = gbd.params.Registry();
            gbd.lib.applyExample(reg, 'pt6a_1971');
            reg.set('architecture', 'auto');
            first = gbd.run(reg);
            tc.assertTrue(first.ok, first.message_en);
            least = struct('arch', first.arch, 'prop', [first.R.best.prop.sh.d_o + 5, 6000, 8000]);
            ran = {};
            r = gbd.run(first.params, 'LeastBore', least, 'Known', first.candidates, 'Progress', @note);
            tc.verifyEqual(ran, {first.arch});
            all = gbd.run(first.params, 'LeastBore', least);
            for f = {'code', 'status', 'mass', 'rank'}
                tc.verifyEqual({r.candidates.(f{1})}, {all.candidates.(f{1})}, f{1});
            end
            tc.verifyGreaterThan(r.R.best.mass.total, first.R.best.mass.total);

            function note(code, ~, ~)
                if ~startsWith(code, {'width_', 'weigh_'})      % within the arrangement that runs
                    ran{end + 1} = code;
                end
            end
        end

        function testTheSplineAtTheEngineEnd(tc)
            % by hand: T = 1.5 x 1600 = 2400 N m on a shaft of 35 mm with a bore of 21 mm. Module 1.25,
            % 27 teeth on 33.75 mm: F_t = 142,222 N. Flanks of 1.25 mm, three quarters of them carry:
            % p L = 142,222/(27 x 0.9375) = 5,618.7 N/mm, so 120 MPa need 46.8 mm, 47 in whole ones
            in = struct('K_over', 1.5, 'T_PT', 1600, 'shaft_sy', 1100);
            sh = struct('d_o', 35, 'd_i', 21);
            [z0, L, r] = gbd.cad.plan.inputSpline('quill', in, sh, -30, -3);
            tc.verifyEqual([z0, L], [-50, 47]);
            tc.verifyEqual({r.id, r.part, r.from, r.to, r.limit}, {'spline_length', 'quill', 27, 47, 120});
            tc.verifyEqual([r.was, r.is], 142222.2 / 25.3125 ./ [27, 47], 'RelTol', 1e-5);
            % with room and torque enough the spline stays as long as the diameter
            in.T_PT = 200;
            [z0, L, r] = gbd.cad.plan.inputSpline('quill', in, sh, -60, -3);
            tc.verifyEqual({z0, L, isempty(r)}, {-60, 35, true});
        end

        function testAShaftHoldsBelowItsSpline(tc)
            % the two floating shafts of M2: by the search their section below the spline teeth is
            % too thin. By hand from the root diameter D_i of the teeth, tau = 16 T D_i/(pi (D_i^4 - d_i^4))
            res = designCase('M2');
            z = res.R.sized;
            c = z.records(strcmp({z.records.cond}, 'core') & strcmp({z.records.id}, 'shaft_d_o'));
            tc.assertEqual({c.part}, {'quill', 'inter'});
            P = gbd.arch.parts(res);
            for r = reshape(c, 1, [])
                s = P.shafts(strcmp({P.shafts.key}, r.part));
                S = gbd.cad.plan.plainSpline(s.T_lim, s.d_o, s.d_i, res.R.in.shaft_sy);
                tc.verifyLessThan(S.D_i, s.d_o - S.m, r.part);
                tau = 16000 * s.T_lim * S.D_i / (pi * (S.D_i^4 - s.d_i^4));
                tc.verifyEqual(r.is, tau, 'RelTol', 1e-9);
                tc.verifyGreaterThan(r.was, r.limit);
                tc.verifyLessThanOrEqual(r.is, r.limit);
            end
        end

        function testTheHubOfACarrierFromItsStrength(tc)
            % 10,000 N m on 31 teeth of module 2.5, 40 mm long, by hand: the torsion of the hub decides,
            % 167 MPa at 92 mm (185 at 91, limit 179); round the root of 81.25 mm stand 3 modules of steel,
            % so it gets 97 mm where there is room for them
            S = struct('m', 2.5, 'z', 31);
            H = gbd.cad.plan.splineHub(10000, S, 40, 102);
            tc.verifyEqual([H.least, H.D, H.L, H.ok], [92, 97, 40, 1]);
            tc.verifyEqual([H.sigma, H.tau], [198.243, 109.907], 'AbsTol', 1e-3);
            tc.verifyEqual(gbd.cad.plan.splineHub(10000, S, 40, 94).D, 94);
            % with 24 mm of teeth the tension decides, 100 mm; where only 94 mm have room the teeth
            % get longer until 94 mm hold
            tc.verifyEqual(gbd.cad.plan.splineHub(10000, S, 24, Inf).least, 100);
            H = gbd.cad.plan.splineHub(10000, S, 24, 94);
            tc.verifyTrue(H.ok);
            tc.verifyLessThanOrEqual(H.D, 94);
            tc.verifyEqual(gbd.cad.plan.splineHub(10000, S, H.L - 1, Inf).least > 94, true);
            % the torsion does not care for the length: nothing helps, and the length stays
            H = gbd.cad.plan.splineHub(10000, S, 24, 90);
            tc.verifyEqual([H.ok, H.L], [0, 24]);
            tc.verifyEmpty(gbd.cad.plan.hubSized('carrier', 80, 24, H));
            r = gbd.cad.plan.hubSized('carrier', 80, 40, gbd.cad.plan.splineHub(10000, S, 40, 102));
            tc.verifyEqual({r.id, r.from, r.to, r.was, r.limit}, {'hub_d', 128, 97, 102, 310});
        end

        function testTheHubsOfTheDesignsHaveRoom(tc)
            % in every layout with a carrier the hub stays between the pin holes and holds
            for arch = {'M1', 'M2', 'M4'}
                res = designCase(arch{1});
                P = gbd.calc.shared.designPlan(res);
                tc.verifyFalse(any(strcmp({P.findings.code}, 'carrier_hub_over_pins')), arch{1});
                sets = gbd.calc.shafthub.designSets(res);
                hubs = sets(arrayfun(@(s) isfield(s.values, 'Dh_mm') && s.values.Dh_mm > 0, sets));
                tc.verifyGreaterThanOrEqual(numel(hubs), 2, arch{1});
                for s = hubs
                    C = gbd.calc.shafthub.compute(withSet(gbd.calc.shafthub.spec(), s)).checks;
                    tc.verifyTrue(all(strcmp({C.state}, 'pass')), [arch{1} ' ' s.label_en]);
                end
            end
        end

        function testTheClearanceOfAPlanetBearing(tc)
            % a raceway of 100 mm loses 12.5e-6 * 100 * 1000 = 1.25 µm for each K: at 8 K 10 µm are
            % gone, and 11 is the first whole number that leaves some; at 7.9 K, 9.875 µm, it is 10
            tc.verifyEqual(gbd.size.planetPlay(100, 8, 5), 11);
            tc.verifyEqual(gbd.size.planetPlay(100, 7.9, 5), 10);
            tc.verifyEqual(gbd.size.planetPlay(100, 7.9, 12), 12);
            tc.verifyEqual(gbd.size.planetPlay(100, 10), 8, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.size.planetPlay(50, 8, 5), 6);
        end

        function testAPlanetBearingGetsTheSmallestClearanceThatHolds(tc)
            res = gbd.size.withRunning(designCase('M1'));
            x = planetOf(res);
            tc.verifyEqual(x.S, [5, max(5, floor(x.needed) + 1)]);
            tc.verifyGreaterThan(x.needed, 5);
            samePlay(tc, res, x.S(2));
            % the text names the moment that takes the most
            said = gbd.size.heatSentences(res.R.sized, 'en');
            tc.verifyThat(x.when{2}, matlab.unittest.constraints.StartsWithSubstring('This is'));
            tc.verifyTrue(any(contains(said, 'ground to') & endsWith(said, x.when{2})), strjoin(said, newline));
            % what is typed stays, and the text says what is missing
            S = gbd.lib.studyCase();
            S.planet_play_um = 6;
            res = gbd.size.withRunning(gbd.run(S));
            x = planetOf(res);
            tc.verifyEqual(x.S, [6 6]);
            tc.verifyTrue(x.typed);
            tc.assertGreaterThan(x.needed, 6);
            samePlay(tc, res, 6);
            tc.verifyTrue(any(contains(gbd.size.heatSentences(res.R.sized, 'en'), 'you typed 6 µm')));
        end

        function testPlanetBearingsOfARunningDesignLast(tc)
            % where the bearing of the planets does not last at the temperatures of the design, the
            % teeth are chosen again for them; the list says which, with the life before and after
            % (the search takes a bearing of 40 °C here, and the design then runs much warmer)
            res = gbd.size.settle(gbd.run(archCase('M2', 5000, 625, 'planet_counts', 3, 'T_brg_C', 40)));
            tc.assertTrue(isfield(res.R.sized, 'planets') && ~isempty(res.R.sized.planets));
            tc.verifyGreaterThan(numel(res.R.in.roller.T_C), 1);
            x = planetOf(res);
            tc.verifyEqual(x.S(1), 5);
            tc.verifyGreaterThan(x.S(2), x.needed);
            samePlay(tc, res, x.S(2));
            for x = reshape(res.R.sized.planets, 1, [])
                tc.verifyLessThan(x.life(1), x.life(3));
                tc.verifyGreaterThanOrEqual(x.life(2), x.life(3));
                tc.verifyNotEqual(x.from, x.to);
            end
            L = gbd.size.list(res);
            tc.verifyTrue(any(contains({L.what_en}, 'teeth and planet bearing')));
            tc.verifyFalse(isfield(res.params, 'least_bore'));
        end

        function testARingInEachGapUpToTheShoulder(tc)
            % a shaft of 50 mm with the flange at its front end: the bearing at 70-90 stops at the
            % shoulder, the one at 0-20 has none. Two gaps of 10 mm on the way, 20-30 and 60-70
            [parts, on] = shaftWith({0, 20, 'journal', 100; 30, 60, 'seat', NaN; 70, 90, 'journal', 100}, 120);
            tc.assertEqual({parts(1).findings.code}, {'shaft_no_shoulder'});
            [q, on2] = gbd.cad.plan.spacers(parts, on);
            tc.assertEqual({q.id}, {'mid_shaft', 'brg_mid_a', 'spacer_mid_a', 'spacer_mid_b'});
            tc.verifyEmpty(q(1).findings);
            tc.verifyEqual(on2(end - 1:end, :), {'spacer_mid_a', 'mid_shaft'; 'spacer_mid_b', 'mid_shaft'});
            z = arrayfun(@(p) p.instances(1).t(3), q(3:4));
            tc.verifyEqual(z, 200 + [20 60], 'AbsTol', 1e-9);       % the shaft stands at z = 200
            % outside 50 + 0.25 (100 - 50) = 62.5 mm; the edges take less than 2 % away
            for p = q(3:4)
                value = @(id) p.params(strcmp({p.params.name}, id)).value;
                tc.verifyEqual([value('D_out'), value('bore'), value('W')], [62.5 50 10], 'AbsTol', 1e-9);
                full = pi / 4 * (62.5^2 - 50^2) * 10;
                tc.verifyLessThanOrEqual(p.volume_mm3, full);
                tc.verifyGreaterThan(p.volume_mm3, 0.9 * full);
                tc.verifyEqual(p.mass_kg, p.volume_mm3 * gbd.cad.material('carb_steel').rho, 'RelTol', 1e-12);
            end
        end

        function testTheRingBetweenTwoBearingsCounts(tc)
            % two bearings side by side with their ring between them (gbd.cad.part.spacer) are one
            % block: rings fill 51-61 and 80-90 up to the shoulder, but no second one 20-31
            [parts, on] = shaftWith({0, 20, 'journal', 100; 31, 51, 'journal', 100; 61, 80, 'seat', NaN; ...
                90, 110, 'journal', 100}, 140);
            tc.assertEqual({parts(1).findings.code}, {'shaft_no_shoulder'});
            b = @(z) struct('d', 50, 'D', 100, 'B', 20, 'z', z);
            p = gbd.cad.part.spacer('spacer_mid', b(0), b(31));
            p.mass_model_kg = 0;
            p = orderfields(gbd.cad.plan.place(p, [0 0 220]), parts);
            z = @(q) arrayfun(@(x) x.instances(1).t(3), q(endsWith({q.id}, {'_a', '_b', '_c'}) & strcmp({q.kind}, 'spacer')));
            tc.verifyEqual(z(gbd.cad.plan.spacers(parts, on)), 200 + [20 51 80], 'AbsTol', 1e-9);
            q = gbd.cad.plan.spacers([parts, p], on);
            tc.verifyEqual(z(q), 200 + [51 80], 'AbsTol', 1e-9);
            tc.verifyEmpty(q(1).findings);
        end

        function testALongRingIsThinInTheMiddle(tc)
            % 100 mm from the bearing to the gear: ends of 6.25 mm as high as a shoulder, between
            % them 3 mm of wall on 87.5 mm
            [parts, on] = shaftWith({0, 20, 'journal', 100; 120, 150, 'seat', NaN; 150, 170, 'journal', 100}, 200);
            q = gbd.cad.plan.spacers(parts, on);
            p = q(startsWith({q.id}, 'spacer_'));
            tc.assertNumElements(p, 1);
            full = pi / 4 * ((62.5^2 - 50^2) * 12.5 + (56^2 - 50^2) * 87.5);
            tc.verifyLessThanOrEqual(p.volume_mm3, full);
            tc.verifyGreaterThan(p.volume_mm3, 0.95 * full);
            value = @(id) p.params(strcmp({p.params.name}, id)).value;
            tc.verifyEqual([value('d_middle'), value('length_end')], [56 6.25], 'AbsTol', 1e-9);
        end

        function testAShortRingClearsTheFilletOfItsStep(tc)
            % rings of 2 mm, 20-22 between bearing and gear and 118-120 against the flange. There the
            % shaft has a fillet of 1 mm: the bore is broken by 1 mm on that side alone, a triangle of
            % 0.5 mm² at the radius 25 + 1/3. Outside both edges are broken by 0.3 mm
            [parts, on] = shaftWith({0, 20, 'journal', 100; 22, 118, 'seat', NaN}, 120);
            q = gbd.cad.plan.spacers(parts, on);
            tc.verifyEmpty(q(1).findings);
            p = q(startsWith({q.id}, 'spacer_'));
            tc.verifyEqual(arrayfun(@(x) x.instances(1).t(3), p), 200 + [20 118], 'AbsTol', 1e-9);
            edge = @(c, r) 2 * pi * r * c^2 / 2;
            full = pi / 4 * (62.5^2 - 50^2) * 2 - 2 * edge(0.3, 31.25 - 0.1);
            tc.verifyEqual([p.volume_mm3], full - [0, edge(1, 25 + 1 / 3)], 'RelTol', 1e-6);
            % 1.2 mm against the flange leave no face beside that edge: the finding stays
            [parts, on] = shaftWith({0, 20, 'journal', 100; 22, 118.8, 'seat', NaN}, 120);
            q = gbd.cad.plan.spacers(parts, on);
            tc.verifyEqual({q.id}, {parts.id});
            tc.verifyEqual({q(1).findings.code}, {'shaft_no_shoulder'});
        end

        function testNoRingWithoutAWayOrWithoutNeed(tc)
            % the bearing that already stands against the shoulder needs none
            [parts, on] = shaftWith({0, 20, 'journal', 100}, 60);
            q = gbd.cad.plan.spacers(parts, on);
            tc.verifyEqual({q.id}, {parts.id});
            % a gap of 0.3 mm is too thin for a ring: the finding stays
            [parts, on] = shaftWith({0, 20, 'journal', 100; 20.3, 60, 'seat', NaN; 70, 90, 'journal', 100}, 120);
            q = gbd.cad.plan.spacers(parts, on);
            tc.verifyEqual({q.id}, {parts.id});
            tc.verifyEqual({q(1).findings.code}, {'shaft_no_shoulder'});
        end

        function testEveryBearingOfADesignIsHeld(tc)
            for code = {'M0', 'M1', 'M2', 'M3', 'M4'}
                P = gbd.cad.partPlan(designCase(code{1}));
                found = arrayfun(@(p) any(strcmp({p.findings.code}, 'shaft_no_shoulder')), P.parts);
                tc.verifyFalse(any(found), code{1});
                % where the hob had no room beside the teeth a ring stands instead of a shoulder
                for p = P.parts(ismember({P.parts.id}, {'pinion', 'idler_pinion'}))
                    tc.verifyTrue(gbd.prod.hobClear(p), [code{1} ' ' p.id]);
                end
                for p = P.parts(startsWith({P.parts.id}, 'spacer_'))
                    tc.verifyNotEmpty(p.name_tr, code{1});
                    tc.verifyEqual(p.kind, 'spacer', code{1});
                    tc.verifyGreaterThan(p.mass_kg, 0, code{1});
                end
                % every ring sits on a shaft, and no two rings or bearings of it share a length
                on = {P.layout.seats.on};
                for p = P.parts(ismember({P.parts.id}, on(startsWith({P.layout.seats.part}, 'spacer_'))))
                    q = P.parts(ismember({P.parts.id}, {P.layout.seats(strcmp(on, p.id)).part}) ...
                        & ismember({P.parts.kind}, {'bearing', 'spacer'}));
                    z = zeros(0, 2);
                    for x = q
                        if isempty(x.bearing)
                            r = [0, x.params(strcmp({x.params.name}, 'W')).value];
                        else
                            r = [0, x.bearing.B];
                        end
                        t = vertcat(x.instances.t);
                        t = t(vecnorm(t(:, 1:2) - p.instances(1).t(1:2), 2, 2) < 1e-6, 3);
                        z = [z; t + r]; %#ok<AGROW>
                    end
                    z = sortrows(z);
                    tc.verifyGreaterThan(z(2:end, 1) - z(1:end - 1, 2), -1e-6, [code{1} ' ' p.id]);
                end
                own = startsWith({P.layout.seats.part}, 'spacer_');
                tc.verifyFalse(any(cellfun(@isempty, on(own))), code{1});
            end
        end

        % ---- the temperatures
        function testTheViscosityOfEachStep(tc)
            % Walther: log10 log10 (nu + 0.7) = A - B log10 T, drawn through the two points
            in = gbd.calc.defaults(gbd.calc.bearing.spec());
            t = in.load_spectrum;
            t.T_C = linspace(80, 140, height(t)).';
            in.load_spectrum = t;
            W = @(nu) log10(log10(nu + 0.7));
            [x1, x2] = deal(log10(313.15), log10(373.15));
            B = (W(in.nu40_cSt) - W(in.nu100_cSt)) / (x2 - x1);
            nu = 10.^(10.^(W(in.nu40_cSt) - B * (log10(t.T_C + 273.15) - x1))) - 0.7;
            tc.verifyEqual(gbd.calc.bearing.viscosity(in), nu, 'RelTol', 1e-6);
        end

        function testEachBearingGetsTheFirstClassThatHolds(tc)
            res = gbd.size.withRunning(designCase('M0'));
            R = res.R.sized.running;
            tc.assertNotEmpty(R);
            classes = {'CN', 'C3', 'C4', 'C5'};     % C5 for the roller bearings only
            A = gbd.arch.parts(res);
            for x = R(~cellfun(@isempty, {R.class}))
                b = A.bearings(strcmp({A.bearings.key}, x.key));
                kind = 'roller';
                if strcmp(b.type, 'QJ')
                    kind = 'four_point';
                end
                own = gbd.therm.special(x.class);
                if ~isempty(own)                    % made to order: only where C5 does not hold
                    C5 = gbd.therm.clearance('roller', b.d, 'C5');
                    tc.verifyEqual({kind, diff(own), x.S(2)}, {'roller', diff(C5), own(1)}, x.key);
                    tc.verifyGreaterThan(x.S(2), x.needed, x.key);
                    tc.verifyLessThanOrEqual(C5(1), x.needed, x.key);
                    continue
                end
                n = find(strcmp(classes, x.class));
                S = cellfun(@(c) gbd.therm.clearance(kind, b.d, c), classes, 'UniformOutput', false);
                tc.verifyEqual(x.S(2), S{n}(1), x.key);
                if n < 3 + strcmp(kind, 'roller')
                    tc.verifyGreaterThan(x.S(2), x.needed, x.key);
                end
                if ~strcmp(x.class, x.from) && isscalar(x.part) && nnz(cellfun(@(p) any(strcmp(p, x.part)), {R.part})) == 1
                    tc.verifyLessThanOrEqual(S{n - 1}(1), x.needed, x.key);
                end
                tc.verifyNumElements(x.T, size(res.R.in.mission, 1), x.key);
            end
            tc.verifyEqual(nnz(strcmp({res.trace.id}, 'layout.heat')), 1);
            again = gbd.size.withRunning(res);
            tc.verifyEqual({again.trace.id}, {res.trace.id});
            tc.verifyEqual(again.R.sized, res.R.sized);
            % every page of the bearings has the temperature of each step
            for q = gbd.calc.bearing.designSets(res)
                tc.verifyTrue(ismember('T_C', q.values.load_spectrum.Properties.VariableNames));
            end
        end

        function testABearingBeyondC5GetsASpecialClearanceOnOrder(tc)
            % the choice again from an answer in which the worst corner takes more than C5 has
            res = gbd.size.withRunning(designCase('M0'));
            R = gbd.size.running(res);
            A = gbd.arch.parts(res);
            k = find(arrayfun(@(x) startsWith(x.class, 'C') && ~strcmp(A.bearings(strcmp({A.bearings.key}, x.key)).type, 'QJ'), R), 1);
            d = R(k).size(1);
            C5 = gbd.therm.clearance('roller', d, 'C5');
            held = R;
            held(k).needed = C5(1) + 6;             % the next multiple of 5 µm that is larger
            low = 5 * (floor((C5(1) + 6) / 5) + 1);
            S = gbd.size.running(res, held);
            tc.verifyEqual(S(k).class, sprintf('%d–%d µm', low, low + diff(C5)));
            tc.verifyEqual(S(k).S, [R(k).S(1), low]);
            least = @(X) arrayfun(@(x) x.S(2), X);
            tc.verifyGreaterThanOrEqual(least(S), least(R));
            % less is never asked again, more is
            again = gbd.size.running(res, S);
            tc.verifyEqual(again(k).class, S(k).class);
            S(k).needed = low;
            more = gbd.size.running(res, S);
            tc.verifyEqual(more(k).class, sprintf('%d–%d µm', low + 5, low + 5 + diff(C5)));
            tc.verifyGreaterThan(more(k).gap, R(k).gap);      % the life counts with it
            % the list of changes, the calculation and the parts list say so
            res.R.sized.running = more;
            words = {'sipariş üzerine özel boşluk', 'special clearance on order'};
            codes = {'tr', 'en'};
            for i = 1:2
                play = gbd.size.heatSentences(res.R.sized, codes{i});
                hit = contains(play, more(k).class);
                tc.verifyTrue(any(hit), codes{i});
                L = gbd.size.list(res);
                tc.verifyTrue(any(contains({L.(['change_' codes{i}])}, words{i})), codes{i});
                b = struct('position', 'shaft_roller', 'wants', struct('accuracy', 'P5', 'clearance', more(k).class, 'steel', 'normal', 'play_um', []));
                text = gbd.cad.plan.wantsText(b, codes{i});
                tc.verifySubstring(text{1}, [more(k).class ' (' words{i}]);
            end
        end

        function testAWarmInnerRingGetsATighterSeat(tc)
            % ISO 286 at 75 mm: k5 +2/+15, m5 +11/+24, m6 +11/+30, n6 +20/+39, p6 +32/+51, r6 +43/+62 µm,
            % the bore of a bearing in the class Normal is 0/-15. Tightest allowed: 75 µm, a thousandth of the diameter
            tc.verifyEqual(gbd.calc.fits.interference(75, 'bore', 'k5', 'Normal'), [2 30], 'AbsTol', 1e-9);
            s = gbd.size.seatOf(75, 'k5', 3, 'Normal');         % tight as it is
            tc.verifyEqual({s.class, s.hold}, {'k5', 3});
            s = gbd.size.seatOf(75, 'k5', -8, 'Normal');        % 9 µm more from m5
            tc.verifyEqual(s.class, 'm5');
            tc.verifyEqual([s.hold, s.most, s.limit], [1 39 75], 'AbsTol', 1e-9);
            s = gbd.size.seatOf(75, 'k5', -29, 'Normal');       % 30 µm more from p6, 18 from n6
            tc.verifyEqual(s.class, 'p6');
            tc.verifyEqual(s.hold, 1, 'AbsTol', 1e-9);
            s = gbd.size.seatOf(75, 'k5', -35, 'Normal');       % r6 would stretch the ring by 77 µm, r5 by 71
            tc.verifyEqual(s.class, 'r5');
            tc.verifyEqual([s.hold, s.most], [6 71], 'AbsTol', 1e-9);
            s = gbd.size.seatOf(75, 'k5', -45, 'Normal');       % no class holds
            tc.verifyEqual({s.class, s.hold}, {'k5', -45});
            s = gbd.size.seatOf(75, 'k5', [-45 -8], 'Normal');  % none in the worst corner, m5 with the middle values
            tc.verifyEqual(s.class, 'm5');
            tc.verifyEqual([s.hold, s.most], [-36 1 39], 'AbsTol', 1e-9);
            s = gbd.size.seatOf(75, 'k5', [-45 3], 'Normal');   % tight with the middle values as it is
            tc.verifyEqual({s.class, s.hold}, {'k5', [-45 3]});
        end

        function testTheSeatOfADesignReachesItsPagesAndDrawings(tc)
            % T700: a ring that would be loose when hot gets one seat everywhere
            res = gbd.size.withRunning(designCase('M1'));
            R = res.R.sized.running;
            R = R(~cellfun(@isempty, {R.seat}));
            tc.assertNotEmpty(R);
            keys = {gbd.arch.parts(res).bearings.key};
            fits = gbd.calc.fits.designSets(res);
            heat = gbd.calc.thermal.designSets(res);
            heat = heat(1).values.bearings;
            said = strjoin(gbd.size.heatSentences(res.R.sized, 'en'));
            tc.verifyTrue(any(~strcmp({R.seat}, {R.seat_from})));
            for x = R
                tc.verifyEqual(fits(strcmp(keys, x.key)).values.shaft_class, x.seat, x.key);
                row = heat(strcmp(heat.part, x.at{1}), :);
                I = gbd.calc.fits.interference(row.d_mm, 'bore', x.seat, gbd.arch.brgRun(res.params).accuracy);
                tc.verifyEqual([row.Ilo_um, row.Ihi_um], I, 'AbsTol', 1e-9, x.key);
                tc.verifyTrue(x.hold(2) > 0 || contains(said, 'the inner ring is loose'), x.key);
                tc.verifyGreaterThanOrEqual(x.mid, x.hold(2), x.key);
                tc.verifyGreaterThanOrEqual(x.hold(2), x.hold(1), x.key);
                if strcmp(x.seat, x.seat_from)      % the same seat at the same temperatures
                    tc.verifyEqual(x.hold(1), x.hold(2), x.key);
                end
            end
        end

        function testAHotBearingGetsOilOrAnotherSteel(tc)
            tc.verifyEqual(gbd.size.steelOf(150, 'normal'), 'normal');
            tc.verifyEqual(gbd.size.steelOf(151, 'normal'), 'S1');
            tc.verifyEqual(gbd.size.steelOf(140, 'S1'), 'S1');
            tc.verifyEqual(gbd.size.steelOf(201, 'normal'), 'M50');
            tc.verifyEqual(gbd.size.steelOf(300, 'normal'), 'M50');
            res = gbd.size.withRunning(designCase('M1'));
            R = res.R.sized.running;
            heat = gbd.calc.thermal.designSets(res);
            heat = heat(1).values.bearings;
            P = gbd.cad.partPlan(res).parts;
            for x = R
                limit = gbd.calc.bearing.steelLimit(x.steel);
                tc.verifyLessThanOrEqual(x.hot(2), limit, x.key);
                T = heat.Tmax_C(strcmp(heat.part, x.at{1}));
                if strcmp(x.steel, 'normal')
                    tc.verifyTrue(isnan(T), x.key);
                else
                    tc.verifyEqual(T, limit, x.key);
                    tc.verifyEqual(P(strcmp({P.id}, x.part{1})).bearing.wants.steel, x.steel, x.key);
                end
                if x.more_oil(1) > 1                    % only where it is enough
                    tc.verifyGreaterThan(x.more_oil(2), 150, x.key);
                    tc.verifyEqual(x.steel, 'normal', x.key);
                end
            end
            S = gbd.calc.bearing.designSets(res);
            for k = 1:numel(S)
                tc.verifyEqual(S(k).values.steel, R(strcmp({R.key}, gbd.arch.parts(res).bearings(k).key)).steel);
            end
        end

        function testTheOilThatKeepsTheTeethFromScuffing(tc)
            % the row that is taken holds in the worst case at take-off, and the first does not; at
            % the largest short-time torque nothing but another oil does, so that is offered
            res = gbd.size.withRunning(designCase('M4'));
            s = res.R.sized.scuffing;
            tc.assertFalse(s.tried(1).steady);
            tc.assertFalse(any([s.tried.pass]));
            tc.assertNotEmpty(s.oil);
            tc.verifyEmpty(s.oil.oil);                              % another oil is only offered
            x = s.tried(s.taken);
            tc.verifyTrue(x.steady);
            tc.verifyEqual(s.offer.oil, 'dod85734');
            [~, said] = gbd.size.heatSentences(res.R.sized, 'en');
            tc.verifyTrue(any(contains(said, 'for that torque only')), strjoin(said, newline));
            tc.verifyEqual({x.flow, x.colder_K, x.Ra_um}, {s.oil.flow, s.oil.colder_K, s.oil.Ra_um});
            tc.verifyEqual(rmfield(gbd.size.oilOf(res), 'bearings'), s.oil);
            % the search calculates the teeth alone: the same room as from the numbers of the page of
            % the special cases, at take-off and at the largest short-time torque
            v = gbd.calc.special.designSets(res);
            v = v(1).values;
            T_S = gbd.therm.oilLimits(gbd.therm.oilFlows(res).oil).T_scuff;
            S = zeros(0, 2);
            for t = reshape(table2struct(v.teeth), 1, [])
                for k = [1, v.kover]
                    S(end + 1, :) = gbd.therm.overtorque(k, v.Thot_C, [t.dTt_K, t.dTtmax_K], t.dT_K, T_S); %#ok<AGROW>
                end
            end
            tc.verifyEqual(x.S, min(S, [], 1), 'RelTol', 5e-3);
            tc.verifyGreaterThanOrEqual(min(S(1:2:end, 2)), 1);
            tc.verifyLessThan(x.S(2), 1);
        end

        % ---- what is said
        function testTeethThatDoNotHoldAreReplaced(tc)
            % 2500 kW: the ring of the lightest design needs a deeper hard layer than its module
            % allows. The app takes the lightest design whose teeth hold, and says why
            tc.verifyEmpty(gbd.size.toothFault(designCase('M4')));
            before = gbd.run(archCase('M4', 9000, 1500, 'P_TO_kW', 2500, 'P_MC_kW', 2500, ...
                'T_lim_Nm', 2500 * 9549.3 / 9000, 'K_transient', 1.1763));
            f = gbd.size.toothFault(before);
            tc.assertNotEmpty(f);
            tc.verifyEqual(f.cause, 'case_depth');
            tc.verifyGreaterThan(f.value, f.limit);
            res = gbd.size.settle(before);
            z = res.R.sized.teeth;
            tc.verifyEqual({z.cause, z.value, z.limit}, {f.cause, f.value, f.limit});
            tc.verifyEmpty(gbd.size.toothFault(res));
            tc.verifyNotEqual(z.from, z.to);
            tc.verifyEqual(z.to.mass, gbd.arch.massOf(res.R.best), 'RelTol', 1e-9);
            tc.verifyGreaterThan(z.to.mass, z.from.mass);
            tc.verifyNotEmpty(res.choice);                          % a project file keeps it
            L = gbd.size.list(res);
            tc.assertEqual(L(1).group, 'teeth');
            tc.verifySubstring(L(1).why_en, 'hard layer');
            % a search for a goal that found nothing better shows the same lightest design; a design
            % it found stays with its finding
            goal = before;
            goal.params.objective = 'efficiency';
            goal.goal = struct('designs', struct('is_reference', true));
            other = gbd.size.settle(goal);
            tc.verifyEqual(other.R.sized.teeth.to, z.to);
            tc.verifyEqual(gbd.arch.massOf(other.R.best), gbd.arch.massOf(res.R.best), 'AbsTol', 1e-9);
            tc.verifyEqual({other.goal, other.params.objective}, {goal.goal, 'efficiency'});
            goal.goal.designs.is_reference = false;
            tc.verifyEqual(gbd.size.otherTeeth(goal).R.best, before.R.best);
            % a design of the user's choice stays with its finding
            own = gbd.run(before.params, 'Choice', gbd.arch.choice(before, before.R.best, 'mass'), 'Known', before.candidates);
            own = gbd.size.settle(own);
            tc.verifyFalse(isfield(own.R.sized, 'teeth') && ~isempty(own.R.sized.teeth));
            tc.verifyEqual(gbd.size.toothFault(own).cause, 'case_depth');
        end

        function testEveryDesignNeedsTheSamePropellerShaft(tc)
            % no gear loads the propeller shaft of the coaxial arrangements, so the search finds the
            % one its bearings need once, with any design, and builds every design with it
            for code = {'M1', 'M2', 'M4'}
                for bearing = {'roller', 'plain'}
                    S = designCase(code{1}).params;
                    S.planet_bearing = bearing{1};
                    S.face_width_ratio = 0.8;
                    [R, ok] = gbd.arch.byCode(gbd.arch.catalog(), code{1}).run(S, gbd.trace.Recorder());
                    at = [code{1} ' ' bearing{1}];
                    tc.assertTrue(ok, at);
                    [~, order] = sort(arrayfun(@(L) L.key.mass, R.designs));
                    n = numel(order);
                    d = cell(1, 0);
                    for L = R.designs(order(unique([1, min(2, n), ceil([0.1 0.3 0.6] * n), n])))
                        d{end + 1} = gbd.size.propSections(code{1}, S, R.in, L, @(in) L); %#ok<AGROW>
                    end
                    tc.verifySize(d{1}, [2 2], at);
                    tc.verifyTrue(all(cellfun(@(x) isequal(x, d{1}), d)), at);
                end
            end
        end

        function testTheStepsOfTheSizesKeepTheRulesOfTheTrace(tc)
            % the steps of the shafts' sizes and of the heat: their references name documents, their
            % next steps are later ones, the steps they cite name them
            for code = {'M2', 'M3'}
                res = gbd.size.withRunning(designCase(code{1}));
                tc.verifyEqual(nnz(ismember({res.trace.id}, {'layout.sizes', 'layout.heat'})), 2, code{1});
                verifyGuide(tc, res.trace);
                verifyTraceTexts(tc, res.trace);
            end
        end

        function testTheListOfSizes(tc)
            L = gbd.size.list(gbd.size.withRunning(designCase('M3')));
            tc.verifyTrue(all(ismember({'shaft', 'ring', 'bearing'}, {L.group})));
            for x = reshape(L, 1, [])
                for f = {'what_tr', 'change_tr', 'why_tr', 'what_en', 'change_en', 'why_en'}
                    tc.verifyNotEmpty(x.(f{1}), x.group);
                    tc.verifyEmpty(regexp(x.(f{1}), '%[sd]|NaN', 'once'), x.(f{1}));
                end
            end
        end
    end
end

function [s, v] = stagesOf(p, in, psi, more)
% The stages of the points p of an architecture with faces of psi pinion diameters, each with the
% module that is the number more above its least one.
s = cell(1, numel(p));
v = struct('mn', {}, 'psi', {}, 'KHb', {});
for j = 1:numel(p)
    ok = 0;
    for mn = in.modules
        v(j) = struct('mn', mn, 'psi', psi, 'KHb', in.f.KHb);
        s{j} = gbd.arch.stage.variant(p(j).t, p(j).T, p(j).n, in, v(j), p(j).n_lo);
        ok = ok + ~isempty(s{j});
        if ok > more
            break
        end
    end
end
end

function [parts, on] = shaftWith(stations, z_flange)
% The part 'mid_shaft', 50 mm with a bore of 30 mm, a flange at z_flange and the stations {z0, z1,
% role, D_brg}, its place at z = 200, and one bearing of 100 mm on it.
s = cell2struct(stations, {'z0', 'z1', 'role', 'D_brg'}, 2).';
p = gbd.cad.part.shaft('mid_shaft', struct('d_o', 50, 'd_i', 30, 'stations', s, ...
    'flange', struct('d', 140, 't', 12, 'z', z_flange)));
p.mass_model_kg = 0;
p = gbd.cad.plan.place(p, [0 0 200]);
b = orderfields(gbd.cad.newPart('brg_mid_a', 'bearing'), p);
b.bearing = struct('D', 100);
parts = [p, b];
on = {'brg_mid', 'mid_shaft'; 'mid_shaft', ''};
end

function x = planetOf(res)
% The first planet bearing of gbd.size.running.
x = res.R.sized.running(find(cellfun(@isempty, {res.R.sized.running.class}), 1));
end

function samePlay(tc, res, S)
% The page of the planets, that of the temperatures and the parts list have the clearance S.
q = gbd.calc.planetary.designSets(res);
q = q(arrayfun(@(s) isfield(s.values, 'play_um'), q));
tc.verifyEqual(q(1).values.play_um, S);
t = gbd.calc.thermal.designSets(res);
t = t(1).values.bearings;
tc.verifyEqual(t.Slo_um(find(string(t.type) == "planet", 1)), S);
P = gbd.calc.shared.designPlan(res);
P = P.parts(startsWith({P.parts.id}, 'planet_rollers'));
tc.verifyEqual(P(1).bearing.wants.play_um(1), S);
end
