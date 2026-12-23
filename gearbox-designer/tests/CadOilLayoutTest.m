classdef CadOilLayoutTest < matlab.unittest.TestCase
    %CADOILLAYOUTTEST The layout of the oil system (gbd.cad.oil.system) of every architecture,
    %   with roller and with plain planet bearings.
    %
    %   The places are checked against the part plan with geometry of the tests' own: distances
    %   to the profiles of the parts, pitch points from the axes of the gears, the lowest
    %   point of the housing from points on its outline.

    properties (TestParameter)
        code = {'M0', 'M1', 'M2', 'M3', 'M4', 'M1p', 'M2p', 'M4p'}
    end

    methods (Test)
        function testNothingIsLeftDry(tc, code)
            [Y, P, ~, res] = oilCase(tc, code);
            D = gbd.arch.parts(res);
            keys = [{D.meshes.key}, {D.bearings.key}, {D.planetary.key}];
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
            % every single bearing has a jet that ends at its outer ring, within its width
            J = [Y.branches.jets];
            at = vertcat(J.at);
            for p = P.parts(startsWith({P.parts.id}, 'brg_'))
                for i = p.instances
                    r = hypot(at(:, 1) - i.t(1), at(:, 2) - i.t(2));
                    on = abs(r - p.bearing.D / 2) < 1e-6 & at(:, 3) > i.t(3) & at(:, 3) < i.t(3) + p.bearing.B;
                    tc.verifyGreaterThanOrEqual(nnz(on), 1, i.name);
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
            tc.verifyFalse(any(startsWith({Y.findings.code}, 'no_')), strjoin({Y.findings.code}, ', '));
            tc.verifyTrue(any(strcmp({Y.findings.code}, 'default_inputs')));
        end

        function testRoutesClearTheTurningParts(tc, code)
            [Y, P] = oilCase(tc, code);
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

        function testJetsPointAtTheirTarget(tc, code)
            [Y, P] = oilCase(tc, code);
            seen = 0;
            for b = Y.branches
                for j = b.jets
                    tc.verifyEqual(norm(j.aim), 1, 'AbsTol', 1e-9);
                    tc.verifyEqual(j.aim(3), 0);
                    if ~startsWith(j.serves, 'stage')
                        continue                           % a bearing: towards its axis, below
                    end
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
            for p = P.parts(startsWith({P.parts.id}, 'brg_'))
                J = [Y.branches.jets];
                J = J(~startsWith({J.serves}, 'stage'));
                for i = p.instances
                    hits = arrayfun(@(j) abs(norm(j.at(1:2) + p.bearing.D / 2 * j.aim(1:2) - i.t(1:2))) < 1e-6, J);
                    tc.verifyTrue(any(hits), i.name);
                end
            end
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
                h = P.parts(strcmp({P.parts.id}, 'housing_rear'));
                xy = outlinePoints(h.features(strcmp({h.features.name}, 'Shell')).args.outline);
                for dir = [0 0 1 0.4; -1 1 0 -1]
                    Y = gbd.cad.oil.system(P, lube, struct('down', dir.'));
                    depth = xy * dir / norm(dir);
                    for kind = {'scavenge', 'chip', 'drain'}
                        q = Y.ports(strcmp({Y.ports.kind}, kind{1}));
                        tc.verifyEqual(numel(q), 2 - strcmp(kind{1}, 'drain'), kind{1});
                        for i = q
                            tc.verifyEqual(i.at(1:2) * dir / norm(dir), max(depth), 'AbsTol', 0.02);
                            tc.verifyEqual(i.dir, [dir.' / norm(dir), 0], 'AbsTol', 1e-12);
                        end
                    end
                    air = Y.ports(strcmp({Y.ports.kind}, 'breather'));
                    tc.verifyEqual(air.at(1:2) * dir / norm(dir), min(depth), 'AbsTol', 0.02);
                    % one outlet before the first inner wall, one behind the last
                    z = arrayfun(@(i) i.at(3), Y.ports(strcmp({Y.ports.kind}, 'scavenge')));
                    inner = P.layout.walls(~ismember({P.layout.walls.name}, {'rear', 'front'}));
                    tc.verifyLessThan(min(z), min([inner.z]));
                    tc.verifyGreaterThan(max(z), max([inner.z]));
                end
            end
            tc.verifyError(@() gbd.cad.oil.down(h.features(1).args.outline, [0 0]), 'gbd:cad:oil:down');
        end

        function testInnerWallsLetTheOilThrough(tc, code)
            [Y, P, lube] = oilCase(tc, code);
            inner = P.layout.walls(~ismember({P.layout.walls.name}, {'rear', 'front'}));
            tc.verifyEqual(numel(Y.windows), numel(inner));
            h = P.parts(strcmp({P.parts.id}, 'housing_rear'));
            cavity = polyshape(outlinePoints(h.features(strcmp({h.features.name}, 'Cavity')).args.outline));
            [~, y] = boundingbox(cavity);
            for w = Y.windows
                hole = polyshape(outlinePoints(w.outline));
                tc.verifyEqual(area(hole), w.area_mm2, 'RelTol', 2e-3, w.wall);
                [~, yh] = boundingbox(hole);
                tc.verifyEqual(yh(1), y(1), 'AbsTol', 0.02, w.wall);         % down to the bottom
                tc.verifyLessThan(area(subtract(hole, cavity)), 0.02 * w.area_mm2);
                k = find(abs([inner.z] - (w.z0 + w.z1) / 2) < 1e-6);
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
                tc.verifyTrue(w.area_mm2 >= w.need_mm2 - 1e-6 || small);
            end
            if strcmp(code, 'M1')
                % by hand: the gear of 235.9 mm turns 134.45 - 117.95 mm above the bottom, less
                % 2 mm; Q = 0.6 A sqrt(2 g H)
                gear = P.parts(strcmp({P.parts.id}, 'gear')).gear;
                H = (-y(1) - gear.da / 2 - 2) * 1e-3;
                tc.verifyEqual(Y.windows(1).need_mm2, lube.Q_jets / 6e4 / (0.6 * sqrt(2 * 9.81 * H)) * 1e6, 'RelTol', 1e-3);
            end
        end

        function testDrillsStayInTheWall(tc, code)
            [Y, P] = oilCase(tc, code);
            seats = zeros(0, 5);
            ends = zeros(0, 2);
            for p = P.parts(strcmp({P.parts.kind}, 'housing'))
                a = p.features(strcmp({p.features.name}, 'Shell')).args;
                ends(end + 1, :) = [a.z0, a.z1]; %#ok<AGROW>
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
                            g = hypot(max(hypot(X(:, 1) - s(1), X(:, 2) - s(2)) - s(5), 0), ...
                                max(max(s(3) - X(:, 3), X(:, 3) - s(4)), 0));
                            tc.verifyGreaterThanOrEqual(min(g) - q.d_mm / 2, 5 - 1e-6, b.id);
                        end
                        joint = P.layout.joint;
                        tc.verifyEqual(q.in, ['housing_' pick(mean([q.from(3), q.to(3)]) < joint)]);
                    end
                end
                % where it leaves the housing, a wall of material to the joint too: no rib can
                % stand there on the side of the other half
                out = b.drills(1);
                joints = intersect(round(ends(:, 1), 6), round(ends(:, 2), 6));
                tc.verifyNumElements(joints, 1);
                tc.verifyGreaterThanOrEqual(abs(out.from(3) - joints) - out.d_mm / 2, 5 - 1e-6, b.id);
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

        function testEveryJetHangsOnItsTube(tc, code)
            % tube, drillings and jets touch each other from end to end
            Y = oilCase(tc, code);
            for b = Y.branches
                bars = zeros(0, 6);
                for q = b.drills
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
                            touch = b.pins.bore / 2 + 1e-6;               % up to the axis of the pin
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
            [Y, ~, lube, res] = oilCase(tc, code);
            S = gbd.calc.lube.spec();
            in = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
            [set, parts] = gbd.calc.lube.designSets(res);
            for f = fieldnames(set.values).'
                in.(f{1}) = set.values.(f{1});
            end
            out = gbd.calc.lube.compute(in);
            at = @(id) valueOf(out, id);
            J = [Y.branches.jets];
            for k = 1:numel(parts)
                own = J(strcmp({J.serves}, parts{k}));
                tc.verifyEqual(numel(own), at(sprintf('z_%d', k)), parts{k});
                d = [at(sprintf('d_%d', k)), at(sprintf('din_%d', k)), at(sprintf('dout_%d', k))];
                tc.verifyEqual(unique(round([own.d_mm], 9)), unique(round(d, 9)), parts{k});
                tc.verifyEqual(sum([own.nom_Lmin]), at(sprintf('Q_%d', k)), 'RelTol', 1e-9, parts{k});
            end
            tc.verifyEqual([lube.Q_jets, lube.Q_pump, lube.V_tank], [at('Q_jets'), at('Q_pump'), at('V_tank')]);
            tc.verifyEqual(sum([J.nom_Lmin]), at('Q_jets'), 'RelTol', 1e-9);
            % no tube is faster than 4 m/s
            for b = Y.branches
                v = sum([b.jets.nom_Lmin]) / 6e4 / (pi / 4 * (b.bore_mm * 1e-3)^2);
                tc.verifyLessThanOrEqual(v, 4 + 1e-9, b.id);
            end
        end

        function testTheCircuitTakesTheBranches(tc, code)
            % the pressures of the layout: every jet gets the flow its heat asks for
            [Y, ~, lube] = oilCase(tc, code);
            op = struct('Q_pump', lube.Q_pump, 'p_set', lube.in.dpjet_kPa + 150, 'oil', lube.in.lube_oil, 'T_C', lube.in.Tin_C);
            S = gbd.calc.lube.circuit(Y.branches, op);
            tc.verifyEqual(height(S.jets), sum(arrayfun(@(b) numel(b.jets), Y.branches)));
            tc.verifyEqual(S.p_manifold, op.p_set, 'RelTol', 1e-9);
            tc.verifyGreaterThan(min(S.jets.Q ./ S.jets.need), 1);
        end

        function testNoRoomIsAFinding(tc)
            [Y, P, lube] = oilCase(tc, 'M1');
            many = lube;
            k = strcmp({lube.items.part}, 'prop_roller_in');
            many.items(k).n_side = 12;
            Z = gbd.cad.oil.system(P, many);
            tc.verifyTrue(all(ismember({'no_room_bearing', 'dry'}, {Z.findings.code})));
            tc.verifyEqual(Z.fed(strcmp({Z.fed.part}, 'prop_roller_in')).how, 'none');
            tc.verifyEqual(numel(Z.branches), numel(Y.branches) - 1);
            % a carrier without posts leaves the teeth of the sun dry, not the planets
            bare = P;
            c = strcmp({P.parts.id}, 'carrier');
            bare.parts(c).params = P.parts(c).params(~startsWith({P.parts(c).params.name}, 'post'));
            Z = gbd.cad.oil.system(bare, lube);
            tc.verifyTrue(all(ismember({'no_post', 'dry'}, {Z.findings.code})));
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
            tc.verifyLessThan(timeit(@() gbd.cad.oil.system(P, lube)), 4);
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
    if any(strcmp(p.kind, {'housing', 'ring'})) || startsWith(p.id, 'brg_')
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

function s = pick(rear)
s = 'front';
if rear
    s = 'rear';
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

function xy = outlinePoints(seg)
xy = zeros(0, 2);
for e = reshape(seg, 1, [])
    xy(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - e.c;
        t = atan2d(v(:, 2), v(:, 1));
        sense = 2 * e.ccw - 1;
        turn = mod(sense * diff(t), 360);
        turn = turn + 360 * (turn < 1e-9);
        t = t(1) + sense * (0.25:0.25:turn - 0.01).';
        xy = [xy; e.c + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
end
end
