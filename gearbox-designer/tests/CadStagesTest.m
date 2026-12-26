classdef CadStagesTest < matlab.unittest.TestCase
    %CADSTAGESTEST The steps in which a gearbox is put together (gbd.cad.assemblySequence,
    %   assemblyStepInfo, StageView, partMesh, vbs.stageScript), the page that shows them
    %   (gbd.tools.cad.StagesPage) and the assembly sheet (gbd.report.assemblyInstructions).
    %   No CATIA is needed; that it takes the pictures is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)
        % ---- the order
        function testRearHousingFirstFrontHousingLast(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            tc.verifyEqual({S(1).kind, S(1).parts{1}}, {'start', 'housing_rear'});
            housings = P.parts(strcmp({P.parts.kind}, 'housing'));
            [~, k] = max(arrayfun(@frontOf, housings));
            last = find(strcmp({S.kind}, 'join'), 1, 'last');
            tc.verifyEqual(S(last).parts{1}, housings(k).id);     % the one at the front, whatever it is called
            tc.verifyLessThanOrEqual(numel(S) - last, 1);         % then a bearing from the rear at most
            for s = S(last + 1:end)
                tc.verifyEqual({s.kind, s.parts{1}(1:4), s.side}, {'add', 'brg_', -1});
            end
            tc.verifyEqual([S.k], 1:numel(S));
        end

        function testSeatBeforeWhatSitsOnIt(tc, arch)
            S = gbd.cad.assemblySequence(planOf(arch));
            for s = S(~strcmp({S.kind}, 'start'))
                tc.verifyTrue(any(strcmp(s.prev, s.carrier)), strjoin(s.parts, ' '));
            end
        end

        function testEveryInstanceExactlyOnce(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            tc.verifyEqual(sort([S.instances]), sort({A.normal.instances.name}));
            tc.verifyEqual(sort([S(end).prev, S(end).moves]), sort({A.normal.instances.name}));
        end

        function testNothingHasToPassWhatIsThere(tc, arch)
            % on one shaft the parts of the first group come from the rear end on, those of a
            % group built apart from its front end: a gear between two bearings goes on between
            % them
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            for g = 1:max([S.group])
                last = containers.Map('KeyType', 'char', 'ValueType', 'double');
                for s = S([S.group] == g & strcmp({S.kind}, 'add'))
                    q = A.normal.instances(strcmp({A.normal.instances.name}, s.instances{1}));
                    seat = extractBefore(s.carrier, strlength(s.carrier) - 1);
                    z = q.M(12) * (3 - 2 * min(g, 2));
                    if startsWith(q.partId, 'liner_')
                        % pressed into the empty housing, before anything else goes in
                        tc.verifyFalse(isKey(last, seat), q.name);
                        continue
                    end
                    if startsWith(q.partId, 'retainer_')
                        % comes from outside, when the bearings stand in the liner it holds
                        L = P.layout.liners(strcmp({P.layout.liners.ring}, q.partId));
                        there = cellfun(@(n) A.normal.instances(strcmp({A.normal.instances.name}, n)).partId, s.prev, ...
                            'UniformOutput', false);
                        tc.verifyTrue(all(ismember([L.part, L.inside], there)), q.name);
                        continue
                    end
                    if isKey(last, seat) && ~contains(q.partId, 'housing')
                        tc.verifyGreaterThanOrEqual(z, last(seat) - 60, [q.name ' on ' s.carrier]);
                    end
                    last(seat) = z;
                end
            end
        end

        function testEveryPartPassesWhatStandsOnItsAxis(tc, arch)
            % on its way from its side a turned part never goes deeper into another one on the same
            % axis than at its place, where splines and press fits overlap: teeth, flanges and
            % the shoulders of liners are not in the way, whether the part goes onto the shaft or
            % the shaft into the part
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            body = containers.Map();
            for q = A.normal.instances
                p = P.parts(strcmp({P.parts.id}, q.partId));
                if ~any(strcmp(p.kind, {'housing', 'ring'}))
                    body(q.name) = struct('kind', p.kind, 'at', q.M(10:12), 'on', sections(p, q.M));
                end
            end
            for s = S(~strcmp({S.kind}, 'start'))
                for m = s.moves(isKey(body, s.moves))
                    a = body(m{1});
                    for t = s.prev(isKey(body, s.prev))
                        b = body(t{1});
                        if norm(a.at(1:2) - b.at(1:2)) > 1e-3 || isempty(a.on) || isempty(b.on)
                            continue
                        end
                        depth = min(a.on(:, 3), b.on(:, 3).') - max(a.on(:, 2), b.on(:, 2).');
                        ahead = s.side * (b.on(:, 1).' - a.on(:, 1));
                        there = max([0; depth(abs(ahead) < 1e-6)]);
                        way = max([0; depth(ahead > 1e-6)]);
                        tc.verifyLessThanOrEqual(way, there + 0.35, sprintf('step %d: %s past %s', s.k, m{1}, t{1}));
                    end
                end
            end
        end

        function testHeldLinersAreClosedFromOutside(tc, arch)
            % the ring of a liner comes from the side of the housing it is screwed to, and the
            % bearing at the outer end of the liner from there too, after the shaft
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            of = @(id) find(cellfun(@(p) any(strcmp(p, id)), {S.parts}));
            for q = reshape(P.layout.liners(~cellfun(@isempty, {P.layout.liners.ring})), 1, [])
                k = of(q.ring);
                tc.assertNumElements(k, 1);
                tc.verifyEqual(S(k).side, q.hold.side, q.ring);
                if ~q.closed
                    k = of(q.inside{contains(q.inside, '_qj')});
                    tc.verifyEqual(S(k).side, q.hold.side, q.part);
                    tc.verifyTrue(any(startsWith(S(k).prev, S(k).carrier)));
                    tc.verifyLessThan(k, of(q.ring));
                end
            end
            % the propeller shaft has its flange at the front and goes in from there
            tc.verifyEqual(S(of('prop_shaft')).side, 1);
        end

        function testPlateComesWithItsLiners(tc)
            % the liners of a middle plate are pressed in while it lies on the bench. In this M3
            % the pinion has no liner there, so the plate goes on alone.
            liners = [2 0];
            arch = {'M1', 'M3'};
            for i = 1:2
                P = planOf(arch{i});
                S = gbd.cad.assemblySequence(P);
                in = {P.layout.seats(strcmp({P.layout.seats.on}, 'housing_mid') ...
                    & startsWith({P.layout.seats.part}, 'liner_')).part};
                tc.assertNumElements(in, liners(i), arch{i});
                k = find(strcmp({S.kind}, 'join') & cellfun(@(c) isequal(c, {'housing_mid'}), {S.parts}));
                tc.assertNumElements(k, double(~isempty(in)), arch{i});
                if ~isempty(in)
                    T = S([S.group] == S(k).group);
                    tc.verifyEqual(sort([T(2:end - 1).parts]), sort(in), arch{i});
                    tc.verifyEqual(sort(T(end).moves), sort([T.instances]), arch{i});
                    tc.verifyEqual(S(k).side, 1);
                end
            end
        end

        function testShaftWithItsGearIsBuiltApart(tc)
            % M3: the teeth of the intermediate shaft are thicker than the bore of the gear and the
            % bearings behind them, which go on from the other end before the shaft goes in
            P = planOf('M3');
            S = gbd.cad.assemblySequence(P);
            k = find(strcmp({S.kind}, 'start') & cellfun(@(c) strcmp(c{1}, 'idler_pinion'), {S.parts}));
            tc.assertNumElements(k, 1);
            T = S([S.group] == S(k).group);
            tc.verifyEqual([T.k], k:k + numel(T) - 1);
            tc.verifyEqual({T.kind}, [{'start'}, repmat({'add'}, 1, numel(T) - 2), {'join'}]);
            on = cellfun(@(c) c{1}, {T(2:end - 1).parts}, 'UniformOutput', false);
            tc.verifyEqual(on, {'spacer_idler_pinion_b', 'idler_gear', 'spacer_idler_pinion_a', 'brg_idler_roller', ...
                'spacer_idler'});
            tc.verifyEqual(sort(T(end).moves), sort([T.instances]));
            tc.verifyEqual([T(2:end - 1).side], -ones(1, numel(T) - 2));
            % the shoulder in the liner stands between the two bearings at the rear: the outer one
            % comes from outside
            tc.verifyEqual(S(T(end).k + 1).parts, {'brg_idler_qj'});
            tc.verifyEqual(S(T(end).k + 1).side, -1);
            after = cellfun(@(c) c{1}, {S(T(end).k + 1:end).parts}, 'UniformOutput', false);
            tc.verifyTrue(all(ismember({'spacer_idler_pinion_c', 'brg_idler_roller'}, after)));
            I = gbd.cad.assemblyStepInfo(S, P, designCase('M3'));
            tc.verifyEqual(I(k).methods, {'shaft_start'});
            tc.verifyEqual(I(T(end).k).methods, {'shaft_unit'});
            tc.verifyTrue(any(strcmp(I(T(end).k - 2).methods, 'bearing_shaft')));
            tc.verifyTrue(any(strcmp(I(T(end).k + 1).methods, 'bearing')));
            tc.verifyFalse(any(strcmp([I(k:T(end).k).methods], 'bearing')));
        end

        function testPlanetSetsInOneStep(tc)
            P = planOf('M1');
            S = gbd.cad.assemblySequence(P);
            k = find(cellfun(@(p) any(strcmp(p, 'planet')), {S.parts}));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(sort(S(k).parts), {'planet', 'planet_pin', 'planet_rollers'});
            n = numel(P.parts(strcmp({P.parts.id}, 'planet')).instances);
            tc.verifyNumElements(S(k).instances, 3 * n);
            % and the two bearings of the intermediate shaft on both sides of its gear
            of = @(id) find(cellfun(@(p) any(strcmp(p, id)), {S.parts}));
            tc.verifyLessThan(min(of('brg_mid_roller')), of('gear'));
            tc.verifyGreaterThan(max(of('brg_mid_roller')), of('gear'));
        end

        function testTheOilSystemHasItsSteps(tc, arch)
            [P, S, stepOf, places] = oilOrder(arch);
            namesOf = @(id) {places(strcmp({places.partId}, id)).name};
            tc.verifyEqual(sort([S.instances]), sort({places.name}));
            tc.verifyEqual(sort([S(end).prev, S(end).moves]), sort({places.name}));
            for s = S(~strcmp({S.kind}, 'start'))
                tc.verifyTrue(any(strcmp(s.prev, s.carrier)), strjoin(s.parts, ' '));
            end
            % what sits in or on a part comes with it, or not before it
            tc.verifyNotEmpty(P.oil.hosts);
            for h = P.oil.hosts
                own = namesOf(extractBefore(h.instance, '.'));
                k = stepOf(own{str2double(extractAfter(h.instance, '.'))});
                tc.verifyGreaterThanOrEqual(k, min(cellfun(stepOf, namesOf(h.on))), h.instance);
            end
            % the manifold comes when the gearbox is closed, its tubes and valves after it
            last = @(id) max(cellfun(stepOf, {places(startsWith({places.partId}, id)).name}));
            tc.verifyGreaterThan(last('oil_manifold'), last('housing'));
            tc.verifyGreaterThan(last('oil_filter'), last('oil_manifold'));
            tc.verifyEqual(last('oil_tank'), numel(S));
            % the order of the gearbox's own parts is that without the oil system; of two equal
            % parts one with other oil holes is a part of its own, '_b' or '_c', and comes right after
            own = @(Q) cellfun(@(p) strjoin(sort(regexprep(p(~startsWith(p, 'oil_')), '_[b-z]$', '')), ' '), ...
                {Q.parts}, 'UniformOutput', false);
            with = own(S);
            with = with(~cellfun(@isempty, with));
            twin = [false, strcmp(with(2:end), with(1:end - 1))];
            bare = planOf(arch);
            drilled = setdiff({P.parts.id}, {bare.parts.id});
            tc.verifyEqual(nnz(twin), nnz(~cellfun(@isempty, regexp(drilled, '^(?!oil_).*_[b-z]$', 'once'))));
            tc.verifyEqual(with(~twin), own(gbd.cad.assemblySequence(bare)));
        end

        function testOilTubesGoInBehindWhatTheyWouldBlock(tc, arch)
            % no tube or jet in a housing part stands in the way of a part that comes later
            [P, S, stepOf, places] = oilOrder(arch);
            for p = P.parts([P.parts.group] == 5 & strcmp({P.parts.kind}, 'tube'))
                seat = P.layout.seats(strcmp({P.layout.seats.part}, p.id)).on;
                if ~startsWith(seat, 'housing')
                    continue
                end
                k = stepOf(places(strcmp({places.partId}, p.id)).name);
                x = lineOf(p);
                for s = S(k + 1:end)
                    if ~strcmp(s.kind, 'add') || s.group ~= S(k).group
                        continue
                    end
                    for q = places(ismember({places.name}, s.instances))
                        part = P.parts(strcmp({P.parts.id}, q.partId));
                        if part.group == 5 || strcmp(part.kind, 'housing')
                            continue
                        end
                        box = gbd.cad.partBox(part);
                        r = max(abs(box([1 2 4 5])));
                        if s.group > 1
                            passed = x(:, 3) > q.M(12) + box(3);
                        else
                            passed = x(:, 3) < q.M(12) + box(6);
                        end
                        near = vecnorm(x(:, 1:2) - reshape(q.M(10:11), 1, 2), 2, 2) < r;
                        tc.verifyFalse(any(passed & near), [p.id ' before ' q.name]);
                    end
                end
            end
        end

        function testIncompletePlanGivesNoOrder(tc)
            P = planOf('M0');
            P.parts = P.parts(~strcmp({P.parts.id}, 'housing_rear'));
            tc.verifyEmpty(gbd.cad.assemblySequence(P));
        end

        % ---- what each step says
        function testEveryStepHasItsWay(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            I = gbd.cad.assemblyStepInfo(S, P, designCase(arch));
            tc.verifyNumElements(I, numel(S));
            for q = I
                for f = {'title', 'tools', 'source'}
                    tc.verifyNotEmpty(q.([f{1} '_tr']), q.title_en);
                    tc.verifyNotEmpty(q.([f{1} '_en']), q.title_en);
                end
                tc.verifyNotEmpty(q.methods);
                for x = [q.facts, q.checks]
                    tc.verifyFalse(any(contains({x.label_tr, x.label_en, x.value_tr, x.value_en}, {'%s', '_'})), x.label_en);
                    tc.verifyEqual(strcmp(x.value_en, 'not calculated'), ~isempty(x.tool), x.label_en);
                end
            end
            tc.verifyEqual(I(closedAt(S)).methods, {'join'});
        end

        function testOilStepsHaveTheirWays(tc, arch)
            [P, S] = oilOrder(arch);
            I = gbd.cad.assemblyStepInfo(S, P, designCase(arch));
            tc.verifyNumElements(I, numel(S));
            ways = unique([I.methods]);
            tc.verifyTrue(all(ismember({'oil_inside', 'oil_manifold', 'oil_tube', 'oil_port', 'oil_beside'}, ways)), ...
                strjoin(ways, ' '));
            tc.verifyEqual(I(end).methods, {'oil_beside'});
            tc.verifyEqual(any(strcmp(ways, 'oil_sleeve')), any(startsWith({P.parts.id}, 'oil_sleeve')));
            for q = I
                for x = [q.facts, q.checks]
                    tc.verifyFalse(any(contains({x.label_tr, x.label_en, x.value_tr, x.value_en}, {'%s', '_'})), x.label_en);
                end
            end
        end

        function testTubesAndBarsAreDrawn(tc)
            P = oilOrder('M1');
            for p = P.parts([P.parts.group] == 5)   % tubes of 12 sides, equipment of 36
                F = gbd.cad.partMesh(p);
                tc.assertNotEmpty(F, p.id);
                v = vertcat(F.vertices);
                box = gbd.cad.partBox(p);
                tc.verifyGreaterThanOrEqual(min(v) - box(1:3), -1e-6 * [1 1 1], p.id);
                tc.verifyLessThanOrEqual(max(v) - box(4:6), 1e-6 * [1 1 1], p.id);
                tc.verifyEqual(max(max(v) - min(v)), max(box(4:6) - box(1:3)), 'RelTol', 0.15, p.id);
            end
        end

        function testTheRingSitsInItsLinerNotInTheHousing(tc, arch)
            % the fit of an outer ring is that of the bore it stands in, with its own diameter; the ring of a
            % four-point bearing stands free, and the step gives the bore round it
            [S, I] = steps(arch, struct());
            P = planOf(arch);
            for k = 1:numel(S)
                for id = S(k).parts(startsWith(S(k).parts, 'brg_'))
                    D = P.parts(strcmp({P.parts.id}, id{1})).bearing.D;
                    if endsWith(id{1}, '_qj')
                        gap = gbd.cad.plan.ringGap('qj');
                        f = I(k).facts(strcmp({I(k).facts.label_en}, 'Gap all round in the liner'));
                        tc.verifyTrue(any(contains({f.value_en}, sprintf('Ø%g mm', D + 2 * gap))), id{1});
                        continue
                    end
                    f = I(k).facts(startsWith({I(k).facts.label_en}, 'Fit in the '));
                    tc.verifyTrue(any(startsWith({f.value_en}, sprintf('Ø%g mm', D))), id{1});
                end
            end
        end

        function testBearingsCarryTheirFits(tc)
            [S, I] = steps('M1', struct());
            k = find(cellfun(@(p) any(startsWith(p, 'brg_')), {S.parts}));
            for q = I(k)
                labels = {q.facts.label_en};
                tc.verifyTrue(any(strcmp(labels, 'Fit on the shaft')), q.title_en);
                tc.verifyTrue(any(ismember(labels, {'Fit in the liner', 'Gap all round in the liner'})), q.title_en);
            end
        end

        function testPressFitShowsHeatingTemperature(tc)
            % a press fit calculated for the bore of the gear on the intermediate shaft
            P = planOf('M1');
            p = P.parts(strcmp({P.parts.id}, 'gear'));
            d = p.surfaces(strcmp({p.surfaces.type}, 'gear_bore')).d;
            in = gbd.calc.defaults(gbd.calc.shafthub.spec());
            [in.joint, in.DF_mm, in.DAa_mm] = deal('press', d, 2 * d);
            out = gbd.calc.shafthub.compute(in);
            [S, I] = steps('M1', struct('shafthub', struct('in', in, 'out', out)));
            q = I(cellfun(@(x) isequal(x, {'gear'}), {S.parts}));
            tc.verifyEqual(q.methods, {'press'});
            f = q.facts(strcmp({q.facts.label_en}, 'Heating temperature'));
            T = out.rows(strcmp({out.rows.id}, 'T_joint')).value;
            tc.verifyEqual(f.value_en, sprintf('%d °C', ceil(T)));
            % one for another diameter is not taken
            in.DF_mm = d + 5;
            [S, I] = steps('M1', struct('shafthub', struct('in', in, 'out', out)));
            q = I(cellfun(@(x) isequal(x, {'gear'}), {S.parts}));
            tc.verifyFalse(any(strcmp({q.facts.label_en}, 'Heating temperature')));
            tc.verifyTrue(any(strcmp({q.facts.tool}, 'calc.shafthub')) || strcmp(q.methods{1}, 'spline'));
        end

        function testTorqueOfTheHousingBolts(tc)
            % the torque comes from the bolt page, when it was calculated for the bolts of the plan
            H = planOf('M0').layout.hardware;
            in = gbd.calc.defaults(gbd.calc.bolt.spec());
            in.thread = H(strcmp({H.id}, 'joint_bolt')).thread;
            out = gbd.calc.bolt.compute(in);
            [S, I] = steps('M0', struct('bolt', struct('in', in, 'out', out)));
            k = closedAt(S);
            f = I(k).facts(strcmp({I(k).facts.label_en}, 'Tightening torque'));
            T = out.rows(strcmp({out.rows.id}, 'M_A')).value;
            tc.verifyEqual(sscanf(f.value_en, '%f'), round(T, 2, 'significant'));
            other = {'M6', 'M12'};
            in.thread = other{1 + strcmp(in.thread, 'M6')};
            [~, I] = steps('M0', struct('bolt', struct('in', in, 'out', gbd.calc.bolt.compute(in))));
            f = I(k).facts(strcmp({I(k).facts.label_en}, 'Tightening torque'));
            tc.verifyEqual({f.value_tr, f.tool}, {'hesaplanmadı', 'calc.bolt'});
        end

        function testBoltsComeWhenTheGearboxIsClosed(tc)
            % they go through all three flanges of M1 and M3: the plate between is only seated
            for a = {'M1', 'M3'}
                [S, I] = steps(a{1}, struct());
                has = arrayfun(@(q) any(strcmp({q.facts.label_en}, 'Tightening torque')), I);
                ring = cellfun(@(m) any(strcmp(m, 'retainer')), {I.methods});       % a ring has its own screws
                tc.verifyEqual(find(has & ~ring), closedAt(S), a{1});
                tc.verifyTrue(all(has(ring)), a{1});
                k = find(cellfun(@(p) any(strcmp(p, 'housing_mid')), {S.parts}) & ~strcmp({S.kind}, 'start'));
                tc.assertNumElements(k, 1, a{1});
                tc.verifyEqual(I(k).methods, {'plate'});
            end
        end

        function testPlanetPhasing(tc)
            [~, I] = steps('M1', struct());
            c = [I.checks];
            c = c(strcmp({c.label_en}, 'Place of the planets'));
            tc.assertNumElements(c, 1);
            tc.verifySubstring(c.value_en, 'is a whole number');
        end

        % ---- the picture
        function testAnimationEndsAtAssembledPosition(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            f = figure('Visible', 'off');
            tc.addTeardown(@() delete(f));
            V = gbd.cad.StageView(axes(f), P, S);
            for k = 1:numel(S)
                show(V, k, 0);
                tc.verifyEqual(sort(shownNames(V)), sort([S(k).prev, S(k).moves]));
                if ~strcmp(S(k).kind, 'start')
                    q = A.normal.instances(strcmp({A.normal.instances.name}, S(k).moves{1}));
                    tc.verifyGreaterThan(norm(placeOf(V, q.name) - q.M), 10);
                end
                show(V, k, 1);
                for n = [S(k).prev, S(k).moves]
                    q = A.normal.instances(strcmp({A.normal.instances.name}, n{1}));
                    tc.verifyEqual(placeOf(V, n{1}), q.M, 'AbsTol', 1e-9, n{1});
                end
            end
        end

        function testMeshHasTheSizeOfThePart(tc, arch)
            for p = planOf(arch).parts
                F = gbd.cad.partMesh(p);
                tc.assertNotEmpty(F, p.id);
                v = vertcat(F.vertices);
                box = gbd.cad.partBox(p);
                tc.verifyEqual([min(v(:, 3)), max(v(:, 3))], box([3 6]), 'AbsTol', 1e-6, p.id);
                for f = F
                    tc.verifyLessThanOrEqual(max(f.faces(:)), size(f.vertices, 1), p.id);
                end
            end
        end

        % ---- CATIA
        function testStageScriptTakesOnePicturePerStep(tc, arch)
            P = planOf(arch);
            S = gbd.cad.assemblySequence(P);
            A = gbd.cad.assemblyPlan(P);
            [txt, data] = gbd.cad.vbs.stageScript(A, S);
            tc.verifyNumElements(regexp(txt, '^TakePicture ', 'lineanchors'), numel(S));
            tc.verifyNumElements(regexp(txt, '^ShowStep ', 'lineanchors'), numel(S));
            [row, head] = cadTable(data);
            for k = 1:numel(S)
                seen = row(:, strcmp(head, sprintf('step %d', S(k).k)));
                tc.verifyEqual(sort(row(strcmp(seen, 'new'), 1)).', sort(S(k).moves));
                tc.verifyEqual(sort(row(strcmp(seen, 'there'), 1)).', sort(setdiff(S(k).prev, S(k).moves)));
            end
            line = strsplit(txt, sprintf('\r\n'));
            calls = ~cellfun(@isempty, regexp(line, '^(OpenStages|AddListed|PaintPale|ShowStep|TakePicture|LeaveMotion)', 'once'));
            tc.verifyEqual(nnz(calls), nnz(strcmp(line, 'Check')));
            tc.verifyFalse(contains(txt, 'SaveProduct'));
        end

        function testStageScriptShowsTheOilPartsOneByOne(tc)
            [P, S, ~, places] = oilOrder('M1');
            A = gbd.cad.assemblyPlan(P);
            [txt, data] = gbd.cad.vbs.stageScript(A, S);
            loose = places(~ismember({places.name}, {A.normal.instances.name}));
            tc.verifyNumElements(loose, nnz([P.parts.group] == 5) + sum([P.parts([P.parts.group] == 5).qty] - 1));
            % the product of the oil system is never shown, its parts are
            tc.verifySubstring(txt, sprintf('\r\nAddListed\r\n'));
            tc.verifyFalse(contains([txt data], [A.oil.file '.1']));
            for q = loose
                row = cadTable(data, q.name);
                tc.verifyEqual(row(:, 2), {q.file}, q.name);
                tc.verifyEqual(str2double(row(3:14)), q.M, 'AbsTol', 1e-7, q.name);
            end
            % AddInstance keeps a list of what it adds, so OpenStages has to begin that list
            lib = fileread(fullfile(fileparts(fileparts(which('gbd.version'))), 'cad_templates', 'catlib.vbs'));
            open_ = extractBetween(lib, 'Sub OpenStages(', 'End Sub');
            tc.verifyTrue(contains(open_{1}, 'Set Placed = CreateObject("Scripting.Dictionary")'));
        end

        function testViewShowsTheOilSystem(tc)
            [P, S, ~, places] = oilOrder('M1');
            f = figure('Visible', 'off');
            tc.addTeardown(@() delete(f));
            V = gbd.cad.StageView(axes(f), P, S);
            show(V, numel(S));
            tc.verifyEqual(sort(shownNames(V)), sort({places.name}));
            k = find(cellfun(@(p) any(strcmp(p, 'oil_manifold')), {S.parts}));
            show(V, k - 1);
            manifold = places(strcmp({places.partId}, 'oil_manifold')).name;
            tc.verifyFalse(any(strcmp(shownNames(V), manifold)));
            show(V, k);
            tc.verifyTrue(any(strcmp(shownNames(V), manifold)));
        end

        % ---- the sheet
        function testInstructionPageOnePerStep(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            P = planOf('M0');
            [S, I] = steps('M0', struct());
            for lang = {'tr', 'en'}
                [ok, ~, html] = gbd.report.assemblyInstructions(P, S, I, fullfile(f, ['a-' lang{1} '.pdf']), lang{1}, ...
                    struct('print', @(h, p) deal(false, 'no_edge')));
                tc.verifyFalse(ok);
                t = fileread(html, 'Encoding', 'UTF-8');
                tc.verifyNumElements(strfind(t, '<section>'), numel(S) + 1);
                tc.verifyNumElements(strfind(t, '<img src="data:image/png'), numel(S));
                tc.verifySubstring(t, gbd.ui.str('cadstage_doc_note', lang{1}));
                tc.verifyEmpty(notationLeaks(regexprep(regexprep(t, '<style>.*?</style>|data:image[^"]*', ''), '<[^>]*>', ' ')));
            end
        end

        function testInstructionPdf(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not on this computer');
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            [S, I] = steps('M0', struct());
            file = fullfile(f, 'a.pdf');
            [ok, why] = gbd.report.assemblyInstructions(planOf('M0'), S, I, file, 'tr');
            tc.assertTrue(ok, why);
            fid = fopen(file, 'r');
            raw = fread(fid, [1 Inf], '*char');
            fclose(fid);
            tc.verifyNumElements(regexp(raw, '/Type\s*/Page[^s]'), numel(S) + 1);
        end

        % ---- the page
        function testPageShowsAndPlays(tc)
            ctx = StubContext();
            ctx.Result = designCase('M0');
            P = pageOf(tc, ctx);
            n = numel(P.S);
            tc.verifySize(P.StepTable.Data, [n 2]);
            tc.verifyEqual(P.Step, 1);
            press(P.Buttons.next);
            tc.verifyEqual(P.Step, 2);
            press(P.Buttons.previous);
            tc.verifyFalse(logical(P.Buttons.previous.Enable));
            P.Speed.Value = 'fast';
            goTo(P, n - 1);
            press(P.Buttons.play);
            tc.verifyEqual(P.Step, n);
            tc.verifyFalse(P.Playing);
            tc.verifyFalse(logical(P.Buttons.next.Enable));
            % the bolts have no torque yet: the button leads to their page
            goTo(P, find(arrayfun(@(q) any(strcmp({q.facts.tool}, 'calc.bolt')), P.I), 1, 'last'));
            tc.verifyTrue(any(strcmp(P.FactTable.Data(:, 2), 'hesaplanmadı')));
            press(P.Buttons.tool);
            tc.verifyEqual(ctx.Opened, 'calc.bolt');
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.TitleLabel.Text, 'Group built apart');
            tc.verifyEmpty(ctx.Errors);
        end

        function testNoRawUnderscoreOnPage(tc)
            ctx = StubContext();
            ctx.Result = designCase('M1');
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                P = pageOf(tc, ctx);
                for k = 1:numel(P.S)
                    goTo(P, k);
                    text = [{P.TitleLabel.Text, P.HowLabel.Text, P.NeedLabel.Text}, P.FactTable.Data(:).', P.CheckTable.Data(:).'];
                    tc.verifyFalse(any(contains(text, '_')), P.TitleLabel.Text);
                end
            end
        end

        function testSheetWithoutEdgeIsKeptAsHtml(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            ctx = StubContext();
            ctx.Result = designCase('M0');
            ctx.SaveFile = fullfile(f, 'föy.pdf');
            P = pageOf(tc, ctx);
            press(P.Buttons.sheet);
            tc.verifyEmpty(ctx.Errors);
            tc.verifyTrue(isfile(fullfile(f, 'föy.html')));
            tc.verifySubstring(P.Message.Text, 'Microsoft Edge');
        end

        function testTextsAndMethods(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            for file = {'strings/cadstage.csv', 'assembly_methods.csv'}
                T = gbd.lib.readLibrary(fullfile(root, 'data', file{1}), {});
                c = T.Properties.VariableNames(2:end);
                for s = reshape(table2array(T(:, c)), 1, [])
                    tc.verifyEmpty(notationLeaks(s), s);
                    tc.verifyGreaterThan(strlength(strtrim(s)), 0);
                end
            end
        end
    end
end

function h = sections(p, M)
% The turned body of a part at its place, every half millimetre: height, least and greatest radius.
h = zeros(0, 3);
for f = p.features(strcmp({p.features.type}, 'Shaft'))
    for e = reshape(f.args.profile, 1, [])
        z = M(12) + sign(M(9)) * e.p(:, 2);
        if abs(z(2) - z(1)) < 1e-9
            continue
        end
        at = (ceil(2 * min(z) + 0.5):floor(2 * max(z) + 0.5)).' / 2 - 0.25;
        r = e.p(1, 1) + (at - z(1)) / (z(2) - z(1)) * (e.p(2, 1) - e.p(1, 1));
        h = [h; at, r, r]; %#ok<AGROW>
    end
end
if ~isempty(h)
    [z, ~, k] = unique(h(:, 1));
    h = [z, accumarray(k, h(:, 2), [], @min), accumarray(k, h(:, 3), [], @max)];
end
end

function k = closedAt(S)
% The step that closes the housing: the last one in which a group joins another.
k = find(strcmp({S.kind}, 'join'), 1, 'last');
end

function P = planOf(arch)
P = gbd.cad.numbering(gbd.cad.partPlan(designCase(arch)), [], 'RGB');
end

function [P, S, stepOf, places] = oilOrder(arch)
% The plan with its oil system, its order of assembly and the step an instance goes on in.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if ~isKey(kept, arch)
    P = gbd.cad.numbering(gbd.cad.partPlan(designCase(arch), struct('lube', true)), [], 'RGB');
    kept(arch) = {P, gbd.cad.assemblySequence(P)};
end
both = kept(arch);
[P, S] = both{:};
places = gbd.cad.placesOf(gbd.cad.assemblyPlan(P), true);
stepOf = @(name) find(cellfun(@(c) any(strcmp(c, name)), {S.instances}), 1);
end

function x = lineOf(p)
% Points along the middle of a bent tube in the frame of the assembly.
f = p.features(find(strcmp({p.features.type}, 'Rib'), 1));
c = f.args.path;
x = zeros(0, 3);
for i = 1:size(c, 1) - 1
    s = linspace(0, 1, 20).';
    x = [x; c(i, :) + s .* (c(i + 1, :) - c(i, :))]; %#ok<AGROW>
end
q = p.instances(1);
x = x * reshape(q.R, 3, 3).' + reshape(q.t, 1, 3);
end

function z = frontOf(p)
% The front end of a part in the assembly [mm].
box = gbd.cad.partBox(p);
z = p.instances(1).t(3) + box(6);
end

function [S, I] = steps(arch, calcs)
P = planOf(arch);
S = gbd.cad.assemblySequence(P);
I = gbd.cad.assemblyStepInfo(S, P, designCase(arch), calcs);
end

function P = pageOf(tc, ctx)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
P = gbd.tools.cad.StagesPage(p, ctx, struct('probe', @(o) struct('state', 'not_running', 'version', '', ...
    'msg_tr', 'CATIA V5 açık değil.', 'msg_en', 'CATIA V5 is not running.', 'action_tr', '', 'action_en', '')));
end

function press(b)
b.ButtonPushedFcn(b, []);
end
