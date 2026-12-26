classdef HousingThermTest < matlab.unittest.TestCase
    %HOUSINGTHERMTEST The thermal deformation of the housing (gbd.calc.housingtherm): conduction
    %   and expansion against closed solutions and against the Partial Differential Equation
    %   Toolbox, the balance of the heat, the page with its bad inputs and languages, a mesh too
    %   coarse, the page without the toolbox and the housing of every arrangement.

    properties (Constant)
        MAT = struct('E', 72000, 'nu', 0.33, 'alpha', 21.5e-6, 'rho', 1)
    end

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (Test)

        function testBasics(tc)
            S = gbd.calc.housingtherm.spec();
            d = gbd.calc.defaults(S);
            [one, wide] = deal(d.outline, d.seats);
            one.D_mm(1) = NaN;
            wide.part{2} = '';
            bad = struct('field', {'L_mm', 'k_WmK', 'hin', 'outline', 'seats', 'housingtherm_second', 'h_mm'}, ...
                'value', {[], 0, NaN, one, wide, 'glued', -1});
            verifyCalcBasics(tc, S, @gbd.calc.housingtherm.compute, bad);
        end

        function testHollowCylinder(tc)
            % a tube with heat into its bore and air on its outside: ln(r2/r1)/(2 pi k L) and the
            % film, faces at the ends insulated
            [d1, d2, L, k, h, Q] = deal(80, 160, 40, 138, 200, 500);
            m = gbd.calc.housingfea.solidMesh(ringPart(d2, d1, L), 8);
            [in, out] = sides(m, d1, d2);
            r = gbd.calc.housingtherm.conduct(m, k, struct('faces', out, 'h', h, 'T', 50), struct('faces', in, 'Q', Q / 2));
            outside = 50 + Q / (h * pi * d2 * L * 1e-6);
            inside = outside + Q * log(d2 / d1) / (2 * pi * k * L * 1e-3);
            R = hypot(m.X(1, :), m.X(2, :));
            tc.verifyEqual(mean(r.T(R < d1 / 2 + 0.01)) - 50, inside - 50, 'RelTol', 5e-3);
            tc.verifyEqual(mean(r.T(R > d2 / 2 - 0.01)) - 50, outside - 50, 'RelTol', 5e-3);
            tc.verifyLessThan(abs(r.balance), 1e-9);
            tc.verifyEqual(r.Q, Q / 2, 'RelTol', 1e-9);
            tc.verifyError(@() gbd.calc.housingtherm.conduct(m, k, struct('faces', {}, 'h', {}, 'T', {}), ...
                struct('faces', in, 'Q', 1)), 'gbd:calc:housingtherm:film');
        end

        function testUniformTemperatureIsStressFree(tc)
            % an even temperature: only growth, alpha dT of every length, and no stress
            m = gbd.calc.housingfea.solidMesh(ringPart(160, 80, 40), 10);
            K = gbd.calc.housingfea.matrices(m.X, m.E, tc.MAT);
            u = gbd.calc.housingtherm.expand(m, K, 120 * ones(size(m.X, 2), 1), tc.MAT, 20);
            U = reshape(u, [], 3).';
            v = U - U(:, 1) - tc.MAT.alpha * 100 * (m.X - m.X(:, 1));
            tc.verifyLessThan(max(abs(v(:))), 1e-9);
            s = heatStress(m, u, 100 * ones(m.n_corner, 1), tc.MAT);
            tc.verifyLessThan(max(abs(s(:))), 1e-6);
        end

        function testLinearTemperatureBendsWithoutStress(tc)
            % a free body whose temperature rises evenly along z bends and has no stress: u_z =
            % alpha c (z² - x² - y²)/2, u_x = alpha c x z, u_y = alpha c y z. The elements hold it exactly
            m = gbd.calc.housingfea.solidMesh(ringPart(160, 80, 40), 12);
            K = gbd.calc.housingfea.matrices(m.X, m.E, tc.MAT);
            c = 0.5;
            [x, y, z] = deal(m.X(1, :).', m.X(2, :).', m.X(3, :).');
            u = gbd.calc.housingtherm.expand(m, K, 20 + c * z, tc.MAT, 20);
            exact = tc.MAT.alpha * c * [x .* z; y .* z; (z.^2 - x.^2 - y.^2) / 2];
            % less a motion as a whole along y and z and about x, which the supports choose
            n = numel(x);
            o = zeros(n, 1);
            rigid = [o, o, o; o + 1, o, -z; o, o + 1, y];
            d = u - exact;
            d = d - rigid * (rigid \ d);
            tc.verifyLessThan(max(abs(d)), 1e-7 * max(abs(exact)));
            s = heatStress(m, u, c * z(1:m.n_corner), tc.MAT);
            tc.verifyLessThan(max(abs(s(:))), 1e-5);
        end

        function testAgainstTheToolbox(tc)
            tc.assumeTrue(gbd.calc.shared.toolbox('pde').ok, 'the toolbox is needed');
            m = gbd.calc.housingfea.solidMesh(ringPart(120, 60, 30), 15);
            K = gbd.calc.housingtherm.conduction(m, 138);
            model = createpde(1);
            geometryFromMesh(model, m.X, double(m.E));
            specifyCoefficients(model, 'm', 0, 'd', 0, 'c', 0.138, 'a', 0, 'f', 0);
            Q = assembleFEMatrices(model, 'K').K;
            tc.verifyLessThan(full(max(abs(K - Q), [], 'all')), 1e-10 * full(max(abs(K), [], 'all')));
            % the whole page by both methods
            in = gbd.calc.defaults(gbd.calc.housingtherm.spec());
            in.housingtherm_second = 'pde';
            out = gbd.calc.housingtherm.compute(in);
            c = checkOf(out, 'second_method');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyLessThan(c.value, 1e-4);
        end

        function testWithoutTheToolbox(tc)
            gbd.calc.shared.toolbox('pde', false);
            tc.addTeardown(@() gbd.calc.shared.toolbox('pde', []));
            in = gbd.calc.defaults(gbd.calc.housingtherm.spec());
            in.housingtherm_second = 'pde';
            out = gbd.calc.housingtherm.compute(in);
            gbd.calc.validateOut(out, gbd.calc.housingtherm.spec());
            c = checkOf(out, 'second_method');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifySubstring(c.reason_en, 'Partial Differential Equation Toolbox');
            tc.verifyEqual(checkOf(out, 'tilt').state, 'pass');
        end

        function testEqualMeshesProveNothing(tc)
            % elements of 60 mm are as large as this housing takes: the coarser mesh of the
            % comparison is the same one, so no change is no proof
            in = gbd.calc.defaults(gbd.calc.housingtherm.spec());
            in.h_mm = 60;
            out = gbd.calc.housingtherm.compute(in);
            tc.verifyEqual({out.warnings.code}, {'housingtherm_same_mesh'});
            c = checkOf(out, 'mesh_convergence');
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyTrue(isnan(c.value));
            tc.verifySubstring(c.reason_en, 'Both meshes came out the same');
            in.h_mm = 40;
            out = gbd.calc.housingtherm.compute(in);
            tc.verifyEmpty(out.warnings);
            c = checkOf(out, 'mesh_convergence');
            tc.verifyEqual(c.state, 'pass');
            tc.verifyGreaterThan(c.value, 0);
        end

        function testAnEvenHousingFollowsTheSimpleRule(tc)
            % no heat from the bearings, no difference between oil and air: every length grows by
            % alpha dT, no axis tilts
            S = gbd.calc.housingtherm.spec();
            in = gbd.calc.defaults(S);
            in.seats.Q_W(~isnan(in.seats.Q_W)) = 0;
            [in.Tin_C, in.Tair_C] = deal(110);
            out = gbd.calc.housingtherm.compute(in);
            tc.verifyEqual(rowValue(out, 'a1'), 1000 * in.alpha_1K * 110 * 90, 'RelTol', 1e-6);
            tc.verifyEqual(rowValue(out, 'grow1'), 1000 * in.alpha_1K * 70 * 90, 'RelTol', 1e-2);
            tc.verifyLessThan(rowValue(out, 'f1'), 1e-3);
            tc.verifyLessThan(rowValue(out, 'stress'), 1e-3);
            tc.verifyLessThan(rowValue(out, 'oval1'), 1e-2);
        end

        function testStory(tc)
            % the report of the page: the simple rule and the share of the allowance
            in = gbd.calc.defaults(gbd.calc.housingtherm.spec());
            verifyCalcStory(tc, 'advanced.housingtherm', in, gbd.calc.housingtherm.compute(in));
        end

        function testEveryMeshHasTheSameWettedFaces(tc)
            % a side of the nose that stands beside its circle keeps to the air. Were it wetted by the oil on some
            % meshes, as it once was, seats of the nose would grow by 2.3 % more there and the mean temperature
            % be 0.36 K higher. The elements alone change them by 0.5 % and 0.05 K (eleven meshes, 8.5 to 35 mm)
            S = gbd.calc.housingtherm.spec();
            sets = gbd.calc.housingtherm.designSets(designCase('M1'));
            in = withSet(S, sets(1));
            sizes = [12 17 25];
            T = nan(size(sizes));
            grow = [];
            for k = 1:numel(sizes)
                in.h_mm = sizes(k);
                out = gbd.calc.housingtherm.compute(in);
                T(k) = rowValue(out, 'Tmean');
                grow(k, :) = [out.rows(startsWith({out.rows.id}, 'grow')).value]; %#ok<AGROW>
            end
            tc.verifyLessThan(max(max(grow) ./ min(grow)) - 1, 0.01);
            tc.verifyLessThan(max(T) - min(T), 0.15);
        end

        function testAThickPlateIsReadAtItsOwnThickness(tc)
            % the bearings in a plate four times as thick as the shell warm it. At the corner of a seat the
            % elements show 53 to 56 MPa, a peak the casting has a fillet for. The stress of the page is
            % read as far from it as the plate is thick, and finer elements leave it as it is
            S = gbd.calc.housingtherm.spec();
            sets = gbd.calc.housingtherm.designSets(designCase('M1'));
            in = withSet(S, sets(1));
            for id = {'wall_rear_mm', 'wall_front_mm', 'wall_nose_mm', 'wall_tip_mm', 'wall_hub_mm', 'rib_n'}
                in.(id{1}) = [];                         % all but the plate as thick as the shell
            end
            in.plate_mm = 20;
            warm = in.seats.z0_mm >= in.joint_mm - 20 & in.seats.z0_mm <= in.joint_mm + in.plate_mm;
            in.seats.Q_W(~isnan(in.seats.Q_W)) = 0;
            in.seats.Q_W(warm) = 200;
            [in.Tin_C, in.Tair_C] = deal(80);
            for h = [30 21]
                in.h_mm = h;
                out = gbd.calc.housingtherm.compute(in);
                tc.verifyEqual(rowValue(out, 'stress'), 28, 'RelTol', 0.1, sprintf('%g mm', h));
            end
        end

        function testTheHousingIsThatOfTheDesign(tc)
            % every wall, the ribs and the bolt come from the design, as on the page on the stiffness, and
            % they count: ribs in the air make the housing cooler
            res = designCase('M1');
            base = gbd.calc.housingfea.designSets(res);
            sets = gbd.calc.housingtherm.designSets(res);
            S = gbd.calc.housingtherm.spec();
            housing = S.inputs(1).section_en;
            for id = {S.inputs(strcmp({S.inputs.section_en}, housing)).id}
                tc.verifyTrue(isfield(sets(1).values, id{1}), id{1});
                tc.verifyEqual(sets(1).values.(id{1}), base(1).values.(id{1}), id{1});
            end
            in = withSet(S, sets(1));
            [in.rib_n, in.rib_t_mm, in.rib_L_mm] = deal([]);
            bare = gbd.calc.housingtherm.compute(in);
            [in.rib_n, in.rib_t_mm, in.rib_L_mm] = deal(8, 6, 60);
            ribbed = gbd.calc.housingtherm.compute(in);
            tc.verifyLessThan(rowValue(ribbed, 'Tmean'), rowValue(bare, 'Tmean') - 0.1);
        end

        function testAMeshWithAFlatElementIsMadeAgain(tc)
            % tests/fixtures/settled_housing.mat: the inputs of the page from the settled design of
            % the T700, with twelve ribs along its nose. With elements of 17.5 mm, the size the page
            % took for it, one of them is flat. Meshes of 12 to 30 mm without one give 118.5 °C
            s = load(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'settled_housing.mat'));
            in = s.in;
            in.h_mm = 17.5;
            t = tic;
            out = gbd.calc.housingtherm.compute(in);
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('%.1f s, meshes %s, %s', toc(t), ...
                checkOf(out, 'mesh_convergence').state, out.summary_en));
            tc.verifyFalse(any(strcmp({out.warnings.code}, 'housingtherm_mesh')));
            tc.verifyNumElements(out.figures, 2);
            tc.verifyEqual(checkOf(out, 'heat_balance').state, 'pass');
            tc.verifyEqual(rowValue(out, 'Tmean'), 118.5, 'AbsTol', 0.2);
            % the size the app chooses is coarser: it may move the diameter of a seat and a centre
            % distance by 2 µm and a temperature by 1 K at most
            in.h_mm = [];
            t = tic;
            own = gbd.calc.housingtherm.compute(in);
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('own size: %.1f s, %s', toc(t), own.summary_en));
            tc.verifyEqual(checkOf(own, 'mesh_convergence').state, 'pass');
            tc.assertEqual({own.rows.id}, {out.rows.id});
            moved = abs([own.rows.value] - [out.rows.value]);
            heat = ~cellfun(@isempty, regexp({out.rows.id}, '^T(mean|max|min|\d+)$', 'once'));
            fit = ~cellfun(@isempty, regexp({out.rows.id}, '^(grow|a)\d+$', 'once'));
            tc.verifyLessThan(moved(heat), 1);
            tc.verifyLessThan(moved(fit), 2);
            % that size reads 10.5 MPa and the smaller one 13.1 MPa. With a limit of 12 MPa the first
            % would pass, but it is near enough to be solved again and the second decides
            tc.verifyLessThan(checkOf(own, 'stress').value, 12);
            tc.verifyGreaterThan(checkOf(out, 'stress').value, 12);
            in.sigma_MPa = 12;
            near = gbd.calc.housingtherm.compute(in);
            tc.verifyEqual(checkOf(near, 'stress').state, 'finding');
            tc.verifyEqual([near.rows.value], [out.rows.value]);
        end

        function testATiltNearItsLimitIsSolvedWithSmallElements(tc)
            % the design of M3: its worst pair uses 92.9 % of the allowed tilt with elements of
            % 48.5 mm, the size the page tries first, and 94.8 % with those of 22 mm. The page shows
            % the second, and so does the full check
            S = gbd.calc.housingtherm.spec();
            res = designCase('M3');
            sets = gbd.calc.housingtherm.designSets(res);
            in = withSet(S, sets(1));
            t = tic;
            shown = gbd.calc.housingtherm.compute(in);
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('%.1f s, tilt %.2f %%', toc(t), checkOf(shown, 'tilt').value));
            in.h_mm = 22;
            small = gbd.calc.housingtherm.compute(in);
            in.h_mm = 48.5;
            large = gbd.calc.housingtherm.compute(in);
            tc.verifyEqual(checkOf(large, 'tilt').value, 92.9, 'AbsTol', 0.5);
            tc.verifyEqual(checkOf(small, 'tilt').value, 94.8, 'AbsTol', 0.5);
            tc.verifyEqual([shown.rows.value], [small.rows.value]);
            tc.verifyEqual([shown.checks.value], [small.checks.value]);
            tc.verifyEqual(shown.headline, small.headline);
            full = gbd.fea.compute(gbd.fea.casesOf(res, 'housingtherm'));
            tc.verifyEqual(checkOf(full.out, 'tilt').value, checkOf(small, 'tilt').value);
        end

        function testEveryArchitecture(tc, arch)
            res = designCase(arch);
            S = gbd.calc.housingtherm.spec();
            sets = gbd.calc.housingtherm.designSets(res);
            tc.assertNumElements(sets, 1);
            in = withSet(S, sets(1));
            t = tic;
            out = gbd.calc.housingtherm.compute(in);
            tc.log(matlab.unittest.Verbosity.Terse, sprintf('%s: %.1f s, %s', arch, toc(t), out.summary_en));
            gbd.calc.validateOut(out, S);
            tc.verifyEqual(checkOf(out, 'heat_balance').state, 'pass');
            tc.verifyEqual(checkOf(out, 'mesh_convergence').state, 'pass');
            % its heat is that the bearings give the housing in the network of the design
            B = gbd.therm.bodies(res, gbd.cad.partPlan(res));
            [~, info] = gbd.therm.designNetwork(res, B, struct());
            f = info.solution.flow;
            W = sum([f(endsWith({f.from}, '.outer') & startsWith({f.to}, 'boss_')).W]) ...
                + sum([f(startsWith({f.from}, 'ring') & startsWith({f.to}, 'case.')).W]);
            q = in.seats.Q_W(~isnan(in.seats.Q_W));
            tc.verifyEqual(sum(q), W, 'AbsTol', 0.02 * numel(q));
            % the housing is no hotter than its hottest seat of the network and warmer than the air
            tc.verifyTrue(rowValue(out, 'Tmin') > in.Tair_C && rowValue(out, 'Tmax') < 200);
        end

    end
end

function parts = ringPart(D, d, L)
% A ring as a part: a pad of the diameter D and height L with a hole d.
pad = struct('name', 'Disc', 'type', 'Pad', 'args', struct('outline', gbd.cad.hullOutline([0 0 D]), ...
    'circles', [], 'z0', 0, 'z1', L));
bore = struct('name', 'Bore', 'type', 'Pocket', 'args', struct('outline', [], 'circles', [0 0 d], 'z0', 0, 'z1', L));
parts = struct('features', [pad, bore]);
end

function [in, out] = sides(m, d1, d2)
% The faces on the bore and on the outside of the ring.
R = @(k) hypot(m.X(1, m.F(k, :)), m.X(2, m.F(k, :)));
r = [R(1); R(2); R(3)];
in = find(all(r < d1 / 2 * 1.03, 1));
out = find(all(r > d2 / 2 * 0.97, 1));
end

function s = heatStress(m, u, dT, mat)
% The stress of the strain less the free expansion: the six components at the corner nodes.
s = gbd.calc.housingfea.stresses(m, u, mat.E, mat.nu);
s = s(:, 1:6) - mat.E * mat.alpha / (1 - 2 * mat.nu) * dT .* [1 1 1 0 0 0];
end
