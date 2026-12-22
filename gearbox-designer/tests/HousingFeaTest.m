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
                plan = P.parts(startsWith({P.parts.id}, 'housing_'));
                sets = gbd.calc.housingfea.designSets(res);
                r = gbd.calc.housingfea.readHousing(withSet(S, sets(1)));
                tc.assertEmpty([r.faults, r.notes], arch{1});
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

        function testBalanceReciprocityAndMirror(tc)
            % M3 has two idler shafts off the plane of symmetry
            res = designCase('M3');
            H = gbd.calc.housingfea.designHousing(res);
            s = H.seats(~ismember({H.seats.role}, {'pass', 'relief'}));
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
            [~, last] = max([H.seats(own).z0]);
            tilt = rowValue(out, sprintf('t%d', own(last)));          % mrad
            tc.verifyGreaterThan(tilt, limit(1));
            tc.verifyLessThan(tilt, limit(2));
        end

        function testEveryArchitecture(tc)
            % the designs as they come to the page, the study on the page's own mesh, the others
            % on a coarse one
            S = gbd.calc.housingfea.spec();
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
                    t = tic;
                    out = gbd.calc.housingfea.compute(in);
                    t = toc(t);
                    what = sprintf('%s, set %d', arch{1}, k);
                    gbd.calc.validateOut(out, S);
                    tc.verifyFalse(any(strcmp({out.checks.state}, 'not_evaluated')), what);
                    tc.verifyLessThan(rowValue(out, 'balance'), 1e-4, what);
                    tc.verifyGreaterThan(rowValue(out, 'mode1'), 5, what);
                    % the second set, the limit load, needs no new solution
                    limit = [60 8];
                    tc.verifyLessThan(t, limit(k), what);
                end
            end
            tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'pass');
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
            tc.verifyEqual({out.checks.state}, {'pass', 'pass', 'pass', 'pass'});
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
                tc.verifyEqual({out.checks.state}, {'pass', 'not_evaluated', 'pass', 'pass'}, c{1});
                tc.verifyEqual({warningsOn(out, 'meshes').code}, c(1), c{1});
            end
            % a mass of 0 is the bare housing, which vibrates faster
            bare = in;
            bare.masses.m_kg(1:3) = 0;
            tc.verifyGreaterThan(rowValue(gbd.calc.housingfea.compute(bare), 'mode1'), ...
                rowValue(gbd.calc.housingfea.compute(in), 'mode1'));
        end

        function testAdviceClearsTheFinding(tc)
            % the wall the warning names carries the load
            in = gbd.calc.defaults(gbd.calc.housingfea.spec());
            for f = {'Fx_N', 'Fy_N', 'Fz_N', 'Mz_Nm'}
                in.seats.(f{1}) = 100 * in.seats.(f{1});
            end
            out = gbd.calc.housingfea.compute(in);
            tc.assertEqual(checkOf(out, 'yield').state, 'finding');
            w = out.warnings(strcmp({out.warnings.code}, 'housingfea_yield'));
            asked = str2double(regexp(w.action_en, '[\d.]+(?= mm)', 'match', 'once'));
            tc.assertGreaterThan(asked, in.wall_mm);
            in.wall_mm = asked;
            thick = gbd.calc.housingfea.compute(in);
            tc.verifyGreaterThan(rowValue(thick, 'S'), 0.9);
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
