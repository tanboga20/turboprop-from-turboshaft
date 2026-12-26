classdef FlowTest < matlab.unittest.TestCase
    %FLOWTEST The flow analysis of a propeller blade (gbd.flow, cad_templates/flow, the page cad.flow):
    %   the mesh is closed, has no cell turned inside out and repeats round the axis; the folder holds
    %   the app's own result and no trace of this computer; the script that writes the table adds the
    %   loads of a surface rightly. Ansys is not started here.

    properties (Constant)
        POINT = struct('V', 40.6, 'h', 0, 'rpm', 1000, 'beta75', 25)
    end

    methods (Test)

        % ------------------------------------------------------------------- the mesh
        function testMeshIsSoundForManyBlades(tc)
            o = gbd.flow.options('coarse');
            for q = [2 15; 2 45; 3 25; 4 35; 6 12; 5 55]'
                for id = ["5868-9", "10-3-062-045"]
                    G = gbd.flow.mesh(gbd.blade.form(id, 3, q(1)), q(2), 5e-6, o);
                    at = mean(G.X(G.H(G.worst, :), :), 1);
                    name = sprintf('%s, %d blades, %d deg; flattest cell at r %.3f, z %.3f m', id, q, hypot(at(1), at(2)), at(3));
                    tc.verifyGreaterThan(G.volume, 0, name);
                    tc.verifyGreaterThan(G.orth, 0.01, name);       % the limit of the Fluent User's Guide
                end
            end
        end

        function testMeshIsClosedAndRepeats(tc)
            B = gbd.blade.form('5868-9', 3.048, 3);
            G = gbd.flow.mesh(B, 25, 5e-6, gbd.flow.options('coarse'));
            % every cell has six faces, every node is used, the outer faces enclose the space
            outer = vertcat(G.zones.F);
            tc.verifyEqual(accumarray([G.inner(:, 5); G.inner(:, 6); outer(:, 5)], 1), 6 * ones(G.cells, 1));
            tc.verifyEqual(unique(G.H(:)), (1:G.nodes)');
            S = area(G.X, outer);
            tc.verifyLessThan(vecnorm(sum(S, 1)), 1e-9 * sum(vecnorm(S, 2, 2)));
            volume = sum(dot(S, (G.X(outer(:, 1), :) + G.X(outer(:, 2), :) + G.X(outer(:, 3), :) + G.X(outer(:, 4), :)) / 4, 2)) / 3;
            R = B.D / 2;
            tc.verifyEqual(volume, pi / 3 * ((4 * R)^2 - B.r(1)^2) * 13 * R, 'RelTol', 0.01);
            % the inner faces look from their first cell to their second one
            c = squeeze(mean(reshape(G.X(G.H', :), 8, [], 3), 1));
            tc.verifyGreaterThan(min(dot(area(G.X, G.inner), c(G.inner(:, 6), :) - c(G.inner(:, 5), :), 2)), 0);
            % one side of the sector turned by a third of a circle is the other
            side = @(name) unique(G.zones(strcmp({G.zones.name}, name)).F(:, 1:4));
            a = 2 * pi / 3;
            T = [cos(a) sin(a) 0; -sin(a) cos(a) 0; 0 0 1];
            for ab = ["side-a", "side-c"; "side-b", "side-d"]
                [x, y] = deal(G.X(side(ab(1)), :), G.X(side(ab(2)), :));
                tc.verifyEqual(size(x), size(y));
                gap = min(apart(x * T, y), apart(x * T', y));
                tc.verifyLessThan(gap, 1e-9);
            end
            % between the turning and the standing zone lies a surface of revolution
            wall = G.inner(sum(G.inner(:, 5:6) > G.turning, 2) == 1, 1:4);
            r = reshape(vecnorm(G.X(wall, 1:2), 2, 2), [], 4);
            z = reshape(G.X(wall, 3), [], 4);
            tc.verifyLessThan(min(max(r, [], 2) - min(r, [], 2), max(z, [], 2) - min(z, [], 2)), 1e-9);
            for z = G.zones(ismember({G.zones.name}, {'far', 'inlet', 'outlet'}))
                tc.verifyGreaterThan(min(z.F(:, 5)), G.turning, z.name);
            end
        end

        function testMeshFileCountsItsParts(tc)
            G = gbd.flow.mesh(gbd.blade.form('5868-9', 3.048, 3), 25, 5e-6, gbd.flow.options(0.5));
            file = [tempname '.msh'];
            gone = onCleanup(@() delete(file));
            gbd.flow.writeMesh(G, file);
            t = fileread(file);
            tc.verifySubstring(t, sprintf('(10 (0 1 %x 0 3))', G.nodes));
            tc.verifySubstring(t, sprintf('(12 (0 1 %x 0 0))', G.cells));
            faces = size(G.inner, 1) + size(vertcat(G.zones.F), 1);
            tc.verifySubstring(t, sprintf('(13 (0 1 %x 0 0))', faces));
            tc.verifyEqual(sum(t == '('), sum(t == ')'));
            for z = G.zones
                tc.verifySubstring(t, z.name);
            end
        end

        % ------------------------------------------------------------------- the solid blade
        function testSolidBladeIsTheBladeOfTheApp(tc)
            B = gbd.blade.form('5868-9', 3.048, 3);
            A = gbd.flow.calculate(B, tc.POINT);
            M = gbd.blade.data().materials;
            for id = ["aluminium", "steel", "glass"]
                S = gbd.flow.solid(A, id);
                mat = M(M.id == id, :);
                % a block whose Jacobian falls to a thirtieth of its largest is where ANSYS starts to warn
                tc.verifyGreaterThan(S.smallest, 1 / 30, id);
                tc.verifyEqual(unique(S.block(:)), (1:size(S.node, 1))', id);
                % along the blade itself: the area of the wall and its second moment of area, as gbd.blade.body
                at = @(name, k) interp1(B.r, B.(name), S.r(k), 'pchip');
                for k = [S.first + 6, S.first + 30]
                    [a, i] = section(S, k);
                    [a0, i0] = whole(S, k);
                    tc.verifyEqual(a / a0, mat.share, 'AbsTol', 0.01, id);
                    tc.verifyEqual(i / i0, 1 - (1 - mat.share)^2, 'AbsTol', 0.02, id);
                    [~, ~, G] = gbd.blade.outline(B.family, at('tc', k), at('cld', k));
                    % a closed line of 64 points cuts a little off the round nose
                    tc.verifyEqual([a0, i0], [G.A * at('c', k)^2, G.I * at('c', k)^4], 'RelTol', 0.02, id);
                end
                % the air: one blade's share of thrust and torque, and the moments of the app at the root
                tc.verifyEqual(sum(S.force(:, 3)), -A.R.T / 3, 'RelTol', 1e-3, id);
                arm = S.node(:, 1) - S.body.root;
                tc.verifyEqual(-sum(S.force(:, 3) .* arm), S.Mt, 'RelTol', 5e-3, id);
                tc.verifyEqual(-sum(S.force(:, 2) .* arm), S.Mq, 'RelTol', 5e-3, id);
                tc.verifyEqual(hypot(S.Mt, S.Mq), S.body.moment, 'RelTol', 1e-9, id);
            end
        end

        % ------------------------------------------------------------------- the folder
        function testPackageHoldsTheAppsResult(tc)
            [folder, B, files, A, S] = made(tc, 'tr');
            for f = [files, {'BENI_OKU.txt', '1_FLUENT.bat', '3_PAL_GERILME.bat', fullfile('betik', 'coz.jou')}]
                tc.verifyTrue(isfile(fullfile(folder, f{1})), f{1});
            end
            t = readlines(fullfile(folder, 'veri', 'uygulama.csv'));
            s = split(t(startsWith(t, 'strip')), ';');
            s = double(s(:, 2:5));
            op = struct('V', 40.6, 'rpm', 1000, 'rho', A.air.rho, 'a', A.air.a, 'mu', A.air.mu, 'turn', A.turn);
            R = gbd.blade.analyse(B, op);
            tc.verifyEqual(sum(s(:, 3:4) .* (s(:, 2) - s(:, 1)), 1), [R.T, R.Q], 'RelTol', 1e-5);
            tc.verifyEqual(s(1:end - 1, 2), s(2:end, 1));
            % the strength: the numbers of the page Propeller blade, and every node and block of the blade
            v = readlines(fullfile(folder, 'veri', 'gerilme.csv'));
            value = @(name) str2double(extractAfter(v(startsWith(v, name + ";")), ';'));
            M = gbd.blade.data().materials;
            body = gbd.blade.body(B, M(M.id == "steel", :), 1000, A.R);
            tc.verifyEqual([value("mass_kg"), value("force_N"), value("limit_MPa")], ...
                [body.mass, body.force, body.limit(1)], 'RelTol', 1e-8);
            v = readlines(fullfile(folder, 'veri', 'pal_dugum.csv'));
            tc.verifyEqual(sum(v ~= "") - 1, size(S.node, 1));
            v = readlines(fullfile(folder, 'veri', 'pal_ag.inp'));
            tc.verifyEqual([sum(startsWith(v, 'N,')), sum(startsWith(v, 'E,'))], [size(S.node, 1), size(S.block, 1)]);
            % nothing of this computer, no number left open, line ends of Windows
            written = dir(fullfile(folder, '**', '*'));
            written = written(~[written.isdir]);
            every = extractAfter(fullfile({written.folder}, {written.name}), [folder filesep]);
            for f = every(~endsWith(every, '.msh'))
                text = fileread(fullfile(folder, f{1}), 'Encoding', 'UTF-8');
                tc.verifyFalse(contains(text, {getenv('USERNAME'), getenv('COMPUTERNAME'), folder, '{{'}), f{1});
                tc.verifyEmpty(regexp(text, '@[A-Z][A-Z_]+', 'match'), f{1});
                tc.verifyEqual(sum(text == newline), numel(strfind(text, sprintf('\r\n'))), f{1});
            end
        end

        function testFluentKeepsTheMeanItStopsOn(tc)
            % a mean value that stands in no report file is not kept by Fluent, and the stop on it never comes
            t = fileread(fullfile(made(tc, 'en'), 'betik', 'coz.jou'));
            stop = regexp(t, 'conv-reports/add \S+ report-defs (\S+)', 'tokens');
            tc.verifyEqual([stop{:}], {'thrust_mean', 'torque_mean'});
            tc.verifyMatches(t, 'report-files/add course report-defs thrust torque thrust_mean torque_mean \(\) file-name');
            tc.verifyNumElements(strfind(t, 'average-over 100'), 2);
        end

        function testStartFileGivesFluentNoNameOfItsOwn(tc)
            % the starter of Fluent takes a variable FLUENT for its folder and stands in a hidden box
            from = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'cad_templates', 'flow');
            for f = {'1_FLUENT.bat', fullfile('betik', 'fluent_bul.bat')}
                names = regexp(fileread(fullfile(from, f{1})), '(?m)^\s*set\s+(?:/[ap]\s+)?"?(\w+)=([^\r\n"]*)', 'tokens');
                names = vertcat(names{:});
                bad = startsWith(names(:, 1), {'FLUENT', 'ANSYS', 'AWP_', 'CORTEX'}) & ~cellfun(@isempty, names(:, 2));
                tc.verifyEmpty(names(bad, 1), f{1});
            end
        end

        function testStartEndsAFluentThatSaysNothing(tc)
            [no, exe] = system('python -c "import sys; print(sys.executable)"');
            tc.assumeEqual(no, 0, 'no Python here');
            folder = tc.applyFixture(matlab.unittest.fixtures.WorkingFolderFixture).Folder;
            start = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'cad_templates', 'flow', 'betik', 'baslat.py');
            run = sprintf('python -I "%s" "%s" 4 10', start, strtrim(exe));
            % Python in the place of Fluent: it runs the file named like Fluent's first word, 3ddp
            writelines("import time; time.sleep(1000)", fullfile(folder, '3ddp'));
            t = tic;
            tc.verifyEqual(system(run), 3);
            tc.verifyLessThan(toc(t), 500);       % it is ended, not waited for
            writelines("import sys, time; print(sys.argv[5:], flush=True); time.sleep(14); print('end')", fullfile(folder, '3ddp'));
            tc.verifyEqual(system(run), 0);
            tc.verifySubstring(fileread(fullfile(folder, 'fluent.txt')), 'coz.jou');
            tc.verifySubstring(fileread(fullfile(folder, 'fluent.txt')), 'end');
        end

        function testPackageRefusesAnotherFolder(tc)
            folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            writelines("mine", fullfile(folder, 'mine.txt'));
            B = gbd.blade.form('5868-9', 3.048, 3);
            tc.verifyError(@() gbd.flow.package(folder, B, tc.POINT, 'en'), 'gbd:flow:folder');
            still = setfield(tc.POINT, 'V', 0); %#ok<SFLD>
            tc.verifyError(@() gbd.flow.calculate(B, still), 'gbd:flow:speed');
        end

        function testTableAddsTheLoadsOfASurface(tc)
            [no, ~] = system('python --version');
            tc.assumeEqual(no, 0, 'no Python here');
            [folder, B, ~, A] = made(tc, 'en');
            % one face at every fortieth of the blade: thrust 100 N and 20 N against the rotation each
            r = linspace(B.r(1) + 0.01, B.r(end) - 0.01, 40)';
            o = 0 * r;
            head = ['cellnumber, x-coordinate, y-coordinate, z-coordinate, pressure, x-wall-shear, y-wall-shear, ' ...
                'z-wall-shear, x-face-area, y-face-area, z-face-area, y-plus'];
            rows = [(1:40)', r, o, o, o + 1000, o, o - 200, o, o, o, o - 0.1, o + 1.5];
            out = fullfile(folder, 'sonuc');
            writelines([head; string(arrayfun(@(k) strjoin(compose('%.10g', rows(k, :)), ', '), (1:40)', ...
                'UniformOutput', false))], fullfile(out, 'pal_yuzey.csv'));
            % thrust swings round 4000 N by 2 percent, a whole number of times in the hundred iterations of the mean
            k = (1:300)';
            history = @(thrust) writelines(["""history"""; compose('%d %.8g %.8g', [k, thrust, 0 * k + 20 * sum(r)])], ...
                fullfile(out, 'gidis.out'));
            table = sprintf('python -I "%s"', fullfile(folder, 'betik', 'tablo.py'));
            history(4000 + 80 * sin(2 * pi * k / 50));
            [no, said] = system(table);
            tc.assertEqual(no, 0, said);

            t = fileread(fullfile(out, 'yukler.inp'));
            value = @(name) str2double(regexp(t, [name '=(\S+)'], 'tokens', 'once'));
            tc.verifyEqual(value('PR_THRUST'), 3 * 4000, 'RelTol', 1e-6);
            tc.verifyEqual(value('PR_TORQUE'), 3 * 20 * sum(r), 'RelTol', 1e-6);
            tc.verifyEqual(value('BL_MY'), 100 * sum(r), 'RelTol', 1e-6);        % the thrust bends round y
            along = readmatrix(fullfile(out, 'pal_yuku.csv'), 'Delimiter', ';', 'NumHeaderLines', 1);
            tc.verifyEqual(along(1, [9 10]), [-800, -4000], 'RelTol', 1e-6);
            tc.verifyEqual(along(1, 12), 100 * sum(r - along(1, 1)), 'RelTol', 1e-5);
            t = fileread(fullfile(out, 'karsilastirma.txt'), 'Encoding', 'UTF-8');
            tc.verifySubstring(t, 'The solution has settled');
            tc.verifySubstring(t, gbd.ui.str('compare_own_model', 'en'));
            tc.verifySubstring(t, 'the thrust swung by 4.0 %, the torque by 0.0 %');
            tc.verifySubstring(t, 'Its thrust is 0.0 % off the mean');
            tc.verifyMatches(t, sprintf('Thrust \\[N\\] +%.0f +12000 ', A.R.T));

            % a mean that still moves by a thousandth in twenty iterations has not settled; no more has a wild swing
            history(4000 + 0.2 * (k - 300));
            [no, said] = system(table);
            tc.assertEqual(no, 0, said);
            tc.verifySubstring(fileread(fullfile(out, 'karsilastirma.txt')), 'CAUTION: the solution has not settled');
            history(4000 + 400 * sin(2 * pi * k / 50));
            [no, said] = system(table);
            tc.assertEqual(no, 0, said);
            tc.verifySubstring(fileread(fullfile(out, 'karsilastirma.txt')), 'CAUTION: the solution has not settled');
        end

        function testStressTableReadsTheNodes(tc)
            [no, ~] = system('python --version');
            tc.assumeEqual(no, 0, 'no Python here');
            [folder, B, ~, A, S] = made(tc, 'en');
            out = fullfile(folder, 'sonuc');
            work = fullfile(folder, 'calisma');
            if ~isfolder(work)
                mkdir(work);
            end
            script = @(what) system(sprintf('python -I "%s" %s', fullfile(folder, 'betik', 'gerilme.py'), what));

            % without Fluent: the load of the app, node by node
            [no, said] = script('yuk');
            tc.assertEqual(no, 0, said);
            [f, at] = forces(fullfile(work, 'hava.inp'), S);
            tc.verifyEqual(sum(f), sum(S.force), 'RelTol', 1e-5, 'AbsTol', 1e-3);
            tc.verifyEqual(sum(cross(at, f)), sum(cross(S.node, S.force)), 'RelTol', 1e-5, 'AbsTol', 1e-2);

            % with Fluent: forces on faces that lie on the blade keep their sum and nearly their moment
            on = find(S.level == 0 & S.station >= S.first & S.corner);
            on = on(1:7:end);
            k = (1:numel(on))';
            x = S.node(on, :) + 1e-3 * [cos(k), sin(k), cos(2 * k)];     % beside the nodes, up to 1.7 mm
            f0 = [0 * k, -2 - sin(k), -10 - cos(k)];
            head = ['cellnumber, x-coordinate, y-coordinate, z-coordinate, pressure, x-wall-shear, y-wall-shear, ' ...
                'z-wall-shear, x-face-area, y-face-area, z-face-area, y-plus'];
            writelines([head; compose('%d, %.12g, %.12g, %.12g, 0, %.12g, %.12g, %.12g, 1, 0, 0, 1', ...
                [k, x, -f0])], fullfile(out, 'pal_yuzey.csv'));
            [no, said] = script('yuk');
            tc.assertEqual(no, 0, said);
            [f, at] = forces(fullfile(work, 'hava.inp'), S);
            size_ = norm(sum(f0));
            tc.verifyEqual(norm(sum(f)), size_, 'RelTol', 1e-5);
            tc.verifyLessThan(norm(sum(cross(at, f)) - sign(sum(f0) * sum(f)') * sum(cross(x, f0))), ...
                0.02 * norm(sum(cross(x, f0))));

            % made-up results of ANSYS: a blade that bends forward by 3 mm at the tip; the largest stress at a known place
            n = size(S.node, 1);
            [~, hot] = min(vecnorm(S.node - [0.55 * B.D / 2, 0, 0], 2, 2) + 10 * ~(S.corner & S.level == 0));
            s1 = 20e6 + 0 * (1:n)';
            s1(hot) = 81e6;
            s1(S.station == 1) = 33e6;
            u = [zeros(n, 2), -0.003 * (S.node(:, 1) / (B.D / 2)).^2];
            writelines(["node,ux_m,uy_m,uz_m,sx_Pa,seqv_Pa,s1_Pa"; ...
                compose('%9.0f.,%15.7E,%15.7E,%15.7E,%15.7E,%15.7E,%15.7E', [(1:n)', u, s1, 0.9 * s1, s1])], ...
                fullfile(out, 'pal_dugum.csv'));
            writelines([compose("ansys,%12.2f,%12.2f,%12.2f", 23.1, n, size(S.block, 1)); ...
                compose("done,%15.7E,%15.7E", 1, 1.1 * S.body.mass); ...
                compose("root,%.7E,%.7E,%.7E,%.7E,%.7E,%.7E", -S.body.force, 0, 0, 0, 0.9 * S.Mt, -0.8 * S.Mq); ...
                compose("mode,%.7E,%.7E,%.7E,%.7E,%.7E,%.7E,%.7E,%.7E,%.7E", [51.2, repmat([0, 1], 1, 4)]); "end,1"], ...
                fullfile(out, 'pal_apdl.csv'));
            [no, said] = script('tablo');
            tc.assertEqual(no, 0, said);
            t = strrep(fileread(fullfile(out, 'gerilme.txt'), 'Encoding', 'UTF-8'), sprintf('\r'), '');
            tc.verifySubstring(t, 'Load of the air: Fluent');
            % the label says who made the inputs, in the words of every comparison of the app
            tc.verifySubstring(t, gbd.ui.str('compare_own_model', 'en'));
            script = fileread(fullfile(folder, 'betik', 'gerilme.py'), 'Encoding', 'UTF-8');
            for id = {'compare_own_model', 'compare_same_inputs'}
                tc.verifySubstring(strrep(script, '\''', ''''), [gbd.ui.str(id{1}, 'tr') '. ']);
                tc.verifySubstring(strrep(script, '\''', ''''), [gbd.ui.str(id{1}, 'en') '. ']);
            end
            tc.verifySubstring(t, 'The load of the air is not the same either');
            line = @(name) str2double(split(strtrim(string(regexp(t, ['(?m)^' name '([^\n]*)$'], 'tokens', 'once')))))';
            tc.verifyEqual(line('Mass of one blade \[kg\]'), [round(S.body.mass, 2), round(1.1 * S.body.mass, 2), 10], 'AbsTol', 0.051);
            tc.verifyEqual(line('Centrifugal force at the root \[N\]'), [round(S.body.force) * [1 1], 0]);
            tc.verifyEqual(line('Bending moment of the thrust at the root \[Nm\]'), [round(S.Mt * [1 0.9], 1), -10], 'AbsTol', 0.051);
            tc.verifyEqual(line('Bending moment of the torque at the root \[Nm\]'), [round(S.Mq * [1 0.8], 1), -20], 'AbsTol', 0.051);
            root = line('Largest stress in the root section \[MPa\]');
            tc.verifyEqual(root(2), 33);
            most = line('Largest stress along the blade \[MPa\]');
            tc.verifyEqual(most(2), 81);
            tc.verifyMatches(t, '(?m)^  where, r/R +\S+ +0\.5[3-7]$');
            tc.verifyMatches(t, '(?m)^Tip bends forward by \[mm\] +- +3\.0$');
            % 51.2 Hz at 1000 rpm: 3.07 a turn, +2072 rpm away from 1P, +536 from 2P, +24 from 3P
            tc.verifyMatches(t, '(?m)^1 +51\.2 +3\.07 +bending flatwise +\+2,?072 +\+536 +! \+24$');
        end

        % ------------------------------------------------------------------- the page
        function testPageWritesTheChosenPoint(tc)
            ctx = StubContext();
            ctx.OutputFolder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            in = struct('bl_blades', 5, 'bl_D_m', 2.67, 'bl_n_rpm', 1700, 'bl_material', 'steel');
            for p = {'to', 'up', 'cr', 'lo'; 100, 250, 450, []; 0, 1000, 6000, 0; 895, 895, 447.5, []}
                in.(['bl_' p{1} '_V']) = p{2};
                in.(['bl_' p{1} '_h']) = p{3};
                in.(['bl_' p{1} '_P']) = p{4};
            end
            setToolInputs(ctx, 'calc.blade', in);
            points = struct('id', {'takeoff', 'climb', 'cruise'}, 'V', {28, 69, 125}, 'h', {0, 1000, 6000}, ...
                'P', {895e3, 895e3, 447.5e3}, 'rpm', 1700);
            got = {};
            fig = uifigure('Visible', 'off');
            gone = onCleanup(@() delete(fig));
            P = gbd.tools.cad.FlowPage(uipanel(fig), ctx, struct('solve', ...
                @(~) struct('points', points, 'P', struct('B', 'the blade')), 'write', @write));
            tc.verifyEqual(P.PointMenu.ItemsData, {'to', 'up', 'cr'});
            tc.verifyEqual(P.PointMenu.Value, 'cr');
            P.PointMenu.Value = 'up';
            P.MeshMenu.Value = 'coarse';
            folder = writePackage(P);
            tc.verifyTrue(startsWith(folder, ctx.OutputFolder));
            tc.verifyEqual(got([2 4 5 6]), {'the blade', 'tr', 'coarse', 'steel'});
            tc.verifySubstring(P.BladeLabel.Text, 'İçi boş çelik');
            tc.verifyEqual(got{3}, struct('V', 69, 'h', 1000, 'rpm', 1700, 'P', 895e3));
            tc.verifySubstring(P.Message.Text, folder);
            tc.verifyEqual(P.Buttons.show.Enable, matlab.lang.OnOffSwitchState('off'));    % the stand-in wrote none
            ctx.Lang = 'en';
            relabel(P);
            tc.verifySubstring(P.Message.Text, 'The package is written');
            tc.verifyEqual(P.PointMenu.Value, 'up');

            function [files, A, G] = write(varargin)
                got = varargin;
                [files, A, G] = deal({}, struct('found', true), struct('cells', 1234));
            end
        end
    end

    methods
        function [folder, B, files, A, S] = made(tc, lang)
            folder = fullfile(tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder, 'p');
            B = gbd.blade.form('5868-9', 3.048, 3);
            [files, A, ~, S] = gbd.flow.package(folder, B, tc.POINT, lang, 0.5, 'steel');
        end
    end
end

function [a, i] = section(S, k)
% area of the wall of one section, and its second moment about the line through its centroid along the
% chord: the faces of the blocks that lie in it, each cut into triangles
in = S.station == k;
E = S.block(S.material ~= 2, :);
[a, i, first, low] = add(S, k, E, in);
i = i - first^2 / a + 0 * low;
end

function [a, i] = whole(S, k)
% the same of the full section: the polygon of its outside
on = find(S.station == k & S.level == 0);
[~, order] = sort(S.loop(on));
[a, first, i] = polygon(flatten(S, k, S.node(on(order), :)));
i = abs(i - first^2 / a);
a = abs(a);
end

function [a, i, first, low] = add(S, k, E, in)
[a, i, first, low] = deal(0);
for f = {[1 9 2 10 3 11 4 12], [5 13 6 14 7 15 8 16]}
    for e = find(all(in(E(:, f{1})), 2))'
        [b, s, t] = polygon(flatten(S, k, S.node(E(e, f{1}), :)));
        w = sign(b);
        [a, first, i] = deal(a + w * b, first + w * s, i + w * t);
    end
    if a > 0
        return                                      % the blocks on one side of the section are enough
    end
end
end

function p = flatten(S, k, x)
% along the chord and across it, on the cylinder rolled flat
at = S.r(k);
z = complex(at * atan2(x(:, 2), x(:, 1)), x(:, 3)) * exp(1i * S.angle(k));
p = [real(z), imag(z)];
end

function [a, s, i] = polygon(p)
% area, first and second moment about the chord
[x, y] = deal(p(:, 1), p(:, 2));
[x2, y2] = deal(x([2:end, 1]), y([2:end, 1]));
c = x .* y2 - x2 .* y;
a = sum(c) / 2;
s = sum((y + y2) .* c) / 6;
i = sum((y.^2 + y .* y2 + y2.^2) .* c) / 12;
end

function [f, at] = forces(file, S)
% the force commands of a file: the force on every node, and where it stands
c = regexp(fileread(file), 'F,(\d+),F([XYZ]),(\S+)', 'tokens');
c = string(vertcat(c{:}));
f = zeros(size(S.node));
f(sub2ind(size(f), double(c(:, 1)), double(char(c(:, 2))) - 'X' + 1)) = double(c(:, 3));
at = S.node;
end

function S = area(X, F)
S = cross(X(F(:, 3), :) - X(F(:, 1), :), X(F(:, 4), :) - X(F(:, 2), :), 2) / 2;
end

function d = apart(x, y)
% The largest distance between two sets of points in the order of their rounded places.
[~, i] = sortrows(round(x, 6));
[~, j] = sortrows(round(y, 6));
d = max(vecnorm(x(i, :) - y(j, :), 2, 2));
end
