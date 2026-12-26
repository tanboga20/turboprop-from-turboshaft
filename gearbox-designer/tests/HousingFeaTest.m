classdef HousingFeaTest < matlab.unittest.TestCase
%HOUSINGFEATEST The housing tool (gbd.calc.housingfea). First the model itself: the element
%   matrices against those of the Partial Differential Equation Toolbox, an annular plate
%   clamped outside and a cylinder clamped at one or both ends against closed forms (thin
%   plate and shell theory with the shear deflection added). Then the housing: volume and
%   outline against the CAD part plan, balance, reciprocity, mirror symmetry, the loads of the
%   designs against their shafts, every architecture on the real mesh, and the page: loads
%   that only combine, the coarse mesh, the faults of its tables, the note on the support.

    properties (Constant)
        MAT = struct('E', 72000, 'nu', 0.33, 'rho', 2.68e-9)
    end

    methods (TestMethodTeardown)
        function releaseTheToolbox(~)
            gbd.calc.shared.toolbox('pde', []);
        end
    end

    methods (Test)
        function testBasics(tc)
            S = gbd.calc.housingfea.spec();
            in = gbd.calc.defaults(S);
            one = in.outline;
            one.D_mm(1) = NaN;
            wide = in.seats;
            wide.part{2} = '';
            bad = struct('field', {'L_mm', 'E_MPa', 'blades', 'Smin', 'outline', 'seats', 'housingfea_support', 'h_mm'}, ...
                'value', {[], 0, 2.5, NaN, one, wide, 'glued', -1});
            verifyCalcBasics(tc, S, @gbd.calc.housingfea.compute, bad);
        end

        % ---------------------------------------------------------------- the elements

        function testMatricesAgainstTheToolbox(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            m = gbd.calc.housingfea.solidMesh(ringPart(100, 40, 30), 20);
            [K, M] = gbd.calc.housingfea.matrices(m.X, m.E, tc.MAT);
            model = createpde('structural', 'modal-solid');
            geometryFromMesh(model, m.X, double(m.E));
            structuralProperties(model, 'YoungsModulus', tc.MAT.E, 'PoissonsRatio', tc.MAT.nu, ...
                'MassDensity', tc.MAT.rho);
            Q = assembleFEMatrices(model, 'KM');
            tc.verifyLessThan(full(max(abs(K - Q.K), [], 'all')), 1e-10 * full(max(abs(K), [], 'all')));
            tc.verifyLessThan(full(max(abs(M - Q.M), [], 'all')), 1e-10 * full(max(abs(M), [], 'all')));
            % and by themselves: a rigid body feels no force and has its mass
            n = size(m.X, 2);
            u = [ones(n, 1); zeros(2 * n, 1)];
            turn = [-m.X(2, :), m.X(1, :), zeros(1, n)].';
            tc.verifyLessThan(max(abs(K * [u, turn]), [], 'all'), 1e-9 * full(max(abs(K), [], 'all')) * 100);
            tc.verifyEqual(2 * u.' * M * u, tc.MAT.rho * m.volume, 'RelTol', 1e-10);
            tc.verifyEqual(m.volume, pi / 4 * (100^2 - 40^2) * 30, 'RelTol', 1e-3);
        end

        function testFlatRing(tc)
            % outer edge clamped, inner edge free: deflection under a force along the axis on
            % the inner edge, bending stress halfway, natural frequencies
            [a, b, t] = deal(40, 150, 5);
            m = gbd.calc.housingfea.solidMesh(ringPart(2 * b, 2 * a, t), 10);
            R = hypot(m.X(1, :), m.X(2, :));
            [w, ring, f] = plate(a, b, t, tc.MAT);
            h = half(m, tc.MAT, R > b * 0.995, 1);
            [~, B] = evenLoad(m, @(X) hypot(X(1, :), X(2, :)) < a * 1.03, [0; 0; t / 2]);
            u = h.solve(B(:, 3));
            tc.verifyEqual(2 * B(:, 3).' * u, w, 'RelTol', 0.02);
            s = gbd.calc.housingfea.stresses(m, u, tc.MAT.E, tc.MAT.nu);
            at = find(abs(R(1:m.n_corner) - 95) < 20 & m.X(3, 1:m.n_corner) > t - 1e-6);
            c = (m.X(1, at) ./ R(at)).';
            v = (m.X(2, at) ./ R(at)).';
            radial = s(at, 1) .* c.^2 + s(at, 2) .* v.^2 + 2 * s(at, 4) .* c .* v;
            exact = arrayfun(ring, R(at)).';
            tc.verifyEqual(mean(abs(radial)) / mean(abs(exact)), 1, 'AbsTol', 0.03);
            % f has two frequencies for each of 0 to 5 nodal diameters; those with a diameter
            % come twice, once on each half
            sym = sort(f(:)).';
            anti = f(2:end, :);
            anti = sort(anti(:)).';
            tc.verifyEqual(h.modes(5), sym(1:5), 'RelTol', 0.03);
            tc.verifyEqual(half(m, tc.MAT, R > b * 0.995, 2).modes(4), anti(1:4), 'RelTol', 0.03);
        end

        function testClampedCylinder(tc)
            [r, L, t] = deal(150, 300, 5);
            m = gbd.calc.housingfea.solidMesh(ringPart(2 * r + t, 2 * r - t, L), 12);
            z = m.X(3, :);
            % an even traction across the axis on the free end, against the same Ritz solution
            % (the end ring gives way under it: 1.42 times the deflection of a beam)
            h = half(m, tc.MAT, z < 1e-6, 1);
            [~, B] = evenLoad(m, @(X) X(3, :) > L - 1e-6, [0; 0; L]);
            u = h.solve(B(:, 2));
            [~, w] = shellRitz(1, r, L, t, tc.MAT, false);
            I = pi / 4 * ((r + t / 2)^4 - (r - t / 2)^4);
            beam = L^3 / (3 * tc.MAT.E * I) + L / (tc.MAT.E / 2 / (1 + tc.MAT.nu) * pi * r * t);
            tc.verifyEqual(w / beam, 1.424, 'RelTol', 0.002);
            tc.verifyEqual(2 * B(:, 2).' * u, w, 'RelTol', 0.01);
            % natural frequencies against a converged Ritz solution of thin shell theory; the
            % lowest three, which have three or more waves around the circumference
            for both = [false true]
                held = z < 1e-6 | both & z > L - 1e-6;
                f = arrayfun(@(n) shellRitz(n, r, L, t, tc.MAT, both), 1:8, 'UniformOutput', false);
                f = sort([f{:}]);
                tc.verifyEqual(half(m, tc.MAT, held, 1).modes(3), f(1:3), 'RelTol', 0.03);
                tc.verifyEqual(half(m, tc.MAT, held, 2).modes(3), f(1:3), 'RelTol', 0.03);
            end
        end

        function testCylinderUnderPressure(tc)
            % the clamped edge of a long cylinder: w = p r²/(E t) (1 - e^-βz (cos βz + sin βz))
            % for a tube that can shorten, its edge moment p/(2 β²)
            [r, L, t, p] = deal(150, 200, 5, 1);
            m = gbd.calc.housingfea.solidMesh(ringPart(2 * r + t, 2 * r - t, L), 12);
            X = m.X;
            n = size(X, 2);
            in = m.F(:, all(reshape(hypot(X(1, m.F(1:3, :)), X(2, m.F(1:3, :))), 3, []) < r * 0.995));
            F = zeros(n, 3);
            a = X(:, in(2, :)) - X(:, in(1, :));
            b = X(:, in(3, :)) - X(:, in(1, :));
            A = -cross(a, b) / 2 * p;                       % outwards on the material: -normal
            for k = 4:6                                     % an even load sits on the middle nodes
                for d = 1:3
                    F(:, d) = F(:, d) + accumarray(in(k, :).', A(d, :).' / 3, [n 1]);
                end
            end
            u = half(m, tc.MAT, X(3, :) < 1e-6, 1).solve(F(:));
            U = reshape(u, n, 3);
            w = (U(:, 1) .* X(1, :).' + U(:, 2) .* X(2, :).') ./ hypot(X(1, :), X(2, :)).';
            beta = (3 * (1 - tc.MAT.nu^2))^0.25 / sqrt(r * t);
            for z = [15 30 60 100]
                at = abs(X(3, :) - z) < 6;
                g = @(z) p * r^2 / (tc.MAT.E * t) * (1 - exp(-beta * z) .* (cos(beta * z) + sin(beta * z)));
                tc.verifyEqual(mean(w(at)), mean(g(X(3, at))), 'RelTol', 0.05, sprintf('z = %g', z));
            end
        end

        % ---------------------------------------------------------------- the housing

        function testHousingIsThatOfTheCadPlan(tc)
            % the tables of the page build the parts of the plan again, hole by hole
            S = gbd.calc.housingfea.spec();
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                P = gbd.cad.partPlan(res);
                % but for what holds the ring gears and the liners, which the analysis leaves out
                bare = P.layout.cast;
                [bare.walls.hold, bare.walls.holds] = deal([]);
                plan = gbd.cad.plan.housingParts(bare);
                sets = gbd.calc.housingfea.designSets(res);
                sets(1).values.meshes.helix_um(1) = 12;
                sets(1).values.meshes.crown_um(1) = 5;
                r = gbd.calc.housingfea.readHousing(withSet(S, sets(1)));
                tc.assertEmpty([r.faults, r.notes], arch{1});
                % the steel rings of the seats and the correction of the teeth reach the solution
                H = gbd.calc.housingfea.designHousing(res);
                tc.verifyEqual(vertcat(r.H.seats.steel), vertcat(H.seats.steel), 'AbsTol', 1e-9, arch{1});
                tc.verifyGreaterThan(max([r.H.seats.steel]), 5, arch{1});
                tc.verifyEqual([r.H.meshes(1).helix, r.H.meshes(1).crown], [12 5], arch{1});
                own = r.parts;
                tc.assertEqual({own.id}, {plan.id}, arch{1});
                tc.verifyEqual([own.volume_mm3], [plan.volume_mm3], 'RelTol', 1e-9, arch{1});
                tc.verifyEqual(r.H.joint + [0, r.H.plate], P.layout.joint + [0, diff(P.layout.joints([1 end]))], ...
                    'AbsTol', 1e-9, arch{1});
                for k = 1:numel(plan)
                    what = [arch{1} ' ' plan(k).id];
                    tc.verifyEqual(sortrows(seatRows(own(k))), sortrows(seatRows(plan(k))), 'AbsTol', 1e-6, what);
                    tc.verifyEqual({own(k).features.name}, {plan(k).features.name}, what);
                end
                % every bearing and ring of the plan has its seat
                brg = P.parts(startsWith({P.parts.id}, 'brg_'));
                H = r.H;
                tc.verifyEqual(nnz(ismember({H.seats.role}, {'roller', 'qj'})), sum([brg.qty]), arch{1});
                tc.verifyEqual(nnz(strcmp({H.seats.role}, 'ring')), nnz(strcmp({P.parts.kind}, 'ring')), arch{1});
            end
        end

        function testMeshHasTheVolumeOfTheCad(tc)
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                H = gbd.calc.housingfea.designHousing(designCase(arch{1}));
                parts = gbd.calc.housingfea.castParts(H);
                m = gbd.calc.housingfea.solidMesh(parts, 20, H.wall);
                holes = 0;                                  % those of bolts and dowels, which the mesh leaves out
                for p = parts
                    for f = p.features(ismember({p.features.name}, {'FlangeHoles', 'DowelHoles'}))
                        holes = holes + sum(pi / 4 * f.args.circles(:, 3).^2) * (f.args.z1 - f.args.z0);
                    end
                end
                tc.verifyEqual(m.volume, sum([parts.volume_mm3]) + holes, 'RelTol', 0.01, arch{1});
            end
        end

        function testRibIsTheTriangleItself(tc)
            % a column on a plate, with a rib on each side. The same solid lying on its side is drawn by outlines alone,
            % so its ribs are exact whatever the mesh makes of a gusset. The column is pushed towards one rib
            [t, r, z, read] = deal(8, [30 100 40], [10 150], 10);
            at = [interp1(z, r(2:3), z(1) + read), z(1) + read; r(3) + read, interp1(r(2:3), z, r(3) + read)];
            pad = @(name, x, y, z) struct('name', name, 'type', 'Pad', 'args', struct('outline', lines(x, y), ...
                'circles', [], 'z0', z(1), 'z1', z(2)));
            block = [-1 1 1 -1];
            rib = struct('name', 'Rib_1', 'type', 'Pad', 'args', struct('outline', [], 'circles', [], 'angle', 0, 't', t, ...
                'r', r, 'z', z, 'z0', z(1), 'z1', z(2), 'read', read));
            side = [r(2), at(:, 1).', r(3)];
            up = [z(1), at(:, 2).', z(2)];
            lying = struct('features', [pad('Plate', 130 * block, [0 0 10 10], [-20 20]), ...
                pad('Column', 40 * block, [0 0 150 150], [-20 20]), ...
                pad('Rib', [side, -fliplr(side)], [up, fliplr(up)], [-t t] / 2)]);
            standing = struct('features', [pad('Plate', 130 * block, 20 * [-1 -1 1 1], [0 10]), ...
                pad('Column', 40 * block, 20 * [-1 -1 1 1], [0 150]), rib]);
            exact = gbd.calc.housingfea.solidMesh(lying, 4);
            volume = 2 * (130 * 40 * 10 + 40 * 40 * 140 + t * (r(2) - r(3)) * diff(z) / 2);
            tc.verifyEqual(exact.volume, volume, 'RelTol', 1e-6);
            should = ribStress(tc, exact, [1 3 2], at);
            for h = [7 11 16]
                m = gbd.calc.housingfea.solidMesh(standing, h);
                what = sprintf('h %g mm', h);
                tc.verifyEqual(m.volume, volume, 'RelTol', 2e-3, what);
                X = m.X(:, m.X(3, :) > z(1) + 0.1);
                over = X(1, :) - interp1(z, r(2:3), X(3, :));
                tc.verifyLessThan(max(over), m.moved + 1e-9, [what ': nothing stands out of the triangle by more than ' ...
                    'a line of the section may move']);
                tc.verifyEqual(ribStress(tc, m, 1:3, at), should, 'RelTol', 0.1, what);
                steep = standing;                        % the lines at its foot lie closer than a line may move
                steep.features(3).args.r(2) = 62;
                X = gbd.calc.housingfea.solidMesh(steep, h).X;
                point = [interp1(z, [62, r(3)], z(1) + read); t / 2; z(1) + read];
                tc.verifyLessThan(min(vecnorm(X - point)), 1e-6, [what ': a node where the stress is read']);
                edgeIsDrawn(tc, X, steep.features(3).args, what);
            end
        end

        function testGapBetweenARibAndAPlateStaysOpen(tc)
            % the sloping edge of a rib comes out from under a plate that reaches further out than the rib does there. The
            % narrow gap between the two was filled with metal in the last layer below the plate: at a rib of the T56 over
            % 33 mm, up to 25 mm high. In the plane of the rib there is metal where it is drawn. A node may move by m.moved,
            % and the two of a short line in opposite directions
            [r, z, plate] = deal([30 100 40], [10 150], [90 110]);
            pad = @(name, x, z) struct('name', name, 'type', 'Pad', 'args', struct('outline', lines(x * [-1 1 1 -1], ...
                20 * [-1 -1 1 1]), 'circles', [], 'z0', z(1), 'z1', z(2)));
            rib = struct('name', 'Rib_1', 'type', 'Pad', 'args', struct('outline', [], 'circles', [], 'angle', 0, 't', 8, ...
                'r', r, 'z', z, 'z0', z(1), 'z1', z(2), 'read', 10));
            [s, w] = meshgrid(41:0.5:101, 11:0.5:149);
            for h = [7 11 16 30]
                m = gbd.calc.housingfea.solidMesh(struct('features', [pad('Plate', 130, [0 10]), pad('Column', 40, z), ...
                    pad('Upper', 80, plate), rib]), h);
                T = triangulation(double(m.E(1:4, :).'), m.X(:, 1:m.n_corner).');
                metal = reshape(~isnan(T.pointLocation([s(:), repmat(0.01, numel(s), 1), w(:)])), size(s));
                off = @(d) s < interp1(z, r(2:3), w) + d | w > plate(1) - d & w < plate(2) + d & s < 80 + d;
                tc.verifyFalse(any(metal & ~off(2 * m.moved), 'all'), sprintf('metal in the gap, h %g mm', h));
                tc.verifyTrue(all(metal | ~off(-2 * m.moved), 'all'), sprintf('metal is missing, h %g mm', h));
            end
            q = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sized_housings.mat'));
            a = q.housings(strcmp({q.housings.name}, 'T56'));
            for h = a.h * gbd.calc.housingfea.meshPair()
                m = gbd.calc.housingfea.solidMesh(a.parts, h, a.more{:});
                X = m.X(:, 1:m.n_corner);
                T = triangulation(double(m.E(1:4, :).'), X.');
                s = (180:5:204).';                       % in the middle of the gap, 1 mm below the plate
                tc.verifyTrue(all(isnan(T.pointLocation([s * [cosd(60), sind(60)], repmat(583.48, size(s))]))), sprintf('h %.1f mm', h));
            end
        end

        function testRibEndsWhereItIsDrawn(tc)
            % the housing of the T700 with the walls of its sizing. Its lower ribs are so steep that their foot and the
            % point where their stress is read lie 1.2 mm apart along the wall. The foot stays where it is drawn: moved to
            % the reading point it left a bend in the free edge just there, and the stress was read 7 % too low
            sets = gbd.calc.housingfea.designSets(designCase('M1'));
            in = withSet(gbd.calc.housingfea.spec(), sets(4));
            walls = {'wall_mm', 5; 'wall_rear_mm', 7.5; 'wall_front_mm', 10; 'wall_nose_mm', 5; 'wall_tip_mm', 29; ...
                'wall_hub_mm', 5; 'plate_mm', 10; 'rib_n', 18; 'rib_t_mm', 5.5}.';
            for w = walls
                in.(w{1}) = w{2};
            end
            r = gbd.calc.housingfea.readHousing(in);
            F = [r.parts.features];
            ribs = F(arrayfun(@(f) isfield(f.args, 'angle'), F));
            tc.assertGreaterThanOrEqual(numel(ribs), 18);
            along = arrayfun(@(f) f.args.read * abs(diff(f.args.r(2:3)) / diff(f.args.z)), ribs);
            tc.verifyLessThan(min(along), 5 / 4, 'the lines at the foot of a rib lie closer than a line may move');
            for h = [gbd.calc.housingfea.elementSize(r.H), 12]
                m = gbd.calc.housingfea.solidMesh(r.parts, h, 5);
                for f = ribs
                    edgeIsDrawn(tc, m.X, f.args, sprintf('h %g mm, rib at %g°', h, f.args.angle));
                end
            end
        end

        function testRibKeepsItsThickness(tc)
            % a circle that passes the side of a rib a hair away: the side of the rib stays straight, the circle moves
            rib = lines([30 150 150 30], 2.5 * [-1 -1 1 1]);
            curves = {gbd.cad.hullOutline([0 0 400]), gbd.cad.hullOutline([120 13.2 20]), rib};
            out = @(s) nnz(s.P(:, 1) > 31 & s.P(:, 1) < 149 & abs(abs(s.P(:, 2)) - 2.5) > 1e-9 & abs(abs(s.P(:, 2)) - 2.5) < 1.2);
            tc.verifyGreaterThan(out(gbd.calc.housingfea.sectionMesh(curves, 16, 5)), 0, 'the case would bend it');
            tc.verifyEqual(out(gbd.calc.housingfea.sectionMesh(curves, 16, 5, 3, [30 -2.5 150 -2.5; 150 2.5 30 2.5])), 0);
        end

        function testRingsCloseTogetherBesideARib(tc)
            % two rings 1 mm apart, a ring that stands free in its bore, run along the side of a rib. Moved onto it they
            % would leave elements 0.04 mm high
            curves = {gbd.cad.hullOutline([0 0 400]), gbd.cad.hullOutline([90 42 80]), gbd.cad.hullOutline([90 42 82]), ...
                lines([30 150 150 30], 2.5 * [-1 -1 1 1])};
            for h = [10 13 16 20]
                s = gbd.calc.housingfea.sectionMesh(curves, h, 5, 3, [30 -2.5 150 -2.5; 150 2.5 30 2.5]);
                tc.verifyGreaterThan(min(heights(s)), 0.1, sprintf('%g mm', h));
            end
        end

        function testNoElementIsFlatOrTurned(tc)
            % the sized housings of the library engines and the first walls of the TWD-10B, with both meshes of the sizing.
            % There one element had no volume: its four nodes lay on the edge of a steep rib, and nothing could be solved
            q = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sized_housings.mat'));
            for a = q.housings
                for h = a.h * gbd.calc.housingfea.meshPair()
                    m = gbd.calc.housingfea.solidMesh(a.parts, h, a.more{:});
                    P = reshape(m.X(:, m.E(1:4, :)), 3, 4, []);
                    e = P(:, 2:4, :) - P(:, 1, :);
                    V = reshape(abs(sum(cross(e(:, 1, :), e(:, 2, :), 1) .* e(:, 3, :), 1)), 1, []);
                    long = 0;
                    for k = nchoosek(1:4, 2).'
                        long = max(long, reshape(vecnorm(P(:, k(1), :) - P(:, k(2), :), 2, 1), 1, []));
                    end
                    what = sprintf('%s, h %.1f mm', a.name, h);
                    tc.verifyGreaterThan(min(sqrt(2) * V ./ long .^ 3), 1e-3, [what ': the flattest element']);
                    tc.verifyGreaterThan(m.shape, 1e-3, [what ': none is turned inside out']);
                end
            end
        end

        function testFreeEdgeOfARibHasNoStep(tc)
            % where the edge passed close to a plane, two nodes of it 2.3 mm apart both went onto the plane of the T56:
            % a step in an edge that is drawn straight. What the section moves (m.moved) is not looked at here
            q = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sized_housings.mat'));
            for a = q.housings
                for h = a.h * gbd.calc.housingfea.meshPair()
                    m = gbd.calc.housingfea.solidMesh(a.parts, h, a.more{:});
                    X = m.X(:, 1:m.n_corner);
                    F = double(m.F(1:3, :));
                    planes = unique(X(3, m.edge == 0)).';
                    most = 0;
                    for f = reshape([a.parts(1:end - 1).features], 1, [])
                        if ~isfield(f.args, 'angle') || cosd(f.args.angle) < -1e-9
                            continue
                        end
                        g = f.args;
                        s = cosd(g.angle) * X(1, :) + sind(g.angle) * X(2, :);
                        v = cosd(g.angle) * X(2, :) - sind(g.angle) * X(1, :);
                        side = abs(abs(v) - g.t / 2) < 1e-6 & s > 0;
                        flank = all(side(F), 1) & abs(sum(sign(v(F)), 1)) == 3;
                        k = intersect(F(:, flank), F(:, ~flank));      % the sides end here
                        k = k(m.edge(k) > 0);
                        drop = diff(g.z) / diff(g.r(2:3));
                        drawn = g.z(1) + (s(k) - g.r(2)) * drop;
                        [far, j] = min(abs(drawn - planes), [], 1);
                        close = far <= m.merged & abs(X(3, k) - planes(j).') < 1e-6;
                        most = max([most, abs(X(3, k(close)) - drawn(close))]);
                    end
                    tc.verifyLessThan(most, 1e-3, sprintf('%s, h %.1f mm: a node off the edge [mm]', a.name, h));
                end
            end
        end

        function testCornerOfARibBelowAPlateCounts(tc)
            % one rib of the T56 comes out from under the front plate 173 mm from the axis. Its edge and the plate meet
            % there in a sharp corner without a finite stress: the edge is read from as far away on as the rib is thick
            q = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sized_housings.mat'));
            a = q.housings(strcmp({q.housings.name}, 'T56'));
            for h = a.h * gbd.calc.housingfea.meshPair()
                m = gbd.calc.housingfea.solidMesh(a.parts, h, a.more{:});
                near = gbd.calc.housingfea.reach(a.H, m);
                on = gbd.calc.housingfea.readable(m, false(1, size(m.X, 2)), a.seats, near, a.H);
                X = m.X(:, 1:m.n_corner);
                s = cosd(60) * X(1, :) + sind(60) * X(2, :);
                v = cosd(60) * X(2, :) - sind(60) * X(1, :);
                edge = abs(abs(v) - 12.5) < 1e-3 & m.edge > 0;
                tc.verifyEqual(nnz(edge & s > 173.5 & s < 190 & on), 0);
                tc.verifyGreaterThan(nnz(edge & s > 173.5 & s < 190), 1);
                tc.verifyTrue(all(on(edge & s > 197 & s < 350)));
            end
        end

        function testRibIsReadWhereTheRuleSays(tc)
            % the free edge of a rib has no corner between its feet. A bend of 0.25 mm in the mesh counted as one: at the
            % PT6A with ribs of 7.2 mm the reading point was left out, with ribs of 7.0 mm it was not
            q = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sized_housings.mat'));
            for a = q.housings(~cellfun(@isempty, {q.housings.H}))
                for h = a.h * gbd.calc.housingfea.meshPair()
                    m = gbd.calc.housingfea.solidMesh(a.parts, h, a.more{:});
                    near = gbd.calc.housingfea.reach(a.H, m);
                    on = gbd.calc.housingfea.readable(m, false(1, size(m.X, 2)), a.seats, near, a.H);
                    X = m.X(:, 1:m.n_corner);
                    left = zeros(1, 0);
                    for f = reshape([a.parts(1:end - 1).features], 1, [])
                        if ~isfield(f.args, 'angle') || cosd(f.args.angle) < -1e-9
                            continue
                        end
                        g = f.args;
                        at = [interp1(g.z, g.r(2:3), g.z(1) + sign(diff(g.z)) * g.read), g.z(1) + sign(diff(g.z)) * g.read];
                        s = cosd(g.angle) * X(1, :) + sind(g.angle) * X(2, :);
                        v = cosd(g.angle) * X(2, :) - sind(g.angle) * X(1, :);
                        k = hypot(s - at(1), X(3, :) - at(2)) < m.merged + 0.05 & abs(abs(v) - g.t / 2) < 1e-6;
                        if ~any(k & on)
                            left(end + 1) = g.angle; %#ok<AGROW>
                        end
                    end
                    tc.verifyEmpty(left, sprintf('%s, h %.1f mm: ribs not read at the distance of the rule', a.name, h));
                end
            end
        end

        function testRibIsReadAtAFixedDistance(tc)
            % the corner at the foot of a rib has no finite stress. The nearest node that counts lies as far away as the
            % rib is thick, in every mesh, and not at the next node of this one. A thicker wall behind the same rib does
            % not move it: the wall would hide the stress of the rib
            sets = gbd.calc.housingfea.designSets(designCase('M1'));
            in = withSet(gbd.calc.housingfea.spec(), sets(1));
            r = gbd.calc.housingfea.readHousing(in);
            in.wall_front_mm = 2 * r.H.thick.front;
            thick = gbd.calc.housingfea.readHousing(in);
            tc.verifyEqual(thick.H.thick.front, 2 * r.H.thick.front, 'AbsTol', 1e-9);
            tc.verifyGreaterThan(thick.H.thick.front, 1.5 * r.H.ribs.t);
            t = r.H.ribs.t;
            tc.verifyEqual([gbd.calc.housingfea.ribRead(r.H), gbd.calc.housingfea.ribRead(thick.H)], [t, t]);
            for c = {r, 16; r, 28; thick, 16}.'
                [r, h] = c{:};
                R = r.H.nose_d / 2 + r.H.thick.nose;
                m = gbd.calc.housingfea.solidMesh(r.parts, h, 3 * gbd.cad.rule('running_clearance'));
                [near, zone] = gbd.calc.housingfea.reach(r.H, m);
                on = gbd.calc.housingfea.readable(m, false(1, size(m.X, 2)), r.H.seats, near, r.H);
                X = m.X(:, 1:m.n_corner);
                X = X(:, on & zone == 9 & X(3, :) > r.H.L);
                tc.verifyEqual(min(X(3, :)) - r.H.L, t, 'AbsTol', 2 * m.merged, sprintf('h %g mm: from the wall', h));
                tc.verifyEqual(min(hypot(X(1, :), X(2, :))) - R, t, 'AbsTol', 2 * m.moved + 0.1, sprintf('h %g mm: from the nose', h));
            end
        end

        function testTwoSeatsOfNearlyOneBoreKeepTheirWalls(tc)
            % the bore of a ring that stands free, beside that of a fitted ring on the same axis
            g = gbd.cad.plan.ringGap('qj');
            p = ringPart(174, 158, 80);
            p.features(2).args.z1 = 40;
            p.features(3) = p.features(2);
            p.features(3).args = struct('outline', [], 'circles', [0 0 158 + 2 * g], 'z0', 40, 'z1', 80);
            for h = [10 14 20]
                m = gbd.calc.housingfea.solidMesh(p, h, 5);
                r = hypot(m.X(1, 1:m.n_corner), m.X(2, 1:m.n_corner));
                z = m.X(3, 1:m.n_corner);
                tc.verifyEqual(min(r(z > 41)) - min(r(z < 39)), g, 'RelTol', 0.01);
                tc.verifyEqual(m.volume, pi * 40 * (2 * 87^2 - 79^2 - (79 + g)^2), 'RelTol', 1e-3);
            end
        end

        function testBalanceReciprocityAndMirror(tc)
            % M3 has two idler shafts off the plane of symmetry
            res = designCase('M3');
            H = gbd.calc.housingfea.designHousing(res);
            s = H.seats(~ismember({H.seats.role}, {'pass', 'relief', 'liner'}));
            opt = struct('h', 26, 'E', tc.MAT.E, 'nu', tc.MAT.nu, 'rho', tc.MAT.rho, 'z', 0, 'outline', H.outline, ...
                'wall', H.wall, 'supports', {{'rim'}}, 'rigid', struct('m', {}, 'g', {}), 'modes', 0, ...
                'asked', repmat([1 1 1 0 0 0].', 1, numel(s)), 'pressed', strcmp({s.role}, 'roller'));
            r = gbd.calc.housingfea.housingFea(gbd.calc.housingfea.castParts(H), s, opt);
            tc.verifyLessThan(r.case.balance, 1e-6);
            force = find(repmat([1 1 1 0 0 0], 1, numel(s)));
            C = r.case.C(force, force);
            tc.verifyLessThan(max(abs(C - C.'), [], 'all'), 1e-6 * max(abs(C), [], 'all'));
            tc.verifyGreaterThan(min(eig((C + C.') / 2)), 0);
            right = find(strcmp({s.part}, 'idler_r'));
            left = find(strcmp({s.part}, 'idler_l'));
            [i, j] = deal(3 * (right(2) - 1) + (1:3), 3 * (left(2) - 1) + (1:3));
            flip = diag([-1 1 1]);
            tc.verifyEqual(C(j, j), flip * C(i, i) * flip, 'RelTol', 1e-9);
            tc.verifyEqual(C(j, i), flip * C(i, j) * flip, 'RelTol', 1e-9);
            % a roller that presses on the left seat is the mirror image of one on the right
            p = gbd.calc.housingfea.bearingPressure(1, 2);
            q = gbd.calc.housingfea.bearingPressure(-1, 2);
            [k, l] = deal(6 * (right(2) - 1) + (1:6), 6 * (left(2) - 1) + (1:6));
            a = r.case.Cp(k, 9 * (right(2) - 1) + (1:9)) * p;
            b = r.case.Cp(l, 9 * (left(2) - 1) + (1:9)) * q;
            tc.verifyEqual(b, diag([-1 1 1 1 -1 -1]) * a, 'AbsTol', 1e-9 * max(abs(a)));
            % and moves its seat about as far as the even traction
            even = r.case.C(k(1:2), k(1:2)) * [1; 2];
            tc.verifyEqual(a(1:2), even, 'AbsTol', 0.2 * norm(even));
            % the work of the pressures on the bores they widen is that in the housing
            a = randn(RandStream('twister', 'Seed', 3), 9 * numel(s), 1);
            a(~any(r.case.Cw, 1)) = 0;                                    % only a roller presses on its bore
            K = gbd.calc.housingfea.matrices(r.mesh.X, r.mesh.E, opt);
            work = 0;
            for c = 1:2
                u = double(r.case.Up{c}) * (r.case.mapp{c} * a);
                work = work + 2 * u.' * K * u;
            end
            tc.verifyEqual(a.' * r.case.Cw * a, work, 'RelTol', 1e-3);
        end

        function testSteelRingsOfASeat(tc)
            % the moments behind the stiffness of a ring: four radial forces W at β from the
            % diameter, problem C of NACA Report 509: M = W r (sin β - 2/π) on the diameter
            n = 2:2:4000;
            for beta = [30 45 90]
                p = 4 / pi * cosd(n * beta);                             % W/r is 1
                tc.verifyEqual(-sum(p ./ (n.^2 - 1)), sind(beta) - 2 / pi, 'AbsTol', 1e-3);
            end
            % a free ring of solid elements under each part of the pressure widens as the curved beam
            [d, t, B] = deal(200, 5, 20);
            steel = struct('E', 208000, 'nu', 0.3, 'rho', 7.85e-9);
            m = gbd.calc.housingfea.solidMesh(ringPart(d + 2 * t, d, B), 8, t, 1, 24);
            x = m.X(:, m.F(1:3, :));
            F = m.F(:, all(reshape(hypot(x(1, :), x(2, :)) < d / 2 + 0.1 * t, 3, [])));
            [~, ~, P] = gbd.calc.housingfea.coupling(m.X, F, [0; 0; B / 2]);
            P = full(P / sum(P(1:size(m.X, 2), 2)));
            h = half(m, steel, m.X(1, :) < 1e-9 & m.X(2, :) > d / 2 + t - 1e-6, 1);
            g = gbd.calc.housingfea.ringHelp(struct('D', d + 2 * t, 'B', B, 'steel', [0 t]));   % the ring lies in a bore of d + 2 t
            tc.verifyEqual(g(2:3), [0; 0]);
            for i = [1 4 6 8]                                            % the even cosines
                w = 2 * P(:, i).' * h.solve(P(:, i));
                tc.verifyEqual(g(i) * w, 1, 'AbsTol', 0.08, sprintf('part %d', i));
            end
            % the outer ring of a bearing counts half; without steel nothing is taken
            loose = gbd.calc.housingfea.ringHelp(struct('D', d + 2 * t, 'B', B, 'steel', [t 0]));
            tc.verifyEqual(loose, g / 2, 'RelTol', 1e-12);
            tc.verifyEqual(gbd.calc.housingfea.ringHelp(struct('D', d, 'B', B, 'steel', [0 0])), zeros(9, 1));
            % a bore as stiff as the ring in it leaves half of each part to the ring
            H = struct('seats', struct('part', 'prop', 'role', 'roller', 'D', d + 2 * t, 'B', B, 'steel', [0 t]), 'meshes', []);
            a = gbd.calc.housingfea.bearingPressure(0, 1000);
            for i = 1:9
                c = struct('C', zeros(6), 'Cp', zeros(6, 9), 'Cw', diag([1 0 0 1 1 1 1 1 1].' ./ max(g, eps)));
                c.Cp(2, i) = 1;
                A = gbd.calc.housingfea.respond(struct('case', c), zeros(6, 1) + [0; 1000; 0; 0; 0; 0], H, 1, [], [], false);
                tc.verifyEqual(A.u, abs(a(i)) / (1 + ~any(i == [2 3])), 'RelTol', 1e-9);
            end
        end

        function testLooseRingsTiltTheMesh(tc)
            % a housing that does not give at all: only the loose outer rings move the shaft. 60 and 40 um loose, forces
            % against each other: the ends move 30 um up and 20 um down, 50 um over 100 mm, 10 um over a tooth of 20 mm
            H = struct('seats', struct('part', {'prop', 'prop', 'mid', 'mid'}, 'role', 'roller', 'D', 100, 'B', 20, ...
                'z0', {0, 100, 0, 100}, 'steel', [0 0], 'play', {0, 0, 60, 40}), ...
                'meshes', struct('a', 'prop', 'b', 'mid', 'width', 20, 'dir', 90, 'helix', 0));
            c = struct('C', zeros(24), 'Cp', zeros(24, 36), 'Cw', zeros(36));
            of = @(F, H) gbd.calc.housingfea.respond(struct('case', c), [zeros(1, 4); F; zeros(4)], H, 1:4, [1 2; 0 0; 3 4; 0 0], [], false).f_um;
            tc.verifyEqual(of([500 500 1000 -1000], H), 10, 'RelTol', 1e-9);
            % both ends in one direction: only the difference tilts the shaft, and the other way round it changes its sign
            tc.verifyEqual(of([500 500 1000 1000], H), 2, 'RelTol', 1e-9);
            tc.verifyEqual(of([500 500 -1000 -1000], H), -2, 'RelTol', 1e-9);
            [H.seats.play] = deal(0);
            tc.verifyEqual(of([500 500 1000 -1000], H), 0);
        end

        function testWorstGapsAddUpPlainly(tc)
            % the shaft of the test above, both forces in one direction, gaps of 60 +- 20 and 40 +- 10 um. The ends
            % move half the gap, so the shaft tilts by half their difference, a fifth of it over a tooth of 20 mm:
            % in the middle 2 um, at the ends (80 - 30) / 2 / 5 = 5 um and (40 - 50) / 2 / 5 = -1 um
            H = struct('seats', struct('part', {'prop', 'prop', 'mid', 'mid'}, 'role', 'roller', 'D', 100, 'B', 20, ...
                'z0', {0, 100, 0, 100}, 'steel', [0 0], 'play', {0, 0, 60, 40}, 'spread', {0, 0, 20, 10}), ...
                'meshes', struct('a', 'prop', 'b', 'mid', 'width', 20, 'dir', 90, 'helix', 0));
            c = struct('case', struct('C', zeros(24), 'Cp', zeros(24, 36), 'Cw', zeros(36)));
            Q = [zeros(1, 4); 500 500 1000 1000; zeros(4)];
            pair = [1 2; 0 0; 3 4; 0 0];
            A = gbd.calc.housingfea.respond(c, Q, H, 1:4, pair, [], false);
            W = gbd.calc.housingfea.worstGaps(A, Q, H, 1:4, pair);
            tc.verifyEqual(A.f_um, 2, 'RelTol', 1e-9);
            tc.verifyEqual(W.f_um, [-1; 5], 'RelTol', 1e-9);
            % what the calculation gives when the gaps themselves are at those ends
            [H.seats(3:4).play] = deal(80, 30);
            tc.verifyEqual(gbd.calc.housingfea.respond(c, Q, H, 1:4, pair, [], false).f_um, W.f_um(2), 'RelTol', 1e-9);
            % without a tolerance there is no second state
            [H.seats.spread] = deal(0);
            tc.verifyEmpty(gbd.calc.housingfea.worstGaps(A, Q, H, 1:4, pair));
        end

        function testRoomForTheTiltIsNotADeviation(tc)
            % teeth of planets rated with K 1.40: making and mounting still give no more than the 1.15 of the table
            made = gbd.audit.limit('load_spread', 'N');
            tc.verifyEqual(gbd.calc.housingfea.ownTilt(1.40, 200, 20, made), gbd.calc.housingfea.ownTilt(made, 200, 20));
            for none = {[], NaN, 0}
                tc.verifyEqual(gbd.calc.housingfea.ownTilt(1.40, 200, 20, none{1}), gbd.calc.housingfea.ownTilt(1.40, 200, 20));
            end
            M = struct('f', 6, 'w', 200, 'c', 20, 'KHb', 1.40, 'SH', 1.3, 'SF', 2, 'over', 1);
            old = gbd.calc.housingfea.correction(M, 1.25, 1.5);
            M.KHb_made = made;
            new = gbd.calc.housingfea.correction(M, 1.25, 1.5);
            tc.verifyLessThan(new.K0, old.K0);                  % without a crown
            tc.verifyGreaterThanOrEqual(new.K, 1.40);           % never better than what the teeth are rated with
            % the same number twice is what it was with one
            M.KHb_made = 1.40;
            tc.verifyEqual(gbd.calc.housingfea.correction(M, 1.25, 1.5), old);
        end

        function testWorstGapsNeedLess(tc)
            % the same tilt with the gaps in the middle and at their worst ends: there a safety factor of 1 is enough
            M = struct('f', {10, 30}, 'w', 400, 'c', 20, 'KHb', 1.15, 'SH', 1.4, 'SF', 2, 'over', 1, 'least', {[], [1 1]});
            [SH, SF] = gbd.calc.housingfea.leastOf(M, 1.25, 1.5);
            tc.verifyEqual([SH; SF], [1.25 1; 1.5 1]);
            r = gbd.calc.housingfea.correction(M, 1.25, 1.5);
            both = min([r.SH ./ SH, r.SF ./ SF]);
            [M.least] = deal([]);
            q = gbd.calc.housingfea.correction(M, 1.25, 1.5);
            tc.verifyGreaterThan(both, min([q.SH / 1.25, q.SF / 1.5]));
            % but the worst ends do count: the best crown for the middle alone is another one
            alone = gbd.calc.housingfea.correction(M(1), 1.25, 1.5);
            tc.verifyLessThan(both, min([alone.SH / 1.25, alone.SF / 1.5]));
        end

        function testPressureOfARoller(tc)
            % the harmonics add up to a pressure on the loaded half only, with the force as
            % its resultant, in any direction
            theta = linspace(0, 2 * pi, 721);
            shape = [ones(size(theta)); cos(theta); sin(theta); cos(2 * theta); sin(2 * theta); ...
                cos(4 * theta); sin(4 * theta); cos(6 * theta); sin(6 * theta)];
            m = gbd.calc.housingfea.solidMesh(ringPart(120, 80, 20), 12);
            on = @(X) hypot(X(1, :), X(2, :)) < 45;
            x = m.X(:, m.F(1:3, :));
            F = m.F(:, all(reshape(on(x), 3, [])));
            [~, ~, P] = gbd.calc.housingfea.coupling(m.X, F, [0; 0; 10]);
            n = size(m.X, 2);
            P = P / full(sum(P(1:n, 2)));                   % the half: cos θ/2 has the resultant 1
            for phi = [90 0 -35 160]
                a = gbd.calc.housingfea.bearingPressure(3 * cosd(phi), 3 * sind(phi));
                tc.verifyEqual(a.' * shape, 3 * max(cos(theta - deg2rad(phi)), 0), 'AbsTol', 3 * 0.05);
                % the forces of both halves: the even part of the half and its mirror image
                f = reshape(full(P * a), n, 3);
                g = reshape(full(P * (a .* [1 -1 1 1 -1 1 -1 1 -1].')), n, 3);
                tc.verifyEqual([sum(f(:, 1)) - sum(g(:, 1)), sum(f(:, 2)) + sum(g(:, 2))], ...
                    3 * [cosd(phi), sind(phi)], 'AbsTol', 0.02);
            end
        end

        function testLoadsOfTheDesigns(tc)
            % the seats together carry what enters the housing from outside, and the largest
            % radial load of a gear shaft is that of its bearing sizing
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                res = designCase(arch{1});
                in = res.R.in;
                P = gbd.arch.parts(res);
                H = gbd.calc.housingfea.designHousing(res);
                F = vertcat(H.seats.F);
                total = sum(F, 1);
                scale = max(abs(F(:, 1:3)), [], 'all');
                tc.verifyEqual(total(1:3), [0, -in.m_prop * in.g, max(in.thrust_spectrum(:, 2))], ...
                    'AbsTol', 1e-9 * scale, arch{1});
                % about the propeller axis: the difference of the shaft torques
                M = sum([H.seats.x].' .* F(:, 2) - [H.seats.y].' .* F(:, 1)) / 1000 + total(4);
                turn = 1 - 2 * any(strcmp(arch{1}, {'M2', 'M3', 'M4'}));
                tc.verifyEqual(abs(M), abs(in.T_prop + turn * in.T_PT), 'RelTol', 0.02, arch{1});
                for part = {'input', 'mid', 'idler'}
                    key = strrep(part{1}, 'input', 'inp');
                    b = P.bearings(strcmp({P.bearings.key}, [key '_roller']));
                    own = startsWith({H.seats.part}, part{1}) & strcmp({H.seats.role}, 'roller');
                    if any(own) && ~isempty(b)
                        tc.verifyEqual(max(hypot(F(own, 1), F(own, 2))), b.P0 / in.K_over, 'RelTol', 0.12, ...
                            [arch{1} ' ' part{1}]);
                    end
                end
                % the limit load: the transient torque on the gear shafts and rings, the weight
                % at its load factor and the limit thrust on the propeller shaft
                L = gbd.calc.housingfea.designHousing(res, true);
                G = vertcat(L.seats.F);
                gears = ~strcmp({H.seats.part}, 'prop');
                tc.verifyEqual(G(gears, :), in.K_over * F(gears, :), 'RelTol', 1e-9, arch{1});
                tc.verifyEqual(sum(G(:, 1:3), 1), [0, -in.nz_gyro * in.m_prop * in.g, in.thrust], ...
                    'AbsTol', 1e-9 * max(abs(G(:, 1:3)), [], 'all'), arch{1});
            end
        end

        function testSeatAHairBeforeTheFace(tc)
            % a rear bearing a little wider than the room behind the gear begins before the
            % rear face; the mesh joins the two planes in the rear face, whose edge is held
            H = gbd.calc.housingfea.designHousing(designCase('M1'));
            H = behind(H, 0);
            tc.assertEqual(nnz(strcmp({H.seats.role}, 'roller') & [H.seats.z0] == 0), 2);
            u = zeros(1, 2);
            for k = 1:2
                H = behind(H, -0.5 * (k - 1));
                s = H.seats;
                opt = struct('h', 28, 'E', tc.MAT.E, 'nu', tc.MAT.nu, 'rho', tc.MAT.rho, 'z', 0, ...
                    'outline', H.outline, 'wall', H.wall, 'supports', {{'rim', 'pads'}}, ...
                    'rigid', struct('m', {}, 'g', {}), 'modes', 0, ...
                    'asked', repmat([1 1 1 0 0 0].', 1, numel(s)), 'pressed', strcmp({s.role}, 'roller'));
                r = gbd.calc.housingfea.housingFea(gbd.calc.housingfea.castParts(H), s, opt);
                tc.verifyLessThan(max([r.case.balance]), 1e-6);
                tc.verifyGreaterThan(nnz(r.case(1).held), nnz(r.case(2).held));
                held = r.mesh.X(:, r.case(1).held);
                tc.verifyEqual(held(3, :), zeros(1, size(held, 2)), 'AbsTol', 1e-9);
                front = 6 * (find(strcmp({s.part}, 'prop') & strcmp({s.role}, 'qj')) - 1) + 3;
                u(k) = r.case(1).C(front, front);
            end
            tc.verifyEqual(u(2), u(1), 'RelTol', 0.02);
        end

        function testPropellerMomentBothWays(tc)
            % the last two sets turn the moment of the propeller round: the roller seats of its
            % shaft take the other sign of it, everything else stays
            res = designCase('M1');
            in = res.R.in;
            sets = gbd.calc.housingfea.designSets(res);
            tc.assertNumElements(sets, 4);
            tc.verifyNumElements(unique({sets.label_en}), 4);
            M = [in.M_1P, in.M_gyro];
            for k = 1:2
                [a, b] = deal(sets(k).values.seats, sets(k + 2).values.seats);
                roller = strcmp(a.part, 'prop') & strcmp(a.role, 'roller');
                tc.verifyEqual(b(~roller, :), a(~roller, :));
                tc.verifyEqual(b.Fx_N, a.Fx_N);
                arm = a.z0_mm(roller) + a.B_mm(roller) / 2;
                change = a.Fy_N(roller) - b.Fy_N(roller);
                tc.verifyEqual(sum(change), 0, 'AbsTol', 1e-6 * max(abs(change)));
                tc.verifyEqual(-sum(arm .* change) / 1000, 2 * M(k), 'RelTol', 1e-9);
            end
            % weight and moment bend the nose over the flat wall it stands on: together in the
            % one sense, against each other in the other
            f = zeros(1, 2);
            S = gbd.calc.housingfea.spec();
            for k = 1:2
                v = withSet(S, sets(2 * k - 1));
                v.h_mm = 28;
                v.rib_n = [];
                v.cpl_type = 'none';
                f(k) = rowValue(gbd.calc.housingfea.compute(v), 'f1');
            end
            tc.verifyGreaterThan(f(1), 2 * f(2));
        end

        function testNoseOnAFlatWall(tc)
            % M4 has everything on one axis: its nose is a stiff trunnion in the middle of a
            % round plate, whose rim the shell holds, less firmly than a clamp and more than a
            % hinge. Kirchhoff's plate w = (A r + B/r + C r^3 + D r ln r) cos t for both
            S = gbd.calc.housingfea.spec();
            sets = gbd.calc.housingfea.designSets(designCase('M4'));
            v = withSet(S, sets(1));
            v.h_mm = 28;
            v.rib_n = [];
            r = gbd.calc.housingfea.readHousing(v);
            H = r.H;
            F = vertcat(H.seats.F);
            own = find(strcmp({H.seats.part}, 'prop') & strcmp({H.seats.role}, 'roller'));
            lever = [H.seats(own).z0] + [H.seats(own).B] / 2 - (H.L - H.wall / 2);
            M = abs(sum(lever.' .* F(own, 2)));                    % N mm on the plate
            a = (H.outline(3) - H.wall) / 2;
            b = H.nose_d / 2 + H.wall;
            D = v.E_MPa * H.wall^3 / 12 / (1 - v.nu^2);
            limit = zeros(1, 2);
            for k = 1:2
                rim = [1, -1 / a^2, 3 * a^2, log(a) + 1];              % clamped: no slope
                if k == 2                                             % hinged: no moment
                    w = [a, 1 / a, a^3, a * log(a)];
                    rim = [0, 2 / a^3, 6 * a, 1 / a] + v.nu * (rim / a - w / a^2);
                end
                c = [a, 1 / a, a^3, a * log(a); rim; 0, -2 / b^2, 2 * b^2, 1; 0 0 0 1] ...
                    \ [0; 0; 0; M / (4 * pi * D)];
                limit(k) = 1000 * abs([b, 1 / b, b^3, b * log(b)] * c) / b;
            end
            out = gbd.calc.housingfea.compute(v);
            % the ribs of the plan take most of the tilt out of it
            v.rib_n = gbd.cad.rule('rib_n');
            [~, last] = max([H.seats(own).z0]);
            ribbed = gbd.calc.housingfea.compute(v);
            tc.verifyLessThan(rowValue(ribbed, sprintf('t%d', own(last))), 0.1 * rowValue(out, sprintf('t%d', own(last))));
            tilt = rowValue(out, sprintf('t%d', own(last)));          % mrad
            tc.verifyGreaterThan(tilt, limit(1));
            tc.verifyLessThan(tilt, limit(2));
        end

        function testEveryArchitecture(tc)
            % the designs as they come to the page, the study on the page's own mesh, the others
            % on a coarse one
            S = gbd.calc.housingfea.spec();
            solved = containers.Map('n', 0);           % how often the housing is solved
            NODES = {'M0', 53000; 'M2', 121000; 'M3', 84000; 'M4', 60000; 'M1', 140000};     % 15 % more than today's meshes have
            gbd.calc.shared.pace(@(~, ~) counted(solved));
            tc.addTeardown(@() gbd.calc.shared.pace([]));
            for arch = {'M0', 'M2', 'M3', 'M4', 'M1'}
                sets = gbd.calc.housingfea.designSets(designCase(arch{1}));
                for k = 1:2
                    in = withSet(S, sets(k));
                    if isempty(in.blades)
                        in.blades = 4;
                    end
                    if ~strcmp(arch{1}, 'M1')
                        in.h_mm = 28;
                    end
                    solved('n') = 0;
                    out = gbd.calc.housingfea.compute(in);
                    what = sprintf('%s, set %d', arch{1}, k);
                    gbd.calc.validateOut(out, S);
                    % nothing is left open but a mode near an exciting order, which the page calls not certain, and
                    % the strength, where the page says that it cannot be read between the ribs (gbd.calc.housingfea.footRead)
                    open = setdiff({out.checks(strcmp({out.checks.state}, 'not_evaluated')).id}, {'resonance'});
                    unread = any(strcmp({out.warnings.code}, 'housingfea_unread'));
                    if unread
                        open = setdiff(open, {'yield', 'rupture', 'fatigue'});
                    end
                    tc.verifyEmpty(open, what);
                    tc.verifyLessThan(rowValue(out, 'balance'), 1e-4, what);
                    tc.verifyGreaterThan(rowValue(out, 'mode1'), 5, what);
                    % the time is that of the solutions, and it grows with the nodes: two meshes, and none for the
                    % second set, the limit load. Seconds would judge the machine: the M1 took 32 s here, 168 s and
                    % 213 s on two of GitHub's
                    tc.verifyEqual(solved('n'), 2 * (k == 1), [what ': solutions']);
                    tc.verifyLessThan(rowValue(out, 'nodes'), NODES{strcmp(NODES(:, 1), arch{1}), 2}, what);
                end
            end
            tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'pass');
        end

        function testEveryBoreHasItsWholeSurface(tc)
            % the faces found on each seat against its cylinder, on the meshes the tool uses and
            % coarser; a seat off the plane of symmetry lies whole in the half, one on it by half.
            % A plane that gives way to a neighbour moves the end of a seat a little
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                H = gbd.calc.housingfea.designHousing(designCase(arch{1}));
                parts = gbd.calc.housingfea.castParts(H);
                % a bearing ends inside the longer bore of its liner: the tool puts planes of the
                % mesh at both ends of each seat (gbd.calc.housingfea.housingFea), and so does this
                ends = arrayfun(@(s) struct('name', 'Seat', 'type', 'Pocket', 'args', struct('outline', [], ...
                    'circles', [s.x, s.y, s.D], 'z0', s.z0, 'z1', s.z0 + s.B)), H.seats(ismember({H.seats.role}, {'roller', 'qj', 'ring'})));
                parts = struct('features', [{parts.features}, {ends}]);
                for h = [16.5 28]
                    m = gbd.calc.housingfea.solidMesh(parts, h, 3 * gbd.cad.rule('running_clearance'));
                    for s = H.seats(ismember({H.seats.role}, {'roller', 'qj', 'ring'}) & [H.seats.x] > -1e-6)
                        F = m.F(1:3, gbd.calc.housingfea.seatFaces(m, s));
                        p = @(k) m.X(:, F(k, :));
                        A = sum(vecnorm(cross(p(2) - p(1), p(3) - p(1)))) / 2;
                        whole = pi * s.D * s.B / (1 + (abs(s.x) < 1e-6));
                        tc.verifyEqual(A, whole, 'RelTol', 0.02 + 2 * m.merged / s.B, ...
                            sprintf('%s h %g: %s %s at z %.4g', arch{1}, h, s.part, s.role, s.z0));
                    end
                end
            end
        end

        % ---------------------------------------------------------------- the crowned splines

        function testCrownAgainstTheClosedForm(tc)
            % without a crown the load along a tilted tooth gives the K of ISO 6336-1 Method C,
            % 1 + q and sqrt(4 q); while the whole width carries, the best parabola is sqrt(3)/4 f
            % high and leaves 1/sqrt(3) of the excess; a crown without a tilt gives 1 + (2/3) of
            % c C/w at its middle, less a third for the mean: 1 + C c/(3 w)
            [w, c] = deal(136, 15);
            for f = [0 2 10 40 300]
                q = c * f / (2 * w);
                K = 1 + q;
                if q >= 1
                    K = sqrt(4 * q);
                end
                tc.verifyEqual(gbd.calc.housingfea.crownedLoad(f, w, c, 0), K, 'RelTol', 1e-9, sprintf('f = %g', f));
                tc.verifyEqual(gbd.calc.housingfea.crownedLoad(-f, w, c, 0), K, 'RelTol', 1e-9);
            end
            [K, C] = gbd.calc.housingfea.crownedLoad(10, w, c);
            tc.verifyEqual([K, C], [1 + c * 10 / (2 * w) / sqrt(3), 10 * sqrt(3) / 4], 'RelTol', 1e-4);
            tc.verifyEqual(gbd.calc.housingfea.crownedLoad(0, w, c, 6), 1 + 6 * c / (3 * w), 'RelTol', 1e-9);
            [K, C] = gbd.calc.housingfea.crownedLoad(0, w, c);
            tc.verifyEqual([K, C], [1 0]);
            % a tooth that lifts off gains more from its crown
            tc.verifyLessThan(gbd.calc.housingfea.crownedLoad(300, w, c), 0.6 * gbd.calc.housingfea.crownedLoad(300, w, c, 0));
        end

        function testTiltThroughACrownedSpline(tc)
            % by hand: 100 N m and a friction of 0.1 give M = 2/pi 0.1 1e5/cos 30° = 7351 N mm. Four
            % planets of 50 mm with 15 N/(mm um) hold against a tilt with 4/2 x 15 000 x 50³/12 =
            % 3.125e8 N mm/rad
            G = struct('w', 200, 'c', 15, 'width', 50, 'n', 4, 'dir', NaN, 'slope', [0 0]);
            J = struct('T', 100, 'mu', 0.1, 'shaft', [0 1e-3], 'arm', NaN, 'reach', 0, 'side', [0 0]);
            M = 2 / pi * 0.1 * 1e5 / cosd(30);
            stiff = 4 / 2 * 15000 * 50^3 / 12;
            r = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyEqual([r.M * 1000, r.joint], [M, 1e-3], 'RelTol', 1e-9);
            tc.verifyEqual(r.tilt, [0, M / stiff], 'AbsTol', 1e-3 * M / stiff);       % along the shaft's
            tc.verifyFalse(r.stuck);
            % a turning shaft: the friction acts across the slip, so that M, the pull of the teeth and
            % the slip close a right-angled triangle over the tilt of the shaft
            J.turning = true;
            r = gbd.calc.housingfea.tiltThrough(J, G);
            q = M / stiff / 1e-3;
            tc.verifyEqual(norm(r.tilt), M / stiff, 'RelTol', 1e-3);
            tc.verifyEqual(abs(r.tilt), 1e-3 * [q * sqrt(1 - q^2), q^2], 'RelTol', 1e-3);
            J.turning = false;
            % no friction, no tilt; much friction, the tilt of the shaft
            J.mu = 0;
            tc.verifyEqual(gbd.calc.housingfea.tiltThrough(J, G).tilt, [0 0], 'AbsTol', 1e-8);
            J.mu = 100;
            r = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyEqual(r.tilt, [0 1e-3], 'AbsTol', 1e-7);
            tc.verifyTrue(r.stuck);
            % two joints 40 mm apart, the first 40 mm ahead of the teeth, and a shaft that has only
            % moved sideways: friction at both and the side force on the lever, M (1 + 2 x 40/40)
            J = struct('T', 100, 'mu', 0.1, 'shaft', [0 0], 'arm', 40, 'reach', 40, 'side', [0.04 0]);
            r = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyEqual(r.tilt, [3 * M / stiff, 0], 'AbsTol', 3e-3 * M / stiff);
            tc.verifyEqual(r.joint, 1e-3, 'RelTol', 1e-9);
            % a gear between two mates that stand straight: each holds it along its own force
            G = struct('w', {200, 200}, 'c', 15, 'width', 50, 'n', 1, 'dir', {0, 90}, 'slope', [0 0]);
            J = struct('T', 100, 'mu', 0.1, 'shaft', [1e-3 0], 'arm', NaN, 'reach', 0, 'side', [0 0]);
            r = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyEqual(r.tilt, [M / (15000 * 50^3 / 12), 0], 'AbsTol', 1e-3 * M / 1.5e8);
        end

        function testCouplingJudgesTheGears(tc)
            % the study: on the coupling the planets see what friction passes on, less than on a
            % rigid shaft; without friction nothing is left, and the finding goes
            S = gbd.calc.housingfea.spec();
            res = designCase('M1');
            sets = gbd.calc.housingfea.designSets(res);
            in = withSet(S, sets(1));
            K = gbd.cad.partPlan(res).layout.coupling;
            tc.verifyEqual({in.cpl_type, in.cpl_T_Nm, in.cpl_n, in.cpl_z1_mm, in.cpl_z2_mm, in.cpl_mu}, ...
                {'coupling', res.R.in.T_prop, res.R.best.t.N, K.z_carrier, K.z_shaft, 0.25});
            tc.verifyEqual(withSet(S, sets(2)).cpl_T_Nm, res.R.in.K_over * res.R.in.T_prop, 'RelTol', 1e-12);
            in.h_mm = 28;
            tc.verifyEqual(nnz(strcmp(in.meshes.a, 'prop')), 2);      % the planets with ring and sun
            in.meshes(strcmp(in.meshes.a, 'prop') & strcmp(in.meshes.b, 'mid'), :) = [];
            out = gbd.calc.housingfea.compute(in);
            gbd.calc.validateOut(out, S);
            k = find(strcmp(in.meshes.b, 'ring1'));
            row = @(o, id) rowValue(o, sprintf('%s%d', id, k));
            tc.verifyLessThanOrEqual(row(out, 'f'), row(out, 'fr') * (1 + 1e-6));
            fixed = in;
            fixed.cpl_type = 'none';
            rigid = gbd.calc.housingfea.compute(fixed);
            tc.verifyEqual(row(rigid, 'f'), row(out, 'fr'), 'RelTol', 1e-9);
            tc.verifyEmpty(rigid.checks(strcmp({rigid.checks.id}, 'coupling_tilt')));
            tc.verifyTrue(ismember(checkOf(out, 'coupling_tilt').state, {'pass', 'finding'}));
            smooth = in;
            smooth.cpl_mu = 0;
            o2 = gbd.calc.housingfea.compute(smooth);
            tc.verifyLessThan(row(o2, 'f'), 1e-2);
            % more friction never leaves less tilt
            f = zeros(1, 4);
            for j = 1:4
                smooth.cpl_mu = 0.05 * 2^(j - 1);
                f(j) = row(gbd.calc.housingfea.compute(smooth), 'f');
            end
            tc.verifyTrue(all(diff(f) > -1e-3), mat2str(f, 4));
            % the crown of the page goes back into the balance of the carrier: K is that of the tilt
            % it leaves, with the deviations of the sizing, all at the load of the rating
            C = row(out, 'crown');
            e = in.meshes(k, :);
            o = in.KAv;
            tc.verifyEqual(o, 1.25 * 1.1, 'RelTol', 1e-12);
            f = gbd.calc.housingfea.planetTilt(out.tilt, C / o);
            F = o * f + 2 * (e.KHb - 1) * o * e.w_Nmm / e.c_gb / 0.85;
            K = gbd.calc.housingfea.crownedLoad(F - min(0.15 * F, 6), o * e.w_Nmm, e.c_gb, C);
            tc.verifyEqual(row(out, 'KHc'), max(K, e.KHb), 'RelTol', 1e-6);
            share = in.meshes.KHb(k) / row(out, 'KHc');
            tc.verifyEqual([row(out, 'SHr'), row(out, 'SFr')], ...
                [in.meshes.SH(k) * sqrt(share), in.meshes.SF(k) * share], 'RelTol', 1e-9);
            % the page judges this K against the one that uses up what the rating has in hand, so that its
            % check and the safety factors always say the same; the slope is for information
            Ka = in.meshes.KHb(k) * min((in.meshes.SH(k) / in.SH_min)^2, in.meshes.SF(k) / in.SF_min);
            tc.verifyEqual([row(out, 'KHt'), row(out, 'KHa'), row(out, 'slope')], ...
                [row(out, 'KHc'), Ka, row(out, 'f') / in.meshes.b_mm(k)], 'RelTol', 1e-9);
            % the check of the misalignment takes the teeth as the design has them, the check of the teeth
            % allows two shafts the helix correction they do not have yet: only the first may be stricter
            held = true(1, height(in.meshes));
            for j = find(isfinite(in.meshes.SH) & isfinite(in.meshes.SF)).'      % those with a rating
                of = @(id) rowValue(out, sprintf('%s%d', id, j));
                held(j) = of('SHr') >= in.SH_min && of('SFr') >= in.SF_min;
                tc.verifyEqual(of('KHt') <= of('KHa'), held(j), in.meshes.b{j});
            end
            states = {'finding', 'pass'};
            tc.verifyEqual(checkOf(out, 'mesh_tilt').state, states{1 + all(held)});
            tc.verifyTrue(strcmp(checkOf(out, 'teeth').state, 'pass') || ~all(held));
            tc.verifyEqual(ismember('housingfea_slope', {out.warnings.code}), row(out, 'slope') > 0.4);
            % the crown of the design is taken as it is
            made = in;
            made.crown_um = C;
            o4 = gbd.calc.housingfea.compute(made);
            tc.verifyEqual([row(o4, 'KHt'), row(o4, 'SHr')], [row(out, 'KHt'), row(out, 'SHr')], 'RelTol', 1e-9);
            made.crown_um = 0;
            o4 = gbd.calc.housingfea.compute(made);
            tc.verifyEqual(row(o4, 'crown'), 0);
            tc.verifyGreaterThan(row(o4, 'KHt'), row(out, 'KHt'));
            % a value that is missing is asked for, on its own field
            fixed = in;
            fixed.cpl_T_Nm = [];
            o3 = gbd.calc.housingfea.compute(fixed);
            gbd.calc.validateOut(o3, S);
            tc.verifyEqual({warningsOn(o3, 'cpl_T_Nm').code}, {'housingfea_joint_missing'});
            tc.verifyEqual(checkOf(o3, 'mesh_tilt').state, 'not_evaluated');
        end

        function testFootOfTheNoseIsRead(tc)
            % a nose of 90 mm on a wall of 5 mm at z = 100 with four ribs, by hand: two gaps in the half
            % x >= 0, at 45° and -45°, each read once on the wall and once on the nose
            H = struct('nose_d', 80, 'nose', 200, 'back', 0, 'L', 100, 'ribs', struct('n', 4, 't', 6, 'L', 200), ...
                'seats', struct([]), 'thick', struct('front', 5, 'nose', 5, 'rear', 5, 'tip', 5));
            at = @(r, a, z) [r * cosd(a); r * sind(a); z];
            m.X = [at(55, 45, 100), at(45, 45, 110), at(55, -45, 100), at(45, -45, 110)];
            m.n_corner = 4;
            on = true(1, 4);
            r = gbd.calc.housingfea.footRead(m, on, H);
            tc.verifyEqual([r.places, r.unread], [4 0]);
            on(3) = false;
            r = gbd.calc.housingfea.footRead(m, on, H);
            tc.verifyEqual({r.unread, r.where.side, r.where.part, r.where.angle}, {1, 'front', 'wall', -45});
            m.X(:, 2) = at(45, 45, 150);                     % too far ahead: 5 + sqrt(45 x 5) = 20 mm
            tc.verifyEqual(gbd.calc.housingfea.footRead(m, on, H).unread, 2);
            H.nose = 0;
            tc.verifyEqual(gbd.calc.housingfea.footRead(m, on, H).places, 0);
        end

        function testCrownOfSeveralMeshes(tc)
            % by hand, while the whole width carries. The sizing's K_Hβ = 1.15 is a misalignment of its
            % own, q_s = 0.15; the tilt adds q = 0.85 c f/(2 w), as the teeth lose 15 % of it by running
            % in, and the best crown leaves 1/sqrt(3) of the sum
            [w, c, f, KHb] = deal(136, 15, 5, 1.15);
            q = 0.85 * c * f / (2 * w);
            K = 1 + (q + KHb - 1) / sqrt(3);
            M = struct('f', f, 'w', w, 'c', c, 'KHb', KHb, 'SH', 1.5, 'SF', 2.4);
            r = gbd.calc.housingfea.correction(M, 1.2, 1.5);
            tc.verifyEqual(r.crown, sqrt(3) / 4 * (0.85 * f + 2 * (KHb - 1) * w / c), 'RelTol', 2e-2);
            tc.verifyEqual([r.K, r.SH, r.SF], [K, 1.5 * sqrt(KHb / K), 2.4 * KHb / K], 'RelTol', 1e-4);
            tc.verifyEqual([r.score >= 1, r.width, r.tilt], [1 1 1]);
            tc.verifyEqual(r.SH0, 1.5 * sqrt(KHb / (KHb + q)), 'RelTol', 1e-9);
            % a crown never counts as better than the sizing, and a tilt of nothing takes nothing away
            M.f = 0;
            r0 = gbd.calc.housingfea.correction(M, 1.2, 1.5);
            tc.verifyEqual([r0.K, r0.SH, r0.SF], [KHb, 1.5, 2.4], 'RelTol', 1e-9);
            M.f = f;
            % at a rating load 1.375 times as large the tilt is as much larger, and so is its crown; what
            % is left of the safety is the same
            M.over = 1.375;
            r1 = gbd.calc.housingfea.correction(M, 1.2, 1.5);
            tc.verifyEqual([r1.crown / 1.375, r1.SH, r1.f], [r.crown, r.SH, r.f], 'RelTol', 1e-2);
            M.over = 1;
            % the same mesh twice: the same crown
            tc.verifyEqual(gbd.calc.housingfea.correction([M M], 1.2, 1.5).crown, r.crown, 'RelTol', 1e-2);
            % a mesh with 1 % to spare: teeth s times as wide feel s f and carry w/s, and the misalignment
            % of the sizing stays the same in µm, so that s 1.01 K_Hβ = 1 + (q_s s + q s²)/sqrt(3); or the
            % tilt falls to t of itself
            M.SH = 1.2 * sqrt(1.01);
            r = gbd.calc.housingfea.correction(M, 1.2, 1.5);
            tc.verifyLessThan(r.score, 1);
            s = min(roots([q / sqrt(3), (KHb - 1) / sqrt(3) - 1.01 * KHb, 1]));
            tc.verifyEqual([r.width, r.tilt], [s, ((1.01 * KHb - 1) * sqrt(3) - (KHb - 1)) / q], 'RelTol', 1e-2);
            % the crown looks after the mesh with less to spare, not after the most tilted one
            N = M;
            [N.f, N.SH, N.SF] = deal(4 * f, 3, 6);
            both = gbd.calc.housingfea.correction([M N], 1.2, 1.5);
            tc.verifyGreaterThan(min(both.SH ./ [M.SH N.SH]), 0);
            tc.verifyLessThan(both.crown, gbd.calc.housingfea.correction(N, 1.2, 1.5).crown);
            % without safety factors the crown makes the larger K least
            [N.SH, N.SF, M.SH, M.SF] = deal(NaN);
            both = gbd.calc.housingfea.correction([M N], 1.2, 1.5);
            tc.verifyGreaterThan(both.crown, 2 * r.crown);
            tc.verifyTrue(all(isnan(both.score)));
        end

        function testRunningIn(tc)
            % ISO 6336-1:2019, (50): 15 % of the misalignment, at most 6 µm, reached at 40 µm. The part
            % the K_Hβ of the sizing stands for is what is left after running-in
            left = @(varargin) gbd.calc.housingfea.runIn(varargin{:});
            tc.verifyEqual(left([0 10 20], 0), [0 8.5 17], 'RelTol', 1e-12);
            tc.verifyEqual(left([40 60], 0), [34 54], 'RelTol', 1e-12);
            tc.verifyEqual(left([0 10 56], 3.4), [0, 0.85 * 14 - 3.4, 60 - 6 - 3.4], 'RelTol', 1e-12);
            tc.verifyEqual(left(0, 50), 0, 'AbsTol', 1e-12);
            % a load 1.375 times as large: the same in the units of that load
            tc.verifyEqual(left(30, 3, 1.375) * 1.375, left(30 * 1.375, 3 * 1.375), 'RelTol', 1e-12);
            tc.verifyEqual(gbd.calc.housingfea.ownTilt(1.15, 200, 20), 3, 'RelTol', 1e-12);
            for K = [1.6 2 2.7]
                f = gbd.calc.housingfea.ownTilt(K, 200, 20);
                tc.verifyEqual(gbd.calc.housingfea.crownedLoad(f, 200, 20, 0), K, 'RelTol', 1e-9);
            end
            % teeth that have run in hold a carrier less upright
            J = struct('T', 0, 'mu', 0, 'k', 5000, 'shaft', [1e-3 0], 'arm', NaN, 'reach', 0, 'side', [0 0]);
            G = struct('w', 200, 'c', 20, 'width', 50, 'n', 4, 'dir', NaN, 'slope', [0 0]);
            new = gbd.calc.housingfea.tiltThrough(J, G);
            [G.own, G.over] = deal(3, 1);
            worn = gbd.calc.housingfea.tiltThrough(J, G);
            tc.verifyGreaterThan(worn.f, new.f);
            tc.verifyLessThan(worn.f, new.f / 0.85);
        end

        function testCrownOfTheMadePlanets(tc)
            % both senses of the propeller moment, sun and ring: one crown in whole µm; what is left
            % of the safety is that of the page's own formulas. Only the housing of the design counts
            res = designCase('M1');
            sets = gbd.calc.housingfea.designSets(res);
            in = withSet(gbd.calc.housingfea.spec(), sets(1));
            in.h_mm = 30;
            c = gbd.calc.housingfea.planetCrown(res, in);
            tc.assertNotEmpty(c);
            tc.verifyEqual({c.mesh.mate}, {'mid', 'ring1', 'mid', 'ring1'});
            tc.verifyEqual({c.part, c.um == round(c.um), c.um > 0}, {'planet', true, true});
            tc.verifyEqual(c.ok, all([c.mesh.SH] >= c.SH_min & [c.mesh.SF] >= c.SF_min));
            % the crown is there for the mesh with the least to spare (K_c counts all deviations, K_g the
            % tilt alone, so that the two cannot be compared mesh by mesh)
            least = @(SH, SF) min([SH / c.SH_min, SF / c.SF_min]);
            none = gbd.calc.housingfea.correction(c.M, c.SH_min, c.SF_min, @(C, s, q) gbd.calc.housingfea.planetTilt(c.X, C, s, q), 0);
            tc.verifyGreaterThan(least([c.mesh.SH], [c.mesh.SF]), least(none.SH, none.SF));
            % doing it again from what it hands out takes no new housing
            again = gbd.calc.housingfea.crownFor(c.X, c.M, c.SH_min, c.SF_min);
            tc.verifyEqual([again.um, again.SH], [c.um, c.mesh.SH], 'RelTol', 1e-6);
            other = in;
            other.wall_mm = 8;
            tc.verifyEmpty(gbd.calc.housingfea.planetCrown(res, other));
            tc.verifyEmpty(gbd.calc.housingfea.planetCrown(designCase('M0')));
        end

        function testSafetyOfTheTeeth(tc)
            % the safety factors of the rating at the rated torque, the ring with the shorter teeth
            % it is made with; none at the limit load, which does not tire a tooth
            res = designCase('M1');
            H = gbd.calc.housingfea.designHousing(res);
            P = gbd.arch.parts(res);
            e = P.meshes(1);
            in = res.R.in;
            r = e.ref.r;
            own = H.meshes(strcmp({H.meshes.name}, 'mesh1'));
            tc.verifyEqual([own.SH, own.SF], [r.S_H, min(r.S_F1, r.S_F2)]);
            m = gbd.calc.planetary.madeRing(res);
            k = strcmp({H.meshes.b}, 'ring1');
            tc.verifyEqual([H.meshes(k).SH, H.meshes(k).SF], [m.SH, m.SF]);
            tc.verifyGreaterThanOrEqual([H.meshes.SH], in.SH_min);
            tc.verifyGreaterThanOrEqual([H.meshes.SF], in.SF_min);
            limit = gbd.calc.housingfea.designHousing(res, true).meshes;
            tc.verifyTrue(all(isnan([limit.SH, limit.SF])));
            % the planets run between the ring and the sun, whose shaft has bearings
            tc.verifyEqual({H.meshes(isnan([H.meshes.dir])).b}, {'ring1', 'mid'});
        end

        % ---------------------------------------------------------------- the page

        function testLoadsOnlyCombine(tc)
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            out = gbd.calc.housingfea.compute(in);
            two = in;
            for f = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
                two.seats.(f{1}) = 2 * in.seats.(f{1});
            end
            o2 = gbd.calc.housingfea.compute(two);
            for id = {'u4', 't4', 'f1', 'sigma', 'u_max'}
                tc.verifyEqual(rowValue(o2, id{1}), 2 * rowValue(out, id{1}), 'RelTol', 1e-6, id{1});
            end
            tc.verifyEqual(rowValue(o2, 'mode1'), rowValue(out, 'mode1'));
            % f by hand: the slope of the shaft from the two displacements in its one plane
            e = in.meshes(1, :);
            q = abs(rowValue(out, 'f1')) * e.c_gb / (2 * e.w_Nmm);
            tc.verifyEqual(rowValue(out, 'KHb1'), 1 + q, 'RelTol', 1e-9);
            tc.verifyLessThan(q, 1);
        end

        function testThickerWallIsStiffer(tc)
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            out = gbd.calc.housingfea.compute(in);
            in.wall_mm = 0.7 * in.wall_mm;
            thin = gbd.calc.housingfea.compute(in);
            tc.verifyLessThan(rowValue(thin, 'k2'), rowValue(out, 'k2'));
            tc.verifyGreaterThan(rowValue(thin, 'sigma'), rowValue(out, 'sigma'));
            tc.verifyLessThan(rowValue(thin, 'mass'), rowValue(out, 'mass'));
        end

        function testCoarseMeshIsAFinding(tc)
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            S = gbd.calc.housingfea.spec();
            out = gbd.calc.housingfea.compute(in, 2.5);
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'finding');
            w = warningsOn(out, 'h_mm');
            tc.verifyEqual({w.code}, {'housingfea_convergence'});
            tc.verifyTrue(isfinite(out.headline.value));
        end

        function testTheSupportIsNamed(tc)
            % the note says both supports; pads hold the housing less than the whole rim
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            out = gbd.calc.housingfea.compute(in);
            w = out.warnings(strcmp({out.warnings.code}, 'housingfea_support_note'));
            tc.verifyEqual({w.severity}, {'info'});
            tc.verifySubstring(w.msg_en, gbd.ui.str('choice_housingfea_support_rim', 'en'));
            tc.verifySubstring(w.msg_en, gbd.ui.str('choice_housingfea_support_pads', 'en'));
            in.housingfea_support = 'pads';
            o2 = gbd.calc.housingfea.compute(in);
            tc.verifyLessThan(rowValue(o2, 'mode1'), rowValue(out, 'mode1'));
            tc.verifyLessThan(rowValue(o2, 'k2'), rowValue(out, 'k2'));
        end

        function testWithoutTheToolbox(tc)
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            with = gbd.calc.housingfea.compute(in);
            gbd.calc.shared.toolbox('pde', false);
            out = gbd.calc.housingfea.compute(in);
            tc.verifyEqual(out.headline, with.headline);
            tc.verifyEqual({out.checks.id}, {with.checks.id});
            tc.verifyEqual(unique({out.checks.state}), {'pass'});
            % and no function of a toolbox is named in the package
            files = dir(fullfile(fileparts(which('gbd.calc.housingfea.spec')), '**', '*.m'));
            for f = files.'
                code = regexprep(fileread(fullfile(f.folder, f.name)), '%[^\n]*', '');
                tools = 'createpde|femodel|fegeometry|generateMesh|assembleFEMatrices|knnsearch|pdist2';
                tc.verifyEmpty(regexp(code, ['(?<![\w.])(' tools ')\('], 'match'), f.name);
            end
        end

        function testFaultsOfTheTables(tc)
            S = gbd.calc.housingfea.spec();
            in = gbd.calc.defaults(S);
            cases = {
                'outline', @(t) setCell(t, 'x_mm', 1, 40),        'housingfea_mirror'
                'outline', @(t) t([], :),                         'housingfea_empty'
                'walls',   @(t) setCell(t, 'z_mm', 1, 900),       'housingfea_cell'
                'masses',  @(t) t([], :),                         'housingfea_empty'
                'seats',   @(t) setCell(t, 'B_mm', 2, 0),         'housingfea_cell'
                'seats',   @(t) setCell(t, 'role', 1, {''}),      'housingfea_word'
                'seats',   @(t) setCell(t, 'x_mm', 2, 5),         'housingfea_mirror'
                'seats',   @(t) setCell(t, 'role', 2:4, {'qj'}),  'housingfea_no_roller'
                'seats',   @(t) setCell(t, 'D_mm', 1, 238),       'housingfea_part'
                'masses',  @(t) setCell(t, 'part', 2, {'mid'}),   'housingfea_no_shaft'};
            for k = 1:size(cases, 1)
                bad = in;
                bad.(cases{k, 1}) = cases{k, 2}(in.(cases{k, 1}));
                out = gbd.calc.housingfea.compute(bad);
                gbd.calc.validateOut(out, S);
                what = sprintf('case %d, %s', k, cases{k, 3});
                w = warningsOn(out, cases{k, 1});
                tc.verifyTrue(any(strcmp({w.code}, cases{k, 3})), what);
                tc.verifyTrue(all(strcmp({out.checks.state}, 'not_evaluated')), what);
            end
            % a fault among the meshes leaves the rest of the result
            for c = {'housingfea_no_shaft', setCell(in.meshes, 'a', 1, {'mid'}); ...
                    'housingfea_empty', in.meshes([], :)}.'
                bad = in;
                bad.meshes = c{2};
                out = gbd.calc.housingfea.compute(bad);
                gbd.calc.validateOut(out, S);
                tc.verifyEqual({out.checks.state}, {'pass', 'not_evaluated', 'pass', 'pass', 'pass'}, c{1});
                tc.verifyEqual({warningsOn(out, 'meshes').code}, c(1), c{1});
            end
            % a mass of 0 is the bare housing, which vibrates faster
            bare = in;
            bare.masses.m_kg(1:3) = 0;
            tc.verifyGreaterThan(rowValue(gbd.calc.housingfea.compute(bare), 'mode1'), ...
                rowValue(gbd.calc.housingfea.compute(in), 'mode1'));
        end

        function testAdviceClearsTheFinding(tc)
            % the warning names the input of the weakest zone, its new thickness and the button that sizes the
            % housing. Who enters these thicknesses one after the other has a housing that holds
            S = gbd.calc.housingfea.spec();
            in = gbd.calc.defaults(S);
            for f = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
                in.seats.(f{1}) = 100 * in.seats.(f{1});
            end
            out = gbd.calc.housingfea.compute(in);
            tc.assertEqual(checkOf(out, 'yield').state, 'finding');
            w = out.warnings(ismember({out.warnings.code}, {'housingfea_yield', 'housingfea_rupture'}));
            tc.assertNumElements(w, 1);                          % one word, on the worse of the two
            tc.verifySubstring(w.action_en, 'Size the housing');
            thick = out;
            for k = 1:8
                label = S.inputs(strcmp({S.inputs.id}, w.field)).label_en;
                t = regexp(w.action_en, ['Set “' regexptranslate('escape', label) '” to about ([\d.]+) mm'], 'tokens', 'once');
                tc.assertNotEmpty(t, w.action_en);
                fprintf('advice %d: S %.3f S_B %.3f, %s = %s mm\n', k, rowValue(thick, 'S'), rowValue(thick, 'S_B'), w.field, t{1});
                t = str2double(t{1});
                tc.assertTrue(isempty(in.(w.field)) || t > in.(w.field), w.action_en);
                in.(w.field) = t;
                thick = gbd.calc.housingfea.compute(in);
                w = thick.warnings(ismember({thick.warnings.code}, {'housingfea_yield', 'housingfea_rupture'}));
                if isempty(w)
                    break
                end
            end
            fprintf('advice after %d: S %.3f S_B %.3f\n', k, rowValue(thick, 'S'), rowValue(thick, 'S_B'));
            tc.verifyGreaterThanOrEqual(min(rowValue(thick, 'S'), rowValue(thick, 'S_B')), in.Smin);
            tc.verifyTrue(any(strcmp({thick.warnings.code}, 'housingfea_joint_moved')));
        end

        function testThickerWallOnADesign(tc)
            % every design takes a thicker wall: a nose keeps its bore and grows outwards, and an
            % inner wall that grows over the parting plane takes it along
            S = gbd.calc.housingfea.spec();
            for arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
                sets = gbd.calc.housingfea.designSets(designCase(arch{1}));
                in = withSet(S, sets(1));
                in.wall_mm = 8;
                r = gbd.calc.housingfea.readHousing(in);
                tc.verifyEmpty(r.faults, arch{1});
                tc.verifyNumElements(r.parts, 2 + (r.H.plate > 0), arch{1});
                tc.verifyLessThanOrEqual(abs(r.H.joint - in.joint_mm), 4, arch{1});
                walls = [r.H.walls, r.H.L - 4 * (r.H.nose > 0)];
                tc.verifyGreaterThanOrEqual(min(abs(walls - r.H.joint)), 4 - 1e-9, arch{1});
            end
        end

        function testNoDesignNoSet(tc)
            tc.verifyEmpty(gbd.calc.housingfea.designSets([]));
            tc.verifyEmpty(gbd.calc.housingfea.designHousing([]));
        end
    end
end

% ---------------------------------------------------------------- bodies and their solution

function p = ringPart(D, d, t)
% A ring as a part: a pad of the diameter D and height t with a hole d.
pad = struct('name', 'Disc', 'type', 'Pad', 'args', struct('outline', gbd.cad.hullOutline([0 0 D]), ...
    'circles', [], 'z0', 0, 'z1', t));
bore = struct('name', 'Bore', 'type', 'Pocket', 'args', struct('outline', [], 'circles', [0 0 d], 'z0', 0, 'z1', t));
p = struct('features', [pad, bore]);
end

function p = lines(x, y)
% A closed polygon as gbd.cad.profileArea takes it.
q = [x(:), y(:)];
next = circshift(q, -1);
for k = size(q, 1):-1:1
    p(k) = struct('type', 'line', 'p', [q(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end

function d = heights(s)
% The smallest height of each triangle of a section.
[a, b, c] = deal(s.P(s.T(:, 1), :), s.P(s.T(:, 2), :), s.P(s.T(:, 3), :));
[u, v] = deal(b - a, c - a);
d = abs(u(:, 1) .* v(:, 2) - u(:, 2) .* v(:, 1)) ./ max([vecnorm(u, 2, 2), vecnorm(v, 2, 2), vecnorm(c - b, 2, 2)], [], 2);
end

function stop = counted(solved)
% A watcher of gbd.calc.shared.pace that counts the solutions and stops none.
solved('n') = solved('n') + 1;
stop = false;
end

function edgeIsDrawn(tc, X, a, what)
% The free edge of the gusset a in the mesh nodes X: its foot on the wall, a node where its stress is read, and between
% them the straight line of the drawing. The mesh is the half x >= 0 of the housing.
out = [cosd(a.angle); sind(a.angle)];
s = out.' * X(1:2, :);
v = [-out(2), out(1)] * X(1:2, :);
d = sign(diff(a.z)) * (X(3, :) - a.z(1));
drawn = @(d) a.r(2) + d * diff(a.r(2:3)) / abs(diff(a.z));
for y = [-0.5, 0.5] * a.t
    if a.r(2) * out(1) - y * out(2) < 0
        continue
    end
    on = abs(v - y) < 1e-6;
    for at = [0, a.read]
        tc.verifyLessThan(min(hypot(s(on) - drawn(at), d(on) - at)), 0.05, sprintf('%s: a node on the edge, %g mm from the wall', what, at));
    end
    on = on & d > 0.1 & d < a.read + 0.1 & s > a.r(3) + a.read;
    [~, ~, k] = unique(round(d(on), 6));
    off = accumarray(k(:), s(on) - drawn(d(on)), [], @max);
    tc.verifyLessThan(max(abs(off)), 0.05, [what ': the edge is straight from the wall to where the stress is read']);
end
end

function s = ribStress(tc, m, axes, at)
% The column of testRibIsTheTriangleItself, its plate held at the ends: the stress on the edge of the rib at the two
% points at, and the largest one above and outside them. NaN where no node lies there. axes: which axes are x, y and z.
X = m.X(axes, :);
to = zeros(3, 1);
to(axes == 3) = 150;
[~, B] = evenLoad(m, @(q) q(axes == 3, :) > 150 - 1e-6, to);
u = half(m, tc.MAT, X(1, :) > 130 - 1e-6, 2).solve(1000 * B(:, 1));
all = gbd.calc.housingfea.stresses(m, u, tc.MAT.E, tc.MAT.nu);
X = X(:, 1:m.n_corner);
s = nan(1, 3);
for k = 1:2
    s(k) = max([NaN; all(vecnorm(X([1 3], :) - at(k, :).') < 1e-3, 7)]);
end
s(3) = max(all(X(3, :) > at(1, 2) - 1e-6 & X(1, :) > at(2, 1) - 1e-6 & abs(X(2, :)) < 4 + 1e-6, 7));
fprintf('rib: %s MPa\n', mat2str(s, 4))
end

function h = half(m, mat, held, side)
% The half x >= 0 with the held nodes, for symmetric (1) or antisymmetric (2) motion.
[K, M] = gbd.calc.housingfea.matrices(m.X, m.E, mat);
plane = m.X(1, :) < 1e-9;
fixed = [held | plane & side == 1, repmat(held | plane & side == 2, 1, 2)];
free = find(~fixed);
D = decomposition(K(free, free), 'chol');
n = numel(fixed);
h.solve = @(f) full(sparse(free, 1, D \ full(f(free)), n, 1));
h.modes = @(k) sort(sqrt(eigs(@(x) D \ x, numel(free), M(free, free), k, 'smallestabs', ...
    'IsFunctionSymmetric', true))).' / (2 * pi);
end

function [F, B] = evenLoad(m, where, c)
% The nodal forces on the half for unit loads on a surface that the plane x = 0 halves.
x = m.X(:, m.F(1:3, :));
F = m.F(:, all(reshape(where(x), 3, [])));
[W, A] = gbd.calc.housingfea.coupling(m.X, F, c);
S = diag([-1 1 1 1 -1 -1]);
B = full(W / (A + S * A * S));
end

function [w, sigma, f] = plate(a, b, t, mat)
% An annular plate, clamped at b, free at a: the deflection of the inner edge per force along
% the axis there, the radial bending stress at r per force and the two lowest natural
% frequencies for 0 to 5 nodal diameters (rows). Kirchhoff's plate; the shear deflection ln(b/a)/(2π κ G t),
% κ = 5/6, is added to w.
D = mat.E * t^3 / 12 / (1 - mat.nu^2);
W = @(r) [1, log(r), r^2, r^2 * log(r)];
W1 = @(r) [0, 1 / r, 2 * r, 2 * r * log(r) + r];
W2 = @(r) [0, -1 / r^2, 2, 2 * log(r) + 3];
Mr = @(r) -D * (W2(r) + mat.nu / r * W1(r));
c = [W(b); W1(b); Mr(a); 2 * pi * a * D * [0 0 0 4 / a]] \ [0; 0; 0; 1];
w = abs(W(a) * c) + log(b / a) / (2 * pi * 5 / 6 * mat.E / 2 / (1 + mat.nu) * t);
sigma = @(r) 6 / t^2 * Mr(r) * c;
f = zeros(6, 2);
for n = 0:5
    x = linspace(1, 16, 600) / b;
    y = arrayfun(@(k) plateDeterminant(k, n, a, b, mat.nu), x);
    j = find(y(1:end - 1) .* y(2:end) < 0, 2);
    for i = 1:2
        k = fzero(@(k) plateDeterminant(k, n, a, b, mat.nu), x(j(i) + [0 1]));
        f(n + 1, i) = k^2 / (2 * pi) * sqrt(D / (mat.rho * t));
    end
end
end

function d = plateDeterminant(k, n, a, b, nu)
% The boundary conditions of the plate for W = J, Y, I, K of order n, whose Laplacian is
% -k² W or k² W: no deflection and slope at b, no moment and edge force at a.
F = {@besselj, @bessely, @besseli, @besselk};
A = zeros(4);
for i = 1:4
    W = @(r) F{i}(n, k * r);
    lap = k^2 * (1 - 2 * (i < 3));
    slope = @(r) (W(r * (1 + 1e-6)) - W(r * (1 - 1e-6))) / (2e-6 * r);
    A(:, i) = [W(b); slope(b); lap * W(a) - (1 - nu) * (slope(a) / a - n^2 * W(a) / a^2); ...
        lap * slope(a) - (1 - nu) * n^2 / a^2 * (slope(a) - W(a) / a)];
    A(:, i) = A(:, i) / max(abs(A(:, i)));
end
d = det(A);
end

function [f, w] = shellRitz(n, r, L, t, mat, both)
% The three lowest natural frequencies of a thin cylinder with n waves around it, clamped at
% z = 0 and, with both, at z = L: Ritz's method with Love's strains,
%   u = U(z) cos nθ, v = V(z) sin nθ, w = W(z) cos nθ,
% the amplitudes twelve Legendre polynomials times the factor that holds them at the ends. w is
% the mean deflection of the end z = L under a unit force across the axis (n = 1), spread
% evenly over the end: it works on (W - V)/2.
[x, g] = gauss(40);
z1 = 2 / L;
[B0, B1] = trial(x, 12, both, 1);
[C0, C1, C2] = trial(x, 12, both, 2);
[B1, C1, C2] = deal(B1 * z1, C1 * z1, C2 * z1^2);
o = zeros(size(B0));
stretch = {[B1, o, o], [o, n / r * B0, C0 / r], [-n / r * B0, B1, o]};
bend = {[o, o, -C2], [o, n / r^2 * B0, n^2 / r^2 * C0], [o, 2 / r * B1, 2 * n / r * C1]};
in = @(A, B) A.' * (g * L / 2 .* B);
energy = @(e) in(e{1}, e{1}) + in(e{2}, e{2}) + mat.nu * (in(e{1}, e{2}) + in(e{2}, e{1})) ...
    + (1 - mat.nu) / 2 * in(e{3}, e{3});
C = mat.E * t / (1 - mat.nu^2);
K = C * energy(stretch) + C * t^2 / 12 * energy(bend);
M = mat.rho * t * blkdiag(in(B0, B0), in(B0, B0), in(C0, C0));
f = mink(sqrt(abs(eig((K + K.') / 2, (M + M.') / 2))).', 3) / (2 * pi);
if nargout > 1
    V1 = trial(1, 12, both, 1);
    W1 = trial(1, 12, both, 2);
    e = [zeros(1, 12), -V1 / 2, W1 / 2].';
    w = e.' * ((K + K.') / 2 * pi * r \ e);
end
end

function [B0, B1, B2] = trial(x, count, both, order)
hold = 1;
for i = 1:order
    hold = conv(hold, [1 1]);
    if both
        hold = conv(hold, [1 -1]);
    end
end
[B0, B1, B2] = deal(zeros(numel(x), count));
[p0, p1] = deal(1, [1 0]);
for j = 1:count
    q = conv(p0, hold);
    B0(:, j) = polyval(q, x);
    B1(:, j) = polyval(polyder(q), x);
    B2(:, j) = polyval(polyder(polyder(q)), x);
    p2 = ((2 * j + 1) * conv([1 0], p1) - j * [0 0 p0]) / (j + 1);
    [p0, p1] = deal(p1, p2);
end
end

function [x, w] = gauss(n)
b = (1:n - 1) ./ sqrt(4 * (1:n - 1).^2 - 1);
[V, D] = eig(diag(b, 1) + diag(b, -1));
[x, i] = sort(diag(D));
w = 2 * V(1, i).'.^2;
end

% ---------------------------------------------------------------- the housing and its tables

function H = behind(H, z)
% The rear bearings of the gear shafts begin at z, with their four-point bearing behind.
for k = find(ismember({H.seats.part}, {'input', 'mid'}) & [H.seats.z0] < 40)
    H.seats(k).z0 = z - H.seats(k).B * strcmp(H.seats(k).role, 'qj');
end
end

function T = seatRows(p)
% The seats of a housing half, rows [d z0 z1 x y].
s = p.surfaces(ismember({p.surfaces.type}, {'bearing_seat_housing', 'ring_seat'}));
T = [[s.d].', [s.z0].', [s.z1].', vertcat(s.center)];
end

function t = setCell(t, name, row, value)
t.(name)(row) = value;
end
