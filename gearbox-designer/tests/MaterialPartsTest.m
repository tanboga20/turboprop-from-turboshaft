classdef MaterialPartsTest < matlab.unittest.TestCase
    % The chosen material on the parts of a design: one alloy in the mass, the drawing, the parts
    % list, CATIA, the finite element files, the heat treatment and the production plan.

    properties
        Res
        P
    end

    methods (TestClassSetup)
        function design(tc)
            % the study with other materials than its own
            S = gbd.lib.studyCase();
            for it = {'mat_gear', '9310'; 'mat_ring', '9310'; 'mat_pin', 'M50'; 'mat_carrier', 'TI64'; 'mat_housing', 'WE43'}.'
                S.(it{1}) = it{2};
            end
            tc.Res = gbd.run(S);
            tc.assertTrue(tc.Res.ok, tc.Res.message_en);
            tc.P = gbd.cad.partPlan(tc.Res);
        end
    end

    methods (Test)
        function testEveryPartHasTheChosenGrade(tc)
            want = struct('gear', '9310', 'ring', '9310', 'pin', 'M50', 'shaft', '4340', 'carrier', 'TI64', 'housing', 'WE43');
            for p = tc.P.parts
                if isfield(want, p.kind)
                    tc.verifyEqual(p.grade, want.(p.kind), p.id);
                end
                if ~isempty(p.material)
                    tc.verifyNotEmpty(p.grade, p.id);
                end
            end
            tc.verifyTrue(all(ismember(fieldnames(want), {tc.P.parts.kind})));
        end

        function testTheMassIsThatOfTheAlloy(tc)
            % volume times density; a steel keeps the density of the mass model
            rho = struct('gear', 7.85e-6, 'ring', 7.85e-6, 'pin', 7.85e-6, 'shaft', 7.85e-6, 'carrier', ...
                gbd.mat.value('TI64', 'rho', 20), 'housing', gbd.mat.value('WE43', 'rho', 20));
            for p = tc.P.parts
                if isfield(rho, p.kind)
                    tc.verifyEqual(p.mass_kg, p.volume_mm3 * rho.(p.kind) * p.fill, 'RelTol', 1e-9, p.id);
                end
            end
            in = tc.Res.R.in;
            tc.verifyEqual(gbd.mat.rho(in, 'carrier'), rho.carrier, 'RelTol', 1e-9);
            tc.verifyEqual(gbd.mat.rho(in, 'housing'), rho.housing, 'RelTol', 1e-9);
            tc.verifyEqual(gbd.mat.rho(in, 'shaft'), in.rho_steel);
        end

        function testTheSameAlloyInDrawingListCatiaAndAnsys(tc)
            T = gbd.cad.bom(tc.P, [], 'en');
            [M, of] = gbd.cad.planMaterials(tc.P);
            [~, first] = unique({tc.P.parts.kind}, 'stable');
            for k = reshape(first, 1, [])
                p = tc.P.parts(k);
                if ~ismember(p.kind, {'gear', 'ring', 'pin', 'shaft', 'carrier', 'housing'})
                    continue
                end
                name = gbd.cad.grade(p.grade).name;
                tc.verifyEqual(char(T.material(T.part_no == string(p.partNo))), name, p.id);
                tc.verifyEqual(M(of(k)).name, name, p.id);
                tc.verifyEqual(M(of(k)).rho * p.volume_mm3 * 1e-9, p.mass_kg, 'RelTol', 1e-9, p.id);
                tc.verifySubstring(gbd.cad.vbs.partScript(p), ['UseMaterial "' name '"']);
                D = gbd.cad.drawingPlan(tc.P, struct('include', {{p.id}}, 'res', tc.Res, 'lang', 'en'));
                tc.verifyEqual(D.sheets(1).title.material, gbd.prod.grade(p.grade).name, p.id);
                words = gbd.cad.materialName(p, 'en');
                tc.verifyFalse(contains(words, {'4340', '32CrMoV13', 'A357'}) && ~strcmp(p.kind, 'shaft'), words);
            end
        end

        function testTheProductionPlanMakesTheDesignsMaterial(tc)
            [Q, failed] = gbd.prod.plan(tc.P, struct(), tc.Res);
            tc.verifyEmpty(failed);
            for it = Q.items
                p = it.part;
                if strcmp(p.make_buy, 'buy')
                    continue
                end
                tc.verifyEqual(it.grade.id, p.grade, p.id);
                tc.verifyEmpty(gbd.prod.gradeChecks(p, it.grade, tc.Res), p.id);
                bad = it.route.checks(strcmp({it.route.checks.state}, 'finding'));
                tc.verifyEmpty(bad, [p.id ' ' strjoin({bad.id})]);
                tc.verifyTrue(isfinite(it.cost.time_min) && it.cost.time_min > 0, p.id);
            end
            ops = @(kind) {of(kind).route.ops.op};
            tc.verifyTrue(ismember('penetrant', ops('carrier')), 'titanium cannot be inspected with magnets');
            tc.verifyFalse(any(ismember({'magnetic', 'quench_temper'}, ops('carrier'))));
            tc.verifyEqual(of('housing').heat.process, 't6');
            tc.verifyEqual(of('ring').heat.process, 'carburize');

            function it = of(kind)
                parts = [Q.items.part];
                it = Q.items(find(strcmp({parts.kind}, kind), 1));
            end
        end

        function testEveryGradeOneMayChooseCanBeMade(tc)
            % a treatment, a route without a contradiction and texts for each of them, and a time
            % or the name of what it lacks. Where the app knows no route, a finding says so; the
            % grades the app chooses from all have one
            U = gbd.mat.data('uses');
            for q = gbd.mat.inputs()
                k = find(strcmp({tc.P.parts.kind}, q.part), 1);
                if isempty(k)
                    continue                                       % the bearings are bought
                end
                for id = q.grades
                    p = tc.P.parts(k);
                    [p.grade, p.material] = deal(id{1});
                    if strcmp(gbd.mat.grade(id{1}).family, 'steel')
                        p.material = 'carb_steel';
                    end
                    g = gbd.prod.grade(id{1});
                    say = [q.part ' ' id{1}];
                    h = gbd.prod.heat(p, g);
                    tc.verifyEqual(h.process, g.heat_class, say);
                    r = gbd.prod.route(p, h, gbd.prod.blankType(p));
                    made = ~isempty(r.ops) && ~any(strcmp({r.checks.state}, 'finding'));
                    tc.verifyTrue(made || ~isempty(gbd.prod.gradeChecks(p, g)), say);
                    if U.choose(U.component == q.part & U.grade == id{1})
                        tc.verifyTrue(made, say);
                    end
                    if made
                        c = gbd.prod.cost(p, r, gbd.prod.blank(p, gbd.prod.blankType(p)), h, struct('grade', g));
                        tc.verifyTrue(c.time_min > 0 && isfinite(c.time_min) || ~isempty(c.missing), say);
                    end
                    for lang = {'tr', 'en'}
                        tc.verifyNotEmpty(gbd.ui.str(['production_heat_' h.process], lang{1}), say);
                        tc.verifyNotEmpty(gbd.cad.materialName(p, lang{1}), say);
                    end
                end
            end
        end

        function testASoftCarrierTiltsItsPinsMore(tc)
            % the bending of the posts and the pins grows as the modulus falls; for steel nothing changes
            c = struct('N', 5, 'zs', 39, 'zp', 31, 'm', 2.25, 'b', 40, 'd_pin', 28, 'F', 20000);
            steel = gbd.calc.carrierfea.windUp(c);
            [c.E, c.nu] = deal(gbd.mat.value('TI64', 'E', 20), gbd.mat.value('TI64', 'nu', 20));
            own = gbd.calc.defaults(gbd.calc.carrierfea.spec());
            ratio = own.E_MPa / c.E;
            tc.verifyGreaterThan(ratio, 1.7);
            tc.verifyEqual(gbd.calc.carrierfea.windUp(c) / steel, ratio, 'RelTol', 0.03);
            tc.verifyEqual(tc.Res.R.in.carrier_E, c.E);
            tc.verifyFalse(isfield(gbd.arch.baseInputs(studyRegistry().toStruct()), 'carrier_E'));
        end
    end
end
