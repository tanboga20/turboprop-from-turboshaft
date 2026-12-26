classdef MaterialChoiceTest < matlab.unittest.TestCase
    % The choice of the materials of the main parts (gbd.mat.choose, gbd.mat.apply).

    properties (TestParameter)
        engine = {'study_t700', 'pt6a_1971', 't56_a1', 'ct7_9'}
    end

    methods (Test)
        function testEveryGradeOfTheLibraryIsAccountedFor(tc, engine)
            % one material for each part; every other grade the library knows for it says why not
            S = values(engine);
            sel = gbd.mat.choose(S);
            P = gbd.mat.inputs();
            U = gbd.mat.data('uses');
            tc.verifyEqual(fieldnames(sel).', {P.part});
            for p = P
                s = sel.(p.part);
                u = U(U.component == p.part, :);
                tc.verifyEqual(sort([{s.grade}, {s.others.grade}]), sort(cellstr(u.grade)).', p.part);
                tc.verifyTrue(s.ok, p.part);
                tc.verifyFalse(s.user);
                tc.verifyEqual(u.choose(u.grade == s.grade), 1, p.part);
                tc.verifyLessThanOrEqual(s.figure, 1.02);               % 'min_mass': the lightest, 2 % count as equal
                tc.verifyTrue(s.flown || ~any([s.others.flown] & [s.others.ok]), p.part);
                tc.verifyTrue(all([s.checks.pass]));
                for t = [{s.reason_tr, s.reason_en}, {s.others.why_tr}, {s.others.why_en}, {s.checks.text_tr}, {s.checks.text_en}]
                    tc.verifyGreaterThan(strlength(t{1}), 10, p.part);
                    tc.verifyEmpty(regexp(t{1}, 'NaN|%[sd]|materials_|\s\s', 'once'), t{1});
                end
                % those that keep the conditions and are not taken are heavier, dearer or less proven
                free = s.others([s.others.choose] & [s.others.ok] & ([s.others.flown] | ~s.flown));
                tc.verifyTrue(all([free.figure] >= s.figure / 1.02), p.part);
            end
        end

        function testTheLightestSetForTheFourEngines(tc, engine)
            % what the app takes with the goal of the lightest design (22 Dec 2026)
            sel = gbd.mat.choose(values(engine));
            tc.verifyEqual(structfun(@(s) string(s.grade), sel).', ...
                ["9310", "9310", "M50", "4340", "TI64", "WE43", "52100"]);
        end

        function testOnlyWhatHasFlown(tc)
            % the switch: with it a grade that was only tested or designed is not taken where one has flown;
            % the list says so and what it would save
            S = values('pt6a_1971');
            tc.assertEqual(S.mat_flown, 'yes');
            U = gbd.mat.data('uses');
            U = U(ismember(U.component, {'carrier', 'housing', 'gear', 'shaft', 'race'}) & U.status == "flown", :);
            D = gbd.mat.data('sources');
            tc.verifyTrue(all(strlength(U.source) > 0));                 % what the choice relies on has a document
            for s = reshape(U.source, 1, [])
                tc.verifyTrue(all(ismember(strtrim(split(s, ',')), D.id)), s);
            end
            % the housing: with a WE43 that is much heavier the next is the lightest that flew, not A357
            seen = shown('housing', {'A357', 'A356', 'ZE41', 'WE43', 'EV31'}, [7 8 7.5 9 6]);
            S.mat_seen = seen;
            on = gbd.mat.choose(S).housing;
            tc.verifyEqual({on.grade, on.flown, on.ok}, {'ZE41', true, true});
            o = on.others(strcmp({on.others.grade}, 'EV31'));
            tc.verifyEqual([o.flown, o.ok], [false true]);
            tc.verifySubstring(o.why_en, '1.5 kg');
            tc.verifySubstring(o.why_tr, '1,5 kg');
            S.mat_flown = 'no';
            tc.verifyEqual(gbd.mat.choose(S).housing.grade, 'EV31');
            % nothing has flown as a planet pin: the choice is made among the others and says so
            pin = gbd.mat.choose(values('pt6a_1971')).pin;
            tc.verifyFalse(pin.flown);
            tc.verifySubstring(pin.reason_en, 'documented to fly');
        end

        function testTwoPercentCountAsEqual(tc)
            % within 2 % the cheaper grade is taken; beyond it the lighter one
            S = values('pt6a_1971');
            S.mat_flown = 'no';
            G = gbd.mat.data('grades');
            cost = @(id) G.cost(G.id == string(id));
            tc.assertLessThan(cost('A357'), cost('WE43'));
            S.mat_seen = shown('housing', {'A357', 'WE43'}, [7.1 7]);
            tc.verifyEqual(gbd.mat.choose(S).housing.grade, 'A357');
            S.mat_seen = shown('housing', {'A357', 'WE43'}, [7.2 7]);
            tc.verifyEqual(gbd.mat.choose(S).housing.grade, 'WE43');
        end

        function testTheGradeOfTheRingComesBeforeOtherTeeth(tc)
            % a nitrided ring whose layer does not reach deep enough gives way to a carburized one, and the reason
            % says what speaks against that; where both hold at the same mass the ring that is not quenched wins
            S = values('t56_a1');
            S.mat_seen = shown('ring', {'9310', 'P53', 'N13'}, [9 9 9]);
            S.mat_seen.ring.making_tr{3} = 'Sert tabaka yetmiyor';
            S.mat_seen.ring.making_en{3} = 'The hard layer is not deep enough';
            ring = gbd.mat.choose(S).ring;
            tc.verifyEqual({ring.grade, ring.ok, ring.treatment{1}}, {'9310', true, 'carburize'});
            tc.verifySubstring(ring.reason_en, 'Against it: A thin ring distorts when quenched.');
            tc.verifySubstring(ring.reason_tr, 'Buna karşı: İnce halka su verilirken çarpılır.');
            tc.verifySubstring(ring.reason_en, 'Only materials documented to fly in this part were looked at.');
            [S.mat_seen.ring.making_tr{3}, S.mat_seen.ring.making_en{3}] = deal('');
            tc.verifyEqual(gbd.mat.choose(S).ring.grade, '9310');         % N13: no document names a ring that flies
            S.mat_flown = 'no';
            ring = gbd.mat.choose(S).ring;
            tc.verifyEqual(ring.grade, 'N13');
            tc.verifySubstring(ring.reason_en, 'stays true');
            tc.verifySubstring(ring.others(strcmp({ring.others.grade}, 'P53')).why_en, 'the thin ring distorts');
            tc.verifySubstring(gbd.mat.choose(S).housing.reason_en, 'an estimate here');
            S.mat_seen.ring.kg = [9 9 10];                                      % it costs mass: the carburized one
            tc.verifyNotEqual(gbd.mat.choose(S).ring.grade, 'N13');
        end

        function testWhatTheDesignShowsCounts(tc)
            % a finding of the heat treatment refuses a grade; so does the best estimate of a temperature. The
            % highest estimate alone only decides between equal masses
            S = values('pt6a_1971');
            S.mat_seen = shown('ring', {'9310', 'P53', 'N13'}, [3 3 4]);
            tc.verifyEqual(gbd.mat.choose(S).ring.grade, '9310');
            S.mat_seen.ring.making_tr(1:2) = {'Çarpılma payı tutmuyor'};
            S.mat_seen.ring.making_en(1:2) = {'The allowance for distortion does not hold'};
            ring = gbd.mat.choose(S).ring;
            tc.verifyEqual({ring.grade, ring.ok}, {'N13', true});
            o = ring.others(strcmp({ring.others.grade}, '9310'));
            tc.verifyFalse(o.ok);
            tc.verifySubstring(o.why_en, 'distortion');
            S.mat_seen = shown('gear', {'9310', 'P53'}, [5 5]);
            tc.verifyEqual(gbd.mat.choose(S).gear.grade, '9310');
            [S.mat_seen.gear.T_C, S.mat_seen.gear.T_hi_C] = deal(130, 165);         % 9310: 150 °C
            gear = gbd.mat.choose(S).gear;
            tc.verifyEqual(gear.grade, 'P53');
            o = gear.others(strcmp({gear.others.grade}, '9310'));
            tc.verifyTrue(o.ok);
            tc.verifySubstring(o.why_en, '165');
            S.mat_seen.gear.T_hi_C = 201;                       % P53: 200 °C. Neither is certain, P53 by less
            tc.verifyEqual(gbd.mat.choose(S).gear.grade, 'P53');
            S.mat_seen.gear.T_hi_C = 165;
            S.mat_seen.gear.kg = [5 6];                                             % the lighter one, and the text warns
            gear = gbd.mat.choose(S).gear;
            tc.verifyEqual(gear.grade, '9310');
            tc.verifySubstring(gear.reason_en, '165');
            S.mat_seen.gear.T_C = 155;
            tc.verifyEqual(gbd.mat.choose(S).gear.grade, 'P53');
        end

        function testThePlatesOfTheCarrierFollowTheAlloy(tc)
            % 4340 keeps 0.25 b; Ti-6Al-4V needs 1080/827.4 of it, the ratio of the yield strengths
            [f, why] = gbd.mat.plateFactor('TI64');
            tc.verifyEqual(f, 1080 / 827.4, 'RelTol', 1e-3);
            tc.verifyEqual(why, 'strength');
            tc.verifyGreaterThan(f, (205000 / 116500)^(1 / 3));
            tc.verifyEqual(gbd.mat.plateFactor('4340'), 1);
            L = struct('s', struct('b', 40, 'dp', 100));
            in = struct('mat', struct('carrier', '4340'));
            [t, from] = gbd.cad.plan.carrierPlate(gbd.cad.plan.plates(L, in).s);
            tc.verifyEqual({t, from}, {10, gbdRule(L.s)});
            in.mat.carrier = 'TI64';
            [t, from] = gbd.cad.plan.carrierPlate(gbd.cad.plan.plates(L, in).s);
            tc.verifyEqual({t, from}, {14, 'calc:gbd.mat.plateFactor'});            % 13.05, whole millimetres
            % the page of the planet carrier takes the same plates
            res = designCase('M1');
            v = gbd.calc.carrierfea.designSets(res);
            thick = res;
            thick.R.in.mat.carrier = 'TI64';
            w = gbd.calc.carrierfea.designSets(thick);
            tc.verifyEqual([v(end).values.tA_mm, w(end).values.tA_mm], ...
                [0.25, ceil(100 * 0.25 * f * v(end).values.b_mm) / 100 / v(end).values.b_mm] * v(end).values.b_mm, 'AbsTol', 1);
            tc.verifyGreaterThan(w(end).values.tA_mm, v(end).values.tA_mm);
        end

        function testTheLimitOfTheTiltOfThePins(tc)
            % the closed form against a search over all corrections: at q = most one of them still holds at the
            % full load and at every part load, a little above it none does
            res = designCase('M1');
            x = gbd.mat.carrierTilt(res, '4340');
            tc.assertNumElements(x, 1);
            tc.verifyTrue(x.ok);
            v = gbd.calc.carrierfea.designSets(res).values;
            load = linspace(1e-3, 1, 4000);
            for part = [0.998, 1.002]
                q = part * x.most;
                holds = false;
                for p = linspace(max(0, 1 + q - v.KHb), 2 * q, 6000)
                    if 1 + q - p <= v.KHb
                        holds = holds || max(load .* sqrt(max(4 * (p - load * q) ./ load, 0))) <= v.KHb;
                    end
                end
                tc.verifyEqual(holds, part < 1);
            end
            % titanium leans more, as its modulus is smaller, and not more than that
            y = gbd.mat.carrierTilt(res, 'TI64');
            tc.verifyGreaterThan(y.tilt_um, x.tilt_um);
            tc.verifyLessThanOrEqual(y.tilt_um, 210000 / 116500 * 1.05 * x.tilt_um);
        end

        function testTheReviewOfADesign(tc)
            % the masses the design is drawn with; the carrier in titanium as if it were drawn anew
            res = designCase('M1');
            res.params.mat_flown = 'yes';
            seen = gbd.mat.review(res);
            P = gbd.cad.partPlan(res);
            drawn = @(kind, P) sum([P.parts(strcmp({P.parts.kind}, kind)).mass_kg] .* [P.parts(strcmp({P.parts.kind}, kind)).qty]);
            for x = {'gear', 'P53'; 'ring', 'N13'; 'carrier', '4340'; 'housing', 'A357'; 'race', '52100'}.'
                s = seen.(x{1});
                tc.verifyEqual(s.kg(strcmp(s.grade, x{2})), drawn(strrep(x{1}, 'race', 'bearing'), P), 'RelTol', 1e-6, x{1});
                tc.verifyGreaterThan(s.T_C, 60, x{1});
                tc.verifyGreaterThanOrEqual(s.T_hi_C, s.T_C, x{1});
            end
            thin = res;
            thin.R.in.mat.carrier = 'TI64';
            Q = gbd.cad.partPlan(thin);
            more = drawn('pin', Q) - drawn('pin', P);
            tc.verifyGreaterThan(more, 0);
            s = seen.carrier;
            tc.verifyEqual(s.kg(strcmp(s.grade, 'TI64')), drawn('carrier', Q) + more, 'RelTol', 0.02);
            tc.verifyTrue(all(cellfun(@isempty, s.tilt_tr(ismember(s.grade, {'4340', 'TI64'})))));
            % the liners of the bearing seats: they hold in the alloys the app may take
            s = seen.housing;
            tc.verifyTrue(all(cellfun(@isempty, s.seat_tr(ismember(s.grade, {'A357', 'WE43'})))));
            % what an earlier design refused stays refused, and the higher temperature stays
            old = struct('gear', struct('grade', {{'9310'}}, 'kg', 1, 'T_C', 170, 'T_hi_C', 190, 'making_tr', {{'x'}}, ...
                'making_en', {{'y'}}, 'tilt_tr', {{''}}, 'tilt_en', {{''}}, 'seat_tr', {{''}}, 'seat_en', {{''}}, ...
                'fatigue_tr', {{''}}, 'fatigue_en', {{''}}, 'safe', NaN));
            again = gbd.mat.review(res, old).gear;
            tc.verifyEqual([again.T_C, again.T_hi_C >= 190], [170, 1]);
            tc.verifyEqual(again.making_en{strcmp(again.grade, '9310')}, 'y');
        end

        function testTheCarrierIsCheckedForFatigue(tc)
            % the stress at the bore covers the finite element run of this plate with loose pins, which gave
            % 188 MPa at K_gamma times the even share, and is not more than 1.4 times that
            res = designCase('M1');
            x = gbd.mat.carrierFatigue(res, '4340');
            bore = x(strcmp({x.place}, 'bore'));
            sets = gbd.calc.carrierfea.designSets(res);
            KA = sets(1).values.KA;
            tc.verifyEqual(bore.load, 'start');                    % from nothing to the full load
            top = 2 * bore.swing;
            tc.verifyGreaterThan(top / KA, 188);
            tc.verifyLessThan(top / KA, 1.4 * 188);
            tc.verifyTrue(all([x.ok]));
            tc.verifyEqual([x.least], repmat(res.R.in.nf_min, 1, numel(x)));
            % the posts take a part of what goes from plate to plate, the pin presses on the edge of its hole
            tc.verifyEqual({x.place}, {'bore', 'fit', 'post'});
            tc.verifyTrue(x(3).share > 0.2 && x(3).share < 0.8);
            tc.verifyTrue(all(isnan([x(1:2).share])));
            [~, yield] = gbd.mat.plate('4340');
            tc.verifyEqual(x(2).allowed, yield - x(2).mean, 'RelTol', 1e-12);
            tc.verifyGreaterThan(x(2).mean, x(2).swing);            % the press fit and half of what the load adds

            % titanium: bare bores fret, shot peened and coated ones hold more
            y = gbd.mat.carrierFatigue(res, 'TI64');
            b = y(strcmp({y.place}, 'bore'));
            tc.verifyLessThan(b.bare, b.cured);
            tc.verifyEqual(b.safety, b.cured);
            tc.verifyLessThan(b.bare, bore.safety);

            % hot metal carries less; a strength nobody gives is not passed
            hot = gbd.mat.carrierFatigue(res, 'TI64', gbd.cad.partPlan(res), 200);
            cold = gbd.mat.carrierFatigue(res, 'TI64', gbd.cad.partPlan(res), 20);
            metal = ~strcmp({hot.place}, 'fit');                    % the yield strength counts there
            tc.verifyTrue(all([hot(metal).safety] < [cold(metal).safety]));
            z = gbd.mat.carrierFatigue(res, '4130');
            tc.verifyTrue(all(isnan([z(metal).safety])));
            tc.verifyFalse(any([z(metal).ok]));
        end

        function testAFlexiblePinSharesNothing(tc)
            % it stands in one plate: no post, the whole force and moment of the pin at its seat
            res = designCase('M1');
            loose = gbd.mat.carrierFatigue(res, 'TI64');
            res.detail = struct('coupling', 'spline', 'mount', 'flexpin');
            P = gbd.cad.partPlan(res);
            p = P.layout.mount.flex;
            x = gbd.mat.carrierFatigue(res, 'TI64', P);
            tc.verifyEqual({x.place}, {'bore', 'fit'});
            tc.verifyTrue(all(isnan([x.share])));
            tc.verifyTrue(all([x.safety] > 0));
            s = gbd.calc.carrierfea.designSets(res);
            s = s(1).values;
            plan = P.parts(strcmp({P.parts.kind}, 'carrier')).params;
            a = plan(strcmp({plan.name}, 'pin_circle_d')).value / 2;
            F = s.KA * s.Kgam * 1000 * s.T_Nm / (s.Np * a);
            edge = 2 / pi * F * (6 * p.a + 4 * p.s_seat) / (p.d_seat * p.s_seat^2);
            tc.verifyEqual(2 * x(2).swing, edge, 'RelTol', 0.01);   % as gbd.calc.housingfea.flexPin has it
            tc.verifyGreaterThan(x(2).mean, loose(2).mean / 2);
            tc.verifyLessThan(gbd.mat.carrierFatigue(res, 'TI64', P, 150).safety, x(1).safety * 1.2);
        end

        function testATiredCarrierIsRefused(tc)
            % the texts and numbers of the review, and the condition made of them
            res = designCase('M1');
            res.params.mat_flown = 'yes';
            s = gbd.mat.review(res).carrier;
            k = strcmp(s.grade, 'TI64');
            tc.verifyEmpty(s.fatigue_tr{k});
            tc.verifyGreaterThanOrEqual(s.safe(k), s.safe_least);
            S = values('study_t700');
            S.mat_seen.carrier = s;
            C = gbd.mat.conditions('carrier', 'TI64', S, 1);
            C = C(strcmp({C.id}, 'fatigue'));
            tc.verifyTrue(C.pass);
            tc.verifyEqual(contains(C.text_en, 'shot peened'), s.safe_bare(k) < s.safe_least);
            res.R.in.nf_min = 4;                                  % nothing stands that
            s = gbd.mat.review(res).carrier;
            tc.verifySubstring(s.fatigue_en{k}, 'pin bore');
            S.mat_seen.carrier = s;
            C = gbd.mat.conditions('carrier', 'TI64', S, 1);
            C = C(strcmp({C.id}, 'fatigue'));
            tc.verifyFalse(C.pass);
            tc.verifyEqual([C.value, C.limit], [s.safe(k), 4]);
        end

        function testAFindingOfTheDesignChangesTheMaterial(tc)
            % the ring gear of the PT6A: a carburized one needs more grinding stock than the case allows. The
            % app takes the nitrided one, designs again and says why; the user's material stays
            reg = gbd.accept.inputsOf('pt6a_1971');
            res = gbd.run(reg);
            tc.assertEqual(res.materials.ring.grade, '9310');
            res = gbd.size.settle(res);
            tc.assertTrue(res.ok);
            ring = res.materials.ring;
            tc.verifyEqual({ring.grade, ring.ok}, {'N13', true});
            tc.verifyEqual(gbd.mat.of(res.R.in, 'ring'), 'N13');
            o = ring.others(strcmp({ring.others.grade}, '9310'));
            tc.verifyFalse(o.ok);
            tc.verifySubstring(o.why_en, 'heat treatment');
            tc.verifyFalse(any(isnan(structfun(@(s) s.kg, res.materials))));
            % the design under other conditions keeps its materials
            S = gbd.mat.keep(reg.toStruct(), res);
            tc.verifyEqual({S.mat_ring, S.mat_carrier}, {'N13', 'TI64'});
            tc.verifyEqual(gbd.mat.choose(S).ring.grade, 'N13');
            reg.set('mat_ring', '9310');
            res = gbd.size.settle(gbd.run(reg));
            ring = res.materials.ring;
            tc.verifyEqual({ring.grade, ring.user, ring.ok}, {'9310', true, false});
        end

        function testAnotherRingSteelFindsWhatAFreshSearchFinds(tc)
            % the search with another steel of the ring takes the layouts of the one before. It finds what a
            % search finds that has none, and two steels with the same values share one search
            S = values('study_t700');
            S.architecture = 'M1';
            S.mat_ring = '9310';
            first = gbd.run(S);
            S.mat_ring = 'N13';
            second = gbd.run(S);
            tc.assertTrue(first.ok && second.ok);
            tc.verifyNotEqual(second.R.best.s2.r_pr.S_H2, first.R.best.s2.r_pr.S_H2);
            clear functions %#ok<CLFUNC>
            fresh = gbd.run(S);
            tc.verifyEqual(second.R, fresh.R);
            S.mat_gear = 'P53';
            other = gbd.run(S);
            tc.verifyEqual(gbd.mat.of(other.R.in, 'gear'), 'P53');
            tc.verifyEqual(other.R.best, fresh.R.best);
        end

        function testAnUnknownValueNeverPasses(tc)
            % a grade without a surface hardness, without a proven spline or without values breaks
            % a condition, and it is no choice of the input where the calculation lacks a value
            S = values('study_t700');
            for x = {'gear', '16NCD13', 'surface'; 'gear', 'FND', 'surface'; 'carrier', '4130', 'spline'; ...
                    'shaft', '300M', 'spline'; 'pin', '4340', 'surface'}.'
                C = gbd.mat.conditions(x{1}, x{2}, S, 1);
                tc.verifyFalse(C(strcmp({C.id}, x{3})).pass, [x{2} ' ' x{3}]);
            end
            P = gbd.mat.inputs();
            for p = P
                for id = p.grades
                    tc.verifyEmpty(gbd.mat.missing(p.part, id{1}), id{1});
                end
            end
            tc.verifyEqual(gbd.mat.missing('ring', 'S132'), {'all'});       % only its hardness is public
            tc.verifyEqual(gbd.mat.missing('housing', 'CFBMI'), {'all'});
            tc.verifyFalse(any(strcmp(P(strcmp({P.part}, 'shaft')).values, 'S132')));
        end

        function testTheMaterialOfTheUserStays(tc)
            % soft 4340 as a pin with rollers breaks a condition: it stays, and the run warns
            reg = todayMaterials(studyRegistry());
            reg.set('mat_pin', '4340');
            reg.set('mat_housing', 'WE43');
            s = gbd.mat.choose(reg.toStruct()).pin;
            tc.verifyEqual({s.grade, s.user, s.ok}, {'4340', true, false});
            tc.verifySubstring(s.reason_en, '58 HRC');
            res = gbd.run(reg);
            tc.assertTrue(res.ok, res.message_en);
            tc.verifyEqual(res.materials.pin.grade, '4340');
            tc.verifyEqual(gbd.mat.of(res.R.in, 'pin'), '4340');
            W = gbd.report.designWarnings(res);
            w = W(strcmp({W.code}, 'material'));
            tc.assertEqual({w.field, w.severity}, {'mat_pin', 'warning'});
            tc.verifySubstring(w.msg_en, '58 HRC');
            % the magnesium housing is lighter by its density (1.84 against 2.68 g/cm³)
            study = cachedRun(todayMaterials(studyRegistry()));
            tc.verifyLessThan(res.R.best.mass.housing, 0.8 * study.R.best.mass.housing);
            tc.verifyLessThan(res.R.best.mass.total, study.R.best.mass.total);
        end

        function testHotOilRulesOutTheSteelsThatSoften(tc)
            % at 160 °C 9310 (150 °C) is out for the gears, and the choice says so
            S = values('study_t700');
            S.T_oil_out_C = 160;
            sel = gbd.mat.choose(S);
            tc.verifyEqual(sel.gear.grade, 'P53');
            o = sel.gear.others(strcmp({sel.gear.others.grade}, '9310'));
            tc.verifyFalse(o.ok);
            tc.verifySubstring(o.why_en, '150');
            % so hot that nothing holds: the app says that none does
            S.T_oil_out_C = 700;
            sel = gbd.mat.choose(S);
            tc.verifyFalse(sel.gear.ok);
            tc.verifySubstring(sel.gear.reason_en, 'No material keeps every condition');
        end

        function testTheRingsAreOfTheSteelTheLifeIsCalculatedWith(tc)
            % the published factors hold for a steel: CEVM for 52100, VIM-VAR for M50 (NASA TM-87014)
            S = values('study_t700');
            asked = @(sel) any(strcmp({sel.race.checks.id}, 'steel'));
            tc.verifyFalse(asked(gbd.mat.choose(S)));
            for x = {'cevm', 'vimvar'; '52100', 'M50'}
                S.shaft_brg_steel = x{1};
                S.planet_steel = x{1};
                sel = gbd.mat.choose(S);
                tc.verifyEqual(sel.race.grade, x{2});
                tc.verifyTrue(asked(sel));
            end
            % the user's own ring steel stays, and the review says that the two do not go together
            S.mat_race = '52100';
            sel = gbd.mat.choose(S);
            tc.verifyEqual(sel.race.grade, '52100');
            c = sel.race.checks(strcmp({sel.race.checks.id}, 'steel'));
            tc.verifyFalse(c.pass);
            tc.verifySubstring(c.text_en, 'VIM-VAR for M50');
            tc.verifyFalse(sel.race.ok);
        end

        function testTheGoalOrdersTheMaterials(tc)
            S = values('study_t700');
            G = gbd.mat.data('grades');
            cost = @(id) G.cost(G.id == string(id));
            light = gbd.mat.choose(S);
            S.objective = 'cost';
            cheap = gbd.mat.choose(S);
            for part = {'gear', 'pin', 'carrier', 'housing', 'race'}
                [a, b] = deal(light.(part{1}), cheap.(part{1}));
                k = strcmp({b.others.grade}, a.grade);
                if any(k)                                       % another one: cheaper altogether
                    tc.verifyLessThan(b.figure * cost(b.grade), b.others(k).figure * cost(a.grade), part{1});
                end
            end
            S.objective = 'overhaul';
            long = gbd.mat.choose(S).gear;
            free = long.others([long.others.choose] & [long.others.ok]);
            room = @(c) c(strcmp({c.id}, 'temperature')).margin;
            tc.verifyTrue(all(arrayfun(@(o) room(o.checks), free) <= room(long.checks)));
        end

        function testTheChoiceReachesTheCalculation(tc)
            % ring, shaft and housing change what is calculated; the rest of in stays
            S = todayMaterials(studyRegistry().toStruct());
            in = gbd.arch.baseInputs(S);
            tc.verifyEqual([in.shaft_su, in.shaft_sy, in.ring_sHlim, in.ring_sFlim, in.rho_al], [1240 1080 1250 420 2.68e-6]);
            S.mat_shaft = 'TI64'; S.mat_housing = 'WE43'; S.mat_ring = '9310';
            [x, sel] = gbd.arch.baseInputs(S);
            tc.verifyEqual([x.shaft_su, x.shaft_sy, x.shaft_E, x.rho_al], [896.3 827.4 116500 1.84e-6]);
            % the fatigue strength of the metal itself: 282.7 MPa, not half of 896.3
            tc.verifyEqual(min(0.5 * x.shaft_su, 700) * x.ka, 282.7 * 1.38 * 896.3^-0.067, 'RelTol', 1e-12);
            tc.verifyEqual([x.ring_sHlim, x.ring_sFlim, x.ring_ZNT_static, x.ring_YNT_static], ...
                [1500, 500, x.ZNT_static, x.YNT_static]);
            life = gbd.arch.stage.planetLife(39, 31, 101, 5, 6000, x);
            tc.verifyEqual(life.steel, {'case', 'case', 'case'});
            tc.verifyTrue(sel.shaft.user && strcmp(x.mat.shaft, 'TI64'));
            tc.verifyEqual([x.shaft_rho, x.cast_sy], [gbd.mat.value('TI64', 'rho', 20), gbd.mat.value('WE43', 'Rp02', 20)]);
            x = rmfield(x, {'shaft_rho', 'cast_sy'});                    % only of metals that differ from the default
            % titanium bends more than steel, so the propeller shaft starts thicker
            tc.verifyEqual(x.shaft_d0_prop, gbd.arch.layout.propStart(x));
            tc.verifyGreaterThan(x.shaft_d0_prop, in.shaft_d0_prop);
            names = {'mat', 'shaft_su', 'shaft_sy', 'shaft_E', 'shaft_d0_prop', 'ka', 'rho_al', 'ring_sHlim', ...
                'ring_sFlim', 'ring_steel', 'ring_ZNT_static', 'ring_YNT_static'};
            tc.verifyEqual(rmfield(x, names), rmfield(in, names));      % the study gives its layout
        end

        function testWithoutTheInputsNothingChanges(tc)
            S = studyRegistry().toStruct();
            names = fieldnames(S);
            [in, sel] = gbd.arch.baseInputs(rmfield(S, names(startsWith(names, 'mat_'))));
            tc.verifyEqual(sel, struct());
            tc.verifyFalse(isfield(in, 'mat'));
            tc.verifyEqual([in.shaft_sy, in.ring_sHlim], [1100 1250]);
        end

        function testTheInputsAndTheirCards(tc)
            % every choice has its name and its card, in both languages
            for p = gbd.mat.inputs()
                K = gbd.ui.choiceCards(p.id);
                tc.verifyEqual({K.options.value}, p.values, p.id);
                for lang = {'tr', 'en'}
                    for v = p.values
                        tc.verifyGreaterThan(strlength(gbd.ui.str(['choice_' p.id '_' v{1}], lang{1})), 1);
                    end
                    tc.verifyGreaterThan(strlength(gbd.ui.str(['help_' p.id], lang{1})), 30);
                end
            end
        end

        function testTheTraceNamesTheInput(tc)
            S = todayMaterials(studyRegistry().toStruct());
            in = gbd.arch.baseInputs(S);
            s = gbd.arch.entries.materialSource(in, 'shaft', 'x');
            tc.verifyEqual(s, 'parametre: mat_shaft (4340)');
            tc.verifySubstring(gbd.report.sourceText(s, 'en'), 'Material of the shafts');
            tc.verifyEqual(gbd.arch.entries.materialSource(exampleInputs(), 'shaft', 'x'), 'x');
        end
    end
end

function seen = shown(part, grades, kg)
% What a design shows of a part: these masses, 100 °C and no findings.
none = repmat({''}, 1, numel(grades));
seen.(part) = struct('grade', {grades}, 'kg', kg, 'T_C', 100, 'T_hi_C', 110, 'making_tr', {none}, 'making_en', {none}, ...
    'tilt_tr', {none}, 'tilt_en', {none}, 'seat_tr', {none}, 'seat_en', {none}, ...
    'fatigue_tr', {none}, 'fatigue_en', {none}, 'safe', NaN(size(kg)), 'safe_bare', NaN(size(kg)), 'safe_least', NaN);
end

function s = gbdRule(stage)
% The source of a plate the alloy does not change.
[~, s] = gbd.cad.plan.carrierPlate(stage);
end

function S = values(engine)
S = gbd.accept.inputsOf(engine).toStruct();
end
