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

        function testALeastDiameterIsHeldAndSaid(tc)
            % what gbd.size.settle asks for when a bearing does not last at its temperature
            res = designCase('M0');
            d = res.R.best.prop.sh.d_o;
            tc.assertEmpty(fieldnames(res.R.sized.shafts));
            tc.verifyEmpty(res.trace(strcmp({res.trace.id}, 'layout.sizes')));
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
            % meant for another arrangement: no change
            least.arch = 'M4';
            r = gbd.run(res.params, 'LeastBore', least);
            tc.verifyEqual(r.R.best.mass.total, res.R.best.mass.total);
        end

        function testThePublishedFlangeGoesRoundTheShaft(tc)
            % a bolt circle of 5.125 in with bolts of 9/16 in leaves 25.4 (5.125 - 2 x 0.5625) mm.
            % The bearings of M3 ask for a thicker shaft: it is turned down at the flange, and its
            % bore is small enough for the loads there
            res = designCase('M3');
            in = res.R.in;
            sh = res.R.best.prop.sh;
            room = gbd.cad.plan.flangeRoom(res.params);
            tc.verifyEqual(room, 101.6, 'AbsTol', 1e-9);
            tc.verifyEqual(sh.d_o, 105);
            nose = gbd.cad.plan.flangeNose(in, sh.d_o, sh.d_i, room);
            tc.verifyEqual(nose, 101);
            F = gbd.cad.partPlan(res).layout.prop_flange;
            tc.verifyEqual([F.circle, F.nose], [130.175, nose], 'RelTol', 1e-12);
            % a wider bore has no wall left for them there, a thin shaft needs no turning
            tc.verifyEqual(gbd.cad.plan.flangeNose(in, sh.d_o, 85, room), sh.d_o);
            tc.verifyEqual(gbd.cad.plan.flangeNose(in, 90, 50, room), 90);
            S = res.params;                     % a propeller without a published flange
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
            for f = {'code', 'status', 'mass', 'rank', 'near'}
                tc.verifyEqual({r.candidates.(f{1})}, {all.candidates.(f{1})}, f{1});
            end
            tc.verifyGreaterThan(r.R.best.mass.total, first.R.best.mass.total);

            function note(code, ~, ~)
                ran{end + 1} = code;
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
            res = gbd.size.settle(designCase('M2'));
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
                tc.verifyEqual([value('d_o'), value('d_i'), value('length')], [62.5 50 10], 'AbsTol', 1e-9);
                full = pi / 4 * (62.5^2 - 50^2) * 10;
                tc.verifyLessThanOrEqual(p.volume_mm3, full);
                tc.verifyGreaterThan(p.volume_mm3, 0.9 * full);
                tc.verifyEqual(p.mass_kg, p.volume_mm3 * gbd.cad.material('carb_steel').rho, 'RelTol', 1e-12);
            end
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
                    tc.verifyTrue(any(strcmp({P.layout.seats.part}, p.id)), code{1});
                    tc.verifyGreaterThan(p.mass_kg, 0, code{1});
                end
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

        function testTheOilThatKeepsTheTeethFromScuffing(tc)
            % the row that is taken passes, and the smaller one before it does not
            res = gbd.size.withRunning(designCase('M4'));
            s = res.R.sized.scuffing;
            tc.assertFalse(s.tried(1).pass);
            tc.assertNotEmpty(s.oil);
            tc.verifyEmpty(s.oil.oil);                              % another oil is only offered
            taken = find([s.tried.flow] == s.oil.flow & [s.tried.colder_K] == s.oil.colder_K, 1, 'last');
            tc.verifyTrue(s.tried(taken).pass);
            tc.verifyLessThanOrEqual(s.tried(taken).T, s.tried(taken).limit);
            tc.verifyEqual(gbd.size.oilOf(res), s.oil);
            % the search calculates the teeth alone: the same numbers as the whole page
            v = gbd.calc.thermal.designSets(res);
            in = gbd.calc.defaults(gbd.calc.thermal.spec());
            for f = reshape(fieldnames(v(1).values), 1, [])
                in.(f{1}) = v(1).values.(f{1});
            end
            out = gbd.calc.thermal.compute(in);
            c = out.checks(strcmp({out.checks.id}, 'scuffing'));
            tc.verifyEqual([c.value, c.limit], [s.tried(taken).T, s.tried(taken).limit], 'RelTol', 1e-9);
        end

        % ---- what is said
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
