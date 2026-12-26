classdef GearBodyTest < matlab.unittest.TestCase
%GEARBODYTEST The vibration of gear bodies (gbd.calc.gearbody). The natural frequencies against
%   published plates (Leissa, NASA SP-160, Table 2.30) and against closed forms of a thin ring, at
%   rest and turning. A gear of a library engine against the PDE Toolbox, its teeth drawn one by one.
%   Then the push of the teeth, the frequencies at which a gear feels it, and the verdicts.

    properties (Constant)
        STEEL = struct('E', 206e3, 'nu', 0.3, 'rho', 7850)
        ENGINE = 'ct7_9'
    end

    methods (Test)
        function testPublishedPlates(tc)
            % clamped inside, free outside: rows inner over outer radius 0.1, 0.3 and 0.5, columns 0 to
            % 3 nodal diameters. The two values of one diameter at the small holes are left out: the
            % table has them from a rough solution, and later ones lie above them
            known = [4.23 NaN 5.62 12.4; 6.66 NaN 7.96 13.27; 13.0 13.3 14.7 18.5];
            holes = [0.1 0.3 0.5];
            [a, h] = deal(200, 2);
            D = tc.STEEL.E * 1e6 * (h / 1000)^3 / (12 * (1 - tc.STEEL.nu^2));
            scale = 2 * pi * (a / 1000)^2 * sqrt(tc.STEEL.rho * h / 1000 / D);
            for i = 1:3
                M = gbd.calc.gearbody.modes(tc.body([holes(i) * a, a, h / 2, h / 2], true), 0:3, 1e4);
                for d = 0:3
                    f = [M([M.D] == d & [M.axial]).f];
                    if ~isnan(known(i, d + 1))
                        tc.verifyEqual(scale * f(1), known(i, d + 1), 'RelTol', 0.016, sprintf('%g, %d', holes(i), d));
                    end
                end
            end
        end

        function testThinRing(tc)
            % a thin ring in its plane, its middle line does not stretch: natural frequency, stiffening
            % by turning, Coriolis share, movement of its edge and stress in one vibration
            [R, t, b] = deal(0.1, 0.004, 0.02);
            m = tc.STEEL.rho * b * t;
            EI = tc.STEEL.E * 1e6 * b * t^3 / 12;
            body = tc.body([98 102 10 10], false);
            for n = 2:4
                M = gbd.calc.gearbody.modes(body, n, 1e4);
                M = M(find(~[M.axial], 1));
                f = n * (n^2 - 1) / sqrt(n^2 + 1) * sqrt(EI / (m * R^4)) / (2 * pi);
                tc.verifyEqual(M.f, f, 'RelTol', 5e-3);
                tc.verifyEqual(M.B, (n^2 * (n^2 - 1)^2 - 4 * n^2) / (n^2 + 1)^2, 'RelTol', 5e-3);
                tc.verifyEqual(M.g, -2 * n / (n^2 + 1), 'RelTol', 5e-3);
                u = 1 / sqrt(pi * m * R * (1 + 1 / n^2));  % modal mass 1 kg
                bow = 1 - tc.STEEL.nu * (n^2 - 1) * b^2 / (24 * R^2);     % it also curves across its width
                tc.verifyEqual(abs(M.push(1, 1)), u * bow, 'RelTol', 5e-3);
                edge = u / n * abs(1 - (n^2 - 1) * t / 2 / R);     % the outer face leans with the middle line
                tc.verifyEqual(abs(M.push(1, 2)), edge, 'RelTol', 0.03);
                s = 1e-6 * tc.STEEL.E * 1e6 * t / 2 * (n^2 - 1) * u / R^2;
                tc.verifyEqual(max(M.sa), s, 'RelTol', 0.05);
                spin = 300 / (2 * pi);
                way = gbd.calc.gearbody.waveAt(M, spin, 1) - gbd.calc.gearbody.waveAt(M, spin, -1);
                tc.verifyEqual(way, 2 * M.g * spin, 'RelTol', 1e-9);
            end
        end

        function testFeetOfTheTeeth(tc)
            % how deep a tooth takes part when its rim is stretched along the pitch or sheared along the
            % axis: a square mesh of one pitch, the thickness squared over the pitch times 0.071 or 0.165
            for w = [0.4 0.6]
                [coarse, fine] = deal(footDepth(w, 20), footDepth(w, 40));
                tc.verifyEqual(2 * fine - coarse, [0.071 0.165] * w^2, 'RelTol', 0.06);
            end
        end

        function testConicalWebAndTeeth(tc)
            % the mass comes back from the matrices, also with a conical web and with teeth
            seg = [30 50 20 20; 50 90 8 4; 90 100 20 20; 100 106 20 20];
            body = tc.body(seg, false);
            body.teeth = 4;
            body.fill = 0.5;
            M = gbd.calc.gearbody.modes(body, 2, 1e5);
            tc.verifyGreaterThan(numel(M), 2);
            stiff = tc.body([30 50 20 20; 50 90 8 8; 90 100 20 20; 100 106 20 20], false);
            [stiff.teeth, stiff.fill] = deal(4, 0.5);
            S = gbd.calc.gearbody.modes(stiff, 2, 1e5);
            tc.verifyGreaterThan(S(1).f, M(1).f);
        end

        function testAGearAgainstTheToolbox(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            release = onCleanup(@() gbd.calc.shared.toolbox('pde', []));
            res = cachedRun(gbd.accept.inputsOf(tc.ENGINE));
            plan = gbd.cad.partPlan(res, struct());
            R = gbd.calc.gearbody.compute(res, plan.parts);
            k = find(arrayfun(@(g) ~isempty(g.body.web), R.gears), 1);
            if isempty(k)
                [~, k] = max(arrayfun(@(g) g.body.seg(end, 2), R.gears));
            end
            b = R.gears(k).body;
            z = R.gears(k).E(1).z;
            [f, waves, axial] = toolboxModes(b, z, 40);
            n = 0;
            for i = 1:numel(f)
                if waves(i) > 6 || waves(i) == 1 && ~b.held
                    continue
                end
                M = gbd.calc.gearbody.modes(b, waves(i), 1.3 * f(end));
                same = [M([M.axial] == axial(i)).f];
                [~, j] = min(abs(same - f(i)));
                fprintf('%s %s: %d waves, axial %d: toolbox %.0f Hz, app %.0f Hz (%.1f %%)\n', tc.ENGINE, ...
                    R.gears(k).id, waves(i), axial(i), f(i), same(j), 100 * (same(j) / f(i) - 1));
                tc.verifyEqual(same(j), f(i), 'RelTol', 0.05);
                n = n + 1;
            end
            tc.verifyGreaterThan(n, 5);
        end

        function testWhatTheGearFeels(tc)
            % the force that stands still: k z - D times the turning for the wave with it, k z + D against it
            [M, K, body, E] = tc.ring(2);
            X = gbd.calc.gearbody.crossings(M(1), K, body, E, [0.9 1.03]);
            tc.verifyEqual(sort([X.k]), [1 1 2 2]);
            for x = X
                tc.verifyEqual(x.f_force / ((x.k * E.z - x.way * 2) * E.n / 60), min(max(x.at, 0.9), 1.03), 'RelTol', 1e-6);
            end
            tc.verifyEqual(issorted([X.away]), true);
            % a gear whose speed is chosen to meet a mode has it in its range
            E.n = M(1).f * 60 / (E.z - 2);
            E.spin = 0;
            X = gbd.calc.gearbody.crossings(M(1), K, body, E, [0.9 1.03]);
            tc.verifyEqual([X(1).away, X(1).k, X(1).way], [0 1 1]);
            tc.verifyEqual(X(1).at, 1, 'AbsTol', 1e-9);
        end

        function testThePushOfThePlanets(tc)
            [M, K, body, E] = tc.ring(2);
            one = gbd.calc.gearbody.response(M(1), K, body, E, 48, 0, 1);
            [E.N, E.rest] = deal(4, 0.1);
            [together, s4] = gbd.calc.gearbody.response(M(1), K, body, E, 48, 0, 1);
            [apart, s1] = gbd.calc.gearbody.response(M(1), K, body, E, 50, 0, 1);
            tc.verifyLessThan(together, one);
            tc.verifyGreaterThan(apart, one);
            tc.verifyEqual(s4 / s1, 4 / (0.1 * 4 / 3), 'RelTol', 1e-9);
            % in resonance: force over twice the damping times the stiffness of the mode, half of it per wave
            m = M(1);
            q = 0.5 * 4 * E.F * hypot(m.push(1, 1) * E.tan_a, m.push(1, 2)) / (2 * 0.0011 * (2 * pi * m.f)^2);
            tc.verifyEqual(s4, q * max(m.sa), 'RelTol', 1e-9);
            % away from it the movement is small
            [~, s] = gbd.calc.gearbody.response(m, K, body, E, 48, 0, 0.5);
            tc.verifyEqual(s / s4, 2 * 0.0011 / 0.75, 'RelTol', 1e-3);
        end

        function testWorstAndMostLikelyCase(tc)
            % nothing but the push stresses this ring, so the safety goes with damping over push
            [M, K, body, E] = tc.ring(2);
            E.spin = 0;
            X = gbd.calc.gearbody.crossings(M(1), K, body, E, [0.9 1.03]);
            share = [1 0.3];
            tc.verifyEqual([X.best] ./ [X.safety], 0.02 / 0.0011 ./ share([X.k]), 'RelTol', 1e-9);
            % a push that breaks it only with the damping of a gear at rest leaves the verdict open
            E.n = M(1).f * 60 / (E.z - 2);
            wall = struct('body', body, 'E', E);
            judged = @(F) gbd.calc.gearbody.judge(setfield(wall, 'E', setfield(E, 'F', F)), [0.9 1.03], 10, 1.5);
            g = judged(E.F);
            inside = E.F * min([g.X([g.X.away] == 0).safety]) / 1.5;      % the push that just stands there
            tc.verifyEqual(judged(0.9 * E.F * g.safety / 1.5).state, 'pass');
            tc.verifyEqual(judged(2 * inside).state, 'unsure');
            tc.verifyEqual(judged(100 * inside).state, 'finding');
            % and the damping the row names is just enough
            h = judged(2 * inside);
            tc.verifyEqual(h.damping, 0.0011 * 1.5 / h.safety, 'RelTol', 1e-3);
        end

        function testVerdictsOfADesign(tc)
            res = designCase('M0');
            plan = gbd.cad.partPlan(res, struct());
            R = gbd.calc.gearbody.compute(res, plan.parts);
            tc.verifyEqual({R.gears.id}, {'pinion', 'gear'});
            tc.verifyEqual(R.range(2), 1.03 * max(1, res.R.in.n_cont_max), 'RelTol', 1e-12);
            for g = R.gears
                p = plan.parts(g.part);
                tc.verifyEqual(g.E.z, p.gear(1).z);
                tc.verifyTrue(any(strcmp(g.state, {'pass', 'near', 'unsure', 'finding'})));
                tc.verifyEqual(isnan(g.damping), strcmp(g.state, 'pass'));
                tc.verifyTrue(g.E.second >= 0 && g.E.second <= 1);
                close = [g.X.away] < R.need;
                tc.verifyEqual(g.safety, min([g.X(close).safety, Inf]));
                inside = [g.X.away] == 0;
                tc.verifyEqual(strcmp(g.state, 'finding'), any(inside & [g.X.best] < R.safe));
                tc.verifyTrue(all([g.X.best] >= [g.X.safety]));
                tc.verifyEqual(strcmp(g.state, 'pass'), ~any(close & [g.X.safety] < R.safe));
            end
            wheel = R.gears(2);
            tc.verifyEqual(wheel.body.mass, plan.parts(wheel.part).mass_kg, 'RelTol', 0.05);
        end

        function testCuresOfAHarmfulResonance(tc)
            % a wheel pushed harder until a resonance harms it: every cure is judged again and holds
            res = designCase('M0');
            plan = gbd.cad.partPlan(res, struct());
            R = gbd.calc.gearbody.compute(res, plan.parts);
            g = R.gears(2);
            while strcmp(g.state, 'pass') && g.E.F < 1e6
                g.E.F = 1.25 * g.E.F;
                g = gbd.calc.gearbody.judge(g, R.range, R.need, R.safe);
            end
            C = gbd.calc.gearbody.cures(g, R);
            tc.verifyNotEmpty(C);
            tc.verifyTrue(all([C.safety] >= R.safe));
            tc.verifyTrue(all([C.mass_kg] >= 0));
            for c = C
                tc.verifyNotEmpty(regexp(c.text_tr, '\d', 'once'), c.id);
                tc.verifyNotEmpty(regexp(c.text_en, '\d', 'once'), c.id);
            end
            web = C(strcmp({C.id}, 'web'));
            if ~isempty(web)                                  % the mass of the added disc by hand
                [b, t] = deal(g.body, g.body.web);
                tc.verifyEqual(web.mass_kg, pi * (t(2)^2 - t(1)^2) * (web.size - t(3)) * b.rho * 1e-9, 'RelTol', 0.02);
            end
            tc.verifyEmpty(gbd.calc.gearbody.cures(setfield(g, 'state', 'pass'), R)); %#ok<SFLD>
        end

        function testTheRowOfTheFullCheck(tc)
            res = designCase('M0');
            plan = gbd.cad.partPlan(res, struct());
            x = gbd.audit.gearRows(res, plan.parts);
            tc.verifyEqual({x.id}, {'gear_modes', 'gear_modes'});
            tc.verifyEqual([x.limit], res.R.in.nf_min * [1 1]);
            for y = x
                for lang = {'tr', 'en'}
                    s = [y.(['reason_' lang{1}]) y.(['detail_' lang{1}])];
                    tc.verifyFalse(contains(s, {'NaN', 'Inf', '%s', 'audit_'}), s);
                    tc.verifyEqual(count(s, '<svg'), count(s, '</svg>'));
                end
            end
            wheel = x(2);
            tc.verifySubstring(wheel.detail_tr, '<svg');
            for y = x                                           % the row of one gear lists all of them
                tc.verifyTrue(all(contains(y.detail_tr, strcat('<td>', {x.part_tr}, '</td>'))));
                tc.verifySubstring(y.detail_en, 'Lightest remedy');
            end
            tc.verifySubstring(wheel.detail_en, 'Frequency, kHz');
            tc.verifyFalse(contains(wheel.detail_en, {'planet_rim_m', 'ring_rim_m'}), 'it has neither planets nor a ring');
            R = gbd.calc.gearbody.compute(res, plan.parts);
            tc.verifyEqual(contains(wheel.detail_en, 'data-in="web_ratio"'), any(arrayfun(@(g) ~isempty(g.body.web), R.gears)));
        end

        function testTheLightestRemedyIsAdvised(tc)
            % the wheel of the idler shaft: a damping ring is lighter than a thicker web, so the row names the
            % ring and the field of the web keeps the present value
            res = designCase('M3');
            plan = gbd.cad.partPlan(res, struct());
            R = gbd.calc.gearbody.compute(res, plan.parts);
            i = find(strcmp({R.gears.id}, 'idler_gear'));
            C = gbd.calc.gearbody.cures(R.gears(i), R);
            tc.assertTrue(all(ismember({'web', 'ring'}, {C.id})));
            [web, ring] = deal(C(strcmp({C.id}, 'web')), C(strcmp({C.id}, 'ring')));
            tc.assertLessThan(ring.mass_kg, web.mass_kg);
            y = gbd.audit.gearRows(res, plan.parts);
            tc.verifySubstring(y(i).reason_en, 'a damping ring of');
            tc.verifySubstring(y(i).detail_en, web.text_en);
            v = regexp(y(i).detail_en, 'data-in="web_ratio"[^>]*value="([\d.]+)"', 'tokens', 'once');
            tc.verifyEqual(str2double(v{1}), gbd.arch.gearBody(res.R.in).web_ratio, 'AbsTol', 5e-4);
        end
    end

    methods
        function b = body(tc, seg, held)
            b = struct('seg', seg, 'teeth', 0, 'fill', 1, 'E', tc.STEEL.E, 'nu', tc.STEEL.nu, 'rho', tc.STEEL.rho, 'held', held, 'mode', 'free', ...
                'web', [], 'slender', 1);
        end

        function [M, K, b, E] = ring(tc, waves)
            b = tc.body([95 105 10 10], false);
            [b.Rm, b.Se, b.Kf, b.Kfs] = deal(1200, 300, 2, 1.6);
            [M, K] = gbd.calc.gearbody.modes(b, waves, 5e4);
            M = M(~[M.axial]);
            E = struct('z', 50, 'n', 1000, 'spin', 1000, 'N', 1, 'F', 1000, 'tan_a', tand(20), 'tan_b', 0, 'off', 0, ...
                'T', 0, 'rest', 0, 'second', 0.3);
        end
    end
end

function [f, waves, axial] = toolboxModes(b, z, count)
% The lowest modes of the gear b with z teeth, each tooth a block of its own, from matrices of the
% toolbox: natural frequency [Hz], waves around the root circle, and whether they move along the axis.
[X, T, at] = turned(b, z);
model = createpde('structural', 'modal-solid');
geometryFromMesh(model, X / 1000, T);
structuralProperties(model, 'YoungsModulus', b.E * 1e6, 'PoissonsRatio', b.nu, 'MassDensity', b.rho);
Q = assembleFEMatrices(model, 'KM');
Y = model.Mesh.Nodes * 1000;
n = size(Y, 2);
r = hypot(Y(1, :), Y(2, :));
free = true(1, n);
if b.held
    free = r > b.seg(1, 1) + 1e-6;
end
a = find([free, free, free]);
K = (Q.K(a, a) + Q.K(a, a)') / 2;
M = (Q.M(a, a) + Q.M(a, a)') / 2;
[V, L] = eigs(K + 1e4 * M, M, count, 'smallestabs');
[lam, k] = sort(real(diag(L)) - 1e4);
V = V(:, k);
f = sqrt(max(lam, 0)).' / (2 * pi);
u = zeros(3 * n, count);
u(a, :) = V;
on = find(abs(r - at) < 1e-6 & abs(Y(3, :)) < 1e-6);
[angle, k] = sort(atan2(Y(2, on), Y(1, on)));
on = on(k);
[waves, axial] = deal(zeros(1, count), false(1, count));
for i = 1:count
    ur = cos(angle).' .* u(on, i) + sin(angle).' .* u(n + on, i);
    uz = u(2 * n + on, i);
    axial(i) = norm(uz) > norm(ur);
    if axial(i)
        ur = uz;
    end
    c = abs(exp(-1i * (0:20).' * angle) * ur);
    c(1) = c(1) / 2;
    [~, j] = max(c);
    waves(i) = j - 1;
end
keep = f > 20;
[f, waves, axial] = deal(f(keep), waves(keep), axial(keep));
end

function [X, T, at] = turned(b, z)
% The section of b turned about the axis as tetrahedra of ten nodes [mm]. The row with the teeth is
% kept over the share of a pitch that is metal, so every tooth is a block.
levels = unique(round([-b.seg(:, 3); b.seg(:, 3); -b.seg(:, 4); b.seg(:, 4); 0], 6)).';
seg = b.seg;
r = [];
of = [];
for i = 1:size(seg, 1)
    m = max(1, ceil((seg(i, 2) - seg(i, 1)) / 12));
    r = [r, seg(i, 1) + (seg(i, 2) - seg(i, 1)) * (0:m - 1) / m]; %#ok<AGROW>
    of = [of, i * ones(1, m)]; %#ok<AGROW>
end
r(end + 1) = seg(end, 2);
at = seg(b.teeth, 1 + (b.teeth == 1));
turn = 2 * pi / z * reshape([0; b.fill] + (0:z - 1), 1, []);
turn(end + 1) = 2 * pi;
[nr, nz, nt] = deal(numel(r) - 1, numel(levels) - 1, 2 * z);
C = zeros(0, 8);
P = zeros(0, 3);
id = @(i, j, k) i + (nr + 1) * (j - 1) + (nr + 1) * (nz + 1) * mod(k - 1, nt);
[I, J, L] = ndgrid(1:nr + 1, 1:nz + 1, 1:nt);
P(id(I(:), J(:), L(:)), :) = [r(I(:)).', turn(L(:)).', levels(J(:)).'];
for k = 1:nt
    for i = 1:nr
        if of(i) == b.teeth && mod(k, 2) == 0
            continue
        end
        for j = 1:nz
            if max(abs(levels(j:j + 1))) <= max(seg(of(i), 3:4)) + 1e-6
                C(end + 1, :) = [id(i, j, k), id(i + 1, j, k), id(i + 1, j, k + 1), id(i, j, k + 1), ...
                    id(i, j + 1, k), id(i + 1, j + 1, k), id(i + 1, j + 1, k + 1), id(i, j + 1, k + 1)]; %#ok<AGROW>
            end
        end
    end
end
six = [1 2 3 7; 1 3 4 7; 1 4 8 7; 1 8 5 7; 1 5 6 7; 1 6 2 7];   % a box as six tetrahedra around its diagonal
T4 = zeros(0, 4);
for q = 1:6
    T4 = [T4; C(:, six(q, :))]; %#ok<AGROW>
end
edges = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
A = [reshape(T4(:, edges(:, 1)), [], 1), reshape(T4(:, edges(:, 2)), [], 1)];
[U, ~, back] = unique(sort(A, 2), 'rows');
[p, q] = deal(P(U(:, 1), :), P(U(:, 2), :));
over = abs(p(:, 2) - q(:, 2)) > pi;                    % an edge over the start of the turn
q(over, 2) = q(over, 2) + 2 * pi * sign(p(over, 2) - q(over, 2));
P = [P; (p + q) / 2];
T = [T4, numel(I) + reshape(back, [], 6)];
used = unique(T(:));
new = zeros(size(P, 1), 1);
new(used) = 1:numel(used);
P = P(used, :);
X = [P(:, 1) .* cos(P(:, 2)), P(:, 1) .* sin(P(:, 2)), P(:, 3)].';
T = new(T).';
end

function d = footDepth(w, n)
% One pitch of a rim one pitch thick with a block tooth of the thickness w: the added depth for a
% stretch in plane stress and for the shear out of the plane (the same mesh, one unknown a node).
nu = 0.3;
[ny, hw, s] = deal(round(1.7 * n), round(w * n), 1 / n);
[I, J] = ndgrid(0:n - 1, 0:ny - 1);
on = J < n | I < hw;
[I, J] = deal(I(on), J(on));
id = @(i, j) mod(i, n) + n * j + 1;
T = [id(I, J), id(I + 1, J), id(I + 1, J + 1), id(I, J + 1)];
d = zeros(1, 2);
for kind = 1:2
    m = 3 - kind;
    Q = eye(2);
    if m == 2, Q = [1 nu 0; nu 1 0; 0 0 (1 - nu) / 2]; end
    [k, f] = deal(zeros(4 * m), zeros(4 * m, 1));
    for x = [-1 1] / sqrt(3)
        for y = [-1 1] / sqrt(3)
            dN = [y - 1, 1 - y, 1 + y, -1 - y; x - 1, -1 - x, 1 + x, 1 - x] / 2 / s;
            B = dN;
            if m == 2, B = reshape([dN(1, :); 0 * dN(1, :); dN(2, :); 0 * dN(1, :); dN(2, :); dN(1, :)], 3, 8); end
            k = k + B' * Q * B * s^2 / 4;
            f = f - B' * Q(:, 1) * s^2 / 4;
        end
    end
    q = reshape(permute(m * (T - 1) + reshape(1:m, 1, 1, []), [1 3 2]), size(T, 1), []);
    N = m * n * (ny + 1);
    K = sparse(repmat(q, 1, 4 * m), repelem(q, 1, 4 * m), repmat(k(:).', size(T, 1), 1), N, N);
    F = accumarray(q(:), repelem(f, size(T, 1)), [N 1]);
    a = setdiff(unique(q(:)), 1:m);
    own = [1 - nu^2, 1];
    d(kind) = (numel(I) * s^2 - F(a)' * (K(a, a) \ F(a))) / own(kind) - 1;
end
end
