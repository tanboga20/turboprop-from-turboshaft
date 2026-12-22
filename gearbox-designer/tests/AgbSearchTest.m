classdef AgbSearchTest < matlab.unittest.TestCase
    %AGBSEARCHTEST The search for the accessory train (gbd.agb.speedPlans, planBound, place,
    %   search) on the published lists of the library's engines (agbCase).
    %   Independent checks: speeds by the tooth counts written out by hand, a count of all plans
    %   by plain loops with gbd.agb.mesh, and every distance of a layout measured pair by pair.

    properties (TestParameter)
        engine = {'study_t700', 'ct7_9', 't56_a1', 'pt6a_1971'}
    end

    methods (Test)

        function testWidthIsThatOfTheMesh(tc)
            % the width for arrays of pairs is the one gbd.agb.mesh finds for each pair
            c = agbCase('study_t700');
            r = gbd.agb.rules();
            s = RandStream('mt19937ar', 'Seed', 3);
            for k = 1:80
                z = [randi(s, [20 60]), randi(s, [20 110])];
                m = r.modules(randi(s, numel(r.modules)));
                F = 10^(1.5 + 2.3 * rand(s));
                jam = 1 + 7 * rand(s);
                both = rand(s, 1, 2) > 0.6;
                rp = z(1) * m / 2000;
                q = gbd.agb.mesh(z(1), z(2), m, 0, struct('T', F * rp, 'T_over', [], 'T_static', jam * F * rp, ...
                    'n', 3000), c.in, struct('x', 0, 'idler', both));
                b = NaN;
                if ~isempty(q)
                    b = q.b;
                end
                tc.verifyEqual(gbd.agb.leastWidth(z(1), z(2), m, F, jam * F, both(1), both(2), c.in, r), b, ...
                    sprintf('%d/%d m %g F %.0f', z, m, F));
            end
        end

        function testTeethFollowTheSpeeds(tc)
            % the 501-D13 with 34 teeth on the input shaft and 28 on that of the alternator:
            % 34/33, 34/79, 34/79 28/45 and 34/79 28/40 of the engine's speed
            c = agbCase('t56_a1');
            S = gbd.agb.speedPlans(c.t, c.A, c.in, struct('drive', 34, 'second', 28, 'modules', [2.5 3 4], ...
                'planes', 2, 'keep', 1e5));
            k = find(S.R.host(:, 1) == 0 & S.R.host(:, 2) == 2 & S.R.zd(:, 1) == 34 & S.R.zd(:, 2) == 28, 1);
            tc.assertNotEmpty(k);
            tc.verifyEqual(S.R.z(k, :), [33 79 45 45 40 40]);
            tc.verifyEqual(S.n(k, :) / c.t.n, [1.030303, 0.430380, 0.267792, 0.267792, 0.301266, 0.301266], 'AbsTol', 1e-6);
            tc.verifyEqual(S.nd(k, 2), c.t.n * 34 / 79, 'RelTol', 1e-12);
        end

        function testEveryPlanIsCounted(tc)
            % two accessories, short lists: the plans by plain loops, their strength by
            % gbd.agb.mesh with the torques written out by hand
            c = agbCase('ct7_9');
            A = c.A(1:2);
            n0 = c.t.n;
            lists = struct('drive', [40 60 80], 'second', [20 28], 'modules', [1.5 2], 'planes', 2, 'keep', 1e5);
            S = gbd.agb.speedPlans(c.t, A, c.in, lists);
            [every, strong] = deal(zeros(0, 9));
            for z0 = lists.drive
                for m0 = lists.modules
                    if m0 * (z0 - 2.5) < 20 || pi * z0 * m0 * n0 / 6e4 > 100
                        continue
                    end
                    take([z0 NaN], [m0 NaN], [0 NaN], [1 1]);
                    for zs = lists.second
                        for ms = lists.modules
                            for h = 0:2
                                for at = {[1 1], [1 2], [2 1], [2 2]}
                                    if numel(unique(at{1})) == 2 && (h == 0 || at{1}(h) == 1)
                                        take([z0 zs], [m0 ms], [0 h], at{1});
                                    end
                                end
                            end
                        end
                    end
                end
            end
            tc.verifyTrue(S.all);
            tc.verifyEqual(S.counted, size(every, 1));
            tc.verifyEqual(S.carried, size(strong, 1));
            got = [S.R.zd(:, 1:2), S.R.m(:, 1:2), S.R.host(:, 2), S.R.at, S.R.z];
            sorted = @(x) sortrows(fillmissing(x, 'constant', -1));
            tc.verifyEqual(sorted(got), sorted(strong));

            function take(zd, m, host, at)
                % One plan, when its speeds and its gears hold.
                [z, n] = deal(zeros(1, 2));
                for p = 1:2
                    for k = find(at == p)
                        nd = n0;
                        if p == 2 && host(2) > 0
                            nd = n(host(2));
                            if m(2) * (zd(2) - 2.5) < A(host(2)).d_min
                                return
                            end
                        elseif p == 2 && m(2) * (zd(2) - 2.5) < 20
                            return
                        end
                        z(k) = round(zd(p) * nd / A(k).n);
                        n(k) = nd * zd(p) / z(k);
                        if n(k) < A(k).n_lo || n(k) > A(k).n_hi || z(k) < 20 || z(k) > 110 ...
                                || m(p) * (z(k) - 2.5) < A(k).d_min
                            return
                        end
                    end
                end
                row = [zd, m, host(2), at, z];
                every(end + 1, :) = row;
                T = [A.T];
                jam = [A.T_train] - T;
                if host(2) > 0              % the host passes on the torque of the other one
                    o = 3 - host(2);
                    i = n(o) / n(host(2));
                    T(host(2)) = T(host(2)) + T(o) * i;
                    jam(host(2)) = max(jam(host(2)), jam(o) * i);
                end
                for k = 1:2
                    p = at(k);
                    s = gbd.agb.mesh(z(k), zd(p), m(p), 0, struct('T', T(k), 'T_over', [], 'T_static', T(k) + jam(k), ...
                        'n', n(k)), c.in, struct('x', 0));
                    if isempty(s)
                        return
                    end
                end
                strong(end + 1, :) = row;
            end
        end

        function testCountingIsFast(tc, engine)
            c = agbCase(engine);
            t = tic;
            S = gbd.agb.speedPlans(c.t, c.A, c.in);
            tc.verifyLessThan(toc(t), 5);
            tc.verifyGreaterThan(S.carried, 1000);
            tc.verifyGreaterThanOrEqual(S.counted, S.carried);
            tc.verifyTrue(issorted(S.est));
            tc.verifyTrue(all(S.bound <= S.est + 1e-9));
        end

        function testBoundIsNeverAboveThePlacedMass(tc, engine)
            c = agbCase(engine);
            S = gbd.agb.speedPlans(c.t, c.A, c.in);
            placed = 0;
            for k = round(linspace(1, numel(S.est), 25))
                W = gbd.agb.place(planOf(S, k), c.Y, c.t, c.A, c.in, struct('beam', 3));
                if ~isempty(W)
                    placed = placed + 1;
                    tc.verifyGreaterThanOrEqual(W.mass_kg, S.bound(k));
                end
            end
            tc.verifyGreaterThan(placed, 3);
        end

        function testAllPublishedLists(tc, engine)
            % a train for every published list, each accessory in its window, nothing touches
            c = agbCase(engine);
            t = tic;
            S = small(c);
            tc.verifyTrue(S.ok);
            tc.verifyLessThan(toc(t), 120);
            for q = S.trains
                n = arrayfun(@(k) q.W.shafts(find([q.W.shafts.acc] == k, 1)).n, 1:numel(c.A));
                tc.verifyGreaterThanOrEqual(n, [c.A.n_lo] - 1e-9);
                tc.verifyLessThanOrEqual(n, [c.A.n_hi] + 1e-9);
                verifyClear(tc, q.W, c.Y, c.Y.takeoffs(q.takeoff), c.A);
                verifyMeshes(tc, q.W);
            end
            m = arrayfun(@(q) q.W.mass_kg, S.trains);
            tc.verifyTrue(issorted(m));
            tc.verifyLessThanOrEqual(S.bound_kg, m(1));
        end

        function testIdlerClearsTheBigGear(tc)
            % 28 teeth of module 2.5 on the shaft of the alternator, beside its gear with 79
            % teeth of module 3: what meshes with the small gear stands at least 118.5 + 3 + 3
            % mm and the radius of its own shaft away
            c = agbCase('t56_a1');
            S = gbd.agb.speedPlans(c.t, c.A, c.in, struct('drive', 34, 'second', 28, 'modules', [2.5 3], ...
                'planes', 2, 'keep', 1e5));
            k = find(S.R.host(:, 2) == 2 & S.R.m(:, 1) == 3 & S.R.m(:, 2) == 2.5, 1);
            tc.assertNotEmpty(k);
            W = gbd.agb.place(planOf(S, k), c.Y, c.t, c.A, c.in);
            tc.assertNotEmpty(W);
            drive = find([W.gears.plane] == 2 & [W.gears.parent] == 0);
            tc.verifyEqual(W.gears(drive).z, 28);
            for g = find([W.gears.parent] == drive)
                s = W.shafts(W.gears(g).shaft);
                a = norm(s.xy - W.shafts(W.gears(drive).shaft).xy);
                tc.verifyEqual(a, (28 + W.gears(g).z) * 2.5 / 2, 'AbsTol', 1e-9);
                tc.verifyGreaterThanOrEqual(a, 118.5 + 3 + 3 + s.d / 2 - 1e-9);
                tc.verifyGreaterThanOrEqual(W.gears(g).z, 2 * (124.5 + s.d / 2) / 2.5 - 28 - 1e-9);
            end
        end

        function testRotationNeedsAnIdler(tc)
            % one accessory facing the rear that has to turn clockwise: with an engine shaft
            % that turns clockwise too it needs an idler, with the other direction none
            c = agbCase('t56_a1');
            A = c.A(5);
            A.side = 'rear';
            S = gbd.agb.speedPlans(c.t, A, c.in);
            p = planOf(S, 1);
            W = gbd.agb.place(p, c.Y, c.t, A, c.in, struct('rotation', 'cw'));
            tc.verifyEqual([W.idlers, W.shafts([W.shafts.acc] == 1).rot, W.sense], [1 1 1]);
            W = gbd.agb.place(p, c.Y, c.t, A, c.in, struct('rotation', 'ccw'));
            tc.verifyEqual([W.idlers, W.shafts([W.shafts.acc] == 1).rot, W.sense], [0 -1 -1]);
            A.rotation = 'any';
            W = gbd.agb.place(p, c.Y, c.t, A, c.in, struct('rotation', 'cw'));
            tc.verifyEqual(W.idlers, 0);
            % two that turn alike and face the same way, the direction of the engine open
            A = c.A(5:6);
            [A.side] = deal('rear');
            W = gbd.agb.place(planOf(gbd.agb.speedPlans(c.t, A, c.in), 1), c.Y, c.t, A, c.in);
            on = [W.shafts.acc] > 0;
            tc.verifyEqual(numel(unique([W.shafts(on).rot])), 1);
            tc.verifyEqual(abs(W.sense), 1);
        end

        function testDirectDriveHasNoGear(tc)
            % the oil pump of the T700 example on the end of a shaft that turns at its speed
            c = agbCase('study_t700');
            t = c.t;
            t.n = 6200;
            A = c.A([1 4]);
            S = gbd.agb.speedPlans(t, A, c.in);
            k = find(S.R.at(:, 2) == 0, 1);
            tc.assertNotEmpty(k);
            W = gbd.agb.place(planOf(S, k), c.Y, t, A, c.in);
            tc.verifyEqual([W.shafts(1).acc, W.shafts(1).n, W.shafts(1).side], [2 6200 1]);
            tc.verifyEqual(sum([W.shafts.acc] == 2), 1);
        end

        function testSameInputSameLayout(tc)
            c = agbCase('pt6a_1971');
            [a, b] = deal(small(c), small(c));
            tc.verifyEqual(rmfield(a, 'seconds'), rmfield(b, 'seconds'));
        end

        function testUnprovenResultSaysSo(tc)
            c = agbCase('ct7_9');
            S = small(c);
            tc.verifyFalse(S.proven);
            tc.verifyGreaterThan(sum([S.takeoffs.open]), 0);
            tc.verifyLessThan(S.bound_kg, S.trains(1).W.mass_kg);
            % one accessory and two drive gears: every plan is placed, the first train is the
            % lightest of the lists
            S = gbd.agb.search(c.Y, c.A(3), c.in, struct('takeoff', 'mid', 'lists', ...
                struct('drive', [60 80], 'modules', 1.5)));
            tc.verifyTrue(S.ok);
            tc.verifyTrue(S.proven);
        end

        function testWiderSearchIsNotHeavier(tc)
            c = agbCase('study_t700');
            o = struct('takeoff', 'mid', 'quick', 12, 'careful', 3);
            a = gbd.agb.search(c.Y, c.A, c.in, o);
            o.beam = 40;
            b = gbd.agb.search(c.Y, c.A, c.in, o);
            tc.verifyLessThanOrEqual(b.trains(1).W.mass_kg, a.trains(1).W.mass_kg + 1e-9);
        end

        function testNoRoomNamesTheObstacle(tc)
            c = agbCase('study_t700');
            S = gbd.agb.search(c.Y, c.A, c.in, struct('R_max_mm', 90, 'quick', 5));
            tc.verifyFalse(S.ok);
            tc.verifyEqual({S.takeoffs.why}, {'radius', 'radius'});
            tc.verifyEmpty(S.trains);
        end

        function testFasterThanItsShaft(tc)
            % a shaft so thick and fast that no gear fits below 100 m/s
            c = agbCase('study_t700');
            t = c.Y.takeoffs(1);
            t.d_o = 90;
            S = gbd.agb.speedPlans(t, c.A, c.in);
            tc.verifyEqual(S.why, 'too_fast');
            tc.verifyEmpty(S.R);
        end

        function testCancel(tc)
            % an error of the progress function ends the search at once
            c = agbCase('ct7_9');
            n = 0;
            tc.verifyError(@() gbd.agb.search(c.Y, c.A, c.in, struct('Progress', @stop)), 'test:cancel');
            tc.verifyEqual(n, 3);

            function stop(k, K, what)
                n = n + 1;
                tc.verifyLessThanOrEqual(k, K);
                tc.verifyTrue(any(strcmp(what, {'in', 'mid'})));
                if n == 3
                    error('test:cancel', 'stop');
                end
            end
        end
    end
end

function S = small(c)
% A short search: enough for a train, not for the lightest.
S = gbd.agb.search(c.Y, c.A, c.in, struct('quick', 12, 'careful', 3));
end

function p = planOf(S, k)
p = struct('host', S.R.host(k, :), 'zd', S.R.zd(k, :), 'm', S.R.m(k, :), 'at', S.R.at(k, :), 'z', S.R.z(k, :), ...
    'n', S.n(k, :), 'nd', S.nd(k, :));
end

function verifyMeshes(tc, W)
% Every gear stands in mesh with the one that drives it, at the same module and pitch line speed.
for g = W.gears([W.gears.parent] > 0)
    h = W.gears(g.parent);
    [a, b] = deal(W.shafts(g.shaft), W.shafts(h.shaft));
    tc.verifyEqual(norm(a.xy - b.xy), (g.z + h.z) * g.mn / 2, 'AbsTol', 1e-9);
    tc.verifyEqual([h.mn, h.plane], [g.mn, g.plane]);
    tc.verifyEqual(a.n * g.z, b.n * h.z, 'RelTol', 1e-12);
    tc.verifyEqual(a.rot, -b.rot);
end
end

function verifyClear(tc, W, Y, t, A)
% Every distance of the layout, pair by pair, with the clearances written out.
[S, G] = deal(W.shafts, W.gears);
tip = @(g) g.z * g.mn / 2 + g.mn;
gap = @(a, b) norm(a.xy - b.xy);
for i = 1:numel(G)
    for j = i + 1:numel(G)
        if G(i).plane == G(j).plane && G(j).parent ~= i && G(i).parent ~= j
            tc.verifyGreaterThanOrEqual(gap(S(G(i).shaft), S(G(j).shaft)), tip(G(i)) + tip(G(j)) + 3 - 1e-6);
        end
    end
    for j = 1:numel(S)
        meshes = any([G.shaft] == j & [G.plane] == G(i).plane);
        if j ~= G(i).shaft && ~meshes
            tc.verifyGreaterThanOrEqual(gap(S(G(i).shaft), S(j)), tip(G(i)) + S(j).d / 2 + 3 - 1e-6);
        end
    end
end
for i = 1:numel(S)
    for j = i + 1:numel(S)
        tc.verifyGreaterThanOrEqual(gap(S(i), S(j)), (S(i).D_seat + S(j).D_seat) / 2 + 5 - 1e-6);
        if S(i).acc > 0 && S(j).acc > 0 && S(i).side == S(j).side
            tc.verifyGreaterThanOrEqual(gap(S(i), S(j)), (A(S(i).acc).D + A(S(j).acc).D) / 2 + 5 - 1e-6);
        end
    end
    if S(i).acc == 0
        continue
    end
    R = A(S(i).acc).D / 2;
    faces = {'front', 'rear'};
    for k = Y.keep(strcmp({Y.keep.side}, faces{1 + (S(i).side > 0)}))
        if strcmp(t.side, k.side)
            tc.verifyGreaterThanOrEqual(norm(S(i).xy - k.xy), k.r + R + 5 - 1e-6);
        end
    end
    if strcmp(t.side, 'rear') && S(i).side < 0  % beside the reducer: outside its outline
        for u = 0:0.05:1
            c = (1 - u) * Y.outline(1, 1:2) + u * Y.outline(end, 1:2);
            tc.verifyGreaterThanOrEqual(norm(S(i).xy - c), Y.outline(1, 3) / 2 + R + 5 - 1e-6);
        end
    elseif strcmp(t.side, 'front')              % beside the nose, never towards the propeller
        tc.verifyEqual(S(i).side, 1);
        tc.verifyGreaterThanOrEqual(norm(S(i).xy), Y.nose.D / 2 + R + 5 - 1e-6);
    end
end
end
