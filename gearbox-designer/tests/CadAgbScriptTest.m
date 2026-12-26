classdef CadAgbScriptTest < matlab.unittest.TestCase
    %CADAGBSCRIPTTEST The accessory gearbox in CATIA: its scripts, its places and constraints in
    %   the assembly, its motion, the exploded view and the order in which it is put together.
    %   Independent checks: speeds by the train of gbd.agb.run, distances between the parts of the
    %   exploded view, what sits on what read from the plan.

    properties (TestParameter)
        engine = {'study_t700', 't56_a1', 'ct7_9', 'M2'}
    end

    methods (Test)
        function testScriptsAreWhole(tc, engine)
            [~, P] = agbDesign(engine);
            for p = P.parts
                [txt, data] = gbd.cad.vbs.partScript(p);
                tc.verifyFalse(contains([txt data], 'NaN'), p.id);
                for f = p.features
                    tc.verifySubstring(txt, ['"' f.name '"'], p.id);
                end
                tc.verifyEqual(contains(txt, 'UseMaterial'), ~isempty(p.material), p.id);
                b = gbd.cad.partBox(p);
                tc.verifyTrue(all(isfinite(b)) && all(b(4:6) > b(1:3)), p.id);
            end
            A = gbd.cad.assemblyPlan(P);
            for w = {'normal', 'exploded', 'motion'}
                [txt, data] = gbd.cad.vbs.assemblyScript(A.(w{1}));
                tc.verifyFalse(contains([txt data], 'NaN'), w{1});
                tc.verifyEqual(size(cadTable(data), 1), numel(A.(w{1}).instances), w{1});
            end
        end

        function testEveryPartIsPlacedOnceAndTiedToTheReducer(tc, engine)
            [~, P] = agbDesign(engine);
            A = gbd.cad.assemblyPlan(P);
            tc.verifyNumElements(A.normal.instances, sum([P.parts.qty]));
            tc.verifyEqual(numel(unique({A.normal.instances.name})), numel(A.normal.instances));
            % one fixed instance, all others held along and about an axis
            type = {A.normal.constraints.type};
            tc.verifyEqual(nnz(strcmp(type, 'fix')), 1);
            tc.verifyEqual(nnz(strcmp(type, 'coincidence')), numel(A.normal.instances) - 1);
            tc.verifyEqual(nnz(strcmp(type, 'offset')), numel(A.normal.instances) - 1);
            % the base sits on the housing of the reducer, the cover on the base
            of = @(id) A.normal.instances(strcmp({A.normal.instances.partId}, id)).name;
            c = A.normal.constraints(strcmp({A.normal.constraints.instance}, of('agb_base')));
            tc.verifyTrue(all(startsWith({c.b}, [of(engineHousing(P)) '/'])));
            c = A.normal.constraints(strcmp({A.normal.constraints.instance}, of('agb_cover')));
            tc.verifyTrue(all(startsWith({c.b}, [of('agb_base') '/'])));
        end

        function testSpeedsAreThoseOfTheTrain(tc, engine)
            [res, P] = agbDesign(engine);
            [B, W] = deal(res.agb, res.agb.W);
            X = gbd.cad.assemblyPlan(P).motion;
            X0 = gbd.cad.assemblyPlan(gbd.cad.partPlan(res)).motion;
            file = @(id) P.parts(strcmp({P.parts.id}, id)).file;
            % the box turns with the shaft that drives it, whose speed is that of the reducer drawn
            % alone; the speeds of the calculation hold among each other (it takes the speed of the
            % propeller from the inputs, the drawing from the numbers of teeth)
            drive = [file(P.layout.agb.take.part) '.1'];
            n = X.joints(strcmp({X.joints.instance}, drive)).speed;
            tc.verifyEqual(n, X0.joints(strcmp({X0.joints.instance}, drive)).speed, 'RelTol', 1e-9, drive);
            for j = find([B.shafts.own])
                id = ['agb_' W.shafts(j).name];
                k = strcmp({X.joints.instance}, [file(id) '.1']);
                tc.verifyEqual(nnz(k), 1, id);
                tc.verifyEqual(abs(X.joints(k).speed / n), W.shafts(j).n / B.takeoff.n, 'RelTol', 1e-9, id);
                tc.verifyEqual(X.joints(k).turns(1) / X.joints(k).turns(2), X.joints(k).speed, 'RelTol', 1e-9, id);
            end
            % nothing of the housing, the seals and the accessories turns
            still = P.parts([P.parts.group] == 6 & ismember({P.parts.kind}, {'housing', 'equipment', 'bearing'}));
            for p = still
                k = startsWith({X.ties.instance}, [p.file '.']);
                tc.verifyEqual(nnz(k), p.qty, p.id);
                tc.verifyTrue(all(strcmp({X.ties(k).onto}, X.ground)), p.id);
            end
            % and the places of the moving assembly can be calculated
            M = gbd.cad.motionPlaces(X, 1.7);
            tc.verifySize(M, [numel(X.instances), 12]);
            tc.verifyFalse(any(isnan(M(:))));
        end

        function testExplodedViewComesApart(tc, engine)
            % no two parts of the box touch along its axis but those that sit in or on each other in
            % one group; the box leaves the reducer
            [~, P] = agbDesign(engine);
            box = P.parts([P.parts.group] == 6);
            at = @(p) p.instances(1).t(3) + p.instances(1).explode(3) + partZ(p);
            ids = {box.id};
            order = {'agb_base', 'agb_drive', 'agb_cover'};
            if ~any(strcmp(ids, 'agb_drive'))
                order = {'agb_base', 'agb_cover'};
            end
            z = cell2mat(cellfun(@(id) at(box(strcmp(ids, id))), order.', 'UniformOutput', false));
            if z(end, 1) < z(1, 1)
                z = flipud(z);
            end
            tc.verifyGreaterThan(z(2:end, 1), z(1:end - 1, 2));
            plain = gbd.cad.explode(P, 10);
            tc.verifyNotEqual(plain.parts(end).instances(1).explode, P.parts(end).instances(1).explode);
        end

        function testOrderOfAssembly(tc, engine)
            % the base before what stands in it, the cover after the shafts, the accessories last
            [~, P] = agbDesign(engine);
            S = gbd.cad.assemblySequence(P);
            tc.verifyNotEmpty(S);
            step = @(id) find(arrayfun(@(s) any(strcmp(s.parts, id)), S), 1);
            tc.verifyEqual(numel(unique([S.instances])), sum([P.parts.qty]));
            box = P.parts([P.parts.group] == 6);
            for p = box
                tc.verifyNotEmpty(step(p.id), p.id);
            end
            shafts = {box(strcmp({box.kind}, 'gear') & ~contains({box.id}, '_gear')).id};
            for id = shafts
                tc.verifyLessThan(step('agb_base'), step(id{1}), id{1});
                tc.verifyLessThan(step(id{1}), step('agb_cover'), id{1});
            end
            for id = {box(startsWith({box.id}, 'agb_unit_')).id}
                tc.verifyGreaterThan(step(id{1}), step('agb_cover'), id{1});
            end
        end
    end
end

function z = partZ(p)
b = gbd.cad.partBox(p);
z = b([3 6]);
end

function id = engineHousing(P)
% The housing part of the reducer the box is bolted to.
s = P.layout.seats(strcmp({P.layout.seats.part}, 'agb_base'));
id = s.on;
end
