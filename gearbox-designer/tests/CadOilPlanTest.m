classdef CadOilPlanTest < matlab.unittest.TestCase
    %CADOILPLANTEST The part plan with its oil system (gbd.cad.oil.addTo) of every architecture,
    %   with roller and with plain planet bearings.
    %
    %   The planned features are carried out again point by point (partHolds), so nothing here
    %   uses the lines by which the app finds volumes and walls.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4rp', 'pt6a_1971'}
        place = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4rp', 'pt6a_1971', ...
            'kept_t56_a1', 'kept_ct7_9', 'kept_m601e', 'kept_twd10b', 'kept_study_t700'}
    end

    methods (Test)
        function testPlanWithoutLubeIsUnchanged(tc)
            res = designCase('M1');
            P0 = gbd.cad.partPlan(res);
            tc.verifyFalse(isfield(P0, 'oil'));
            tc.verifyEqual(sort(fieldnames(P0.mass)), {'cad_kg'; 'model_kg'});
            for off = {false, []}
                tc.verifyTrue(isequaln(gbd.cad.partPlan(res, struct('lube', off)), P0));
            end
            P = planOf(tc, 'M1');
            n = numel(P0.parts);
            tc.verifyEqual({P.parts(1:n).id}, {P0.parts.id});
            tc.verifyEqual({P.parts(1:n).partNo}, {P0.parts.partNo});
            for k = 1:n
                if ~any(strcmp(P0.parts(k).kind, {'housing', 'carrier', 'pin', 'liner'})) && ~any(strcmp(P0.parts(k).id, {'pinion', 'coupling', 'brg_pinion_qj'}))
                    tc.verifyTrue(isequaln(P.parts(k), P0.parts(k)), P0.parts(k).id);
                end
            end
            % a part of the plan with its oilways can still be asked for alone
            Q = gbd.cad.partPlan(res, struct('lube', true, 'include', {{'housing_rear', 'oil_manifold'}}));
            tc.verifyEqual({Q.parts.id}, {'housing_rear', 'oil_manifold'});
            h = P.parts(strcmp({P.parts.id}, 'housing_rear'));
            tc.verifyEqual(Q.parts(1).volume_mm3, h.volume_mm3, 'RelTol', 1e-12);
            tc.verifyError(@() gbd.cad.partPlan(res, struct('lube', true, 'include', {{'oil_none'}})), 'gbd:cad:include');
        end

        function testEveryJetIsConnectedToTheManifold(tc, code)
            % the oil runs from the outlets of the manifold through tubes and holes that open
            % into one another up to every jet and every hole of a pin
            P = planOf(tc, code);
            [bars, from] = oilWays(P);
            [reached, link] = deal(from, near(bars, P.oil, P));
            for pass = 1:size(bars, 1)
                more = reached | any(link(:, reached), 2);
                if isequal(more, reached)
                    break
                end
                reached = more;
            end
            n = 0;
            for b = P.oil.branches
                for j = b.jets
                    foot = j.at - j.L_mm * j.aim;
                    d = arrayfun(@(k) toLine(foot, bars(k, 1:6)), find(reached));
                    tc.verifyLessThan(min(d), 0.01, sprintf('%s: %s', b.id, j.serves));
                    n = n + 1;
                end
            end
            tc.verifyGreaterThan(n, 0);
        end

        function testBarInThePlaneOfARib(tc)
            % a bar wholly inside a rib of the housing that is thinner than the bar: by hand it adds its
            % circle less the strip the rib already fills, whatever its slant and the direction of the rib.
            % On 25 December 2026 CATIA found such a housing 606 mm³ heavier than its plan
            [t, d] = deal(5, 15.5);
            [r, h] = deal(d / 2, t / 2);
            strip = 2 * (h * sqrt(r^2 - h^2) + r^2 * asin(h / r));
            for angle = [0 37 180 270]
                rib = struct('angle', angle, 't', t, 'r', [0 200 200], 'z', [0 300], 'z0', 0, 'z1', 300);
                p = struct('id', 'x', 'material', '', 'volume_mm3', 0, 'features', ...
                    struct('name', 'Rib_1', 'type', 'Pad', 'body', 'PartBody', 'count', 1, 'args', rib));
                e = [cosd(angle), sind(angle)];
                for z = [50 250]
                    [from, to] = deal([20 * e, 50], [180 * e, z]);
                    q = gbd.cad.oil.drill(p, struct('name', 'OilRib_1', 'from', from, 'to', to, 'd', d), []);
                    tc.verifyEqual(q.volume_mm3, (pi * r^2 - strip) * norm(to - from), 'RelTol', 1e-6, sprintf('%g %g', angle, z));
                    q = gbd.cad.oil.drill(p, [], struct('name', 'OilHole_1', 'from', from, 'to', to, 'd', d));
                    tc.verifyEqual(q.volume_mm3, -strip * norm(to - from), 'RelTol', 1e-6, sprintf('%g %g', angle, z));
                end
            end
        end

        function testBarBesideARib(tc)
            % by hand, line by line: a bar along the axis that stands partly in a rib and partly in the wall
            % it joins, and a level and a slanted bar that a rib crosses at a few degrees
            [t, d, Ri, x0] = deal(6, 24, 100, 95);
            r = d / 2;
            rib = struct('angle', 0, 't', t, 'r', [0 200 200], 'z', [0 300], 'z0', 0, 'z1', 300);
            round = @(d) struct('z0', 0, 'z1', 300, 'outline', [], 'circles', [0 0 d]);
            p = struct('id', 'x', 'material', '', 'volume_mm3', 0, 'features', ...
                struct('name', {'Shell', 'Cavity', 'Rib_1'}, 'type', {'Pad', 'Pocket', 'Pad'}, 'body', 'PartBody', ...
                'count', 1, 'args', {round(400), round(2 * Ri), rib}));
            for y0 = [0 4 13]                                      % the middle of the bar beside that of the rib
                c = @(y) sqrt(max(r^2 - (y - y0).^2, 0));
                air = @(y) max(min(x0 + c(y), sqrt(Ri^2 - y.^2)) - (x0 - c(y)), 0) .* (abs(y) > t / 2);
                ends = unique([y0 - r, max(min([-t / 2, t / 2], y0 + r), y0 - r), y0 + r]);
                V = 0;
                for k = 1:numel(ends) - 1
                    V = V + 50 * integral(air, ends(k), ends(k + 1), 'AbsTol', 1e-9, 'RelTol', 1e-10);
                end
                q = gbd.cad.oil.drill(p, struct('name', 'OilRib_1', 'from', [x0, y0, 100], 'to', [x0, y0, 150], 'd', d), []);
                tc.verifyEqual(q.volume_mm3, V, 'RelTol', 1e-4, sprintf('along the axis, %g', y0));
            end
            p.features(1:2) = [];
            for turn = [5 15]
                for rise = [0 10]
                    L = hypot(53, rise);
                    [e, m] = deal([cosd(turn), sind(turn)] * 53 / L, 72 * [cosd(turn), sind(turn)] - [0, 9]);
                    % the length in the rib of the line at u beside and v above the middle of the slanted section
                    y = @(u, v) m(2) + u * cosd(turn) - v * rise / L * sind(turn);
                    in = @(u, v) max(min(L, (t / 2 - y(u, v)) / e(2)) - max(0, (-t / 2 - y(u, v)) / e(2)), 0);
                    c = @(u) sqrt(max(r^2 - u.^2, 0));
                    V = integral2(@(u, v) L - in(u, v), -r, r, @(u) -c(u), c, 'Method', 'iterated', 'AbsTol', 1e-2, 'RelTol', 1e-7);
                    q = gbd.cad.oil.drill(p, struct('name', 'OilRib_1', 'from', [m, 100], 'to', [m + L * e, 100 + rise], 'd', d), []);
                    tc.verifyEqual(q.volume_mm3, V, 'RelTol', 1e-4, sprintf('at %g deg, rising %g', turn, rise));
                end
            end
        end

        function testVolumesAfterDrilling(tc, code)
            % the change of the volume, counted point by point in the room of the ribs and holes
            P = planOf(tc, code);
            P0 = gbd.cad.partPlan(resOf(code));
            rng(1);
            for p = P.parts(ismember({P.parts.kind}, {'housing', 'carrier', 'pin', 'liner'}) | ismember({P.parts.id}, {'pinion', 'coupling'}))
                q = P0.parts(strcmp({P0.parts.id}, regexprep(p.id, '_b$', '')));
                bars = p.features(ismember({p.features.type}, {'Rod', 'Drill'}));
                if isempty(bars)
                    continue
                end
                [change, size_] = deal(0);
                for f = bars
                    a = f.args;
                    n = 20000;
                    X = inBar(a, n);
                    many = zeros(n, 1);
                    for g = bars
                        many = many + inside(X, g.args);
                    end
                    V = pi / 4 * a.d^2 * norm(a.to - a.from);
                    change = change + V * mean((partHolds(p, X, 0) - partHolds(q, X, 0)) ./ max(many, 1));
                    size_ = size_ + V;
                end
                for f = p.features(strcmp({p.features.name}, 'OilGroove'))     % round the teeth of a hub
                    hub = p.surfaces(strcmp({p.surfaces.id}, 'hub'));
                    ring = pi / 4 * (f.args.circles(3)^2 - hub.d^2) * (f.args.z1 - f.args.z0);
                    change = change - ring;
                end
                for w = P.oil.windows(strcmp({P.oil.windows.in}, p.id))    % less what lies in a bar, counted above
                    X = inSlab(vertcat(w.outline.p), [w.z0, w.z1], 20000);
                    many = zeros(size(X, 1), 1);
                    for g = bars
                        many = many + inside(X, g.args);
                    end
                    change = change - w.area_mm2 * (w.z1 - w.z0) * mean(many == 0);
                end
                tc.verifyEqual(p.volume_mm3 - q.volume_mm3, change, 'AbsTol', 0.015 * size_, p.id);
                tc.verifyEqual(p.mass_kg, p.volume_mm3 * gbd.cad.material(p.material).rho, 'RelTol', 1e-12);
            end
        end

        function testNothingRunsIntoAnything(tc, code)
            % the oil parts against the drilled gearbox, no exception made for a planned hole
            P = planOf(tc, code);
            IN = 0.03;                                     % mm under a skin counts as inside
            n = 0;
            boxes = boxesOf(P);
            for p = P.parts([P.parts.group] == 5)
                X0 = oilPoints(p, 2.5);
                for i = p.instances
                    X = X0 * i.R.' + i.t;
                    for q = P.parts
                        for k = q.instances
                            if strcmp(i.name, k.name)
                                continue
                            end
                            x = (X - k.t) * k.R;
                            x = x(within(x, boxes(q.id), 1), :);
                            if ~isempty(x)
                                x = x(partHolds(q, x, 0), :);      % the others are not under its skin either
                            end
                            if isempty(x)
                                continue
                            end
                            n = n + size(x, 1);
                            tc.verifyEqual(nnz(partHolds(q, x, IN)), 0, sprintf('%s in %s', i.name, k.name));
                        end
                    end
                end
            end
            tc.verifyGreaterThan(n, 0);                    % parts that touch were seen
        end

        function testRibsKeepTheirDistance(tc, code)
            % the ribs run into no other part and stay running_clearance away from what turns
            P = planOf(tc, code);
            c = gbd.cad.rule('running_clearance');
            boxes = boxesOf(P);
            for h = P.parts(strcmp({P.parts.kind}, 'housing'))
                X = zeros(0, 3);
                for f = h.features(strcmp({h.features.type}, 'Rod'))
                    u = (f.args.to - f.args.from) / norm(f.args.to - f.args.from);      % just under its end faces
                    X = [X; barSkin(struct('from', f.args.from + 0.05 * u, 'to', f.args.to - 0.05 * u, 'd', f.args.d), 2.5)]; %#ok<AGROW>
                end
                X = X(partHolds(h, X, -0.01), :);          % what the seats and faces have left
                tc.verifyNotEmpty(X);
                for q = P.parts(~strcmp({P.parts.id}, h.id))
                    if any(strcmp(q.kind, {'gear', 'shaft', 'carrier', 'pin', 'spacer'}))
                        by = -(c - 0.02);
                    else
                        by = 0.03;
                    end
                    for k = q.instances
                        x = (X - k.t) * k.R;
                        x = x(within(x, boxes(q.id), 3), :);
                        if isempty(x)
                            continue
                        end
                        tc.verifyEqual(nnz(partHolds(q, x, by)), 0, sprintf('%s at %s', h.id, k.name));
                    end
                end
            end
        end

        function testHolesHaveMetalRoundThem(tc, place)
            % points on a circle round every oilway, a wall (in steel 1.5 mm) from its skin
            % (beside the cut at the seat of a bolt less may be left: CadOilBoltTest)
            P = planOf(tc, place);
            tc.verifyFalse(any(ismember({P.findings.code}, {'thin_wall', 'rib_room', 'window_blocked'})), ...
                strjoin({P.findings.msg_en}, newline));
            n = 0;
            for q = P.oil.holes(ismember({P.oil.holes.kind}, {'line', 'drain', 'liner', 'shaft'}))
                p = P.parts(strcmp({P.parts.id}, q.part));
                need = 1.5;
                if strcmp(p.kind, 'housing')
                    need = 5;
                end
                tc.verifyGreaterThanOrEqual(q.wall_mm, need, sprintf('%s hole %d', q.part, q.no));
                p.features = p.features(~strcmp({p.features.type}, 'Drill'));
                a = struct('from', q.from, 'to', q.to, 'd', q.d_mm + 2 * (need - 0.02));
                X = (barSkin(a, 1.5) - p.instances(1).t) * p.instances(1).R;
                own = (X - (q.from - p.instances(1).t) * p.instances(1).R) * ...
                    ((q.to - q.from) * p.instances(1).R).' / norm(q.to - q.from);
                edge = 1.5 + 4 * q.plugged + strcmp(q.kind, 'liner');      % its ends open into the skin, a groove or hold a plug
                keep = own > edge & own < norm(q.to - q.from) - edge;
                if q.plugged && startsWith(q.part, 'carrier')              % the tool may cross a gap on its way in
                    u = (q.to - q.from) * p.instances(1).R / norm(q.to - q.from);
                    axis_ = (q.from - p.instances(1).t) * p.instances(1).R + own * u;
                    keep = keep & partHolds(p, axis_ - u, 0) & partHolds(p, axis_ + u, 0);
                end
                X = X(keep, :);
                wide = [0, p.params(strcmp({p.params.name}, 'pin_pass_d')).value];     % the hole round a flexible pin
                for s = p.surfaces(strcmp({p.surfaces.type}, 'pin_bore'))   % it goes on behind a pin
                    X = X(hypot(X(:, 1) - s.center(1), X(:, 2) - s.center(2)) > max([s.d, wide]) / 2 + 0.01, :);
                end
                in = partHolds(p, X, 0);
                tc.verifyTrue(all(in), sprintf('%s hole %d, d %.1f from %s to %s, in the open: %s', q.part, q.no, q.d_mm, ...
                    mat2str(q.from, 5), mat2str(q.to, 5), mat2str(X(find(~in, 4), :) + p.instances(1).t, 5)));
                n = n + 1;
            end
            tc.verifyGreaterThan(n, 0);
            % the seat of a jet starts at an oilway: behind that the rib is closed
            for q = P.oil.holes(strcmp({P.oil.holes.kind}, 'jet') & startsWith({P.oil.holes.part}, 'housing'))
                p = P.parts(strcmp({P.parts.id}, q.part));
                X = q.from + (4:0.25:7).' * (q.from - q.to) / norm(q.to - q.from);
                on = partHolds(p, X, 0);
                for o = P.oil.holes(strcmp({P.oil.holes.branch}, q.branch) & [P.oil.holes.no] ~= q.no)
                    on = on | arrayfun(@(k) toLine(X(k, :), [o.from, o.to]) < o.d_mm / 2 + 1e-6, (1:numel(on)).');
                end
                tc.verifyTrue(all(on), sprintf('%s hole %d', q.part, q.no));
            end
            % no hole goes across the axis of a carrier
            for q = P.oil.holes(startsWith({P.oil.holes.part}, 'carrier'))
                if norm(q.to(1:2) - q.from(1:2)) > 1
                    tc.verifyGreaterThan(q.from(1:2) * q.to(1:2).', 0, sprintf('%s hole %d', q.part, q.no));
                end
            end
        end

        function testHolesOpenWhereTheyShould(tc, code)
            % ports reach the inside of the housing, and nothing stands before a hole's end
            P = planOf(tc, code);
            for q = P.oil.holes(strcmp({P.oil.holes.kind}, 'port'))
                h = P.parts(strcmp({P.parts.id}, q.part));
                u = (q.to - q.from) / norm(q.to - q.from);
                free = 2 - startsWith(q.serves, 'scavenge');         % an outlet may stand under the sleeve of a ring
                X = q.from + (-0.9:0.25:norm(q.to - q.from) + free).' * u;
                tc.verifyFalse(any(partHolds(h, X, 0)), q.serves);
                X = barSkin(struct('from', q.from + 0.01 * u, 'to', q.to - 0.01 * u, 'd', q.d_mm - 0.05), 1);
                tc.verifyFalse(any(partHolds(h, X, 0)), q.serves);
            end
            % the windows in the finished walls
            for w = P.oil.windows
                h = P.parts(strcmp({P.parts.id}, w.in));
                tc.verifyFalse(partHolds(h, [middleOf(w, P.oil.down), (w.z0 + w.z1) / 2], 0), w.wall);
            end
        end

        function testPlugsCloseWhatTheToolLeaves(tc, code)
            P = planOf(tc, code);
            plugs = P.parts(startsWith({P.parts.id}, 'oil_drill_plug'));
            at = zeros(0, 3);
            for p = plugs
                for i = p.instances
                    at(end + 1, :) = i.t; %#ok<AGROW>
                end
            end
            holes = P.oil.holes([P.oil.holes.plugged]);
            tc.verifyEqual(size(at, 1), numel(holes));
            tc.verifyEqual(size(uniquetol(at, 1e-6, 'ByRows', true), 1), numel(holes));
            for q = holes
                h = P.parts(strcmp({P.parts.id}, q.part));
                i = h.instances(1);
                d = arrayfun(@(k) toLine(at(k, :), [q.from, q.to]), 1:size(at, 1));
                [least, k] = min(d);
                tc.verifyLessThan(least, 1e-6, sprintf('hole %d', q.no));
                % all of the plug sits in metal that the hole alone has opened
                p = plugs(arrayfun(@(p) any(vecnorm(vertcat(p.instances.t) - at(k, :), 2, 2) < 1e-9), plugs));
                own = p.instances(vecnorm(vertcat(p.instances.t) - at(k, :), 2, 2) < 1e-9);
                X = oilPoints(p, 1) * own.R.' + own.t;
                bare = h;
                bare.features = h.features(~strcmp({h.features.type}, 'Drill'));
                tc.verifyTrue(all(partHolds(bare, (X - i.t) * i.R, -0.02)), sprintf('hole %d', q.no));
                tc.verifyEqual(p.params(strcmp({p.params.name}, 'd')).value, q.d_mm, 'AbsTol', 1e-9);
            end
        end

        function testPinsAreOnePart(tc, code)
            % turned about its axis every pin has its holes where the layout wants them
            tc.assumeFalse(strcmp(code, 'M3'), 'No planets.');
            P = planOf(tc, code);
            for p = P.parts(strcmp({P.parts.kind}, 'pin'))
                H = p.features(strcmp({p.features.type}, 'Drill'));
                tc.verifyNotEmpty(H);
                b = P.oil.branches(arrayfun(@(b) any(strcmp({b.drills.in}, p.id)), P.oil.branches));
                D = b.drills(strcmp({b.drills.in}, p.id));
                tc.verifyEqual(numel(D), numel(H) * p.qty, p.id);
                for i = p.instances
                    for h = H
                        a = reshape(([h.args.from; h.args.to] * i.R.' + i.t).', 1, []);
                        d = arrayfun(@(q) max(toLine(q.from, a), toLine(q.to, a)), D);
                        tc.verifyLessThan(min(d(abs([D.d_mm] - h.args.d) < 1e-9)), 1e-6, i.name);
                    end
                    tc.verifyEqual(i.R, [cosd(i.phase), -sind(i.phase), 0; sind(i.phase), cosd(i.phase), 0; 0 0 1], 'AbsTol', 1e-12);
                end
            end
        end

        function testDrilledPinKeepsItsStrength(tc)
            % the study by hand
            [P, res] = planOf(tc, 'M1');
            s = P.oil.pins;
            tc.verifyNumElements(s, 1);
            L = res.R.best.s2;
            in = res.R.in;
            F = hypot(L.brg.F_gear * in.K_over, L.brg.F_c);
            tc.verifyEqual(s.F_N, F, 'RelTol', 1e-12);
            gap = L.b + 2;
            span = gap + 0.25 * L.b;                       % to the middle of plates of b/4
            M = (F * span / 4 - F * L.b / 8) * 1e-3;       % N·m
            tc.verifyGreaterThanOrEqual(s.M_Nm, M * (1 - 1e-9));    % or the moment at a plate, a little more
            tc.verifyLessThan(s.M_Nm, 1.25 * M);
            M = s.M_Nm;
            D = L.brg.d_pin;
            solid = 32 * M * 1e3 * D / (pi * (D^4 - (D / 2)^4));
            tc.verifyEqual(s.sigma_solid_MPa, solid, 'RelTol', 1e-9);
            tc.verifyGreaterThan(s.sigma_MPa, 3 * solid);
            tc.verifyGreaterThan(solid, 20);               % a pin of 40 mm under 21 kN, not a thousand times that
            tc.verifyLessThan(solid, 200);
            tc.verifyEqual(s.limit_MPa, in.shaft_sy);
            tc.verifyEqual(s.safety, s.limit_MPa / s.sigma_MPa, 'RelTol', 1e-12);
            tc.verifyEqual(any(strcmp({P.findings.code}, 'pin_stress')), s.safety < 1);
            % a weaker steel does not hold
            res.R.in.shaft_sy = s.sigma_MPa / 1.01;
            [~, F] = gbd.cad.oil.pinStress(P, res);
            tc.verifyEqual({F.code}, {'pin_stress'});
        end

        function testEveryPinIsJudged(tc, code)
            P = planOf(tc, code);
            tc.verifyEqual(numel(P.oil.pins), nnz(strcmp({P.parts.kind}, 'pin')));
            for s = P.oil.pins
                tc.verifyGreaterThan(s.sigma_MPa, s.sigma_solid_MPa);
                tc.verifyTrue(isfinite(s.safety));
            end
        end

        function testMassesAreListedApart(tc, code)
            P = planOf(tc, code);
            oil = [P.parts.group] == 5;
            m = [P.parts.qty] .* [P.parts.mass_kg];
            tc.verifyEqual(P.mass.cad_kg, sum(m(~oil)), 'RelTol', 1e-12);
            tc.verifyTrue(isfinite(P.mass.cad_kg));
            on = oil & ~ismember({P.parts.id}, {'oil_pump', 'oil_tank'});
            tc.verifyEqual(P.mass.oil_kg, sum(m(on), 'omitnan'), 'RelTol', 1e-12);
            tc.verifyEqual(sort(P.mass.oil_unknown), sort({P.parts(on & isnan(m)).id}));
            tc.verifyTrue(all(strcmp({P.parts(on & isnan(m)).make_buy}, 'buy')));
            tc.verifyEqual(sort(P.oil.beside), {'oil_pump', 'oil_tank'});
        end

        function testEveryPartHasItsPlaceAndNumber(tc, code)
            P = planOf(tc, code);
            ids = {P.parts.id};
            tc.verifyEqual(numel(unique(ids)), numel(ids));
            tc.verifyEqual(numel(unique({P.parts.partNo})), numel(ids));
            tc.verifyEqual(sort({P.layout.seats.part}), sort(ids));
            for s = P.layout.seats(startsWith({P.layout.seats.part}, 'oil_'))
                if any(strcmp(s.part, P.oil.beside))
                    tc.verifyEmpty(s.on, s.part);
                else
                    tc.verifyTrue(any(strcmp(ids, s.on)), s.part);
                end
            end
            names = {};
            for p = P.parts(startsWith(ids, {'oil_jet', 'oil_drill_plug', 'oil_pin_plug', 'oil_chip', 'oil_clamp'}))
                if startsWith(p.id, 'oil_chip') && p.qty == 1
                    continue
                end
                names = [names, {p.instances.name}]; %#ok<AGROW>
            end
            tc.verifyEqual(sort({P.oil.hosts.instance}), sort(names));
            tc.verifyTrue(all(ismember({P.oil.hosts.on}, ids)));
            for p = P.parts
                tc.verifyNotEmpty(p.name_tr, p.id);
                tc.verifyNotEmpty(p.name_en, p.id);
            end
            nos = [P.oil.holes.no];
            tc.verifyEqual(numel(unique(nos)), numel(nos));
        end

        function testPassageGoesThroughTheLiner(tc)
            % steel rings of 2.5 mm put into the seats of the propeller shaft's rollers
            [P, lube] = linedPlan(tc);
            Q = gbd.cad.oil.addTo(P, gbd.cad.oil.system(P, lube));
            bearing = Q.parts(strcmp({Q.parts.id}, 'brg_prop_roller'));
            p = Q.parts(strcmp({Q.parts.id}, 'liner_prop'));
            tc.verifyEqual(p.qty, 2);
            H = p.features(strcmp({p.features.type}, 'Drill'));
            jets = [Q.oil.branches.jets];
            jets = jets(startsWith({jets.serves}, 'prop_roller'));
            tc.verifyEqual(numel(H) * p.qty, numel(jets));
            for j = jets
                X = j.at + (0:0.1:2.4).' * j.aim;          % from the tip of the jet to the bearing
                r = norm(X(end, 1:2)) - bearing.bearing.D / 2;
                tc.verifyLessThan(abs(r - 0.1), 1e-6);
                in = false(size(X, 1), 1);
                was = in;
                bare = p;
                bare.features = p.features(~strcmp({p.features.type}, 'Drill'));
                for i = p.instances
                    in = in | partHolds(p, (X - i.t) * i.R, 0);
                    was = was | partHolds(bare, (X - i.t) * i.R, 0);
                end
                tc.verifyFalse(any(in));
                tc.verifyTrue(all(was(2:end)));
            end
            lost = P.parts(strcmp({P.parts.id}, 'liner_prop')).volume_mm3 - p.volume_mm3;
            tc.verifyEqual(lost, numel(H) * pi / 4 * H(1).args.d^2 * 2.5, 'RelTol', 5e-3);
            q = Q.oil.holes(strcmp({Q.oil.holes.kind}, 'liner'));
            tc.verifyEqual(numel(q), numel(H));
            tc.verifyTrue(all([q.count] == 2));
        end

        function testUnlikeLinersBecomeTwoParts(tc)
            % two jets at one roller and one at the other
            [P, lube] = linedPlan(tc);
            k = strcmp({lube.items.part}, 'prop_roller_out');
            lube.items(k).n_side = 3 - lube.items(strcmp({lube.items.part}, 'prop_roller_in')).n_side;
            tc.assumeGreaterThan(lube.items(k).n_side, 0);
            Q = gbd.cad.oil.addTo(P, gbd.cad.oil.system(P, lube));
            p = Q.parts(startsWith({Q.parts.id}, 'liner_prop'));
            tc.verifyEqual({p.id}, {'liner_prop', 'liner_prop_b'});
            tc.verifyEqual([p.qty], [1 1]);
            n = arrayfun(@(q) nnz(strcmp({q.features.type}, 'Drill')), p);
            tc.verifyEqual(sort(n), [1 2]);
            tc.verifyTrue(all(ismember({p.id}, {Q.layout.seats.part})));
        end

        function testHollowShaftKeepsItsStrength(tc, code)
            % by hand: four times the torsional stress beside the holes, in the input shaft under
            % the inner ring, in the coupling to the propeller shaft and in the hub of the carrier
            [P, res] = planOf(tc, code);
            S = P.oil.shaft;
            D = gbd.arch.parts(res);
            q = D.shafts(strcmp({D.shafts.key}, 'inp'));
            % an input shaft with holes, or the reason why it has none
            why = ismember({'weak_bore', 'no_room_bore'}, {P.findings.code});
            hollow = ~isempty(q) && ~any(why);
            tc.verifyLessThanOrEqual(nnz(why), 1 * ~isempty(q));
            tc.verifyEqual(nnz(strcmp({S.part}, 'pinion')), 1 * hollow);
            tc.verifyEqual(nnz(strcmp({S.part}, 'coupling')), 1 * strcmp(P.layout.coupling.type, 'coupling'));
            B = P.oil.branches([P.oil.branches.rotating]);
            onHub = B(arrayfun(@(b) strcmp(b.sleeve.type, 'hub'), B));
            tc.verifyEqual({S(startsWith({S.part}, 'carrier')).part}, {onHub.id});
            for s = S
                x = q;
                d = [s.d_o, s.d_i];
                if startsWith(s.part, 'carrier')
                    x = D.shafts(strcmp({D.shafts.key}, 'prop'));
                    c = P.parts(strcmp({P.parts.id}, s.part));
                    of = @(name) c.params(strcmp({c.params.name}, name)).value;
                    tc.verifyEqual(d(1), of('hub_d_out'), 'AbsTol', 1e-9);
                    tc.verifyGreaterThanOrEqual(d(2), of('d_hub') - 1e-9);
                    H = P.oil.holes(strcmp({P.oil.holes.part}, s.part) & abs([P.oil.holes.d_mm] - s.d_mm) < 1e-9);
                    out = arrayfun(@(h) max(norm(h.from(1:2)), norm(h.to(1:2))), H);
                    tc.verifyGreaterThanOrEqual(nnz(abs(arrayfun(@(h) h.from(3) - s.z_mm, H)) < 1e-6 & out > d(1) / 2 - 0.1), s.n);
                    % the coupling has its teeth in the plate of the carrier and in the hub. Their load rises
                    % from nothing at the rear end to its most at the front end, a triangle: the holes see
                    % what lies ahead of them
                    K = P.layout.coupling;
                    x.T_lim = x.T_lim * integral(@(z) 2 * (z - K.z0) / K.L^2, s.z_mm - s.d_mm / 2, max(K.z0 + K.L, s.z_mm - s.d_mm / 2));
                    tc.verifyGreaterThan(x.T_lim, 0);
                    J = pi / 32 * (d(1)^4 - d(2)^4);
                    left = J - s.n * s.d_mm * (d(1)^3 - d(2)^3) / 24;
                    tc.verifyEqual(s.sigma_MPa, 4 * x.T_lim * 1e3 * d(1) / 2 / left + s.hoop_MPa, 'RelTol', 1e-9);
                    tc.verifyGreaterThan(s.safety, 1, s.part);
                    continue
                elseif strcmp(s.part, 'coupling')
                    x = D.shafts(strcmp({D.shafts.key}, 'prop'));
                    K = P.layout.coupling;
                    tc.verifyEqual(d, [K.d, K.d_i], 'AbsTol', 1e-9);
                else
                    tc.verifyEqual(d, [x.d_o, x.d_i], 'AbsTol', 1e-9);
                end
                tau = 16 * x.T_lim * 1e3 * d(1) / (pi * (d(1)^4 - d(2)^4));
                tc.verifyEqual(s.tau_MPa, tau, 'RelTol', 1e-9);
                tc.verifyGreaterThan(s.sigma_MPa, 4 * tau + s.hoop_MPa);
                tc.verifyLessThan(s.sigma_MPa, 4.5 * tau + s.hoop_MPa);
                tc.verifyEqual(s.safety_yield, res.R.in.shaft_sy / s.sigma_MPa, 'RelTol', 1e-9);
                % the starts: from nothing to take-off and back, half amplitude and half mean
                up = (s.sigma_MPa - s.hoop_MPa) * x.T / x.T_lim + s.hoop_MPa;
                tc.verifyEqual(s.safety_start, 1 / (up / 2 / x.ref.sh.S_e + up / 2 / res.R.in.shaft_su), 'RelTol', 1e-9);
                tc.verifyEqual(s.safety, min(s.safety_yield, s.safety_start));
                tc.verifyGreaterThan(s.safety, 1, s.part);
            end
            if isempty(S)
                return
            end
            res.R.in.shaft_sy = 1;
            [S, F] = gbd.cad.oil.shaftStress(P, res);
            weak = [S.limit_MPa] == 1 & [S.sigma_MPa] > 1;         % a hub may be of a steel of its own, or carry next to nothing
            tc.verifyTrue(all(weak | startsWith({S.part}, 'carrier')));
            tc.verifyLessThan([S(weak).safety], 1);
            tc.verifyEqual({F.code}, repmat({'shaft_stress'}, 1, nnz([S.safety] < 1)));
            tc.verifyFalse(contains([F.msg_tr F.msg_en], {'%s', 'NaN'}));
            if ~hollow
                return
            end
            tc.verifyTrue(contains(P.parts(strcmp({P.parts.id}, 'brg_pinion_qj')).name_en, 'oil slots'));
            % the plug and the ring stand in the bore on both sides of the holes
            p = P.parts(ismember({P.parts.id}, {'oil_bore_plug', 'oil_bore_ring'}));
            z = P.oil.holes(find(strcmp({P.oil.holes.kind}, 'shaft'), 1)).from(3);
            tc.verifyLessThan(p(1).instances.t(3) + 4, z - 1);
            tc.verifyGreaterThan(p(2).instances.t(3), z + 1);
            for k = 1:2
                tc.verifyEqual(p(k).params(1).value, q.d_i, 'AbsTol', 1e-9);
            end
        end

        function testTheCouplingGetsOil(tc, code)
            % the teeth of both joints of the coupling between carrier and propeller shaft: one
            % jet opens at the teeth in the hub, the other shoots through the hole of the
            % coupling into its bore, and from there the oil gets to the teeth in front
            P = planOf(tc, code);
            K = P.layout.coupling;
            jets = [P.oil.branches.jets];
            jets = jets(strcmp({jets.serves}, 'coupling'));
            if ~strcmp(K.type, 'coupling')
                tc.verifyEmpty(jets);
                tc.verifyFalse(any(strcmp({P.parts.id}, 'oil_coupling_ring')));
                return
            end
            tc.verifyNumElements(jets, 2);
            of = @(id) P.parts(strcmp({P.parts.id}, id));
            [c, shaft, ring] = deal(of(K.part), of('prop_shaft'), of('oil_coupling_ring'));
            s = (0.01:0.02:0.99).';
            stopped = false(1, 2);
            for k = 1:2
                at = jets(k).at;
                tc.verifyEqual(norm(at(1:2)), K.d / 2 + 1.5, 'AbsTol', 1e-6);     % at the bottom of a groove
                tc.verifyTrue(at(3) > K.z0 && at(3) < K.z0 + K.L);
                u = at(1:2) / norm(at(1:2));
                in = [u, 0] * K.d / 2 + [0 0 at(3)] - s .* [u, 0] * (K.d - K.d_i) / 2;
                stopped(k) = any(partHolds(c, in - c.instances.t, 0));
            end
            tc.verifyEqual(sort(stopped), [false true]);
            % the groove goes all round the teeth of the hub, so that the oil of the first jet
            % reaches every one of them
            hub = P.parts(startsWith({P.parts.id}, 'carrier') & cellfun(@(f) any(strcmp({f.name}, 'OilGroove')), {P.parts.features}));
            tc.assertNumElements(hub, 1);
            a = (0:3:357).';
            for r = K.d / 2 + [0.2 1.4]
                G = [r * cosd(a), r * sind(a), repmat(jets(1).at(3), numel(a), 1)] - hub.instances.t;
                tc.verifyFalse(any(partHolds(hub, G, 0)));
            end
            % the ring keeps the oil from running out at the rear end of the bore
            z = ring.instances.t(3) + [0, ring.params(strcmp({ring.params.name}, 't')).value];
            tc.verifyTrue(z(1) >= K.z0 && z(2) < jets(1).at(3) - 1);
            % between the step of the coupling and the end of the shaft the way out is open
            gap = [K.d_i / 2 + s * (K.d - K.d_i) / 2, zeros(numel(s), 1), repmat(K.shaft(1) - 1, numel(s), 1)];
            for p = [c, shaft]
                tc.verifyFalse(any(partHolds(p, gap - p.instances.t, 0)), p.id);
            end
        end

        function testTheNoseRunsBackIntoTheSump(tc, code)
            % along the floor of the nose, down the plugged hole and back under the seat no metal
            % stands in the way of the oil
            P = planOf(tc, code);
            d = P.oil.holes(strcmp({P.oil.holes.kind}, 'drain'));
            if any(strcmp(code, {'M0', 'M3'}))
                tc.verifyEmpty(d);                         % there the wide end of the nose is open
                return
            end
            tc.verifyNumElements(d, 2);
            tc.verifyEqual([d.plugged], [false true]);
            h = P.parts(strcmp({P.parts.id}, d(1).part));
            for q = d
                s = (0.02:0.02:0.98).';
                tc.verifyFalse(any(partHolds(h, q.from + s .* (q.to - q.from), 0)));
            end
            % it starts in the main room, falls towards it nowhere below, and opens into the nose
            tc.verifyFalse(partHolds(h, d(1).from - [0 0 2], 0));
            tc.verifyFalse(partHolds(h, d(2).to * diag([0.97 0.97 1]), 0));
            tc.verifyGreaterThan(norm(d(1).from(1:2)), norm(d(2).to(1:2)));
        end

        function testBareHousingAsksForSpecialRings(tc)
            % without liners the oil goes through the outer rings, and the parts list says so
            res = designCase('M1');
            P = gbd.cad.partPlan(res, struct('lube', true, 'liners', false));
            b = P.parts(startsWith({P.parts.id}, 'brg_'));
            tc.verifyEqual(sort(P.oil.special), sort({b.id}));
            tc.verifyTrue(all(contains({b.name_tr}, 'özel dış bilezikle')));
            tc.verifyTrue(all(contains({b.name_en}, 'special outer ring, to order')));
            f = P.findings(strcmp({P.findings.code}, 'special_ring'));
            tc.verifyNumElements(f, numel(b));
            tc.verifyFalse(contains([f.msg_tr f.msg_en], {'%s', 'NaN'}));
            J = [P.oil.branches(startsWith({P.oil.branches.id}, 'ring_')).jets];
            tc.verifyNotEmpty(J);
            % with liners nothing special is left
            Q = planOf(tc, 'M1');
            tc.verifyEmpty(Q.oil.special);
            tc.verifyFalse(any(contains({Q.parts.name_en}, 'special')));
        end

        function testThinWallIsAFinding(tc)
            % a hole that runs into a bearing seat, and a rib across a window
            [P0, res] = planOf(tc, 'M1');
            Y = P0.oil;
            P = gbd.cad.partPlan(res);
            k = find(arrayfun(@(b) startsWith(b.id, 'brg_'), Y.branches), 1);
            q = Y.branches(k).drills(1);
            u = (q.to - q.from) / norm(q.to - q.from);
            Y.branches(k).drills(1).to = q.to + 20 * u;    % on into the seat, 12.5 mm away
            Q = gbd.cad.oil.addTo(P, Y);
            f = Q.findings(strcmp({Q.findings.code}, 'thin_wall'));
            tc.verifyNotEmpty(f);
            tc.verifySubstring(f(1).msg_en, 'metal');
            tc.verifyFalse(contains([f(1).msg_tr f(1).msg_en], {'%s', 'NaN'}));
            Y = P0.oil;
            w = Y.windows(1);
            Y.windows(1).need_mm2 = w.area_mm2;
            xy = middleOf(w, Y.down);
            z = (w.z0 + w.z1) / 2;
            t = [-Y.down(2), Y.down(1)];
            Y.branches(k).drills(end + 1) = struct('from', [xy - 30 * t, z], 'to', [xy + 30 * t, z], 'd_mm', 5, ...
                'in', w.in, 'plug', false, 'kind', '');
            Q = gbd.cad.oil.addTo(P, Y);
            f = Q.findings(strcmp({Q.findings.code}, 'window_blocked'));
            tc.verifyNumElements(f, 1);
            tc.verifyFalse(contains([f.msg_tr f.msg_en], {'%s', 'NaN'}));
        end

        function testTextsReadWell(tc)
            % no raw symbol or id, no semicolon, at most 20 words a sentence, both languages alike
            T = gbd.lib.readLibrary(fullfile(fileparts(which('oils_cold.csv')), 'strings', 'caddrill.csv'), {});
            for k = 1:height(T)
                id = char(T.id(k));
                tc.verifyTrue(startsWith(id, 'caddrill_'), id);
                for text = [T.tr(k), T.en(k)]
                    tc.verifyEmpty(notationLeaks(char(text)), id);
                    tc.verifyFalse(contains(text, ';'), id);
                    words = cellfun(@(s) numel(strsplit(strtrim(s))), regexp(char(text), '[^.]+', 'match'));
                    tc.verifyLessThanOrEqual(max(words), 20, id);
                end
                tc.verifyEqual(count(T.tr(k), '%s'), count(T.en(k), '%s'), id);
            end
        end

        function testVolumeOfOneHole(tc)
            % closed forms: a bar across a plate, a hole through it, and two holes that cross
            p = gbd.cad.newPart('test', 'housing');
            p.material = 'a357';
            box = @(z) struct('type', 'line', 'p', z, 'c', [], 'ccw', false);
            c = [-50 -50; 50 -50; 50 50; -50 50];
            for k = 4:-1:1
                seg(k) = box([c(k, :); c(mod(k, 4) + 1, :)]);
            end
            p.features = struct('name', 'Shell', 'type', 'Pad', 'body', 'PartBody', 'count', 1, ...
                'args', struct('outline', seg, 'circles', [], 'z0', 0, 'z1', 20));
            p.volume_mm3 = 100 * 100 * 20;
            bar = @(name, from, to, d) struct('name', name, 'from', from, 'to', to, 'd', d);
            q = gbd.cad.oil.drill(p, bar('OilRib_1', [0 0 10], [0 0 30], 12), []);
            tc.verifyEqual(q.volume_mm3 - p.volume_mm3, pi * 36 * 10, 'RelTol', 1e-9);
            q = gbd.cad.oil.drill(p, [], [bar('OilHole_1', [-60 0 10], [60 0 10], 8), bar('OilHole_2', [0 0 -1], [0 0 21], 8)]);
            tc.verifyEqual(p.volume_mm3 - q.volume_mm3, pi * 16 * 120 - 16 / 3 * 64, 'RelTol', 1e-3);
            tc.verifyEqual(q.mass_kg, q.volume_mm3 * gbd.cad.material('a357').rho, 'RelTol', 1e-12);
            % at a slant of 45 degrees through the plate
            q = gbd.cad.oil.drill(p, [], bar('OilHole_1', [-20 0 -10], [20 0 30], 6));
            tc.verifyEqual(p.volume_mm3 - q.volume_mm3, pi * 9 * 20 * sqrt(2), 'RelTol', 1e-3);
            tc.verifyError(@() gbd.cad.oil.drill(p, [], bar('OilHole_1', [0 0 0], [0 0 0], 6)), 'gbd:cad:oil:drill');
        end

        function testShortDistancesAnswerAsTheWholeOnes(tc)
            % the layout asks some ten thousand times whether a bar keeps a distance to the ribs and to an
            % accessory gearbox. With the distance asked for, plateGap and prismGap leave out what is far
            % away: the answer has to stay the same, and the distance too wherever it is less
            was = cd(fullfile(fileparts(fileparts(mfilename('fullpath'))), '+gbd', '+cad', '+oil', 'private'));
            back = onCleanup(@() cd(was));
            [plate, prism] = deal(@plateGap, @prismGap);
            clear back
            rng(5, 'twister');
            restore = onCleanup(@() rng('default'));
            [near, less] = deal(0);
            for i = 1:3000
                n = randi(18);
                z = 200 * rand(n, 1);
                r_in = 30 + 40 * rand(n, 1);
                wall = r_in + 10 + 90 * rand(n, 1);
                ribs = [360 * rand(n, 1), 3 + 6 * rand(n, 1), r_in, wall, r_in + (wall - r_in) .* rand(n, 1), ...
                    z, z + (20 + 100 * rand(n, 1)) .* sign(rand(n, 1) - 0.5)];
                box = [150 * rand(1, 2) - 75, 40 + 60 * rand(1, 2)];
                K = struct('poly', {box(1:2) + box(3:4) .* [0 0; 1 0; 1 1; 0 1], box(1:2) - 100 + 50 * [0 0; 1 0; 0 1]}, ...
                    'z0', {z(1), 20}, 'z1', {z(1) + 50, 60});
                a = [250 * rand(1, 2) - 125, 250 * rand];
                b = a + 80 * (rand(1, 3) - 0.5) .* (rand(1, 3) > 0.3);
                [r, need] = deal(1 + 15 * rand, 6 * rand);
                g = [plate(a, b, r, ribs), prism(a, b, r, K)];
                h = [plate(a, b, r, ribs, need), prism(a, b, r, K, need)];
                tc.assertEqual(h(g < need), g(g < need), sprintf('%d', i));      % to the last digit
                tc.assertTrue(all(h(g >= need) >= need), sprintf('%d', i));
                [near, less] = deal(near + sum(g < need), less + sum(isinf(h)));
            end
            tc.verifyGreaterThan([near, less], 300);       % both kinds of cases are among them
        end

        function testFast(tc)
            % The layout of M1 with its parts must not run away. Measured on test machines of GitHub, on
            % 24 Dec 2026: 3.2 s for the layout on a quick one, 6.6 s and 1.4 s for the parts on a slow
            % one. Since the tubes have to be held the layout looks for other ways and a wider tube and
            % is done twice. The limit is some twenty times that: only a runaway trips it
            res = resOf('M1');
            P = gbd.cad.partPlan(res);
            lube = gbd.cad.oil.supply(res);
            gbd.cad.oil.addTo(P, gbd.cad.oil.system(P, lube));
            t = tic;
            Y = gbd.cad.oil.system(P, lube);
            t1 = toc(t);
            gbd.cad.oil.addTo(P, Y);
            t2 = toc(t);
            fprintf('layout %.2f s, parts and holes %.2f s\n', t1, t2 - t1);
            tc.verifyLessThan(t2, 120);
        end
    end
end

% ---------------------------------------------------------------- helpers

function [P, res] = planOf(tc, code)
% The plan of a design case with its oil system, made once in a MATLAB session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
if startsWith(code, 'kept_')
    [Y, P, ~, res] = oilCase(tc, code);
    P = gbd.cad.oil.addTo(P, Y);
    return
end
res = resOf(code);
if ~isKey(kept, code)
    kept(code) = gbd.cad.partPlan(res, struct('lube', true));
end
P = kept(code);
tc.assertNotEmpty(P.oil.branches);
end

function res = resOf(code)
if startsWith(code, 'pt6a')
    res = gbd.run(gbd.accept.inputsOf(code));
elseif endsWith(code, 'p')
    res = plainCase(code(1:end - 1));
else
    res = designCase(code);
end
end

function M = boxesOf(P)
% A box round every part in its own frame, by its id: [x y z] from and to.
M = containers.Map();
for p = P.parts
    if p.group == 5
        X = oilPoints(p, 5);
        M(p.id) = [min(X, [], 1) - 5, max(X, [], 1) + 5];
    elseif strcmp(p.kind, 'housing')
        M(p.id) = [-Inf(1, 3), Inf(1, 3)];
    else
        b = gbd.cad.partBox(p);
        r = max(abs(b([1 2 4 5])));
        M(p.id) = [-r, -r, b(3), r, r, b(6)];
    end
end
end

function in = within(X, box, by)
in = all(X > box(1:3) - by & X < box(4:6) + by, 2);
end

function xy = middleOf(w, down)
% The middle of a window at the lowest point of its wall.
xy = vertcat(w.outline.p);
a = w.outline(1);
if strcmp(a.type, 'arc')
    xy = a.c + (norm(a.p(1, :) - a.c) - w.h / 2) * down;
else
    xy = mean(xy, 1);
end
end

function [P, lube] = linedPlan(tc)
% The study with plain steel rings, without a shoulder, in the two roller seats of the
% propeller shaft, whose seats are bored 5 mm wider for them.
res = designCase('M1');
P = gbd.cad.partPlan(res, struct('liners', false));
lube = gbd.cad.oil.supply(res);
b = P.parts(strcmp({P.parts.id}, 'brg_prop_roller'));
tc.assertEqual(b.qty, 2);
D = b.bearing.D;
B = b.bearing.B;
for k = find(strcmp({P.parts.kind}, 'housing'))
    for i = 1:numel(P.parts(k).surfaces)
        s = P.parts(k).surfaces(i);
        at = vertcat(b.instances.t);
        if strcmp(s.type, 'bearing_seat_housing') && norm(s.center) < 1e-6 && abs(s.d - D) < 1e-6 ...
                && any(at(:, 3) > s.z0 - 1 & at(:, 3) < s.z1)
            P.parts(k).surfaces(i).d = D + 5;
            n = extractAfter(s.id, 'seat_');
            for name = {['Bore_' n], ['Boss_' n]}
                f = strcmp({P.parts(k).features.name}, name{1});
                P.parts(k).features(f).args.circles(3) = P.parts(k).features(f).args.circles(3) + 5;
            end
        end
    end
end
p = gbd.cad.newPart('liner_prop', 'liner');
[p.name_tr, p.name_en, p.group, p.make_buy, p.material, p.qty] = deal('Gömlek', 'Liner', 4, 'make', 'bearing_steel', 2);
rz = [D / 2, 0; D / 2 + 2.5, 0; D / 2 + 2.5, B; D / 2, B];
for k = 4:-1:1
    p.profile(k).type = 'line';
    p.profile(k).p = [rz(k, :); rz(mod(k, 4) + 1, :)];
    p.profile(k).c = [];
    p.profile(k).ccw = false;
end
p.features = struct('name', 'Body', 'type', 'Shaft', 'body', 'PartBody', 'count', 1, 'args', struct('profile', p.profile));
p.volume_mm3 = pi * ((D / 2 + 2.5)^2 - D^2 / 4) * B;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho;
p.refs = struct('name', 'AXIS_Z', 'type', 'line', 'z', NaN, 'use', 'axis', 'center', [0 0]);
for k = 1:2
    p.instances(k) = struct('name', sprintf('liner_prop.%d', k), 'R', eye(3), 't', b.instances(k).t, ...
        'explode', [0 0 0], 'phase', 0);
end
P.parts(end + 1) = p;
P.layout.seats(end + 1) = struct('part', 'liner_prop', 'on', 'housing_front');
end

function [bars, from] = oilWays(P)
% Every hole, gallery and tube the oil runs through, rows [x y z x y z d], and which of them
% leave the manifold.
bars = zeros(0, 7);
from = false(0, 1);
for p = P.parts
    for f = p.features
        a = f.args;
        switch f.type
            case 'Drill'
                own = [a.from; a.to];
            case 'Slot'
                own = a.path;
            otherwise
                continue
        end
        for i = p.instances
            x = own * i.R.' + i.t;
            for k = 1:size(x, 1) - 1
                bars(end + 1, :) = [x(k, :), x(k + 1, :), a.d]; %#ok<AGROW>
                from(end + 1, 1) = strcmp(p.id, 'oil_manifold') && startsWith(f.name, 'Out_'); %#ok<AGROW>
            end
        end
    end
end
for b = P.oil.branches([P.oil.branches.rotating])          % the bores of the pins between their plugs
    for k = 1:size(b.pins.at, 1)
        bars(end + 1, :) = [b.pins.at(k, :), b.pins.z0 + b.pins.plug_t, b.pins.at(k, :), b.pins.z1 - b.pins.plug_t, b.pins.bore]; %#ok<AGROW>
        from(end + 1, 1) = false; %#ok<AGROW>
    end
end
end

function link = near(bars, Y, P)
% Which ways open into one another: the middle line of one runs into the other. The groove of
% a sleeve joins the holes that end at it.
n = size(bars, 1);
link = false(n);
for i = 1:n
    for j = i + 1:n
        d = [toLine(bars(i, 1:3), bars(j, :)), toLine(bars(i, 4:6), bars(j, :)), ...
            toLine(bars(j, 1:3), bars(i, :)), toLine(bars(j, 4:6), bars(i, :)), crossing(bars(i, :), bars(j, :))];
        link(i, j) = min(d) < max(bars([i j], 7)) / 2 - 0.02;
    end
end
for b = Y.branches([Y.branches.rotating])
    S = b.sleeve;
    at = false(n, 1);
    for i = 1:n
        for x = {bars(i, 1:3), bars(i, 4:6)}
            at(i) = at(i) || (abs(norm(x{1}(1:2)) - S.r_feed) < 3.2 && abs(x{1}(3) - S.z_groove) < S.w_groove / 2);
        end
    end
    link(at, at) = true;
    if ~isempty(S.face)                                    % a second one in the foot leads the oil in to the sleeve
        in = @(x) hypot(x(:, 1), x(:, 2)) > S.face(1) & hypot(x(:, 1), x(:, 2)) < S.face(2) ...
            & abs(x(:, 3) - S.z_wall) < S.face(3) + 0.02;
        at = in(bars(:, 1:3)) | in(bars(:, 4:6));
        link(at, at) = true;
    end
end
for p = P.parts(strcmp({P.parts.kind}, 'liner'))           % and the groove round a liner
    of = @(name) p.params(strcmp({p.params.name}, name)).value;
    if ~any(strcmp({p.params.name}, 'z_oil'))
        continue
    end
    for i = p.instances
        at = false(n, 1);
        for x = {bars(:, 1:3), bars(:, 4:6)}
            at = at | (abs(hypot(x{1}(:, 1) - i.t(1), x{1}(:, 2) - i.t(2)) - of('D_out') / 2) < 1 ...
                & abs(x{1}(:, 3) - i.t(3) - of('z_oil')) < of('groove_w') / 2);
        end
        link(at, at) = true;
    end
end
link = link | link.';
end

function d = crossing(a, b)
% The distance of two straight pieces where both their middles lie between the ends, else Inf.
[u, v, w] = deal(a(4:6) - a(1:3), b(4:6) - b(1:3), a(1:3) - b(1:3));
M = [u * u.', -(u * v.'); -(u * v.'), v * v.'];
d = Inf;
if det(M) > 1e-9 * (u * u.') * (v * v.')
    t = M \ [-(u * w.'); v * w.'];
    if all(t >= 0 & t <= 1)
        d = norm(w + t(1) * u - t(2) * v);
    end
end
end

function X = inBar(a, n)
% n random points in a straight round bar.
L = norm(a.to - a.from);
u = (a.to - a.from) / L;
E = null(u).';
r = a.d / 2 * sqrt(rand(n, 1));
t = 2 * pi * rand(n, 1);
X = a.from + L * rand(n, 1) .* u + r .* cos(t) .* E(1, :) + r .* sin(t) .* E(2, :);
end

function X = inSlab(xy, z, n)
% Random points in a slab with the outline xy between two heights, out of n in the box round it.
[lo, hi] = bounds(xy);
X = [lo + rand(n, 2) .* (hi - lo), z(1) + rand(n, 1) * diff(z)];
X = X(inpolygon(X(:, 1), X(:, 2), xy(:, 1), xy(:, 2)), :);
end

function in = inside(X, a)
L = norm(a.to - a.from);
u = (a.to - a.from) / L;
s = (X - a.from) * u.';
in = s > 0 & s < L & vecnorm(X - a.from - s * u, 2, 2) < a.d / 2;
end

function X = barSkin(a, step)
% Points on the skin of a straight round bar, its ends included.
L = norm(a.to - a.from);
u = (a.to - a.from) / L;
E = null(u).';
m = max(12, ceil(pi * a.d / step));
t = 2 * pi * (1:m).' / m;
round_ = cos(t) * E(1, :) + sin(t) * E(2, :);
X = zeros(0, 3);
for s = linspace(0, L, max(2, ceil(L / step) + 1))
    X = [X; a.from + s * u + a.d / 2 * round_]; %#ok<AGROW>
end
for r = linspace(0, a.d / 2, max(2, ceil(a.d / 2 / step)))
    X = [X; a.from + r * round_; a.to + r * round_]; %#ok<AGROW>
end
end

function d = toLine(x, b)
% Distance of a point to the straight piece b, rows [x y z x y z ...].
u = b(4:6) - b(1:3);
t = 0;
if any(u)
    t = min(max((x - b(1:3)) * u.' / (u * u.'), 0), 1);
end
d = norm(x - b(1:3) - t * u);
end
