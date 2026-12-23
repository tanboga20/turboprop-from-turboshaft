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
            P = gbd.cad.partPlan(designCase('M1'), struct('lube', true));
            odd = P.parts(ismember({P.parts.kind}, {'nozzle', 'tube', 'block', 'sleeve', 'liner', 'plug', 'equipment'}));
            tc.assertNotEmpty(odd);
            Q = gbd.prod.plan(P);
            ids = arrayfun(@(i) i.part.id, Q.items, 'UniformOutput', false);
            tc.verifyFalse(any(ismember({odd.id}, ids)));
            tc.verifyTrue(any(contains({Q.uncovered.name_tr}, odd(1).name_tr)));
            tc.verifyTrue(all(ismember(setdiff({P.parts.id}, {odd.id}), ids)));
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
