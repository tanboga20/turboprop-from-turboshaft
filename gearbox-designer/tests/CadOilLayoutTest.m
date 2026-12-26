classdef CadOilLayoutTest < matlab.unittest.TestCase
    %CADOILLAYOUTTEST The layout of the oil system (gbd.cad.oil.system) of every architecture,
    %   with roller and with plain planet bearings.
    %
    %   The places are checked against the part plan with geometry of the tests' own: distances
    %   to the profiles of the parts, pitch points from the axes of the gears, the lowest
    %   point of the housing from points on its outline.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4rp', 'pt6a_1971', 'M1s', 'M4s'}
        place = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4rp', 'pt6a_1971', 'M1s', 'M4s', ...
            'kept_t56_a1', 'kept_ct7_9', 'kept_ct7_9_plain', 'kept_m601e', 'kept_twd10b', 'kept_study_t700'}
    end

    methods (Test)
        function testNothingIsLeftDry(tc, code)
            [Y, P, ~, res] = oilCase(tc, code);
            D = gbd.arch.parts(res);
            keys = [{D.meshes.key}, {D.bearings.key}, {D.planetary.key}];
            if strcmp(P.layout.coupling.type, 'coupling')
                keys{end + 1} = 'coupling';                % its two crowned splines
            end
            tc.verifyEqual(sort(keys), sort({Y.fed.part}));
            for q = Y.fed
                if endsWith(q.part, '_pr')
                    tc.verifyEqual(q.how, 'thrown', q.part);
                else
                    tc.verifyEqual(q.how, 'jet', q.part);
                    tc.verifyEqual(q.jets, q.wanted, q.part);
                end
                tc.verifyNotEmpty(q.branches, q.part);
            end
            % every single bearing has a jet from the side between the land of its inner ring and
            % the middle of its rollers, or holes in the shaft under its split inner ring
            J = [Y.branches.jets];
            at = vertcat(J.at);
            bores = Y.branches(~cellfun(@isempty, {Y.branches.bore}));
            for p = P.parts(startsWith({P.parts.id}, 'brg_'))
                for i = p.instances
                    if strcmp(p.id, 'brg_pinion_qj')
                        if isempty(bores)
                            % its input shaft is too thin for holes, or no jet finds room before its
                            % end: this is said, and the bearing is fed from the side like the others
                            tc.verifyTrue(any(ismember({Y.findings.code}, {'weak_bore', 'no_room_bore'})));
                            tc.verifyGreaterThanOrEqual(nnz(strcmp({J.serves}, 'inp_QJ')), 1);
                            continue
                        end
                        H = bores.drills(strcmp({bores.drills.kind}, 'shaft'));
                        tc.verifyGreaterThanOrEqual(numel(H), 2);
                        for h = H
                            tc.verifyEqual([h.from(3), h.to(3)], i.t([3 3]) + p.bearing.B / 2, 'AbsTol', 1e-6);
                            tc.verifyEqual(norm(h.to(1:2) - i.t(1:2)), p.bearing.d / 2, 'AbsTol', 1e-6);
                        end
                        j = J(strcmp({J.serves}, 'inp_QJ'));               % its jet goes along the axis into the bore
                        tc.verifyEqual(j.aim, [0 0 -1], 'AbsTol', 1e-12);
                        tc.verifyLessThan(norm(j.at(1:2) - i.t(1:2)), 1e-6);
                        g = P.parts(strcmp({P.parts.id}, 'pinion'));
                        q = vertcat(g.profile.p);
                        tc.verifyGreaterThanOrEqual(j.at(3), g.instances.t(3) + max(q(:, 2)) + 2 - 1e-6);
                        continue
                    end
                    n = 0;
                    for j = J(~startsWith({J.serves}, 'stage'))
                        for face = i.t(3) + [0, p.bearing.B]
                            way = (face - j.at(3)) / j.aim(3);
                            if ~(way > 0 && way < 6)
                                continue
                            end
                            r = norm(j.at(1:2) + way * j.aim(1:2) - i.t(1:2));
                            n = n + (r > p.bearing.d / 2 + 0.25 * (p.bearing.D - p.bearing.d) / 2 && r < (p.bearing.d + p.bearing.D) / 4 ...
                                && (face - i.t(3) - p.bearing.B / 2) * j.aim(3) < 0);
                        end
                    end
                    if n == 0 && any(strcmp(Y.special, p.id))
                        % no room beside it for a liner: through the middle of its outer ring, inwards
                        for j = J
                            out = (j.at(1:2) - i.t(1:2)) / (p.bearing.D / 2);
                            n = n + (abs(norm(out) - 1) < 1e-3 && abs(j.at(3) - i.t(3) - p.bearing.B / 2) < 1e-6 ...
                                && norm(j.aim + [out, 0]) < 1e-3);
                        end
                    end
                    tc.verifyGreaterThanOrEqual(n, 1, i.name);
                end
            end
            % every planet pin has one that ends at its race
            for p = P.parts(startsWith({P.parts.id}, 'planet_pin'))
                race = p.surfaces(strcmp({p.surfaces.type}, 'raceway'));
                for i = p.instances
                    r = hypot(at(:, 1) - i.t(1), at(:, 2) - i.t(2));
                    on = abs(r - race.d / 2) < 1e-6 & at(:, 3) > i.t(3) + race.z0 & at(:, 3) < i.t(3) + race.z1;
                    tc.verifyGreaterThanOrEqual(nnz(on), 1, i.name);
                end
            end
            left = setdiff({Y.findings.code}, 'no_room_bore');
            if startsWith(code, 'M4') && ~any(strcmp({Y.ports.id}, 'drain'))
                % this housing has no room for the drain plug beside outlets and chip detectors: said, no jet lacks
                tc.verifyEqual(nnz(strcmp({Y.findings.code}, 'no_room_port')), 1);
                left = setdiff(left, 'no_room_port');
            end
            tc.verifyFalse(any(startsWith(left, 'no_')), strjoin(left, ', '));
            tc.verifyTrue(any(strcmp({Y.findings.code}, 'default_inputs')));
        end

        function testRoutesClearTheTurningParts(tc, place)
            [Y, P] = oilCase(tc, place);
            c = gbd.cad.rule('running_clearance');
            for b = Y.branches
                X = [oilLine(b.route, zeros(1, size(b.route, 1)), 1); oilLineOf(b.inner)];
                if b.rotating
                    g = toTurning(P, X);
                    tc.verifyGreaterThanOrEqual(min(g) - b.tube_mm / 2, c - 1e-6, b.id);
                    continue
                end
                tc.verifyGreaterThanOrEqual(min(toTurning(P, X)) - b.tube_mm / 2, c - 1e-6, b.id);
                if startsWith(b.serves{1}, 'stage')
                    j = b.jets;
                    X = oilLine([j.at - j.L_mm * j.aim; j.at], [], 0.25);
                    tc.verifyGreaterThanOrEqual(min(toTurning(P, X)), c, b.id);
                end
            end
            % the app's own closed form says so too, and never more than the measured gap
            for q = Y.clearance
                tc.verifyGreaterThanOrEqual(q.gap_mm, q.need_mm - 1e-6, [q.branch ' ' q.piece]);
                if strcmp(q.piece, 'tube')
                    % points on the skin of the tube
                    b = Y.branches(strcmp({Y.branches.id}, q.branch));
                    X = zeros(0, 3);
                    for path = {b.route, b.inner}
                        if ~isempty(path{1})
                            p = gbd.cad.oil.tube('oil_tube_a', path{1}, b.bore_mm, b.tube_mm);
                            X = [X; oilPoints(p, 1) * p.instances.R.' + p.instances.t]; %#ok<AGROW>
                        end
                    end
                    seen = min(toTurning(P, X));
                    tc.verifyLessThanOrEqual(q.gap_mm, seen + 1e-6, q.branch);
                    tc.verifyGreaterThan(q.gap_mm, seen - 20, q.branch);
                end
            end
        end

        function testJetsPointAtTheirTarget(tc, place)
            [Y, P] = oilCase(tc, place);
            seen = 0;
            for b = Y.branches
                for j = b.jets
                    tc.verifyEqual(norm(j.aim), 1, 'AbsTol', 1e-9);
                    if ~startsWith(j.serves, 'stage')
                        continue                           % a bearing: testNothingIsLeftDry
                    end
                    tc.verifyEqual(j.aim(3), 0);
                    if ~b.rotating || endsWith(j.serves, '_sp')
                        % past a pitch point, along the common tangent there
                        [T, u] = pitchPoints(P, str2double(j.serves(6)), endsWith(j.serves, '_sp'));
                        way = T - j.at(1:2);
                        off = abs(way(:, 1) * j.aim(2) - way(:, 2) * j.aim(1));
                        ahead = way * j.aim(1:2).';
                        [~, k] = min(off + 1e3 * (ahead <= 0));
                        tc.verifyLessThan(off(k), 1e-6, b.id);
                        tc.verifyLessThan(ahead(k), 90, b.id);
                        tc.verifyEqual(j.aim(1:2) * u(k, :).', 0, 'AbsTol', 1e-9, b.id);
                        seen = seen + 1;
                    end
                end
            end
            tc.verifyGreaterThan(seen, 1);
        end

        function testJetsBeforeAndBehindTheMesh(tc)
            % M1 seen from the front, the propeller anticlockwise: the gear on its shaft too, so
            % its teeth reach the pinion above it from the right and leave to the left
            [Y, ~, lube] = oilCase(tc, 'M1');
            J = [Y.branches(startsWith({Y.branches.id}, 'stage1')).jets];
            x = arrayfun(@(j) j.at(1), J);
            tc.verifyEqual(sign(x(strcmp({J.side}, 'in'))), 1);
            tc.verifyEqual(sign(x(strcmp({J.side}, 'out'))), -1);
            item = lube.items(strcmp({lube.items.part}, 'stage1'));
            tc.verifyEqual(J(strcmp({J.side}, 'in')).d_mm, item.d_side(1));
            tc.verifyEqual(J(strcmp({J.side}, 'in')).need_Lmin, 0.3 * item.need_Lmin, 'RelTol', 1e-12);
            % the other way round the two change places
            [~, P] = oilCase(tc, 'M1');
            Z = gbd.cad.oil.system(P, lube, struct('turn', -1));
            J = [Z.branches(startsWith({Z.branches.id}, 'stage1')).jets];
            x = arrayfun(@(j) j.at(1), J);
            tc.verifyEqual(sign(x(strcmp({J.side}, 'in'))), -1);
        end

        function testDrainsAreTheLowestPoints(tc)
            for code = {'M1', 'M4'}
                [~, P, lube] = oilCase(tc, code{1});
                xy = outlinePoints(widest(P, 'Shell'));
                for dir = [0 0 1 0.4; -1 1 0 -1]
                    Y = gbd.cad.oil.system(P, lube, struct('down', dir.'));
                    depth = xy * dir / norm(dir);
                    for kind = {'scavenge', 'chip', 'drain'}
                        q = Y.ports(strcmp({Y.ports.kind}, kind{1}) & ~startsWith({Y.ports.id}, 'scavenge_nose'));
                        if strcmp(kind{1}, 'scavenge')
                            tc.verifyGreaterThanOrEqual(numel(q), 2);
                        else                               % what finds no room beside the sleeves is said
                            lost = nnz(strcmp({Y.findings.code}, 'no_room_port'));
                            tc.verifyLessThanOrEqual(abs(numel(q) - 2 + strcmp(kind{1}, 'drain')), lost, kind{1});
                        end
                        for i = q
                            if ~strcmp(kind{1}, 'scavenge') && i.at(1:2) * dir / norm(dir) < max(depth) - 0.02
                                % beside its outlet, a little up the side, with no wall between them
                                mate = Y.ports(strcmp({Y.ports.id}, strrep(strrep(i.id, 'chip', 'scavenge'), 'drain', 'scavenge_front')));
                                tc.verifyLessThan(norm(i.at - mate.at), 40);
                                tc.verifyGreaterThan(i.at(1:2) * dir / norm(dir), max(depth) - 4);
                                z = sort([i.at(3), mate.at(3)]);
                                tc.verifyFalse(any([P.layout.walls.z] > z(1) & [P.layout.walls.z] < z(2)));
                                continue
                            end
                            tc.verifyEqual(i.at(1:2) * dir / norm(dir), max(depth), 'AbsTol', 0.02);
                            tc.verifyEqual(i.dir, [dir.' / norm(dir), 0], 'AbsTol', 1e-12);
                        end
                    end
                    air = Y.ports(strcmp({Y.ports.kind}, 'breather'));
                    tc.verifyEqual(air.at(1:2) * dir / norm(dir), min(depth), 'AbsTol', 0.02);
                    % one outlet before the first inner wall, one behind the last
                    z = arrayfun(@(i) i.at(3), Y.ports(strcmp({Y.ports.kind}, 'scavenge')));
                    inner = P.layout.walls(ismember({P.layout.walls.name}, {'stage', 'ring'}));
                    tc.verifyLessThan(min(z), min([inner.z]));
                    tc.verifyGreaterThan(max(z), max([inner.z]));
                end
            end
            tc.verifyError(@() gbd.cad.oil.down(widest(P, 'Shell'), [0 0]), 'gbd:cad:oil:down');
        end

        function testANoseFullOfMetalNeedsNoWindow(tc)
            % the seat of the propeller bearing fills the front nose of the M0, from the wall behind it to the
            % end: no oil can stand there. The app once told the user that the wall had no room for a window
            [Y, P] = oilCase(tc, 'M0');
            tc.verifyFalse(any(strcmp({Y.findings.code}, 'window_none')));
            wall = P.layout.walls(strcmp({P.layout.walls.name}, 'inner')).z;
            liner = P.parts(strcmp({P.parts.id}, 'liner_prop_out'));
            of = @(name) liner.params(strcmp({liner.params.name}, name)).value;
            zones = P.layout.cast.zones;
            nose = zones(zones(:, 1) > wall, 3) / 2;                    % its outside
            tc.assertNumElements(nose, 1);
            z = linspace(wall, liner.instances(1).t(3) + of('L') - 1, 200).';
            for r = linspace(of('D_out') / 2 + 0.2, nose - 0.2, 6)     % along its floor
                tc.verifyTrue(all(partHolds(P.parts(strcmp({P.parts.id}, 'housing_front')), [0 * z, 0 * z - r, z], 0)), num2str(r));
            end
        end

        function testInnerWallsLetTheOilThrough(tc, place)
            [Y, P, lube] = oilCase(tc, place);
            % the plates round a nose have the open air on one side: no window there
            inner = P.layout.walls(ismember({P.layout.walls.name}, {'stage', 'ring'}));
            % where the sleeve of a ring leaves no room for one, both sides have an outlet
            out = arrayfun(@(q) q.at(3), Y.ports(strcmp({Y.ports.kind}, 'scavenge')));
            for q = inner(~ismembertol([inner.z], ([Y.windows.z0] + [Y.windows.z1]) / 2, 1e-6, 'DataScale', 1))
                if strcmp(place, 'kept_m601e')             % its flange bolts leave the rear outlet no room, which is said
                    tc.verifyTrue(all(ismember({'no_room_port', 'window_none'}, {Y.findings.code})));
                else
                    tc.verifyTrue(any(out < q.z) && any(out > q.z), q.name);
                end
            end
            cavity = polyshape(outlinePoints(widest(P, 'Cavity')));
            [~, y] = boundingbox(cavity);
            for w = Y.windows
                hole = polyshape(outlinePoints(w.outline));
                tc.verifyEqual(area(hole), w.area_mm2, 'RelTol', 2e-3, w.wall);
                [~, yh] = boundingbox(hole);
                [low, room, among] = deal(y(1), cavity, inner);
                if strcmp(w.wall, 'inner')                                   % it leads into a nose, which is narrower
                    zones = P.layout.cast.zones(~isnan(P.layout.cast.zones(:, 3)), :);
                    [~, k] = min(min(abs(zones(:, 1:2) - (w.z0 + w.z1) / 2), [], 2));
                    r = zones(k, 3) / 2 - P.layout.cast.thick.nose;
                    [low, room] = deal(-r, polyshape(r * cosd(0:0.5:359.5), r * sind(0:0.5:359.5)));
                    among = P.layout.walls(strcmp({P.layout.walls.name}, 'inner'));
                end
                tc.verifyEqual(yh(1), low, 'AbsTol', 0.02, w.wall);          % down to the bottom
                tc.verifyLessThan(area(subtract(hole, room)), 0.02 * w.area_mm2);
                k = find(abs([among.z] - (w.z0 + w.z1) / 2) < 1e-6);
                tc.verifyNumElements(k, 1);
                % it leaves the bosses of the wall alone
                for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                    for s = p.surfaces(ismember({p.surfaces.type}, {'bearing_seat_housing', 'ring_seat'}))
                        if s.z0 < w.z1 && s.z1 > w.z0
                            q = vertcat(outlinePoints(w.outline));
                            tc.verifyGreaterThan(min(hypot(q(:, 1) - s.center(1), q(:, 2) - s.center(2))), ...
                                s.d / 2 + 5 - 0.02);
                        end
                    end
                end
                small = any(strcmp({Y.findings.code}, 'window_small'));
                tc.verifyTrue(w.area_mm2 >= w.need_mm2 - 1e-6 || small || any(out < w.z0) && any(out > w.z1));
            end
            if strcmp(place, 'M1')
                % by hand: the oil stays 2 mm under what turns lowest, the gear, the planets on
                % their way round or their carrier. It goes through at sqrt(2 g (H - y)), y the
                % height above the bottom: points spread evenly over the window give its mean
                planet = P.parts(strcmp({P.parts.id}, 'planet'));
                low = norm(planet.instances(1).t(1:2)) + planet.gear.da / 2;
                for p = P.parts(ismember({P.parts.id}, {'gear', 'carrier'}))
                    box = gbd.cad.partBox(p);
                    low = max([low, abs(box([1 2 4 5]))]);
                end
                H = -y(1) - low - 2;
                w = Y.windows(1);
                hole = polyshape(outlinePoints(w.outline));
                [bx, by] = boundingbox(hole);
                [px, py] = meshgrid(linspace(bx(1), bx(2), 400), linspace(by(1), by(2), 400));
                on = inpolygon(px(:), py(:), hole.Vertices(:, 1), hole.Vertices(:, 2));
                v = mean(sqrt(2 * 9.81 * max(H - (py(on) - y(1)), 0) * 1e-3));
                % what falls on one side of the wall has to cross it when that side is the high one
                J = [Y.branches.jets];
                at = vertcat(J.at);
                q = [J.nom_Lmin];
                q = max(sum(q(at(:, 3) > w.z0)), sum(q(at(:, 3) < w.z1)));
                tc.verifyTrue(q > lube.Q_jets / 2 && q < lube.Q_jets);
                tc.verifyEqual(w.need_mm2, q / 6e4 / (0.6 * v) * 1e6, 'RelTol', 0.01);
                tc.verifyGreaterThan(w.need_mm2, q / 6e4 / (0.6 * sqrt(2 * 9.81 * H * 1e-3)) * 1e6);
            end
        end

        function testOilReachesAnOutletAtASlope(tc, place)
            % the nose of the aircraft 15° up or down: in each part of the sump, and in the nose of
            % the propeller shaft, the oil stands no higher at the low end than it may
            [Y, P] = oilCase(tc, place);
            z = arrayfun(@(q) q.at(3), Y.ports(strcmp({Y.ports.kind}, 'scavenge')));
            inner = sort([P.layout.walls(ismember({P.layout.walls.name}, {'stage', 'ring'})).z]);
            free = arrayfun(@(w) (w.z0 + w.z1) / 2, Y.windows([Y.windows.area_mm2] >= [Y.windows.need_mm2] * (1 - 1e-9)));
            shut = inner(~ismembertol(inner, [free, Inf], 1e-6, 'DataScale', 1));
            main = widest(P, 'Cavity');
            [~, y] = boundingbox(polyshape(outlinePoints(main)));
            gears = zeros(0, 3);                           % z0, z1 and how high each gear turns above the bottom
            for p = P.parts(~cellfun(@isempty, {P.parts.gear}) & ~strcmp({P.parts.kind}, 'ring'))
                t = vertcat(p.instances.t);
                R = p.gear.da / 2 + hypot(t(1, 1), t(1, 2)) * startsWith(p.id, 'planet');
                teeth = p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth'));
                gears(end + 1, :) = [t(1, 3) + [min([teeth.z0]), max([teeth.z1])], ...
                    -y(1) - R + t(1, 2) * ~startsWith(p.id, 'planet')]; %#ok<AGROW>
            end
            tc.assertGreaterThan(gears(:, 3), 0);
            told = any(ismember({Y.findings.code}, {'window_small', 'window_none'}));
            span = [Inf, -Inf];
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                for f = p.features(startsWith({p.features.name}, 'Cavity'))
                    if abs(gbd.cad.profileArea(f.args.outline) - gbd.cad.profileArea(main)) < 1
                        span = [min(span(1), f.args.z0), max(span(2), f.args.z1)];
                    end
                end
            end
            % the sump ends where the metal begins at the bottom beside a shut wall: that of the wall,
            % or that round a ring gear, which may fill the housing to the bottom
            along = (span(1) + 0.5:0.5:span(2) - 0.5).';
            open = true(size(along));
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                open = open & ~partHolds(p, [0 * along, 0 * along + y(1) + 2, along], 0);
            end
            floor_ = zeros(2, numel(shut));
            for k = 1:numel(shut)
                floor_(:, k) = [max(along(open & along < shut(k))); min(along(open & along > shut(k)))];
            end
            cuts = [span(1), floor_(2, :); floor_(1, :), span(2)];         % the two ends of each part
            for k = 1:size(cuts, 2)
                own = z(z > cuts(1, k) & z < cuts(2, k));
                if isempty(own)
                    tc.verifyTrue(told);
                    continue
                end
                here = gears(gears(:, 1) < cuts(2, k) & gears(:, 2) > cuts(1, k), :);
                deep = max(min(own) - max(here(:, 1), cuts(1, k)), min(here(:, 2), cuts(2, k)) - max(own)) * tand(15);
                tc.verifyTrue(isempty(shut) || all(deep <= here(:, 3) + 1) || told, ...
                    sprintf('part %d, %s: %s', k, mat2str(cuts, 5), mat2str([deep, here], 4)));
            end
            % a long nose has an outlet beside the bearings at its far end, between the ribs
            if ~any(strcmp(place, {'M0', 'M3', 'kept_t56_a1', 'kept_ct7_9', 'kept_ct7_9_plain', 'kept_m601e'}))
                q = Y.ports(strcmp({Y.ports.id}, 'scavenge_nose'));
                tc.assertNumElements(q, 1);
                out = P.parts(strcmp({P.parts.id}, 'liner_prop_out')).instances(1).t(3);
                tc.verifyTrue(q.at(3) < out && q.at(3) > out - 20);
                tc.verifyLessThan((out - q.at(3)) * tand(15), 10);
            end
        end

        function testAMiddlePartHasItsOwnOutlet(tc)
            % PT6A: both walls that hold a ring gear let too little oil through. The oil may stand
            % 13.6 mm high, and a window is open up to there, so a wider one would not help. The
            % room between the walls has an outlet of its own instead
            [Y, P] = oilCase(tc, 'pt6a_1971');
            walls = sort([P.layout.walls(strcmp({P.layout.walls.name}, 'ring')).z]);
            tc.assertNumElements(walls, 2);
            z = arrayfun(@(q) q.at(3), Y.ports(startsWith({Y.ports.id}, 'scavenge_mid')));
            tc.verifyNotEmpty(z);
            tc.verifyTrue(all(z > walls(1) & z < walls(2)));
            % with the nose 15° down or up it stands higher at the far end than it may where the way
            % to the outlet is long; the design says so then only
            high = max(min(z) - walls(1), walls(2) - max(z)) * tand(15);
            tc.verifyTrue(high > 13.6 || ~any(ismember({Y.findings.code}, {'window_small', 'window_none'})));
            % each of them has its line to the pump
            tc.verifyTrue(all(ismember({Y.ports(startsWith({Y.ports.id}, 'scavenge_mid')).id}, {Y.lines.id})));
        end

        function testDrillsStayInTheWall(tc, place)
            [Y, P] = oilCase(tc, place);
            seats = zeros(0, 5);
            ends = struct();
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                a = [p.features(strcmp({p.features.type}, 'Pad') & ~startsWith({p.features.name}, 'Rib_')).args];
                ends.(p.id) = [min([a.z0]), max([a.z1])];
                for s = p.surfaces(strcmp({p.surfaces.type}, 'bearing_seat_housing'))
                    seats(end + 1, :) = [s.center, s.z0, s.z1, s.d / 2]; %#ok<AGROW>
                end
            end
            for b = Y.branches
                for q = b.drills
                    L = norm(q.to - q.from);
                    tc.verifyLessThanOrEqual(L, 40 * q.d_mm + 1e-6, b.id);
                    tc.verifyTrue(any(strcmp({P.parts.id}, q.in)) || startsWith(q.in, 'oil_sleeve'), q.in);
                    if startsWith(q.in, 'housing') && L > 15
                        % a wall of material to every bearing
                        X = oilLine([q.from; q.to], [], 1);
                        for s = seats.'
                            if abs(norm(q.to(1:2) - s(1:2).') - s(5)) < 1e-6 && q.to(3) > s(3) && q.to(3) < s(4)
                                continue                   % the seat it leads to
                            end
                            g = hypot(max(hypot(X(:, 1) - s(1), X(:, 2) - s(2)) - s(5), 0), ...
                                max(max(s(3) - X(:, 3), X(:, 3) - s(4)), 0));
                            tc.verifyGreaterThanOrEqual(min(g) - q.d_mm / 2, 5 - 1e-6, b.id);
                        end
                        z = ends.(q.in);                   % in the part it is drilled in, or on its face
                        tc.verifyGreaterThan(q.from(3), z(1) - 5 - q.d_mm, b.id);
                        tc.verifyLessThan(q.from(3), z(2) + 5 + q.d_mm, b.id);
                    end
                end
                % where it leaves the housing, a wall of material to the joint too: no rib can
                % stand there on the side of the other half
                out = b.drills(1);
                left = abs(out.from(3) - P.layout.joints) - out.d_mm / 2;
                tc.verifyGreaterThanOrEqual(min(left), 5 - 1e-6, b.id);
                % and to the bolt holes of the joint flange
                X = oilLine([out.from; out.to], [], 0.5);
                for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                    a = p.features(strcmp({p.features.name}, 'FlangeHoles')).args;
                    if out.from(3) + out.d_mm / 2 > a.z0 && out.from(3) - out.d_mm / 2 < a.z1 && numel(b.drills) > 1
                        g = min(min(hypot(X(:, 1) - a.circles(:, 1).', X(:, 2) - a.circles(:, 2).')));
                        tc.verifyGreaterThanOrEqual(g - (a.circles(1, 3) + out.d_mm) / 2, 5 - 1e-6, b.id);
                    end
                end
                if b.rotating
                    holdCarrier(tc, P, b);
                end
            end
        end

        function testEveryJetHangsOnItsTube(tc, place)
            % tube, drillings and jets touch each other from end to end
            [Y, P] = oilCase(tc, place);
            for b = Y.branches
                bars = zeros(0, 6);
                for q = b.drills(~strcmp({b.drills.kind}, 'shaft'))        % those start at the bore
                    bars(end + 1, :) = [q.from, q.to]; %#ok<AGROW>
                end
                for path = {b.route, b.inner}
                    for k = 1:size(path{1}, 1) - 1
                        bars(end + 1, :) = [path{1}(k, :), path{1}(k + 1, :)]; %#ok<AGROW>
                    end
                end
                if b.rotating
                    % the groove joins the drillings of the sleeve and the carrier, the bore of
                    % a pin those that enter and leave it
                    S = b.sleeve;
                    n = size(b.pins.at, 1);
                    bars = [bars; b.pins.at, repmat(b.pins.z0, n, 1), b.pins.at, repmat(b.pins.z1, n, 1)];
                    joined = @(X) abs(hypot(X(:, 1), X(:, 2)) - S.r_feed) < 3 & abs(X(:, 3) - S.z_groove) < 1e-6;
                    inPin = b.pins.bore / 2;               % up to the axis of the pin
                    pin = P.parts(startsWith({P.parts.id}, 'planet_pin') & endsWith({P.parts.id}, regexprep(b.id, '^carrier', '')));
                    sleeve = strcmp({pin(1).params.name}, 'd_sleeve');
                    if any(sleeve)                         % the core and the sleeve of a flexible pin have a gap between them
                        inPin = pin(1).params(sleeve).value / 2;
                    end
                elseif startsWith(b.id, 'brg_')
                    % the groove round the liner joins the holes that end in it
                    p = P.parts(strcmp({P.parts.id}, b.drills(strcmp({b.drills.kind}, 'liner')).in));
                    of = @(name) p.params(strcmp({p.params.name}, name)).value;
                    [~, k] = min(arrayfun(@(i) norm(i.t(1:2) - b.jets(1).at(1:2)) + 1e3 * (i.t(3) > b.jets(1).at(3) + 1), p.instances));
                    c = p.instances(k).t;
                    joined = @(X) abs(hypot(X(:, 1) - c(1), X(:, 2) - c(2)) - of('D_out') / 2) < 1e-6 ...
                        & abs(X(:, 3) - c(3) - of('z_oil')) < of('groove_w') / 2;
                else
                    joined = @(X) false(size(X, 1), 1);
                end
                reached = false(size(bars, 1), 1);
                first = find(ismembertol(bars(:, 1:3), b.route(1, :), 1e-9, 'ByRows', true), 1);
                reached(first) = true;
                next = first;
                while ~isempty(next)
                    k = next(1);
                    next(1) = [];
                    for i = find(~reached).'
                        touch = 1e-6;
                        if b.rotating && any(ismembertol(bars([k i], 1:2), b.pins.at, 1e-9, 'ByRows', true))
                            touch = inPin + 1e-6;
                        end
                        if meet(bars(k, :), bars(i, :), touch) || (joined(bars(k, 4:6)) && joined(bars(i, 1:3)))
                            reached(i) = true;
                            next(end + 1) = i; %#ok<AGROW>
                        end
                    end
                end
                tc.verifyTrue(all(reached), b.id);
                for j = b.jets
                    tc.verifyTrue(any(arrayfun(@(k) toLine(j.at - j.L_mm * j.aim, bars(k, :)) < 1e-6, 1:size(bars, 1))), b.id);
                end
            end
        end

        function testFlowsAreThoseOfTheCalculator(tc, code)
            [Y, P, lube, res] = oilCase(tc, code);
            S = gbd.calc.lube.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            [set, parts] = gbd.calc.lube.designSets(res);
            for f = fieldnames(set.values).'
                in.(f{1}) = set.values.(f{1});
            end
            out = gbd.calc.lube.compute(in);
            at = @(id) valueOf(out, id);
            J = [Y.branches.jets];
            turns = arrayfun(@(b) startsWith(b.id, 'carrier') & true(1, numel(b.jets)), Y.branches, 'UniformOutput', false);
            turns = [turns{:}];
            rim = any(arrayfun(@(b) ~isempty(b.sleeve) && strcmp(b.sleeve.type, 'rim'), Y.branches));     % the oil comes in round the rim
            for k = 1:numel(parts)
                here = strcmp({J.serves}, parts{k});
                own = J(here);
                tc.verifyEqual(numel(own), at(sprintf('z_%d', k)), parts{k});
                d = [at(sprintf('d_%d', k)), at(sprintf('din_%d', k)), at(sprintf('dout_%d', k))];
                if any(turns(here)) && rim                 % it flows inwards against the rotation: no bore is smaller
                    tc.verifyGreaterThanOrEqual(min([own.d_mm]), min(d) - 1e-9, parts{k});
                    tc.verifyLessThanOrEqual(max([own.d_mm]), max(d) * 4^(1 / 4) + 1e-9, parts{k});
                elseif any(turns(here))                    % a turning carrier raises the pressure: the bore is no larger
                    tc.verifyLessThanOrEqual(max([own.d_mm]), max(d) + 1e-9, parts{k});
                    tc.verifyGreaterThanOrEqual(min([own.d_mm]), 0.6 - 1e-9, parts{k});
                else
                    tc.verifyEqual(unique(round([own.d_mm], 9)), unique(round(d, 9)), parts{k});
                end
                tc.verifyEqual(sum([own.nom_Lmin]), at(sprintf('Q_%d', k)), 'RelTol', 1e-9, parts{k});
            end
            tc.verifyEqual([lube.Q_jets, lube.Q_pump, lube.V_tank], [at('Q_jets'), at('Q_pump'), at('V_tank')]);
            own = ~strcmp({J.serves}, 'coupling');          % not in the heat table of the calculator
            tc.verifyEqual(sum([J(own).nom_Lmin]), at('Q_jets'), 'RelTol', 1e-9);
            tc.verifyLessThan(sum([J.nom_Lmin]), at('Q_pump'));    % the pump has room for it
            tc.verifyEqual(nnz(~own), 2 * (~any(strcmp(code, {'M0', 'M3'})) && ~strcmp(P.layout.coupling.type, 'diaphragm')));
            % no tube is faster than 4 m/s
            for b = Y.branches
                v = sum([b.jets.nom_Lmin]) / 6e4 / (pi / 4 * (b.bore_mm * 1e-3)^2);
                tc.verifyLessThanOrEqual(v, 4 + 1e-9, b.id);
            end
        end

        function testTheCircuitTakesTheBranches(tc, code)
            % the pressures of the layout: every jet gets the flow its heat asks for
            [Y, P, lube] = oilCase(tc, code);
            op = struct('Q_pump', lube.Q_pump, 'p_set', lube.in.dpjet_kPa + 150, 'oil', lube.in.lube_oil, 'T_C', lube.in.Tin_C);
            S = gbd.calc.lube.circuit(Y.branches, op);
            tc.verifyEqual(height(S.jets), sum(arrayfun(@(b) numel(b.jets), Y.branches)));
            tc.verifyEqual(S.p_manifold, op.p_set, 'RelTol', 1e-9);
            short = min(S.jets.Q ./ S.jets.need) < 1;
            tc.verifyEqual(any(strcmp({Y.findings.code}, 'pump_short')), short);
            tc.verifyFalse(short);
            % a pump too small for it is told, with the place that gets the least
            weak = lube;
            weak.Q_pump = 0.5 * sum(S.jets.need);
            Z = gbd.cad.oil.system(P, weak);
            tc.verifyEqual(nnz(strcmp({Z.findings.code}, 'pump_short')), 1);
        end

        function testNoRoomIsAFinding(tc)
            [Y, P, lube] = oilCase(tc, 'M1');
            many = lube;
            k = strcmp({lube.items.part}, 'prop_roller_in');
            many.items(k).n_side = 80;                     % no metal is left between so many drillings
            Z = gbd.cad.oil.system(P, many);
            tc.verifyTrue(all(ismember({'no_room_bearing', 'no_oil'}, {Z.findings.code})));
            tc.verifyEqual(Z.fed(strcmp({Z.fed.part}, 'prop_roller_in')).how, 'none');
            tc.verifyEqual(numel(Z.branches), numel(Y.branches) - 1);
            % a carrier without posts leaves the teeth of the sun dry, not the planets
            bare = P;
            c = strcmp({P.parts.id}, 'carrier');
            bare.parts(c).params = P.parts(c).params(~startsWith({P.parts(c).params.name}, 'post'));
            Z = gbd.cad.oil.system(bare, lube);
            tc.verifyTrue(all(ismember({'no_post', 'no_oil'}, {Z.findings.code})));
            tc.verifyEqual(Z.fed(strcmp({Z.fed.part}, 'stage2_sp')).how, 'none');
            tc.verifyEqual(Z.fed(strcmp({Z.fed.part}, 'stage2')).how, 'jet');
            % every finding speaks both languages and says what to do
            for f = [Z.findings, Y.findings]
                tc.verifyNotEmpty(f.msg_tr);
                tc.verifyNotEmpty(f.msg_en);
                tc.verifyFalse(contains([f.msg_tr f.msg_en], {'%s', 'NaN'}), f.code);
            end
            bad = P;
            bad.parts = P.parts(~strcmp({P.parts.id}, 'housing_rear'));
            tc.verifyError(@() gbd.cad.oil.system(bad, lube), 'gbd:cad:oil:plan');
        end

        function testACarrierWithoutTheSleeveIsTold(tc)
            % the carrier plate of this M4 is too narrow for the sleeve: its plain planet
            % bearings and the teeth of the sun get no oil, and the layout says so
            [Y, ~, ~] = oilCase(tc, 'M4p');
            tc.verifyEqual(nnz(strcmp({Y.findings.code}, 'no_room_sleeve')), 1);
            tc.verifyGreaterThanOrEqual(nnz(strcmp({Y.findings.code}, 'no_oil')), 2);
            tc.verifyTrue(any(strcmp({Y.fed.how}, 'none')));
            none = Y.fed(strcmp({Y.fed.how}, 'none'));
            tc.verifyEqual([none.empty], [none.places], 'nothing arrives at any of them');
        end

        function testInputsOfTheCalculator(tc)
            [~, P, lube, res] = oilCase(tc, 'M1');
            % the user's own values reach the layout
            in = lube.in;
            in.dpjet_kPa = 250;
            own = gbd.cad.oil.supply(res, in);
            tc.verifyFalse(own.assumed || own.other_table);
            tc.verifyGreaterThan(own.items(1).d_side(2), lube.items(1).d_side(2));
            Y = gbd.cad.oil.system(P, own);
            tc.verifyFalse(any(strcmp({Y.findings.code}, 'default_inputs')));
            % a heat table of another design does not
            in.lube_heat = in.lube_heat(1:3, :);
            other = gbd.cad.oil.supply(res, in);
            tc.verifyTrue(other.other_table);
            tc.verifyEqual({other.items.part}, {lube.items.part});
            Y = gbd.cad.oil.system(P, other);
            tc.verifyTrue(any(strcmp({Y.findings.code}, 'other_table')));
            tc.verifyError(@() gbd.cad.oil.supply(struct('ok', false)), 'gbd:cad:noDesign');
        end

        function testTextsReadWell(tc)
            % no raw symbol or id, one idea a sentence: no semicolon, at most 20 words
            T = gbd.lib.readLibrary(fullfile(fileparts(which('oils_cold.csv')), 'strings', 'cadoil.csv'), {});
            for k = 1:height(T)
                id = char(T.id(k));
                tc.verifyTrue(startsWith(id, 'cadoil_'), id);
                for text = [T.tr(k), T.en(k)]
                    tc.verifyEmpty(notationLeaks(char(text)), id);
                    tc.verifyFalse(contains(text, ';'), id);
                    words = cellfun(@(s) numel(strsplit(strtrim(s))), regexp(char(text), '[^.]+', 'match'));
                    tc.verifyLessThanOrEqual(max(words), 20, id);
                end
            end
        end

        function testSizesHaveTheirSource(tc)
            T = gbd.cad.oil.size();
            tc.verifyEqual(numel(unique(T.id)), height(T));
            for k = 1:height(T)
                id = char(T.id(k));
                assumed = startsWith(T.source_tr(k), 'uygulamanın varsayımı: ');
                tc.verifyEqual(startsWith(T.source_en(k), 'app assumption: '), assumed, id);
                given = ~ismissing(T.source_url(k)) && strlength(T.source_url(k)) > 0;
                tc.verifyNotEqual(given, assumed, id);
                if given
                    tc.verifyTrue(startsWith(T.source_url(k), 'https://'), id);
                    tc.verifyNotEmpty(regexp(T.read_date(k), '^\d{4}-\d\d-\d\d$', 'once'), id);
                end
                tc.verifyEqual(gbd.cad.oil.size(id), T.value(k));
            end
            tc.verifyError(@() gbd.cad.oil.size('nail'), 'gbd:cad:oil:size');
        end

        function testFast(tc)
            [~, P, lube] = oilCase(tc, 'M2');
            tc.verifyLessThan(timeit(@() gbd.cad.oil.system(P, lube)), 40);    % only a runaway trips it
        end
    end
end

% ---------------------------------------------------------------- helpers

function X = oilLineOf(path)
X = zeros(0, 3);
if ~isempty(path)
    X = oilLine(path, zeros(1, size(path, 1)), 1);
end
end

function g = toTurning(P, X)
% The distance of points to every part that turns, from its turned profile; planets, pins,
% rollers and posts by the ring they sweep.
g = Inf(size(X, 1), 1);
for p = P.parts
    if any(strcmp(p.kind, {'housing', 'ring', 'liner', 'retainer'})) || startsWith(p.id, 'brg_')
        continue
    end
    for i = p.instances
        r = hypot(X(:, 1) - i.t(1), X(:, 2) - i.t(2));
        z = X(:, 3) - i.t(3);
        shapes = {};
        if startsWith(p.id, 'planet')
            r = hypot(X(:, 1), X(:, 2));
            q = vertcat(p.profile.p);
            R = norm(i.t(1:2)) + max(q(:, 1));
            shapes = {[0 min(q(:, 2)); R min(q(:, 2)); R max(q(:, 2)); 0 max(q(:, 2))]};
        else
            for f = p.features
                if strcmp(f.type, 'Shaft')
                    q = cat(3, f.args.profile.p);
                    shapes{end + 1} = squeeze(q(1, :, :)).'; %#ok<AGROW>
                elseif strcmp(f.type, 'Pad')
                    q = vertcat(f.args.outline.p);
                    R = max(hypot(q(:, 1), q(:, 2)));
                    shapes{end + 1} = [0 f.args.z0; R f.args.z0; R f.args.z1; 0 f.args.z1]; %#ok<AGROW>
                end
            end
        end
        for s = shapes
            q = s{1};
            d = Inf(size(r));
            for k = 1:size(q, 1)
                a = q(k, :);
                u = q(mod(k, size(q, 1)) + 1, :) - a;
                t = min(max(((r - a(1)) * u(1) + (z - a(2)) * u(2)) / max(u * u.', eps), 0), 1);
                d = min(d, hypot(r - a(1) - t * u(1), z - a(2) - t * u(2)));
            end
            d(inpolygon(r, z, q(:, 1), q(:, 2))) = 0;
            g = min(g, d);
        end
    end
end
end

function [T, u] = pitchPoints(P, stage, planetary)
% The pitch points of a stage and the unit vectors along its lines of centres.
g = P.parts(arrayfun(@(p) ~isempty(p.gear) && ~p.gear.internal && p.group == stage, P.parts));
[T, u] = deal(zeros(0, 2));
a = g(1);
b = g(strcmp({g.id}, a.gear.mate));
if planetary
    [a, b] = deal(g(startsWith({g.id}, 'sun')), g(startsWith({g.id}, 'planet')));
end
for i = a.instances
    for j = b.instances
        v = j.t(1:2) - i.t(1:2);
        if abs(norm(v) - (a.gear.d + b.gear.d) / 2) < 0.2
            u(end + 1, :) = v / norm(v); %#ok<AGROW>
            T(end + 1, :) = i.t(1:2) + a.gear.d / 2 * u(end, :); %#ok<AGROW>
        end
    end
end
end

function holdCarrier(tc, P, b)
% The drillings of a carrier stay in its plates, its hub and its posts, clear of the pins.
c = P.parts(strcmp({P.parts.id}, b.id));
z0 = c.instances(1).t(3);
of = @(name) c.params(strcmp({c.params.name}, name)).value;
pin = P.parts(startsWith({P.parts.id}, 'planet_pin') & endsWith({P.parts.id}, regexprep(b.id, '^carrier', '')));
for q = b.drills(strcmp({b.drills.in}, b.id))
    X = oilLine([q.from; q.to], [], 0.5);
    X = X(2:end - 1, :);                                   % its ends lie on the skin
    if isempty(X)
        continue
    end
    X(:, 3) = X(:, 3) - z0;
    solid = c;
    solid.features = c.features(~startsWith({c.features.name}, 'PinHole'));
    inJet = abs(q.d_mm - 6) < 1e-9;                        % the seat of a jet opens into the gap
    if ~inJet
        tc.verifyTrue(all(partHolds(solid, X, -1e-6)), b.id);
    end
    if abs(q.from(3) - q.to(3)) < 1e-9 && ~inJet && of('plate_t') > 0 && q.from(3) - z0 < of('plate_t')
        tc.verifyGreaterThanOrEqual(min(q.from(3) - z0, of('plate_t') - q.from(3) + z0) - q.d_mm / 2, 1.4, b.id);
    end
    % beside the pins, between their end faces; the hub lies in front of them
    X = X(X(:, 3) + z0 > b.pins.z0 - q.d_mm / 2 - 1 & X(:, 3) + z0 < b.pins.z1 + q.d_mm / 2 + 1, :);
    if ~isempty(X)
        own = min(arrayfun(@(i) min(hypot(X(:, 1) - i.t(1), X(:, 2) - i.t(2))), pin.instances));
        tc.verifyGreaterThanOrEqual(own, of('d_pin') / 2 - 0.55, b.id);
    end
end
end

function outline = widest(P, name)
% The largest 'Shell' or 'Cavity' of the housing.
best = 0;
for p = P.parts(strcmp({P.parts.kind}, 'housing'))
    for f = p.features(startsWith({p.features.name}, name))
        A = gbd.cad.profileArea(f.args.outline);
        if A > best
            [best, outline] = deal(A, f.args.outline);
        end
    end
end
end

function tf = meet(a, b, tol)
% Whether two straight pieces touch at an end of one of them.
tf = min([toLine(a(1:3), b), toLine(a(4:6), b), toLine(b(1:3), a), toLine(b(4:6), a)]) < tol;
end

function d = toLine(x, b)
u = b(4:6) - b(1:3);
t = 0;
if any(u)
    t = min(max((x - b(1:3)) * u.' / (u * u.'), 0), 1);
end
d = norm(x - b(1:3) - t * u);
end

function v = valueOf(out, id)
v = [out.rows(strcmp({out.rows.id}, id)).value];
end
