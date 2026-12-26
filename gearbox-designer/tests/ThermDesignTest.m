classdef ThermDesignTest < matlab.unittest.TestCase
    %THERMDESIGNTEST The thermal network of a design (gbd.therm.designNetwork, states): a node
    %   for every part of every architecture with a part plan, masses, heat and balance, the
    %   share of the oil, the planetary stage of a helicopter gearbox against its measured
    %   temperatures, the study against a simpler estimate, plain planet bearings, and the
    %   operating points with their range.

    properties (TestParameter)
        arch = planned()
    end

    methods (Test)

        function testEveryArchitecture(tc, arch)
            [res, P, B] = design(arch);
            [N, info] = gbd.therm.designNetwork(res, B, struct());
            r = info.solution;
            % a node for each gear, its teeth and its body
            for p = P.parts(ismember({P.parts.kind}, {'gear', 'ring'}))
                tc.verifyTrue(all(ismember({[p.id '.teeth'], [p.id '.body']}, N.id)), p.id);
            end
            % for each thing that sits on a shaft, for both rings and the rollers of each
            % bearing and for its seat in the housing
            for p = P.parts(strcmp({P.parts.kind}, 'shaft'))
                tc.verifyGreaterThan(nnz(startsWith(N.id, [p.id '@'])), 1, p.id);
            end
            n = 0;
            for p = P.parts(startsWith({P.parts.id}, 'brg_'))
                t = vertcat(p.instances.t);
                places = numel(uniquetol(t(:, 3), 1e-6));
                for what = {'.inner', '.roller', '.outer', '.oil'}
                    tc.verifyEqual(nnz(startsWith(N.id, p.id) & endsWith(N.id, what{1})), places, [p.id what{1}]);
                end
                tc.verifyEqual(nnz(startsWith(N.id, regexprep(p.id, '^brg_', 'boss_'))), places, p.id);
                n = n + places;
            end
            tc.verifyEqual(numel(B.bearing), n);
            tc.verifyEqual(nnz(startsWith(N.id, 'case.')), 2 * numel(P.layout.walls) - 1);
            for id = [{P.parts(ismember({P.parts.kind}, {'carrier', 'pin'})).id}, {'mist', 'sump', 'feed', 'air'}]
                tc.verifyTrue(any(strcmp(N.id, id{1})), id{1});
            end
            % everything the parts weigh stores heat
            C = 0;
            for p = P.parts(ismember({P.parts.kind}, {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'bearing', 'liner', 'spacer', ...
                    'retainer'}))
                C = C + p.qty * p.mass_kg * gbd.mat.physics(p).cp;
            end
            oil = info.flows.C_feed + info.flows.C_sump;
            tc.verifyEqual(sum(N.C) - oil, C, 'RelTol', 1e-6);
            % all of the oil comes back to the cooler, none is lost on the way
            F = info.flows;
            back = N.stream.mcp(strcmp(N.stream.id, 'return'));
            tc.verifyEqual(back, sum(structfun(@(c) c, F.mcp)) + F.leak, 'RelTol', 1e-12);
            tc.verifyTrue(info.converged);
            % the heat is that of the losses and leaves the box; nothing is colder than the air
            % around it or hotter than metal in oil can be
            tc.verifyLessThan(abs(r.balance), 1e-9);
            tc.verifyEqual(r.Q, info.losses.P_loss, 'RelTol', 1e-9);
            tc.verifyTrue(all(isfinite(r.T)) && all(r.T >= info.flows.T_air - 1e-9) && all(r.T < 300));
            % the names read in both languages
            tc.verifyEqual({info.node.id}, N.id.');
            for lang = {'label_tr', 'label_en'}
                t = {info.node.(lang{1})};
                tc.verifyFalse(any(cellfun(@isempty, t)) || any(contains(t, {'_', '%', '@'})), strjoin(t, ' | '));
                tc.verifyNumElements(unique(t), numel(t), strjoin(sort(t), ' | '));
            end
        end

        function testTeethThatMeshStandFaceToFace(tc, arch)
            % in the drawn section, also where a pinion is cut into its shaft
            [~, P, B] = design(arch);
            X = gbd.therm.places(P, B);
            for m = B.mesh
                g = B.gear(m.gears);
                a = X.(regexprep(g(1).teeth, '[.@]', '_'));
                b = X.(regexprep(g(2).teeth, '[.@]', '_'));
                shared = min(a(5), b(5)) - max(a(4), b(4));
                tc.verifyGreaterThan(shared, 0.9 * min(a(5) - a(4), b(5) - b(4)), [g(1).id ' ' g(2).id]);
            end
        end

        function testHeatIsTheLossOfTheDesign(tc)
            [res, ~, B] = design('M1');
            [N, info] = gbd.therm.designNetwork(res, B, struct());
            D = gbd.calc.efficiency.designLosses(res, struct('T_oil', info.T_loss));
            tc.verifyEqual(sum(N.Q), D.P_loss, 'RelTol', 1e-9);
            tc.verifyEqual(info.losses.P_loss, D.P_loss);
            % the losses were taken at the mean of the oil that comes in and goes out
            T = at(info.solution, {'feed', 'sump'});
            tc.verifyEqual(info.T_loss, mean(T), 'AbsTol', 0.1 + 1e-9);
            tc.verifyLessThan(info.steps, 10);
            % half of the loss of a mesh into each of its gears
            item = @(part) D.items(strcmp({D.items.kind}, 'mesh') & strcmp({D.items.part}, part)).P;
            Q = @(id) N.Q(strcmp(N.id, id));
            tc.verifyEqual(Q('pinion.teeth'), item('stage1') / 2, 'RelTol', 1e-12);
            tc.verifyEqual(Q('planet.teeth'), (item('stage2_sp') + item('stage2_pr')) / 2, 'RelTol', 1e-12);
            % the sides of a gear cut on its shaft begin at the outside of the shaft
            G = res.R.best.s1.g;
            p = B.gear(strcmp({B.gear.id}, 'pinion'));
            rf = G.d1 / 2 - 1.25 * G.mn;
            tc.verifyEqual(p.A_side, 2 * pi * (rf^2 - (res.R.best.inp.sh.d_o / 2)^2), 'RelTol', 1e-9);
            % at half of the torque and of the speed, the losses of that point
            op = struct('f_T', 0.5, 'f_n', 0.5, 'T_loss', 100);
            N = gbd.therm.designNetwork(res, B, op);
            D = gbd.calc.efficiency.designLosses(res, struct('f_T', 0.5, 'f_n', 0.5, 'T_oil', 100));
            tc.verifyEqual(sum(N.Q), D.P_loss, 'RelTol', 1e-9);
        end

        function testWallMeetsTheShellInOnePoint(tc)
            % the three links at an inner wall are the triangle of a star: turned back, its two
            % branches along the shell are as the lengths of shell on the two sides
            [~, P, B] = design('M1');
            z = sort([P.layout.walls.z]);
            R = @(i, j) B.join(strcmp({B.join.from}, i) & strcmp({B.join.to}, j)).R;
            [a, b, c] = deal(R('case.stage', 'case.shell_1'), R('case.stage', 'case.shell_2'), ...
                R('case.shell_1', 'case.shell_2'));
            tc.verifyEqual((a * c) / (b * c), (z(2) - z(1)) / (z(3) - z(2)), 'RelTol', 1e-9);
            half = a * c / (a + b + c);
            % the rear wall has the outline of the plate and half of its thickness
            thick = P.parts(strcmp({P.parts.id}, 'housing_mid')).params;
            ratio = thick(strcmp({thick.name}, 'length')).value / gbd.cad.rule('housing_wall');
            tc.verifyEqual((R('case.rear', 'case.shell_1') - half) / ratio, a * b / (a + b + c), 'RelTol', 1e-9);
        end

        function testHousingOfThreeParts(tc)
            % the plate between two stages is a wall that stores what it weighs, and where a
            % nose begins the wall gives heat to the air outside too
            [~, P, B] = design('M1');
            c = B.case(strcmp({B.case.name}, 'case.stage'));
            tc.verifyEqual(c.A_out, 0);
            tc.verifyGreaterThan(c.C, 1.5 * B.case(strcmp({B.case.name}, 'case.rear')).C);
            step = B.case(strcmp({B.case.name}, 'case.inner'));
            tc.verifyGreaterThan(step.A_out, 0.3 * step.A_in);
            % M0 has a nose behind its rear wall too; the engine is bolted to the rear wall
            [res, P, B] = design('M0');
            tc.verifyEqual({P.layout.walls.name}, {'nose', 'rear', 'inner', 'front'});
            N = gbd.therm.designNetwork(res, B, struct('T_engine', 200, 'T_loss', 110));
            to = N.link.to(N.link.from == find(strcmp(N.id, 'engine')));
            tc.verifyEqual(N.id(to), {'case.rear'});
            % the ball bearing of the input shaft stands behind the rear wall, beside the nose
            out = B.boss(strcmp({B.boss.id}, 'boss_pinion_qj'));
            tc.verifyTrue(out.A_in == 0 && out.A_out > 0);
            in = B.boss(strcmp({B.boss.id}, 'boss_prop_roller_in'));
            tc.verifyTrue(in.A_in > 0 && in.A_out == 0);
            % the joint with the engine is as wide as the flange is drawn: larger bolts widen it
            for k = find(strcmp({P.parts.kind}, 'housing'))
                w = strcmp({P.parts(k).params.name}, 'flange_w');
                P.parts(k).params(w).value = 1.5 * P.parts(k).params(w).value;
            end
            tc.verifyEqual(gbd.therm.bodies(res, P).flange, 1.5 * B.flange, 'RelTol', 1e-12);
        end

        function testCouplingBetweenCarrierAndShaft(tc)
            % the carrier sits on the coupling, the coupling on the propeller shaft: heat goes
            % from one to the next through the teeth of the two splines
            for code = {'M1', 'M2', 'M4'}
                [res, P, B] = design(code{1});
                c = P.parts(strcmp({P.parts.id}, 'coupling'));
                tc.assertNumElements(c, 1, code{1});
                tc.verifyNumElements(B.fit, 1, code{1});
                tc.verifyEqual(B.fit.to, 'prop_shaft@coupling', code{1});
                tc.verifyEqual(B.planet(end).seat, ['coupling@' B.planet(end).carrier], code{1});
                f = c.surfaces(strcmp({c.surfaces.id}, 'spline_2'));
                tc.verifyEqual(B.fit.A, pi * f.d * (f.z1 - f.z0), 'RelTol', 1e-12);
                f = solutionOf(res, B, struct()).flow;
                W = f(strcmp({f.from}, B.fit.from) & strcmp({f.to}, B.fit.to)).W;
                tc.verifyGreaterThan(abs(W), 0.1, code{1});
            end
            [~, ~, B] = design('M3');
            tc.verifyEmpty(B.fit);
        end

        function testLinerInASeat(tc)
            % a steel liner stores heat and puts its wall and a second joint between the ring
            % and the housing; a plan without liners has neither
            [res, Q] = design('M1');
            P = gbd.cad.partPlan(res, struct('liners', false));
            B = gbd.therm.bodies(res, P);
            id = 'brg_pinion_roller_rear';               % warmer than the housing round it
            k = find(strcmp({B.bearing.id}, id));
            q = B.bearing(k);
            p = P.parts(strcmp({P.parts.id}, 'brg_pinion_roller'));
            [~, j] = min(arrayfun(@(i) abs(i.t(3) - q.z), p.instances));
            p.instances = p.instances(j);
            [p.id, p.kind, p.material] = deal('liner_pinion_rear', 'liner', 'carb_steel');
            r = q.D / 2 + [0, 5];
            box = [r(1) 0; r(2) 0; r(2) q.B; r(1) q.B; r(1) 0];
            p.profile = struct('type', 'line', 'p', {box(1:2, :), box(2:3, :), box(3:4, :), box(4:5, :)}, 'c', [], 'ccw', []);
            p.mass_kg = pi * (r(2)^2 - r(1)^2) * q.B * 7.85e-6;
            lined = P;
            lined.parts = [P.parts, p];
            L = gbd.therm.bodies(res, lined);
            tc.verifyGreaterThan(L.bearing(k).R(2), q.R(2));
            tc.verifyLessThan(L.bearing(k).A_seat(2), 0.6 * q.A_seat(2));
            tc.verifyEqual(L.boss(k).C - B.boss(k).C, p.mass_kg * 460, 'RelTol', 1e-9);
            T = @(B, id) at(solutionOf(res, B, struct()), {id});
            tc.verifyGreaterThan(T(L, [id '.outer']), T(B, [id '.outer']));
            % the liners of the plan itself: every main bearing stands in one, each stores its
            % heat once as does the ring that holds it, and the rings between the bearings go with
            % the shafts
            L = gbd.therm.bodies(res, Q);
            tc.verifyEqual({L.bearing.id}, {B.bearing.id});
            for j = 1:numel(L.bearing)
                tc.verifyGreaterThan(L.bearing(j).R(2), B.bearing(j).R(2), L.bearing(j).id);
            end
            % the four-point bearing stands free: its heat leaves through its face alone
            q = B.bearing(strcmp({B.bearing.id}, 'brg_prop_qj'));
            tc.verifyLessThan(q.A_seat(2), q.count * pi / 4 * (q.D^2 - ((q.D + q.d) / 2)^2));
            tc.verifyGreaterThan(q.A_seat(2), 0);
            of = @(P, kind) P.parts(strcmp({P.parts.kind}, kind));
            C = @(p) sum([p.qty] .* [p.mass_kg]) * 460;
            housing = @(P) C(of(P, 'housing')) * gbd.therm.material('a357').cp / 460;
            tc.verifyEqual(sum([L.boss.C]) + sum([L.case.C]) - sum([B.boss.C]) - sum([B.case.C]), ...
                C(of(Q, 'liner')) + C(of(Q, 'retainer')) + housing(Q) - housing(P), 'RelTol', 1e-6);
            shafts = @(B) sum(arrayfun(@(s) sum([s.node.C]), B.shaft));
            bare = Q;
            bare.parts = Q.parts(~strcmp({Q.parts.kind}, 'spacer'));
            tc.verifyEqual(shafts(L) - shafts(gbd.therm.bodies(res, bare)), C(of(Q, 'spacer')), 'RelTol', 1e-6);
        end

        function testRetunedNetworkIsTheOneBuiltAnew(tc, arch)
            % other coefficients in the same network, or the network built with them
            [res, ~, B] = design(arch);
            T = gbd.therm.coef();
            ends = {cell2struct(num2cell(T.lo), cellstr(T.id), 1), cell2struct(num2cell(T.hi), cellstr(T.id), 1)};
            op = struct('T_loss', 110, 'T_engine', 200);
            N = gbd.therm.designNetwork(res, B, op);
            for K = ends
                a = gbd.therm.solve(gbd.therm.retune(N, K{1}));
                b = gbd.therm.solve(gbd.therm.designNetwork(res, B, op, K{1}));
                tc.verifyEqual(a.T, b.T, 'RelTol', 1e-12);
                tc.verifyLessThan(abs(a.balance), 1e-9);
            end
        end

        function testManyAtOnceAreThoseOneByOne(tc, arch)
            % the systems solved together against the same ones solved each by itself
            [res, ~, B] = design(arch);
            C = gbd.therm.coef();
            H = C.lo .* (C.hi ./ C.lo).^[zeros(height(C), 1), ones(height(C), 1), (0:height(C) - 1).' / height(C)];
            N = gbd.therm.designNetwork(res, B, struct('T_loss', 90, 'T_engine', 200));
            T = gbd.therm.many(N, H(:, [1:3, repmat(3, 1, 300)]));      % more than fit into one array
            tc.verifySize(T, [303, numel(N.id)]);
            for k = 1:3
                one = gbd.therm.solve(gbd.therm.retune(N, cell2struct(num2cell(H(:, k)), cellstr(C.id), 1)));
                tc.verifyEqual(T(k, :), one.T.', 'RelTol', 1e-10);
            end
            tc.verifyEqual(T(end, :), T(3, :), 'RelTol', 1e-10);
        end

        function testInfluenceIsThatOfAMarchForEachCoefficient(tc, arch)
            % one walk back through the steps against a march anew with each coefficient a little
            % lower: with the same steps and the same losses both are the same
            [res, ~, B] = design(arch);
            C = gbd.therm.coef();
            ids = cellstr(C.id);
            K = cell2struct(num2cell(C.lo + 1e-5 * (C.hi - C.lo)), ids, 1);
            N = gbd.therm.retune(gbd.therm.designNetwork(res, B, struct('T_loss', 90, 'T_engine', 200)), K);
            t = [0 1 3 10 30 100 300];
            r = gbd.therm.march(N, t, 20);
            r.steps = repmat({N}, numel(t), 1);
            W = rand(RandStream('mt19937ar', 'Seed', 0), numel(N.id), 3) - 0.5;
            at = [7 5 3];
            lo = gbd.therm.influence(r, W, at, ids, K);
            change = zeros(numel(ids), 3);
            for k = 1:numel(ids)
                L = K;
                L.(ids{k}) = C.lo(k);
                T = gbd.therm.march(gbd.therm.retune(N, L), t, 20).T - r.T;
                change(k, :) = sum(T(at, :).' .* W, 1);
            end
            tc.verifyGreaterThan(max(abs(change)), 0);
            tc.verifyEqual(lo, change, 'AbsTol', 1e-3 * max(abs(change(:))));
        end

        function testOnlyTheOilOfBallBearingsHasTheirDrag(tc, arch)
            % ball_drag scales the loss without load of the ball bearings and nothing else
            [res, ~, B] = design(arch);
            K = cell2struct(num2cell(gbd.therm.coef().mid), cellstr(gbd.therm.coef().id), 1);
            N = gbd.therm.designNetwork(res, B, struct(), K);
            ball = B.bearing(endsWith({B.bearing.loss}, 'QJ'));
            tc.verifyEqual(sort(reshape(N.id(N.drag > 0), 1, [])), sort(strcat({ball.id}, '.oil')));
            K.ball_drag = 2 * K.ball_drag;
            M = gbd.therm.retune(N, K);
            tc.verifyEqual(M.Q - N.Q, N.drag, 'AbsTol', 1e-9);
        end

        function testOilCarriesMostOfTheHeat(tc, arch)
            % a gear train of 3.7 MW gave 98 % of its heat to the oil and 2 % to the air
            % (Handschuh and Kilmain, Gear Technology, May 2007, Table 3)
            [res, ~, B] = design(arch);
            [~, info] = gbd.therm.designNetwork(res, B, struct());
            f = info.solution.flow;
            oil = sum([f(strcmp({f.kind}, 'return')).W]);
            air = sum([f(strcmp({f.to}, 'air')).W]);
            tc.verifyGreaterThan(oil / info.solution.Q, 0.8);
            tc.verifyEqual(oil + air, info.solution.Q, 'RelTol', 1e-9);
        end

        function testEverySurfaceOnceAndNoOilLost(tc, arch)
            % each flank gives its heat once, to a jet or to the oil thrown around, and the teeth of
            % a ring to thrown oil; loaded rollers touch both rings; and as much oil leaves a place
            % as comes to it
            [res, ~, B] = design(arch);
            [N, info] = gbd.therm.designNetwork(res, B, struct());
            index = @(id) find(strcmp(N.id, id));
            for g = B.gear
                k = index(g.teeth);
                on = strcmp(N.link.coef, 'thrown_oil') & (N.link.from == k | N.link.to == k);
                tc.verifyEqual(sum(N.link.A(on)) + sum(N.stream.A(N.stream.part == k)), g.A_flank, ...
                    'RelTol', 1e-9, g.teeth);
                tc.verifyEqual(nnz(on), double(strcmp(g.role, 'ring') || ~any(N.stream.part == k)), g.teeth);
            end
            for id = [{B.bearing.id}, planetsOf(B)]
                k = index([id{1} '.roller']);
                on = strcmp(N.link.coef, 'roller_film') & (N.link.from == k | N.link.to == k);
                tc.verifyEqual(nnz(on & N.link.G > 0), 2 * (loadOf(B, id{1}) > 0), id{1});
            end
            for k = find(isnan(N.T)).'
                in = sum(N.stream.mcp(N.stream.to == k));
                tc.verifyEqual(sum(N.stream.mcp(N.stream.from == k)), in, 'AbsTol', 1e-9 * (1 + in), N.id{k});
            end
            tc.verifyLessThan(abs(info.solution.balance), 1e-9);
            % parts that get more oil than flows are an error, not a smaller leak
            flows = gbd.therm.oilFlows(res);
            flows.leak = -1000;
            tc.verifyError(@() gbd.therm.designNetwork(res, B, struct('flows', flows)), 'gbd:therm:flow');
        end

        function testHelicopterTransmission(tc)
            % the planetary stage of the UH-60A against its thermocouples, with the middle
            % coefficients of the app and a limit of 15 K. The planet bearing stays inside at
            % every torque. Sun and ring do not at full torque, and the app itself must say so
            [T, W] = gbd.therm.benchmark();
            for k = 1:height(T)
                tc.log(matlab.unittest.Verbosity.Terse, sprintf( ...
                    '%3.0f %% torque, %-15s measured %5.1f °C, network %5.1f (%5.1f to %5.1f), error %+5.1f K', ...
                    100 * T.f_T(k), T.part(k), T.measured(k), T.mid(k), T.lo(k), T.hi(k), T.difference(k)));
            end
            tc.verifyEqual(unique(T.limit), 15);
            tc.verifyEqual(T.inside, abs(T.mid - T.measured) < 15);
            tc.verifyLessThan(abs(T.difference(T.part == "planet_bearing")), 15);
            tc.verifyLessThan(abs(T.difference(T.f_T <= 0.5)), 15);
            tc.verifyEqual(W.part, ["sun"; "ring"; "planet_bearing"]);
            tc.verifyEqual(W.inside, [false; false; true]);
            tc.verifyEqual(round(W.difference), [16; 24; -6]);  % these stand in the manual and in thermal.csv
            for f_T = [0.10, 0.25, 0.50, 0.75, 1.00]
                tc.verifyLessThan(abs(gbd.therm.helicopter(f_T).balance), 1e-9);
            end
            shown = gbd.validate.temperatures();
            tc.verifyEqual(shown.classes, {'finding', 'finding', 'pass'});
        end

        function testAllowancesFollowFromTheMeasurement(tc)
            % what the app adds on the unfavourable side is the largest difference that the
            % comparison leaves: of the planet bearing with the middle coefficients, of the
            % gears with the coldest ends
            T = gbd.therm.benchmark();
            b = gbd.therm.bias();
            tc.verifyEqual(b.planet_bearing, ceil(-min(T.difference(T.part == "planet_bearing"))));
            gears = T.part ~= "planet_bearing";
            left = T.lo(gears) - T.measured(gears);
            tc.verifyEqual(b.gear, ceil(max(left)));
            tc.verifyLessThanOrEqual(left, b.gear * T.f_T(gears));      % it grows with the torque
            % only gears of a planetary stage, only where a colder one is worse, by the torque
            c = @(sense) gbd.therm.colder([100 100 100 100], [true true true false], [1 -1 0 -1], sense, 0.5);
            tc.verifyEqual(c('hi'), 100 - [0 b.gear / 2 0 0]);
            tc.verifyEqual(c('lo'), 100 - [b.gear / 2 0 0 0]);
        end

        function testStudyGearsAboveTheOil(tc)
            % oil of 132 °C at the inlet: the teeth stay below the temperature their steel softens
            % at. No source gives a limit for how far they lie above the oil around them, the mean
            % of what comes in and what goes out: the band of 5 to 60 K is only an alarm for a
            % network that has gone wrong
            [res, P, B] = design('M1');
            s = gbd.therm.states(res, struct('plan', P, 'T_feed', 132, 'only', {{'continuous'}}));
            [~, info] = gbd.therm.designNetwork(res, B, struct('T_feed', 132));
            tc.verifyEqual(s.mid, info.solution.T, 'AbsTol', 1e-9);
            T_oil = mean(s.mid(ismember(s.node, {'feed', 'sump'})));
            gears = {'pinion.teeth', 'gear.teeth', 'sun.teeth', 'planet.teeth'};
            earlier = [12.9, 12.9, 17.0, 17.0];
            made = P.parts(strcmp({P.parts.kind}, 'gear'));
            soft = min(arrayfun(@(p) gbd.prod.grade(gbd.prod.defaultGrade(p)).Tmax_C, made));
            tc.assertTrue(isfinite(soft));
            for k = 1:4
                j = strcmp(s.node, gears{k});
                tc.log(matlab.unittest.Verbosity.Terse, sprintf(['%-13s %5.1f K above the mean oil, %5.1f K ' ...
                    'above the inlet (%5.1f to %5.1f); simpler estimate %4.1f'], gears{k}, s.mid(j) - T_oil, ...
                    [s.mid(j), s.lo(j), s.hi(j)] - 132, earlier(k)));
                tc.verifyGreaterThan(s.mid(j) - T_oil, 5, gears{k});
                tc.verifyLessThan(s.mid(j) - T_oil, 60, gears{k});
                tc.verifyLessThan(s.mid(j), soft, [gears{k} ': the steel softens']);
            end
            % the scuffing check of the page answers at this heat too: by the temperature
            % between the teeth, with the state its numbers give. Whether the teeth hold is its
            % finding, no demand of this test
            S = gbd.calc.thermal.spec();
            in = withSet(S, gbd.calc.thermal.designSets(res));
            in.Tin_C = 132;
            checks = gbd.calc.thermal.compute(in).checks;
            c = checks(strcmp({checks.id}, 'scuffing'));
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('scuffing %.0f °C, limit %.0f: %s', c.value, c.limit, c.reason_en));
            tc.assertTrue(isfinite(c.value) && isfinite(c.limit));
            tc.verifyEqual(strcmp(c.state, 'pass'), c.value <= c.limit);
            % a simple formula for the bulk temperature, which balances no heat, puts the first
            % stage 12.9 K and sun and planets 17.0 K above the
            % inlet. The oil of the first mesh alone warms by more than that with
            % the heat of the mesh, so no gear can be as cool
            D = info.losses.items;
            P_mesh = D(strcmp({D.kind}, 'mesh') & strcmp({D.part}, 'stage1')).P;
            tc.verifyGreaterThan(P_mesh / info.flows.mcp.stage1, 12.9);
        end

        function testPlainPlanetBearing(tc)
            for code = {'M1', 'M2'}
                res = plainCase(code{1});
                P = gbd.cad.partPlan(res);
                [N, info] = gbd.therm.designNetwork(res, P, struct());
                tc.verifyLessThan(abs(info.solution.balance), 1e-9);
                tc.verifyEqual(sum(N.Q), info.losses.P_loss, 'RelTol', 1e-9);
                film = N.id(startsWith(N.id, 'planet_film'));
                tc.verifyNumElements(film, numel(info.bodies.planet), code{1});
                tc.verifyFalse(any(startsWith(N.id, 'planet_rollers')));
                % the heat of the film is in its oil, which runs hotter than it came
                D = info.losses;
                for s = info.bodies.planet
                    P_film = D.items(strcmp({D.items.kind}, 'bearing') & strcmp({D.items.part}, s.loss)).P;
                    tc.verifyEqual(N.Q(strcmp(N.id, [s.rollers '.oil'])), P_film, 'RelTol', 1e-12);
                    tc.verifyGreaterThan(at(info.solution, {[s.rollers '.oil']}), info.op.T_feed);
                end
            end
        end

        function testStates(tc)
            [res, P] = design('M1');
            tic;
            S = gbd.therm.states(res, struct('plan', P));
            t = toc;
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('six operating points with their range: %.1f s', t));
            tc.verifyLessThan(t, 300);              % 6 s on the PC of the app: only a runaway trips it
            tc.verifyEqual({S.state}, {'takeoff', 'continuous', 'cruise', 'idle', 'soak', 'start'});
            for s = S
                tc.verifyTrue(all(s.lo <= s.mid + 1e-9 & s.mid <= s.hi + 1e-9), s.state);
                tc.verifyNumElements(s.label_tr, numel(s.node), s.state);
                tc.verifyTrue(~isempty(s.name_tr) && ~isempty(s.note_en) && ~contains(s.note_tr, '%s'), s.state);
            end
            hot = S(1:4);
            tc.verifyLessThan(max([hot.balance_pct]), 0.01);
            % the study runs half of its time at half of the torque; less power, cooler teeth
            tc.verifyEqual(S(3).op.f_T, 0.5, 'RelTol', 1e-12);
            k = strcmp(S(1).node, 'sun.teeth');
            sun = arrayfun(@(s) s.mid(k), hot);
            tc.verifyTrue(sun(2) > sun(3) && sun(3) > sun(4));
            tc.verifyGreaterThan(S(2).hi(k) - S(2).lo(k), 2);
            % at rest everything has the temperature of the night
            tc.verifyEqual(S(5).mid, -40 * ones(size(S(5).mid)), 'AbsTol', 1e-9);
        end

        function testLessOilMakesLessHeatInABearing(tc)
            % the heat NASA measured at several flows of oil (TP-2275, Figure 4: ball bearing at 47,500 and
            % 64,900 rpm; TP-1599, Figure 5: roller bearing): flow, heat [kW] and temperature of the oil [K],
            % for the roller bearing the mean of its two rings
            tests = {[91 0.433 459; 300 0.639 442.6; 760 0.770 424; 1900 1.089 412.5], ...
                [300 0.967 475.5; 760 1.145 446.6; 1900 1.5625 424.2], ...
                [3.8 6.2 465.5; 5.7 7.35 447; 7.6 8.4 435; 10.2 9.95 425]};
            for t = tests
                nu = gbd.calc.shared.oil('mil23699', t{1}(:, 3) - 273.15).nu;
                thin = (nu / nu(end)).^(2 / 3);
                heat = t{1}(:, 2) / t{1}(end, 2);
                share = t{1}(:, 1) / t{1}(end, 1);
                tc.verifyEqual(thin .* gbd.therm.oilDrag(share), heat, 'RelTol', 0.25);
                tc.verifyGreaterThan(thin(1), 1.1 * heat(1), 'the thinner oil alone does not explain it');
            end
            tc.verifyEqual(gbd.therm.oilDrag([0 1 4]), [gbd.therm.oilDrag(0.05), 1, 1]);
        end

        function testColdStart(tc, arch)
            [res, P] = design(arch);
            tic;
            s = gbd.therm.states(res, struct('plan', P, 'only', {{'start'}}, 't_end', 7200));
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('%s: cold start in %.1f s', arch, toc));
            tc.verifySize(s.T, [numel(s.t), numel(s.node)]);
            tc.verifyEqual(s.T(1, ~strcmp(s.node, 'air')), -40 * ones(1, numel(s.node) - 1), 'AbsTol', 1e-9);
            T = @(id) s.T(:, strcmp(s.node, id));
            % the oil warms at the idle; the power comes when it has reached 10.6 °C
            feed = T('feed');
            j = s.t == s.t_takeoff;
            tc.verifyEqual(s.t_takeoff, 600);
            tc.verifyEqual(feed(j), 10.6, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(diff(feed) ./ diff(s.t(:)), -2);   % [K/s], the cold oil that comes with the power
            tc.verifyLessThan(abs(feed(find(feed >= s.op.T_feed, 1):end) - s.op.T_feed), 0.5);   % the cooler holds it
            tc.verifyEqual(feed(end), s.op.T_feed);
            % within two minutes of it the teeth are far ahead of the housing they stand in
            teeth = find(endsWith(s.node, '.teeth'));
            two = s.t > s.t_takeoff & s.t <= s.t_takeoff + 120;
            lead = max(s.T(two, teeth), [], 2) - s.T(two, strcmp(s.node, 'case.front'));
            tc.verifyGreaterThan(max(lead), 20);
            % no bearing runs far beyond its temperature of the steady take-off on the way: its
            % oil thins as it warms
            r = gbd.therm.states(res, struct('plan', P, 'T_air', -40, 'only', {{'takeoff'}}, 'range', false));
            tc.verifyLessThan(max(s.hi - r.mid), 40);
            % at the end the box is as warm as in steady running in that cold air. One hour is
            % not enough for that: the propeller shaft of M2 warms with a time constant of ten
            % minutes and the input shaft of M0 with one of twenty, and both begin when the oil
            % is warm. After two hours nothing changes any more. The end of the input shaft
            % stands out of the box, in M0 by some 150 mm: it needs longer
            box = ~contains(s.node, '@spline');
            before = interp1(s.t, s.T, s.t(end) - 600);
            tc.verifyLessThan(max(abs(s.T(end, box) - before(box))), 0.5, 'settled');
            tc.verifyEqual(s.mid(box), r.mid(box), 'AbsTol', 3);
            tc.verifyTrue(all(s.mid(~box) < r.mid(~box) + 1));
        end

        function testCruiseOnlyOfTheOwnMission(tc)
            % the torque in cruise is that of the longest step of the engine's own mission;
            % with continuous duty, and in an old run of another engine, whose mission was
            % the study's, there is none unless it is given
            [res, ~, ~] = design('M1');
            in = struct('range', false, 'only', {{'takeoff', 'cruise'}});
            res.params.engine_id = 't56_a1';
            res.params.mission_mode = 'given';
            res.R.in.mission = [0.2 0.9; 0.7 0.6; 0.1 0.3];
            S = gbd.therm.states(res, in);
            tc.verifyEqual({S.state}, {'takeoff', 'cruise'});
            tc.verifyEqual(S(2).op.f_T / S(1).op.f_T, 0.6, 'RelTol', 1e-12);
            old = res;
            old.params = rmfield(old.params, 'mission_mode');
            S = gbd.therm.states(old, in);
            tc.verifyEqual({S.state}, {'takeoff'});
            res.params.mission_mode = 'continuous';
            S = gbd.therm.states(res, in);
            tc.verifyEqual({S.state}, {'takeoff'});
            % the note says that the idle is assumed, until its values are given
            idle = gbd.therm.states(res, struct('range', false, 'only', {{'idle'}}));
            tc.verifySubstring(idle.note_en, 'assumptions of the app');
            idle = gbd.therm.states(res, struct('range', false, 'only', {{'idle'}}, 'idle_T', 0.2, 'idle_n', 0.7));
            tc.verifyFalse(contains(idle.note_en, 'assumptions'));
            tc.verifySubstring(idle.note_en, '20 %');
            in.f_cruise = 0.7;
            S = gbd.therm.states(res, in);
            tc.verifyEqual({S.state}, {'takeoff', 'cruise'});
            tc.verifyEqual(S(2).op.f_T, 0.7, 'RelTol', 1e-12);
        end

        function testInputsReachTheNetwork(tc)
            [res, ~, B] = design('M1');
            T = @(op, id) at(solutionOf(res, B, op), {id});
            base = T(struct(), 'case.rear');
            % a hot engine flange warms the rear wall, a cold wind cools it
            tc.verifyGreaterThan(T(struct('T_engine', 250), 'case.rear'), base + 1);
            tc.verifyLessThan(T(struct('T_air', -20), 'case.rear'), base - 1);
            % less oil, hotter teeth and a hotter sump
            tc.verifyGreaterThan(T(struct('flow', 0.5), 'sun.teeth'), T(struct(), 'sun.teeth') + 2);
            tc.verifyGreaterThan(T(struct('flow', 0.5), 'sump'), T(struct(), 'sump') + 2);
            % the inputs of the lubrication page: warmer oil in, warmer teeth
            F = gbd.therm.oilFlows(res, struct('Tin_C', 120));
            tc.verifyEqual(T(struct('flows', F), 'feed'), 120);
            % oil of a loss the network has no node for still cools the sump
            F = gbd.therm.oilFlows(res);
            F.mcp.accessories = 100;
            tc.verifyLessThan(T(struct('flows', F), 'sump'), T(struct(), 'sump') - 2);
            % thick oil in a small flow: the losses still agree with their oil
            [~, info] = gbd.therm.designNetwork(res, B, struct('T_feed', 20, 'flow', 0.3));
            tc.verifyTrue(info.converged);
            % a lubrication system without a result is named
            e = MException('gbd:none', 'none');
            try
                gbd.therm.oilFlows(res, struct('Tin_C', NaN));
            catch e
            end
            tc.verifyEqual(e.identifier, 'gbd:therm:oil');
        end

    end
end

function list = planned()
% The architectures that have a part plan.
list = {'M0', 'M1', 'M2', 'M4'};
if ~isempty(which('gbd.cad.plan.m3'))
    list = {'M0', 'M1', 'M2', 'M3', 'M4'};
end
end

function [res, P, B] = design(code)
% The design case of an architecture, its part plan and its parts, made once.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
res = designCase(code);
if ~isKey(kept, code)
    P = gbd.cad.partPlan(res);
    kept(code) = {P, gbd.therm.bodies(res, P)};
end
x = kept(code);
[P, B] = x{:};
end

function r = solutionOf(res, B, op)
[~, info] = gbd.therm.designNetwork(res, B, op);
r = info.solution;
end

function ids = planetsOf(B)
% The planet bearings with rollers.
ids = {};
if ~isempty(B.planet)
    ids = {B.planet(~[B.planet.plain]).rollers};
end
end

function F = loadOf(B, id)
% The load on a bearing with rollers or balls [N]. A four-point bearing that only holds a shaft
% of spur gears in place has none.
if ismember(id, {B.bearing.id})
    x = B.bearing(strcmp({B.bearing.id}, id)).touch;
else
    x = B.planet(strcmp({B.planet.rollers}, id)).touch;
end
F = hypot(x.F_t, x.F_0);
end

function T = at(r, ids)
T = cellfun(@(id) r.T(strcmp(r.id, id)), ids);
end
