classdef ProdPlanTest < matlab.unittest.TestCase
    %PRODPLANTEST The production plan of a design (gbd.prod.plan), the blanks of its forgings and
    %   the state the production pages share (gbd.tools.production.ProdState).

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        % ---- the plan
        function testPlanOfEveryArchitecture(tc, arch)
            res = designCase(arch);
            P = gbd.cad.partPlan(res);
            [Q, failed] = gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, res)), res);
            tc.verifyEmpty(failed);
            tc.verifyEqual(fieldnames(Q), fieldnames(gbd.prod.shape('plan')));
            tc.verifyEqual(arrayfun(@(i) string(i.part.id), Q.items), string({P.parts.id}), 'every part, in its order');
            for it = Q.items
                id = it.part.id;
                tc.verifyEqual(fieldnames(it), fieldnames(gbd.prod.shape('item')), id);
                tc.verifyNotEmpty(it.route.ops, id);
                tc.verifyFalse(any(strcmp({it.route.checks.state}, 'finding')), [id ': the route of the rules can be made']);
                tc.verifyNotEmpty(it.inspection, id);
                tc.verifyTrue(isfinite(it.cost.time_min) && it.cost.time_min > 0, id);
                if strcmp(it.part.make_buy, 'make')
                    tc.verifyNotEmpty(it.grade, id);
                    tc.verifyNotEmpty(it.heat, id);
                    tc.verifyNotEmpty(it.dfm, id);
                    tc.verifyGreaterThan(it.blank.mass_kg, it.part.mass_kg, id);
                    tc.verifyFalse(any(contains({it.inspection.reason_tr}, 'teknik resmini hazırla')), ...
                        [id ': the tolerances of the drawing are in the plan']);
                end
            end
            costs = [Q.items.cost];
            qty = arrayfun(@(i) i.part.qty, Q.items);
            tc.verifyEqual(Q.total.time_min, sum(qty .* [costs.time_min]), 'RelTol', 1e-12);
            tc.verifyTrue(isnan(Q.total.cost), 'no total without the prices nobody publishes');
            tc.verifyTrue(all(ismember({Q.total.missing.part}, {P.parts.id})));
            for k = 1:numel(Q.items)
                for lang = {'tr', 'en'}
                    tc.verifyEmpty(notationLeaks(textOf(gbd.report.prodSheetHtml(Q, k, lang{1}))), Q.items(k).part.id);
                end
            end
        end

        function testEveryHousingPartIsPlanned(tc)
            % the plate between the halves too, in every arrangement that has one
            seen = {};
            for a = {'M1', 'M2', 'M4'}
                P = gbd.cad.partPlan(designCase(a{1}));
                Q = gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, [])));
                for it = Q.items(arrayfun(@(i) strcmp(i.part.kind, 'housing'), Q.items))
                    seen{end + 1} = it.part.id; %#ok<AGROW>
                    tc.verifyEqual({it.mfg, it.heat.process, it.route.ops(1).op}, {'casting', 't6', 'cast'}, it.part.id);
                    tc.verifyGreaterThan(it.blank.V_chip, 0, it.part.id);
                    L = it.cost.lines;
                    tc.verifyGreaterThan(sum([L(strcmp({L.op}, 'line_bore')).main_min]), 0, [it.part.id ': it has holes to bore']);
                end
            end
            tc.verifyTrue(all(ismember({'housing_rear', 'housing_mid', 'housing_front'}, seen)));
        end

        function testRollerAndPlainPlanetBearing(tc)
            rollers = @(Q) Q.items(arrayfun(@(i) startsWith(i.part.id, 'planet_rollers'), Q.items));
            Q = gbd.prod.plan(gbd.cad.partPlan(designCase('M1')));
            tc.verifyEqual({rollers(Q).mfg}, {'bought'});
            Q = gbd.prod.plan(gbd.cad.partPlan(plainCase('M1')));
            tc.verifyEmpty(rollers(Q));
            planet = Q.items(arrayfun(@(i) strcmp(i.part.id, 'planet'), Q.items));
            tc.verifyNotEmpty(planet.route.ops);
        end

        function testOnePartThatFailsDoesNotHideTheRest(tc)
            P = gbd.cad.partPlan(designCase('M1'));
            k = find(strcmp({P.parts.id}, 'planet'));
            P.parts(k).material = 'cheese';                         % no such material
            [Q, failed] = gbd.prod.plan(P);
            tc.verifyEqual({failed.part}, {'planet'});
            it = Q.items(k);
            tc.verifyEqual({it.route.checks.state}, {'not_evaluated'});
            tc.verifySubstring(it.route.checks.reason_tr, 'üretim planını çıkaramadı');
            tc.verifyTrue(isnan(it.cost.time_min) && isnan(Q.total.time_min), 'no total without its time');
            others = Q.items([1:k - 1, k + 1:end]);
            tc.verifyTrue(all(arrayfun(@(i) ~isempty(i.route.ops), others)));
            for lang = {'tr', 'en'}                                 % the writers take it as it is
                tc.verifyNotEmpty(gbd.report.prodSheetHtml(Q, k, lang{1}));
                X = gbd.report.prodSheets(Q, lang{1});
                tc.verifyNumElements(X, 9);
                notes = X(1).cells(:, 1);
                tc.verifyFalse(any(endsWith(notes(cellfun(@ischar, notes)), '..')), 'a line ends with one full stop');
            end
        end

        function testPartsOfAKindWithoutRulesAreNamed(tc)
            P = gbd.cad.partPlan(designCase('M1'));
            odd = P.parts(1);
            odd.id = 'bellows';
            odd.kind = 'bellows';
            [odd.name_tr, odd.name_en] = deal('Körük', 'Bellows');
            P.parts(end + 1) = odd;
            Q = gbd.prod.plan(P);
            ids = arrayfun(@(i) i.part.id, Q.items, 'UniformOutput', false);
            other = Q.uncovered(strcmp({Q.uncovered.part}, 'other_kinds'));
            tc.verifyEqual({other.name_tr, other.name_en}, {'Körük', 'Bellows'});
            tc.verifyEqual(sort(ids), sort({P.parts(1:end - 1).id}));
        end

        function testPartsOfTheOilSystem(tc)
            % the plan of the oil system: every part has a route, or is bought with a reason
            P = gbd.cad.partPlan(designCase('M1'), struct('lube', true));
            [Q, bad] = gbd.prod.plan(P);
            tc.verifyEmpty(bad);
            tc.verifyFalse(any(strcmp({Q.uncovered.part}, 'other_kinds')), 'every kind has its rules');
            tc.verifyNumElements(Q.items, numel(P.parts));
            kinds = arrayfun(@(i) i.part.kind, Q.items, 'UniformOutput', false);
            for kind = {'nozzle', 'tube', 'block', 'equipment'}
                tc.verifyTrue(any(strcmp(kinds, kind{1})), kind{1});
            end
            for k = find(ismember(kinds, {'nozzle', 'tube', 'block', 'sleeve', 'liner', 'plug', 'equipment'}))
                checkOilPart(tc, Q, k);
            end
        end

        function testMadeUpOilParts(tc)
            % the same kinds from their sizes alone, as another builder of parts would give them
            of = @(varargin) struct('name', varargin(1:2:end), 'value', varargin(2:2:end), 'unit', 'mm', 'source', 'test');
            X = {'tube', 'stainless', of('D', 12, 'bore', 10, 'length', 300, 'n_bends', 2, 'bend_r', 36), pi / 4 * (12^2 - 10^2) * 300
                'nozzle', 'stainless', of('d_bore', 1.2, 'D', 10, 'L', 25), pi / 4 * (10^2 - 1.2^2) * 25
                'block', 'al6061', of('length', 120, 'width', 40, 'height', 30, 'd_main', 12), 0.8 * 120 * 40 * 30
                'plug', 'stainless', of('d', 14, 't', 10), pi / 4 * 14^2 * 10
                'sleeve', 'carb_steel', of('d_run', 80, 'd_out', 100, 'length', 40), pi / 4 * (100^2 - 80^2) * 40
                'equipment', '', of('D', 60, 'L', 120), NaN};
            P = gbd.cad.partPlan(designCase('M1'));
            P.parts = P.parts([]);
            for x = X.'
                p = gbd.cad.newPart(['made_up_' x{1}], x{1});
                [p.name_tr, p.name_en] = deal('Deneme', 'Trial');
                [p.make_buy, p.qty, p.material, p.params, p.volume_mm3] = deal('make', 2, x{2}, x{3}, x{4});
                if isempty(x{2})
                    p.make_buy = 'buy';
                else
                    p.mass_kg = x{4} * gbd.cad.material(x{2}).rho;
                end
                if any(strcmp(x{1}, {'nozzle', 'plug', 'sleeve'}))
                    v = [x{3}.value];
                    size3 = struct('nozzle', v, 'plug', [0 v], 'sleeve', v);
                    p.profile = tubeProfile(size3.(x{1}));
                end
                P.parts(end + 1) = p;
            end
            [Q, bad] = gbd.prod.plan(P);
            tc.assertEmpty(bad);
            tc.assertNumElements(Q.items, size(X, 1));
            for k = 1:numel(Q.items)
                checkOilPart(tc, Q, k);
            end
            % ready tube keeps its diameters and is cut with axial_mm of stock at each end
            A = gbd.prod.data('allowances');
            axial = A.axial_mm(A.mfg == "bar");
            tc.verifyEqual(Q.items(1).blank.V_blank, pi / 4 * (12^2 - 10^2) * (300 + 2 * axial), 'RelTol', 1e-12);
            tc.verifySubstring(Q.items(1).blank.source_en, sprintf('%g mm of stock at each end', axial));
            tc.verifyEqual(arrayfun(@gbd.prod.blankKey, Q.items([1 2 6]), 'UniformOutput', false), ...
                {'production_mfg_pipe', 'production_mfg_bar', 'production_mfg_bought'});
            % its material has no strengths in the app: the sheet says so instead of an empty column
            tc.verifySubstring(textOf(gbd.report.prodSheetHtml(Q, 1, 'en')), 'The app has no values for this material.');
            tc.verifySubstring(textOf(gbd.report.prodSheetHtml(Q, 1, 'tr')), 'Uygulamada bu malzemenin değerleri yok.');
            ops = arrayfun(@(i) {i.route.ops.op}, Q.items, 'UniformOutput', false);
            tc.verifyTrue(all(ismember({'tube_bend', 'tube_join', 'pressure_test', 'flush'}, ops{1})));
            tc.verifyTrue(all(ismember({'jet_drill', 'flow_test'}, ops{2})));
            tc.verifyTrue(all(ismember({'rough_mill', 'flush'}, ops{3})));
            tc.verifyTrue(ismember('quench_temper', ops{5}));
            tc.verifyTrue(all(ismember(ops{6}, {'buy', 'incoming'})));
            % a straight tube is not bent
            p = Q.items(1).part;
            p.params(strcmp({p.params.name}, 'n_bends')).value = 0;
            r = gbd.prod.route(p, [], 'bar');
            tc.verifyFalse(any(strcmp({r.ops.op}, 'tube_bend')));
        end

        function testTheRingOfALinerIsTurnedAndDrilled(tc)
            % the ring that holds the liner of a four-point bearing: its holes are drilled on the
            % lathe after the heat treatment, so they count in the time of that step
            P = gbd.cad.partPlan(designCase('M1'));
            Q = gbd.prod.plan(P);
            k = find(strcmp(arrayfun(@(i) {i.part.kind}, Q.items), 'retainer'));
            tc.assertNotEmpty(k);
            for it = Q.items(k)
                ops = {it.route.ops.op};
                tc.verifyEqual(ops(2:end), {'rough_turn', 'quench_temper', 'finish_turn', 'deburr', 'magnetic', 'mark'}, it.part.id);
                tc.verifyTrue(ismember(ops{1}, {'bar_cut', 'ring_roll'}), it.part.id);
                n = it.part.params(strcmp({it.part.params.name}, 'n_screws')).value;
                tc.verifyEqual(gbd.prod.machined(it.part).holes, n, it.part.id);
                bare = it.part;
                bare.features = bare.features(~strcmp({bare.features.name}, 'ScrewHoles'));
                R = gbd.prod.plan(setfield(P, 'parts', bare)); %#ok<SFLD>
                tc.verifyGreaterThan(it.cost.time_min, R.items.cost.time_min, it.part.id);
            end
        end

        function testLinersAndRingsAreCheckedForTheirMaking(tc)
            % a ring thinner than a twentieth of its diameter cannot be held by three jaws; the
            % screws of the ring keep 1.5 diameters from its edges, as their rule lays them
            P = gbd.cad.partPlan(designCase('M1'));
            Q = gbd.prod.plan(P);
            of = @(id) Q.items(arrayfun(@(i) strcmp(i.part.id, id), Q.items));
            check = @(it, id) it.dfm(strcmp({it.dfm.id}, id));
            size_ = @(it, name) it.part.params(strcmp({it.part.params.name}, name)).value;
            it = of('liner_prop_out');
            c = check(it, 'thin_ring');
            wall = (max(arrayfun(@(e) max(e.p(:, 1)), it.part.profile)) - size_(it, 'seat_d_1') / 2);
            tc.verifyEqual(c.value, wall / size_(it, 'D_out'), 'RelTol', 1e-9);
            tc.verifyEqual(c.state, 'finding');
            tc.verifySubstring(c.action_tr, 'bütün çevresinden');
            it = of('retainer_prop');
            c = check(it, 'ring_edge');
            d = size_(it, 'D_bc') - size_(it, 'bore');
            tc.verifyLessThanOrEqual(c.value * 6, d / 2 + 1e-9);       % M6 screws
            tc.verifyEqual(c.state, 'pass');
            tc.verifyEqual(check(of('spacer_prop'), 'thin_ring').state, 'pass');
        end

        function testEveryKindSaysWhatItsSteelMustDo(tc)
            % a grade that does not suit a part is answered with the reason for that kind of part
            P = gbd.cad.partPlan(designCase('M1'));
            [~, first] = unique({P.parts.kind}, 'stable');
            for p = P.parts(first)
                for id = {'P53', 'A357'}
                    W = gbd.prod.gradeChecks(p, gbd.prod.grade(id{1}));
                    W = W(~strcmp({W.code}, 'materials_other'));    % suits, but is not the one of the design
                    if ~isempty(W)
                        code = ['materials_class_' p.kind];
                        if strcmp(p.kind, 'carrier') && strcmp(id{1}, 'P53')
                            code = 'materials_no_route';            % hardened surface: strong enough, but no route
                        end
                        tc.verifyEqual(W(1).code, code);
                        tc.verifyNotEmpty(W(1).msg_tr, p.kind);
                    end
                end
            end
        end

        function testTheClassOfABoltIsANameInBothLanguages(tc)
            % 'M8 x 45 - 10.9': the class keeps its point in Turkish, a length takes its comma
            P = gbd.cad.partPlan(designCase('M1'));
            Q = gbd.prod.plan(P);
            H = P.layout.hardware(~cellfun(@isempty, {P.layout.hardware.class}));
            tc.assertNotEmpty(H);
            for h = reshape(H, 1, [])
                u = Q.uncovered(strcmp({Q.uncovered.part}, h.id));
                tc.assertNumElements(u, 1, h.id);
                tc.verifySubstring(u.reason_tr, [' - ' h.class]);
                tc.verifySubstring(u.reason_en, [' - ' h.class]);
            end
            tc.verifyEqual(gbd.cad.hardwareSize('ISO 4017 M8 x 12.5 - 10.9', 'tr'), 'ISO 4017 M8 x 12,5 - 10.9');
            tc.verifyEqual(gbd.cad.hardwareSize('8 x 12.5', 'en'), '8 x 12.5');
        end

        function testPlanWithoutDrawingProposals(tc)
            Q = gbd.prod.plan(gbd.cad.partPlan(designCase('M1')));
            for it = Q.items(arrayfun(@(i) strcmp(i.part.make_buy, 'make'), Q.items))
                I = it.inspection(contains({it.inspection.reason_tr}, 'teknik resmini hazırla'));
                tc.verifyEqual({I.state}, {'not_evaluated'}, it.part.id);
            end
        end

        function testPlanReadsOnly(tc)
            res = designCase('M1');
            before = resultHash(res.R.best);
            P = gbd.cad.partPlan(res);
            parts = resultHash(P);
            gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, res)), res);
            tc.verifyEqual(resultHash(res.R.best), before);
            tc.verifyEqual(resultHash(P), parts);
        end

        function testOnlyChangedPartsAreMadeAgain(tc)
            res = designCase('M1');
            P = gbd.cad.partPlan(res);
            S = struct('proposals', gbd.prod.drawings(P, res));
            old = gbd.prod.plan(P, S, res);
            S.grades = table("planet", "N13", 'VariableNames', {'part', 'grade'});
            S.batch = 10;
            new = gbd.prod.plan(P, S, res, old);
            tc.verifyTrue(isequaln(new, gbd.prod.plan(P, S, res)), 'the same as a plan made from nothing');
            k = strcmp({P.parts.id}, 'planet');
            tc.verifyEqual(new.items(k).heat.process, 'nitride');
            tc.verifyTrue(isequaln(rmfield(new.items(~k), 'cost'), rmfield(old.items(~k), 'cost')));
            tc.verifyLessThan(new.total.time_min, old.total.time_min, 'ten gearboxes share the set-up');
        end

        % ---- parts by hand and settings
        function testManualPartWithoutADesign(tc)
            v = table("manual_1", "gear", "Deneme çarkı", 3, 40, 2, 30, 25, ...
                'VariableNames', {'id', 'kind', 'name', 'qty', 'z', 'mn', 'b', 'bore'});
            Q = gbd.prod.plan([], struct('manual', v));
            tc.verifyNumElements(Q.items, 1);
            it = Q.items;
            tc.verifyEqual({it.part.name_tr, it.part.qty, it.part.partNo}, {'Deneme çarkı', 3, 'E-01'});
            tc.verifyTrue(any(strcmp({it.route.ops.op}, 'gear_grind')));
            tc.verifyTrue(isfinite(Q.total.time_min));
            v.z = NaN;                                              % sizes that make no part
            Q = gbd.prod.plan([], struct('manual', v));
            tc.verifyEmpty(Q.items);
            tc.verifyTrue(any(strcmp({Q.uncovered.part}, 'manual_1')));
        end

        function testSettingsRoundTripThroughTheProject(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            S = gbd.tools.production.ProdState.of(ctx);
            designChanged(S, ctx);
            id = addManual(S, ctx, 'pin', struct('name', 'Pim; "kısa"', 'qty', 2, 'd', 20, 'L', 60));
            setGrade(S, ctx, 'planet', 'N13');
            moveStep(S, ctx, 'gear', 5, -1);
            set(S, ctx, 'rates', table("lathe", 0, "", 'VariableNames', {'item', 'price', 'source'}));
            set(S, ctx, 'times', table("hob", 30, NaN, NaN, 'VariableNames', {'op', 'setup_min', 'main_min', 'aux_min'}));
            set(S, ctx, 'furnace', table(600, NaN, NaN, 500, 'VariableNames', {'width_mm', 'length_mm', 'height_mm', 'mass_kg'}));
            set(S, ctx, 'batch', 5);
            set(S, ctx, 'accuracy', 5);
            setHelix(S, ctx, 'planet', 12.5);
            % what the shell writes: the inputs of each tool
            tools = containers.Map('KeyType', 'char', 'ValueType', 'any');
            for k = keys(ctx.Inputs)
                if isstruct(ctx.Inputs(k{1}))
                    tools(k{1}) = struct('inputs', ctx.Inputs(k{1}));
                end
            end
            tc.verifyTrue(all(ismember({'production.route', 'production.materials', 'production.inspection', ...
                'production.cost'}, keys(tools))));
            T = gbd.project.decode(gbd.project.encode(struct('tools', tools))).tools;
            again = StubContext();
            again.Result = ctx.Result;
            for k = keys(T)
                again.setToolInputs(k{1}, T(k{1}).inputs);
            end
            R = gbd.tools.production.ProdState.of(again);
            designChanged(R, again);
            tc.verifyTrue(isequaln(rmfield(R.Settings, 'proposals'), rmfield(S.Settings, 'proposals')));
            tc.verifyTrue(isequaln(R.Q.items, S.Q.items));
            tc.verifyTrue(isManual(R, id));
            tc.verifyEqual(item(R, id).part.name_tr, 'Pim; "kısa"');
            % a setting back at its start leaves nothing behind
            for name = {'edits', 'manual', 'helix', 'grades', 'accuracy', 'rates', 'times', 'furnace', 'batch'}
                reset(S, ctx, name);
            end
            tc.verifyTrue(all(cellfun(@(k) isempty(ctx.Inputs(k)), {'production.route', 'production.materials', ...
                'production.inspection', 'production.cost'})));
        end

        function testStepsMoveOnePlace(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            S = gbd.tools.production.ProdState.of(ctx);
            designChanged(S, ctx);
            ops = @() {item(S, 'planet').route.ops.op};
            before = ops();
            n = numel(before);
            moveStep(S, ctx, 'planet', 4, 1);
            tc.verifyEqual(ops(), before([1:3, 5, 4, 6:n]));
            moveStep(S, ctx, 'planet', 5, -1);
            tc.verifyEqual(ops(), before, 'and back');
            moveStep(S, ctx, 'planet', 1, -1);
            moveStep(S, ctx, 'planet', n, 1);
            tc.verifyEqual(ops(), before, 'nothing beyond the ends');
            addStep(S, ctx, 'planet', 'balance', 20);
            tc.verifyEqual(ops(), [before(1:2), {'balance'}, before(3:n)]);
            removeStep(S, ctx, 'planet', 3);
            tc.verifyEqual(ops(), before);
            resetRoute(S, ctx, 'planet');
            tc.verifyFalse(isSet(S, 'edits'));
        end

        function testStateIsQuickWhenNothingChanged(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            S = gbd.tools.production.ProdState.of(ctx);
            designChanged(S, ctx);
            Q = S.Q;
            t = tic;
            designChanged(S, ctx);
            tc.verifyLessThan(toc(t), 1);
            tc.verifyTrue(isequaln(S.Q, Q));
            tc.verifySameHandle(gbd.tools.production.ProdState.of(ctx), S);
            % another design: another plan, the settings stay
            set(S, ctx, 'batch', 4);
            ctx.Result = designCase('M0');
            designChanged(S, ctx);
            tc.verifyEqual({S.Q.arch, S.Settings.batch}, {'M0', 4});
            tc.verifyNotEmpty(item(S), 'a part of the new design is chosen');
            % no design: no plan, and why
            ctx.Result = [];
            designChanged(S, ctx);
            tc.verifyEmpty(S.Q);
            tc.verifyNotEmpty(S.Why{1});
        end

        % ---- the bars
        function testCutPlanTakesTheBarParts(tc)
            res = designCase('M1');
            sets = gbd.calc.cutplan.designSets(res);
            tc.verifyNumElements(sets, 1);
            T = sets.values.blanks;
            Q = gbd.prod.plan(gbd.cad.partPlan(res));
            bars = Q.items(strcmp({Q.items.mfg}, 'bar'));
            tc.verifyEqual(sum(T.qty, 'omitnan'), sum(arrayfun(@(i) i.part.qty, bars)));
            for it = bars
                k = find(abs(T.D_mm - it.blank.D) < 0.011 & T.L_mm >= it.blank.L - 1e-9 & T.L_mm < it.blank.L + 0.011);
                tc.verifyNumElements(k, 1, it.part.id);
                tc.verifySubstring(sets.label_tr, it.part.name_tr);
            end
            in = gbd.calc.defaults(gbd.calc.cutplan.spec());
            in.blanks = T;
            out = gbd.calc.cutplan.compute(in);
            tc.verifyEqual(out.checks(strcmp({out.checks.id}, 'fit')).state, 'pass');
            tc.verifyEmpty(gbd.calc.cutplan.designSets([]));
        end

        % ---- the forgings
        function testForgingFollowsTheSteps(tc)
            % a flange of 160 x 20 on a shaft of 80 x 300 mm, 3 mm all round. The fillet of 1 mm
            % beside the flange is no step of the forging: it goes with the flange
            spec = struct('d_o', 80, 'd_i', 0, 'stations', struct('z0', 0, 'z1', 300, 'role', 'free', 'D_brg', NaN), ...
                'flange', struct('d', 160, 't', 20, 'z', 280));
            p = gbd.cad.part.shaft('prop_shaft', spec);
            S = gbd.prod.outline(p);
            tc.verifyEqual(S(end, :), [280 300 160], 'AbsTol', 1e-9);
            tc.verifyEqual(S(1, [1 3]), [0 80], 'AbsTol', 1e-9);
            tc.verifyEqual(S(2, :), [279 280 82], 'AbsTol', 1e-9);
            B = gbd.prod.blank(p, 'forged');
            tc.verifyEqual(B.shape, 'stepped');
            tc.verifyEqual([B.D, B.L], [166 306], 'AbsTol', 1e-9);
            tc.verifyEqual(B.steps(end, :), [276 303 166], 'AbsTol', 1e-9);
            tc.verifyEqual(B.V_blank, pi / 4 * (86^2 * 279 + 166^2 * 27), 'RelTol', 1e-9);
            tc.verifyEqual(gbd.prod.basis(B.source_tr), 'assumption', 'the shape is the app''s guess');
            tc.verifyEqual(gbd.prod.blank(p, 'bar').shape, 'cylinder', 'a bar has no steps');
            tc.verifyLessThan(B.mass_kg, 0.4 * gbd.prod.blank(p, 'bar').mass_kg);
        end

        function testBlankHoldsThePart(tc, arch)
            % the forging encloses every step of the part with its allowance
            P = gbd.cad.partPlan(designCase(arch));
            for p = P.parts(strcmp({P.parts.make_buy}, 'make'))
                mfg = gbd.cad.manufacturingType(p).type;
                B = gbd.prod.blank(p, mfg);
                tc.verifyGreaterThan(B.V_chip, 0, p.id);
                S = gbd.prod.outline(p);
                E = gbd.prod.envelope(p);
                tc.verifyEqual(S(end, 2) - S(1, 1), E.L, 'AbsTol', 1e-6, p.id);
                V = sum(pi / 4 * S(:, 3).^2 .* diff(S(:, 1:2), 1, 2));
                tc.verifyGreaterThan(V, p.volume_mm3 * (1 - 1e-9), p.id);
                if strcmp(mfg, 'forged')
                    if strcmp(B.shape, 'die')                % the corners of the section lie in it
                        q = cat(1, p.profile.p);
                        for d = [2.9 -2.9 0 0; 0 0 2.9 -2.9]
                            in = inpolygon(q(:, 2) + d(1), q(:, 1) + d(2) * (q(:, 1) > 0), ...
                                B.section(:, 1), B.section(:, 2));
                            tc.verifyTrue(all(in), p.id);
                        end
                        S = zeros(0, 3);
                    end
                    for s = S.'
                        on = B.steps(:, 1) < mean(s(1:2)) & B.steps(:, 2) > mean(s(1:2));
                        tc.verifyGreaterThanOrEqual(B.steps(on, 3), s(3) + 6 - 1e-6, p.id);
                    end
                end
                svg = gbd.report.blankSvg(p, B, 'tr');
                tc.verifyEqual([count(svg, '<svg'), count(svg, '</svg>')], [1 1], p.id);
                tc.verifyFalse(contains(svg, 'NaN'), p.id);
            end
        end

        % ---- a ring with shorter teeth
        function testShortRingTeethAreTurned(tc)
            % the planetary of the study: 101 teeth of 2.25 mm, tip circle 223.29 instead of
            % 222.75 mm
            v = struct('z', 101, 'mn', 2.25, 'b', 56, 'da', 223.29);
            p = gbd.prod.manualPart('ring', v);
            g = gbd.prod.grade('N13');
            r = gbd.prod.route(p, gbd.prod.heat(p, g), 'forged');
            turn = r.ops(find(strcmp({r.ops.op}, 'finish_turn'), 1));
            tc.verifySubstring(turn.gate_tr, '223,29');
            tc.verifySubstring(turn.gate_tr, '0,27');
            tc.verifySubstring(turn.gate_en, '223.29');
            tc.verifyFalse(any(strcmp({r.checks.state}, 'finding')));
            r = gbd.prod.route(gbd.prod.manualPart('ring', rmfield(v, 'da')), gbd.prod.heat(p, g), 'forged');
            tc.verifyFalse(contains(strjoin({r.ops.gate_tr}), 'sürterdi'), 'teeth of full length need no word');
            % the whole plan takes it
            m = [table("manual_1", "ring", 1, 'VariableNames', {'id', 'kind', 'qty'}), struct2table(v)];
            Q = gbd.prod.plan([], struct('manual', m));
            tc.verifyEqual(Q.items.part.gear.da, 223.29, 'AbsTol', 1e-9);
            tc.verifyTrue(isfinite(Q.total.time_min));
        end
    end
end

function s = tubeProfile(v)
% The half section of a round part with the bore v(1), the outside v(2) and the length v(3).
P = [v(1) 0; v(2) 0; v(2) 2 * v(3); v(1) 2 * v(3)] / 2;
s = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
for k = 1:4
    s(k) = struct('type', 'line', 'p', P([k, mod(k, 4) + 1], :), 'c', [], 'ccw', false);
end
end

function checkOilPart(tc, Q, k)
% A made part has a route in order, a blank larger than itself, inspections and a sheet in both
% languages; a bought one says why it is bought.
it = Q.items(k);
id = it.part.id;
tc.verifyNotEmpty(it.route.ops, id);
tc.verifyFalse(any(strcmp({it.route.checks.state}, 'finding')), id);
tc.verifyTrue(any(strcmp({it.route.checks.id}, 'order') & strcmp({it.route.checks.state}, 'pass')), id);
tc.verifyTrue(all(strlength({it.route.ops.why_tr}) > 0 & strlength({it.route.ops.why_en}) > 0), id);
if strcmp(it.part.make_buy, 'buy')
    tc.verifyEqual(it.mfg, 'bought', id);
    tc.verifyEqual(it.route.ops(1).op, 'buy', id);
    tc.verifyFalse(contains(it.route.ops(1).why_en, 'bearing'), id);
else
    tc.verifyGreaterThan(it.blank.V_chip, 0, id);
    tc.verifyGreaterThan(it.blank.mass_kg, it.part.mass_kg, id);
    tc.verifyNotEmpty(it.inspection, id);
    tc.verifyGreaterThan(it.cost.time_min, 0, id);
    tc.verifyGreaterThanOrEqual(it.cost.time_hi, it.cost.time_min, id);
end
for lang = {'tr', 'en'}
    text = textOf(gbd.report.prodSheetHtml(Q, k, lang{1}));
    tc.verifySubstring(text, it.part.(['name_' lang{1}]), id);
    tc.verifyFalse(contains(text, 'NaN'), [id ' ' lang{1}]);
    tc.verifyFalse(contains(text, {'prodsheet_', 'production_', 'heat_', 'materials_', [it.part.kind '_']}), [id ' ' lang{1}]);
    tc.verifyNotEmpty(gbd.ui.str(['production_kind_' it.part.kind], lang{1}), id);
end
end
