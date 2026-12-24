classdef ProdRouteTest < matlab.unittest.TestCase
    %PRODROUTETEST The manufacturing routes (gbd.prod.route, gbd.prod.routeChecks): the
    %   operations of every kind of part in their order, their reasons, what is left out and
    %   why, the changes of the user, and that an order nobody can make is found.

    properties (Constant)
        % the route of each part of the fixture
        OPS = struct( ...
            'planet', ['forge normalize rough_turn hob deburr carburize harden subzero temper bore_grind ' ...
                'gear_grind temper_etch magnetic shot_peen superfinish gear_inspect mark'], ...
            'ring', ['ring_roll quench_temper rough_turn stress_relieve finish_turn shape deburr nitride hone ' ...
                'superfinish magnetic gear_inspect mark'], ...
            'pinion', ['bar_cut normalize rough_turn hob deburr carburize harden subzero temper cyl_grind ' ...
                'gear_grind temper_etch magnetic shot_peen superfinish gear_inspect balance mark'], ...
            'planet_pin', ['bar_cut rough_turn carburize harden subzero temper cyl_grind temper_etch ' ...
                'superfinish magnetic mark'], ...
            'prop_shaft', ['forge normalize rough_turn gun_drill quench_temper finish_turn spline_cut cyl_grind ' ...
                'magnetic shot_peen plate magnetic balance mark'], ...
            'carrier', ['forge ultrasonic normalize rough_turn quench_temper finish_mill stress_relieve ' ...
                'line_bore bore_grind magnetic shot_peen balance mark'], ...
            'housing_rear', ['cast heat_t6 xray penetrant rough_mill finish_mill penetrant pressure_test ' ...
                'coat liner_fit line_bore paint mark'], ...
            'brg_prop_roller', 'buy incoming')
    end

    methods (Test)
        function testSpecExample(tc)
            r = routeOf('planet');
            list = {r.ops.op};
            order = {'forge', 'normalize', 'rough_turn', 'hob', 'carburize', 'gear_grind', 'gear_inspect'};
            [found, at] = ismember(order, list);
            tc.verifyTrue(all(found));
            tc.verifyGreaterThan(diff(at), 0);
        end

        function testRouteOfEveryKind(tc)
            for it = prodFixture().items
                r = gbd.prod.route(it.part, it.heat, it.mfg);
                tc.verifyEqual(strjoin({r.ops.op}, ' '), tc.OPS.(it.part.id), it.part.id);
                tc.verifyEqual([r.ops.no], 10 * (1:numel(r.ops)), it.part.id);
                tc.verifyEqual(unique({r.ops.origin}), {'kural'}, it.part.id);
                tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')), it.part.id);
                order = r.checks(strcmp({r.checks.id}, 'order'));
                tc.verifyEqual(order.state, 'pass', it.part.id);
                tc.verifyEqual(r.version, '2');
                for list = {r, 'route'; r.ops, 'ops'; r.skipped, 'skipped'}.'
                    tc.verifyEqual(fieldnames(list{1}), fieldnames(gbd.prod.shape(list{2})), it.part.id);
                end
            end
        end

        function testRulesOfOneRouteAgreeWithTheOrder(tc)
            % every kind with every heat treatment, blank, hob and surface: a route without a
            % broken rule, or the answer that there is none
            Q = prodFixture();
            heats = {'carburize', 'nitride', 'through', 't6', 'none'};
            seats = {'bearing_seat_shaft', 'spline_seat', 'raceway', 'seat', 'flange_face'};
            none = {};
            for it = Q.items(1:7)
                for k = 1:numel(heats)
                    h = it.heat;
                    h.process = heats{k};
                    for mfg = {'forged', 'bar', 'casting'}
                        for s = 0:numel(seats) * (k <= 3 && strcmp(mfg{1}, it.mfg))
                            p = it.part;
                            if s > 0
                                more = p.surfaces(1);
                                more.type = seats{s};
                                p.surfaces(end + 1) = more;
                            end
                            r = gbd.prod.route(p, h, mfg{1}, struct('hob_clear', mod(s, 2) == 0));
                            what = strjoin([{p.kind}, heats(k), mfg, {strjoin({r.ops.op}, ' ')}], ' ');
                            if isempty(r.ops)
                                tc.verifyEqual({r.checks.state}, {'not_evaluated'}, what);
                                tc.verifyNotEmpty(r.checks.reason_tr);
                                none{end + 1} = [p.kind ' ' heats{k}]; %#ok<AGROW>
                            elseif ~strcmp(mfg{1}, 'casting') || strcmp(p.kind, 'housing')
                                tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')), what);
                            else                       % nothing makes a cast gear or shaft
                                tc.verifyEqual({r.checks(strcmp({r.checks.state}, 'finding')).id}, {'blank'}, what);
                            end
                        end
                    end
                end
            end
            routes = {'gear', 'ring', 'shaft', 'pin'};
            for k = 1:numel(routes)
                tc.verifyFalse(any(ismember(strcat(routes{k}, {' '}, heats(1:3)), none)), routes{k});
            end
            tc.verifyTrue(all(ismember({'gear t6', 'housing carburize', 'carrier none'}, none)));
        end

        function testBarInsteadOfForging(tc)
            it = itemOf('planet');
            r = gbd.prod.route(it.part, it.heat, 'bar');
            tc.verifyEqual({r.ops(1:2).op}, {'bar_cut', 'normalize'});
            tc.verifyFalse(any(strcmp({r.ops.op}, 'forge')));
            it = itemOf('prop_shaft');
            r = gbd.prod.route(it.part, it.heat, 'bar');
            tc.verifyEqual({r.ops(1:2).op}, {'bar_cut', 'rough_turn'});
            tc.verifyEqual({r.skipped.op}, {'normalize'}, 'left out, with its reason');
        end

        function testNitridedRingIsNotGround(tc)
            r = routeOf('ring');
            tc.verifyFalse(any(ismember({'gear_grind', 'temper_etch'}, {r.ops.op})));
            tc.verifyEqual({r.skipped.op}, {'gear_grind', 'temper_etch'});
            tc.verifySubstring(r.skipped(1).why_tr, 'ince');
            tc.verifySubstring(r.skipped(1).why_en, 'thin');
            % the core gets its strength and the ring its rest before the nitriding
            at = @(op) find(strcmp({r.ops.op}, op));
            tc.verifyLessThan([at('quench_temper') at('stress_relieve')], at('nitride'));
        end

        function testShoulderTooCloseMeansShaping(tc)
            it = itemOf('pinion');
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('hob_clear', false));
            tc.verifyFalse(any(strcmp({r.ops.op}, 'hob')));
            shape = r.ops(strcmp({r.ops.op}, 'shape'));
            tc.verifySubstring(shape.why_tr, 'omuz');
            tc.verifyEqual({r.skipped.op}, {'hob'});
            tc.verifySubstring(r.skipped.why_en, 'shoulder');
        end

        function testPlanetRouteOfAnotherDesign(tc)
            % a planet gear planned by hand for another gearbox has the
            % same operations. It was shot peened before the grinding; MIL-S-13165C, 3.3.1 and
            % 3.3.4 want the grinding and the crack inspection first
            P107 = strsplit(['forge normalize rough_turn hob carburize harden subzero temper shot_peen bore_grind ' ...
                'gear_grind temper_etch magnetic superfinish gear_inspect mark']);
            list = {routeOf('planet').ops.op};
            list = list(ismember(list, P107));
            tc.verifyEqual(sort(list), sort(P107));
            tc.verifyEqual(list(~strcmp(list, 'shot_peen')), P107(~strcmp(P107, 'shot_peen')));
        end

        function testDatumBurnCracksAndPeening(tc)
            % the surfaces the teeth are measured from come first, then the teeth, the burn, the
            % cracks and at last the balls
            for c = {'planet', 'bore_grind'; 'pinion', 'cyl_grind'}.'
                r = routeOf(c{1});
                [~, at] = ismember({'temper', c{2}, 'gear_grind', 'temper_etch', 'magnetic', 'shot_peen', 'superfinish'}, ...
                    {r.ops.op});
                tc.verifyEqual(diff(at), ones(1, 6), c{1});
                tc.verifySubstring(r.ops(at(2)).why_tr, 'Dişlerin salgısı');
                tc.verifySubstring(r.ops(at(5)).why_en, 'the balls close the mouth of fine cracks');
            end
            for id = {'prop_shaft', 'carrier'}
                r = routeOf(id{1});
                at = @(op) find(strcmp({r.ops.op}, op), 1);
                tc.verifyEqual(at('shot_peen'), at('magnetic') + 1, id{1});
            end
        end

        function testHousingIsCoatedBeforeItsLiners(tc)
            it = itemOf('housing_rear');
            r = gbd.prod.route(it.part, it.heat, it.mfg);
            list = {r.ops.op};
            tc.verifyEqual(find(strcmp(list, 'penetrant')), ...
                [find(strcmp(list, 'rough_mill')) - 1, find(strcmp(list, 'finish_mill')) + 1], 'as cast and after machining');
            [~, at] = ismember({'finish_mill', 'pressure_test', 'coat', 'liner_fit', 'line_bore', 'paint'}, list);
            tc.verifyGreaterThan(diff(at), 0);
            tc.verifySubstring(r.ops(strcmp(list, 'coat')).why_en, 'not masked');
            tc.verifySubstring(r.ops(strcmp(list, 'line_bore')).why_en, 'only the steel liner');
            % no stress relief after T6, with the reason and what is done instead
            k = strcmp({r.skipped.op}, 'stress_relieve');
            tc.verifyEqual(nnz(k), 1);
            tc.verifySubstring(r.skipped(k).why_en, 'clamped lightly');
            E = edits({'stress_relieve', 55, 'add'});
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
            tc.verifyEqual({r.checks(strcmp({r.checks.state}, 'finding')).id}, {'t6_stress_relieve'});
            tc.verifySubstring(r.checks(strcmp({r.checks.id}, 't6_stress_relieve')).reason_en, 'Take “Stress relieving” out');
            % a housing without a bearing: no liner, its holes are bored before the coating
            p = it.part;
            p.surfaces = p.surfaces(~strcmp({p.surfaces.type}, 'bearing_seat_housing'));
            r = gbd.prod.route(p, it.heat, it.mfg);
            tc.verifyEqual(strjoin({r.ops.op}, ' '), ['cast heat_t6 xray penetrant rough_mill finish_mill ' ...
                'line_bore penetrant pressure_test coat paint mark']);
            tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')));
        end

        function testHollowShaftIsDrilledBeforeItIsHardened(tc)
            r = routeOf('prop_shaft');
            at = @(op) find(strcmp({r.ops.op}, op));
            tc.verifyLessThan(at('gun_drill'), at('quench_temper'));
            tc.verifyLessThan(at('quench_temper'), at('finish_turn'));
            % the steel takes up hydrogen when it is plated: one more look for cracks
            tc.verifyEqual(at('magnetic'), at('plate') + [-2 1]);
            solid = gbd.prod.manualPart('shaft', struct('d_o', 60, 'L', 300));
            r = gbd.prod.route(solid, itemOf('prop_shaft').heat, 'forged');
            tc.verifyFalse(any(ismember({'gun_drill', 'plate', 'spline_cut', 'cyl_grind'}, {r.ops.op})));
        end

        function testHelixCorrectionHasItsPlace(tc)
            it = itemOf('planet');
            grind = @(r) r.ops(strcmp({r.ops.op}, 'gear_grind'));
            r = gbd.prod.route(it.part, it.heat, it.mfg);
            c = r.checks(strcmp({r.checks.id}, 'helix'));
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_tr, 'Planet taşıyıcı (FEA)');
            tc.verifySubstring(grind(r).gate_tr, 'Helis düzeltmesi');
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('helix_um', 24.6));
            c = r.checks(strcmp({r.checks.id}, 'helix'));
            tc.verifyEqual({c.state, c.value, c.unit}, {'pass', 24.6, 'µm'});
            tc.verifySubstring(grind(r).gate_tr, '24,6 µm');
            tc.verifySubstring(grind(r).gate_en, '24.6 µm');
            % the pinion does not turn on a carrier
            tc.verifyFalse(any(strcmp({routeOf('pinion').checks.id}, 'helix')));
        end

        function testGatesNameTheNumbersOfTheHeatTreatment(tc)
            r = routeOf('planet');
            gate = @(op, lang) r.ops(strcmp({r.ops.op}, op)).(['gate_' lang]);
            tc.verifySubstring(gate('carburize', 'tr'), '0,65–0,85 mm');
            tc.verifySubstring(gate('carburize', 'en'), '0.65–0.85 mm');
            tc.verifySubstring(gate('temper', 'tr'), '58–63 HRC');
            tc.verifySubstring(gate('temper', 'tr'), 'en az 30 HRC');
            tc.verifySubstring(gate('gear_grind', 'en'), '0.15 mm');
            % what is not known is not named
            it = itemOf('planet');
            h = it.heat;
            [h.before_lo, h.before_hi, h.stock] = deal(NaN);
            [h.case_HRC, h.core_HRC] = deal([NaN NaN]);
            r = gbd.prod.route(it.part, h, it.mfg);
            texts = [{r.ops.gate_tr}, {r.ops.gate_en}];
            tc.verifyFalse(any(contains(texts, {'NaN', '{', '}'})));
            tc.verifyEmpty(r.ops(strcmp({r.ops.op}, 'temper')).gate_tr);
            tc.verifyNotEmpty(r.ops(strcmp({r.ops.op}, 'carburize')).gate_tr);
        end

        % ---- the changes of the user
        function testEditedRouteThatBreaksTheOrder(tc)
            % the teeth ground before they are carburized
            it = itemOf('planet');
            E = edits({'gear_grind', 120, 'remove'; 'gear_grind', 55, 'add'});
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
            list = {r.ops.op};
            tc.verifyEqual(numel(list), 17, 'nothing lost');
            tc.verifyEqual(find(strcmp(list, 'gear_grind')), find(strcmp(list, 'carburize')) - 1, 'the change is kept');
            tc.verifyEqual({r.ops(strcmp(list, 'gear_grind')).origin}, {'kullanıcı'});
            tc.verifyEqual([r.ops.no], 10 * (1:17));
            c = r.checks(strcmp({r.checks.id}, 'carburize_gear_grind'));
            tc.verifyEqual(c.state, 'finding');
            tc.verifyEqual(c.value, r.ops(strcmp(list, 'gear_grind')).no);
            tc.verifySubstring(c.reason_tr, 'çarpıt');
            tc.verifySubstring(c.reason_en, 'distorts');
            tc.verifyFalse(any(strcmp({r.checks.id}, 'order')));
            % the nitrided ring ground after all
            it = itemOf('ring');
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', edits({'gear_grind', 85, 'add'})));
            tc.verifyEqual({r.ops(8:10).op}, {'nitride', 'gear_grind', 'hone'});
            tc.verifyEqual({r.skipped.op}, {'temper_etch'}, 'no longer left out');
            c = r.checks(strcmp({r.checks.id}, 'gear_grind_nitride'));
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.reason_tr, 'ince');
            % ground before the nitriding it can be made
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', edits({'gear_grind', 75, 'add'})));
            tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')));
        end

        function testImpossibleOrdersAreCaught(tc)
            % part, the operation moved, where to, a rule that finds it
            cases = {
                'planet', 'hob', 85, 'hob_carburize'
                'planet', 'temper', 25, 'harden_temper'
                'planet', 'harden', 45, 'carburize_harden'
                'planet', 'temper_etch', 105, 'gear_grind_etch'
                'planet', 'superfinish', 105, 'gear_grind_superfinish'
                'planet', 'magnetic', 95, 'gear_grind_magnetic'
                'planet', 'magnetic', 145, 'magnetic_shot_peen'
                'planet', 'temper_etch', 145, 'etch_shot_peen'
                'planet', 'bore_grind', 115, 'bore_grind_gear_grind'
                'pinion', 'cyl_grind', 115, 'cyl_grind_gear_grind'
                'planet', 'shot_peen', 95, 'bore_grind_shot_peen'
                'planet', 'shot_peen', 105, 'gear_grind_shot_peen'
                'pinion', 'shot_peen', 95, 'cyl_grind_shot_peen'
                'planet', 'gear_inspect', 105, 'gear_grind_gear_inspect'
                'planet', 'gear_inspect', 145, 'superfinish_gear_inspect'
                'planet', 'normalize', 95, 'normalize_carburize'
                'planet', 'shot_peen', 65, 'temper_shot_peen'
                'planet', 'forge', 65, 'blank'
                'ring', 'shape', 95, 'shape_nitride'
                'ring', 'quench_temper', 95, 'core_nitride'
                'ring', 'stress_relieve', 95, 'stress_nitride'
                'ring', 'hone', 65, 'nitride_hone'
                'prop_shaft', 'finish_turn', 45, 'quench_temper_finish_turn'
                'prop_shaft', 'gun_drill', 95, 'drill_finish_turn'
                'prop_shaft', 'shot_peen', 115, 'peen_plate'
                'prop_shaft', 'balance', 75, 'cyl_grind_balance'
                'pinion', 'balance', 105, 'gear_grind_balance'
                'carrier', 'line_bore', 55, 'stress_line_bore'
                'carrier', 'finish_mill', 45, 'quench_temper_finish_mill'
                'housing_rear', 'heat_t6', 115, 't6_line_bore'
                'housing_rear', 'line_bore', 65, 'liner_line_bore'
                'housing_rear', 'coat', 75, 'pressure_coat'
                'housing_rear', 'coat', 105, 'coat_liner'
                'housing_rear', 'coat', 125, 'coat_paint'
                'housing_rear', 'paint', 105, 'line_bore_paint'
                'housing_rear', 'finish_mill', 95, 'mill_coat'
                'housing_rear', 'finish_mill', 85, 'mill_pressure'
                'brg_prop_roller', 'incoming', 5, 'buy_incoming'};
            for c = cases.'
                it = itemOf(c{1});
                base = gbd.prod.route(it.part, it.heat, it.mfg);
                no = base.ops(find(strcmp({base.ops.op}, c{2}), 1)).no;
                E = edits({c{2}, no, 'remove'; c{2:3}, 'add'});
                r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
                tc.verifyEqual(sort({r.ops.op}), sort({base.ops.op}), strjoin(c([1 2 4]).'));
                found = {r.checks(strcmp({r.checks.state}, 'finding')).id};
                tc.verifyTrue(any(strcmp(found, c{4})), [strjoin(c([1 2 4]).') ': ' strjoin(found, ' ')]);
            end
        end

        function testTitaniumCarrierIsPeenedThenCoated(tc)
            % its pin bores get the coating the fatigue check counts on, after the last cut and
            % the peening; a steel carrier has none
            it = itemOf('carrier');
            tc.verifyFalse(any(strcmp({gbd.prod.route(it.part, it.heat, it.mfg).ops.op}, 'hard_coat')));
            it.part.material = 'TI64';
            it.part.grade = 'TI64';
            h = gbd.prod.heat(it.part, gbd.prod.grade('TI64'));
            r = gbd.prod.route(it.part, h, it.mfg);
            tc.verifyEqual(strjoin({r.ops.op}, ' '), ['forge ultrasonic rough_turn finish_mill stress_relieve line_bore ' ...
                'bore_grind penetrant shot_peen hard_coat balance mark']);
            tc.verifyEqual(r.checks(strcmp({r.checks.id}, 'order')).state, 'pass');
            at = @(op) r.ops(strcmp({r.ops.op}, op)).no;
            for c = {'shot_peen', 'hard_coat', 5, 'peen_hard_coat'; 'line_bore', 'hard_coat', 5, 'line_bore_hard_coat'; ...
                    'balance', 'hard_coat', -5, 'hard_coat_balance'}.'
                E = edits({c{1}, at(c{1}), 'remove'; c{1}, at(c{2}) + c{3}, 'add'});
                q = gbd.prod.route(it.part, h, it.mfg, struct('edits', E));
                tc.verifyTrue(any(strcmp({q.checks(strcmp({q.checks.state}, 'finding')).id}, c{4})), c{4});
            end
        end

        function testRepeatedOperations(tc)
            % an operation done twice: what cannot be made good is found, a second inspection,
            % a second deburring or a whole second pass is not
            F = struct('kind', 'gear', 'make', 'make', 'mfg', 'forged', 'heat', 'carburize', 'teeth', 'external', ...
                'helical', false, 'deep_bore', false, 'flange', false, 'hob_clear', true, 'magnetizable', true, ...
                'surfaces', {{'gear_teeth'}});
            cases = {
                'forge carburize harden temper hob carburize harden temper', 'hob_carburize'
                'forge hob deburr carburize harden temper hob deburr gear_grind temper_etch magnetic', 'hob_carburize'
                'forge hob deburr carburize harden temper deburr gear_grind temper_etch magnetic', ''
                'forge hob gear_grind temper_etch gear_grind temper_etch magnetic', ''
                'forge hob gear_grind temper_etch gear_grind magnetic', 'gear_grind_etch'
                'forge gear_grind superfinish temper_etch superfinish magnetic', 'etch_superfinish'
                'forge gear_grind temper_etch superfinish gear_grind temper_etch superfinish magnetic', ''
                'forge gear_grind temper_etch superfinish temper_etch magnetic', 'etch_superfinish'
                'forge harden subzero temper harden subzero temper', ''
                'forge subzero harden subzero temper', 'harden_subzero'
                'forge harden subzero harden temper', 'harden_subzero'
                'forge finish_mill ultrasonic finish_mill', 'ultrasonic_mill'
                'forge ultrasonic finish_mill ultrasonic', ''
                'forge hob shot_peen carburize harden temper shot_peen', 'magnetic_shot_peen'
                'forge hob magnetic shot_peen carburize harden temper magnetic shot_peen', ''
                'forge magnetic cyl_grind magnetic plate magnetic', ''
                'forge cyl_grind magnetic plate magnetic cyl_grind', 'cyl_grind_magnetic'};
            for c = cases.'
                list = strsplit(c{1});
                ops = struct('op', list, 'no', num2cell(10 * (1:numel(list))));
                C = gbd.prod.routeChecks(ops, F);
                found = {C(strcmp({C.state}, 'finding')).id};
                if isempty(c{2})
                    tc.verifyEmpty(found, [c{1} ': ' strjoin(found)]);
                else
                    tc.verifyTrue(ismember(c{2}, found), [c{1} ': ' strjoin(found)]);
                end
            end
            % the finding names the hardening that came too early
            list = strsplit(cases{1});
            ops = struct('op', list, 'no', num2cell(10 * (1:numel(list))));
            C = gbd.prod.routeChecks(ops, F);
            c = C(strcmp({C.id}, 'hob_carburize'));
            tc.verifyEqual(c.value, 20);
            tc.verifySubstring(c.reason_en, '“Carburizing” (no. 20) stands before “Hobbing” (no. 50)');
        end

        function testOperationTakenOut(tc)
            it = itemOf('planet');
            for c = {'temper', 'harden_temper'; 'temper_etch', 'gear_grind_etch'; 'magnetic', 'gear_grind_magnetic'; ...
                    'forge', 'blank'}.'
                r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', edits({c{1}, NaN, 'remove'})));
                tc.verifyFalse(any(strcmp({r.ops.op}, c{1})));
                tc.verifyEqual({r.skipped.op}, c(1));
                tc.verifyTrue(any(strcmp({r.checks.id}, c{2}) & strcmp({r.checks.state}, 'finding')), c{2});
            end
            % superfinishing is a choice
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', edits({'superfinish', 150, 'remove'})));
            tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')));
        end

        function testChangeThatCannotBeMade(tc)
            it = itemOf('planet');
            E = edits({'nitride', 50, 'remove'; 'laser', 50, 'add'});
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
            tc.verifyEqual(strjoin({r.ops.op}, ' '), tc.OPS.planet);
            lost = r.checks(startsWith({r.checks.id}, 'edit_'));
            tc.verifyEqual({lost.state}, {'finding', 'finding'});
            tc.verifySubstring(lost(1).reason_tr, 'Nitrürleme');
            % the rows of another part do not count
            E = table("ring", "mark", 10, "remove", 'VariableNames', {'part', 'op', 'seq', 'action'});
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
            tc.verifyEqual(strjoin({r.ops.op}, ' '), tc.OPS.planet);
        end

        % ---- texts
        function testEveryStepSaysWhy(tc)
            T = gbd.prod.data('routes');
            tc.verifyTrue(all(strlength(T.why_tr) > 20 & strlength(T.why_en) > 20));
            tc.verifyEqual(unique(T.version), "2");
            for it = prodFixture().items
                r = gbd.prod.route(it.part, it.heat, it.mfg);
                machines = gbd.prod.data('machines').id;
                tc.verifyTrue(all(ismember({r.ops.machine}, machines)));
                for s = {r.ops.why_tr, r.ops.why_en, r.ops.name_tr, r.ops.name_en, r.ops.source_tr, r.ops.source_en}
                    tc.verifyNotEmpty(s{1}, it.part.id);
                end
            end
        end

        function testAnOrderWithoutRulesIsNotPassed(tc)
            % no rule speaks about cutting and marking alone: the app must not call their order right
            it = itemOf('planet');
            r = gbd.prod.route(it.part, it.heat, 'bar');
            ops = r.ops(ismember({r.ops.op}, {'bar_cut', 'mark'}));
            tc.assertNumElements(ops, 2);
            C = gbd.prod.routeChecks(ops, gbd.prod.facts(it.part, it.heat, 'bar'));
            c = C(strcmp({C.id}, 'order'));
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyNotEmpty(c.reason_tr);
        end

        function testReasonsInBothLanguages(tc)
            for name = {'routes', 'route_order'}
                T = gbd.prod.data(name{1});
                for c = T.Properties.VariableNames(startsWith(T.Properties.VariableNames, {'why_', 'gate_'}))
                    s = T.(c{1})(T.(c{1}) ~= "");
                    tc.verifyTrue(all(endsWith(s, ".")), c{1});
                    tc.verifyFalse(any(contains(erase(s, "{" + lettersPattern + "}"), ["{", "_"])), c{1});
                end
            end
            it = itemOf('planet');
            E = edits({'gear_grind', 120, 'remove'; 'gear_grind', 55, 'add'; 'temper_etch', NaN, 'remove'; ...
                'temper', NaN, 'remove'});
            r = gbd.prod.route(it.part, it.heat, it.mfg, struct('edits', E));
            for c = r.checks
                for s = {c.label_tr, c.label_en, c.reason_tr, c.reason_en}
                    tc.verifyNotEmpty(s{1}, c.id);
                    tc.verifyEmpty(notationLeaks(s{1}), s{1});
                    tc.verifyFalse(contains(s{1}, '%'), s{1});
                end
            end
        end
    end
end

function it = itemOf(id)
Q = prodFixture();
it = Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items));
end

function r = routeOf(id)
it = itemOf(id);
r = gbd.prod.route(it.part, it.heat, it.mfg);
end

function E = edits(rows)
% The changes of the user: rows {op, seq, action}.
E = table(string(rows(:, 1)), [rows{:, 2}].', string(rows(:, 3)), 'VariableNames', {'op', 'seq', 'action'});
end
