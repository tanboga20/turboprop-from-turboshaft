classdef AnsysPackTest < matlab.unittest.TestCase
    %ANSYSPACKTEST The package that solves the housing in ANSYS: gbd.ansys.model, write and read, and its page
    %   (gbd.tools.cad.AnsysPage). ANSYS itself is not on the test machines: its results are stand-ins here.

    properties
        folder
    end

    methods (TestMethodSetup)
        function open(tc)
            tc.folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)
        % ---- the housing of a real design
        function testModelHoldsTheLoads(tc)
            res = designCase('M0');
            A = gbd.ansys.model(res);
            tc.verifySize(A.sets, [1 4]);
            N = size(A.X, 2);
            tc.verifySize(A.T, [10, size(A.T, 2)]);
            tc.verifyEqual(sort(unique(A.T(:))).', 1:N);
            % every element has its corners in the order ANSYS asks for, and the middles lie on the edges
            p = @(j) A.X(:, A.T(j, :));
            tc.verifyGreaterThan(min(dot(cross(p(2) - p(1), p(3) - p(1)), p(4) - p(1))), 0);
            tc.verifyLessThan(median(vecnorm(p(5) - (p(1) + p(2)) / 2)), 1e-9);
            tc.verifyLessThan(median(vecnorm(p(6) - (p(2) + p(3)) / 2)), 1e-9);
            tc.verifyLessThan(median(vecnorm(p(7) - (p(1) + p(3)) / 2)), 1e-9);
            tc.verifyLessThan(median(vecnorm(p(10) - (p(3) + p(4)) / 2)), 1e-9);
            tc.verifyLessThan(max(abs(A.X(3, A.held))), 1e-6);
            for s = A.sets
                % the forces on the nodes are the loads of the seats
                given = sum(s.load(1:3, :), 2);
                tc.verifyEqual(sum(s.F, 2), given, 'AbsTol', 1e-3 * max(vecnorm(s.load(1:3, :))));
                tc.verifyGreaterThan(s.allowed, 0);
                tc.verifyGreaterThan(s.u_max, 0);
            end
            tc.verifyTrue(all(any(any(cat(3, A.sets.load) ~= 0, 1), 3)), 'a seat without a load');
            % a motion of the whole housing is read as such at every seat
            for s = A.seats
                u = [0.1; -0.2; 0.3] + cross(repmat([1e-3; 2e-3; -3e-3], 1, numel(s.nodes)), A.X(:, s.nodes) - [s.x; s.y; s.z]);
                q = arrayfun(@(j) sum(s.G(3 * j - 2:3 * j, :) .* u, 'all'), 1:6);
                tc.verifyEqual(q, [0.1 -0.2 0.3 1e-3 2e-3 -3e-3], 'AbsTol', 1e-9);
            end
            for z = A.zones
                tc.verifyLessThanOrEqual(size(z.points, 2), 400);
                tc.verifyNotEmpty(z.points);
            end
            shaftInBalance(tc, A);
            pressedAsTheAppHasIt(tc, A);
        end

        function testCarrierGivesTheShaftATorqueOnly(tc)
            A = gbd.ansys.model(designCase('M1'));
            tc.verifyEmpty(A.prop.teeth);
            tc.verifyEqual(A.prop.turn, 1);
            shaftInBalance(tc, A);
        end

        function testHeatIsThatOfThePage(tc)
            res = designCase('M0');
            T = gbd.ansys.heat(res);
            sets = gbd.calc.housingtherm.designSets(res);
            in = gbd.calc.defaults(gbd.calc.housingtherm.spec());
            for f = reshape(fieldnames(sets(1).values), 1, [])
                in.(f{1}) = sets(1).values.(f{1});
            end
            page = gbd.fea.compute(struct('analysis', 'housingtherm', 'in', in)).out;
            tc.verifyFalse(any(isfield(page, {'solution', 'data'})), 'the mesh must not go into a stored result');
            value = @(id) page.rows(strcmp({page.rows.id}, id)).value;
            tc.verifyEqual(T.mean(1), value('Tmean'), 'RelTol', 1e-9);
            tc.verifyEqual(T.stress, page.checks(strcmp({page.checks.id}, 'stress')).value, 'RelTol', 1e-9);
            % less heat transfer to oil warmer or colder than the housing changes every seat
            tc.verifySize(T.warm, [3, numel(T.seats)]);
            tc.verifyGreaterThan(min(abs(T.warm(2, :) - T.warm(3, :))), 0.1);
            % the heat goes in once: the faces are those of the oil, the air and the seats
            faces = [[T.films.faces], [T.seats.faces]];
            tc.verifySize(unique(faces.', 'rows'), [size(faces, 2), 2]);
            tc.verifyTrue(all(ismember(faces(2, :), 1:4)));
            corners = {[2 1 3], [1 2 4], [2 3 4], [3 1 4]};
            for s = T.seats
                tc.verifyEqual(sum(s.W(1, :)), 1, 'AbsTol', 1e-12);
                % a housing that grows evenly, moves and turns: the seat grows with it, whatever the motion
                half = abs(s.x) < 1e-6;
                c = [s.x; s.y; s.z];
                x = T.X(:, s.nodes) - c;
                turn = [0.002; ~half * [-0.001; 0.003]];
                move = [~half * 0.05; -0.1; 0.2];
                u = move + cross(repmat(turn, 1, size(x, 2)), x);
                read = @(k, u) sum(s.W(k, :) .* u, 'all');
                q = arrayfun(@(j) read(3 * j - 1:3 * j + 1, u), 1:6);
                tc.verifyEqual(q.', [move; turn], 'AbsTol', 1e-9);
                tc.verifyEqual(read(20:22, u), 0, 'AbsTol', 1e-9);
                tc.verifyEqual(read(20:22, u + 1e-3 * x), 1e-3 * s.D, 'RelTol', 0.02);
                % and the faces are those of its bore
                for k = 1:size(s.faces, 2)
                    n = T.T(corners{s.faces(2, k)}, s.faces(1, k));
                    tc.verifyTrue(all(ismember(n, s.nodes)));
                end
            end
            tc.verifyLessThan(max(abs(T.X(1, T.held(1, T.held(2, :) == 1)))), 1e-6);
        end

        % ---- the folder
        function testPackageHoldsNoPathOfThisComputer(tc)
            to = fullfile(tc.folder, 'Paket ğış');
            files = gbd.ansys.write(small(), to, 'tr');
            tc.verifyTrue(all(isfile(fullfile(to, files))));
            tc.verifyTrue(all(ismember({'BENI_OKU.txt', '1_MAPDL.bat', '2_WORKBENCH.bat', 'malzemeler.xml', 'yukler.csv', ...
                fullfile('betik', 'coz.inp'), fullfile('betik', 'proje.wbjn'), fullfile('veri', 'ag.cdb'), ...
                '3_ISIL.bat', 'isi.csv', fullfile('betik', 'isil.inp'), fullfile('veri', 'isi_ag.cdb')}, files)));
            user = getenv('USERNAME');
            for f = files
                text = fileread(fullfile(to, f{1}), 'Encoding', 'UTF-8');
                tc.verifyEmpty(regexp(text, '[A-Z]:[\\/]\w', 'once'), f{1});
                if numel(user) > 3
                    tc.verifyFalse(contains(text, user), f{1});
                end
                if endsWith(f{1}, '.bat')
                    tc.verifyEqual(count(text, newline), count(text, sprintf('\r\n')), f{1});
                end
            end
        end

        function testMeshFileHoldsTheMesh(tc)
            A = small();
            gbd.ansys.write(A, tc.folder, 'en');
            text = fileread(fullfile(tc.folder, 'veri', 'ag.cdb'));
            lines = splitlines(text);
            at = find(startsWith(lines, '(3i9'), 1);
            row = lines{at + 5};
            tc.verifyEqual(sscanf(row(1:27), '%d').', [5 0 0]);
            tc.verifyEqual(arrayfun(@(j) str2double(row(27 + (21 * j - 20:21 * j))), 1:3).', A.X(:, 5), 'AbsTol', 1e-9);
            at = find(startsWith(lines, '(19i9)'), 1);
            tc.verifyEqual(sscanf([lines{at + 1:at + 2}], '%d').', [1 1 1 1 0 0 0 0 10 0 1 1:10]);
            tc.verifyTrue(all(contains(text, {'CMBLOCK,HELD', 'CMBLOCK,SEAT_1', 'CMBLOCK,ZONE_1', 'CMBLOCK,ZONE_9'})));
            % one row of loads for the seat in each load set
            rows = readlines(fullfile(tc.folder, 'yukler.csv'), 'EmptyLineRule', 'skip');
            tc.verifyNumElements(rows, 3);
            tc.verifySubstring(rows(3), 'Load B');
        end

        function testAnsysNeverSeesTheResultsOfTheApp(tc)
            gbd.ansys.write(turning(), tc.folder, 'en');
            results = {'displacement', 'seat', 'reaction', 'stress', 'heat', 'warm', 'grow', 'hot', 'slope', 'peak', 'critical'};
            % the results of the app are in three files, and of the scripts for ANSYS only kur.py opens the first two
            for f = dir(fullfile(tc.folder, 'veri')).'
                if f.isdir || any(strcmp(f.name, {'uygulama.csv', 'isi_uygulama.csv', 'pervane_uygulama.csv'}))
                    continue
                end
                first = regexp(fileread(fullfile(f.folder, f.name)), '^\w+(?=,\d+,\d+,)', 'match', 'lineanchors');
                tc.verifyEmpty(intersect(first, results), f.name);
            end
            for f = dir(fullfile(tc.folder, 'betik')).'
                if f.isdir || any(strcmp(f.name, {'tablo.py', 'kur.py'}))
                    continue
                end
                tc.verifyFalse(contains(fileread(fullfile(f.folder, f.name), 'Encoding', 'UTF-8'), 'uygulama.csv'), f.name);
            end
            % which keeps the rows of loads and places alone
            script = fileread(fullfile(tc.folder, 'betik', 'kur.py'), 'Encoding', 'UTF-8');
            given = regexp(regexp(script, '(?<=\nGIVEN = )[^\n]*(?=  #)', 'match', 'once'), '"(\w+)"', 'tokens');
            given = [given{:}];
            tc.verifyEqual(sort(given), {'force', 'load', 'material', 'place', 'zone'});
            tc.verifySubstring(script, 'if cells[0] in GIVEN:');
            used = regexp(script, 'APP\w*\["(\w+)"', 'tokens');
            tc.verifyEmpty(setdiff([used{:}], given));
            tc.verifyFalse(contains(script, 'pervane_uygulama'));
            % the forces of the bearings of the propeller shaft are for ANSYS to find: those of its loads leave them out
            for k = 1:3
                text = fileread(fullfile(tc.folder, 'veri', sprintf('pervane_yuk_%d.mac', k)));
                tc.verifyEqual(sum(cellfun(@(t) str2double(t{1}), regexp(text, 'F,\d+,FX,(\S+)', 'tokens'))), 100 - 10 * k, 'RelTol', 1e-6);
            end
        end

        function testHeatOfThePackage(tc)
            A = small();
            gbd.ansys.write(A, tc.folder, 'en');
            of = @(name) string(fileread(fullfile(tc.folder, 'veri', name)));
            % the oil and the air on their faces, the heat of the bearing as a flux in W/mm²
            tc.verifyEqual(splitlines(strip(of('isi_yag.mac'))), ["SFE,1,2,CONV,1,H_OIL"; "SFE,1,2,CONV,2,T_OIL"]);
            tc.verifyEqual(splitlines(strip(of('isi_hava.mac'))), ["SFE,1,3,CONV,1,H_AIR"; "SFE,1,3,CONV,2,T_AIR"]);
            tc.verifyEqual(strip(of('isi_giren.mac')), "SFE,1,1,HFLUX,,2.000000000E-03");
            tc.verifyEqual(splitlines(strip(of('isi_tut.mac'))), ["D,1,UX,0"; "D,3,UX,0"; "D,1,UY,0"; "D,3,UY,0"; "D,1,UZ,0"]);
            tc.verifyTrue(all(contains(of('isi_sayilar.inp'), ["T_OIL=110", "T_DRAWN=20", "H_IN(2)=1.000000000E-04", "SEAT_N(1)=3"])));
            tc.verifySubstring(of('isi_ag.cdb'), 'MP,KXX,1,0.15');
            row = sscanf(extractBefore(of('isi_yuva_1.txt'), newline), '%f');
            tc.verifyEqual(row, [2; A.heat.seats.W(:, 1)], 'RelTol', 1e-8);
            tc.verifySubstring(of('isi_step.txt'), 'hold 0.000000 0.000000 0.000000');
            % no result of the app in any file that ANSYS reads
            tc.verifyFalse(any(arrayfun(@(f) contains(string(fileread(fullfile(f.folder, f.name))), "101.25"), ...
                setdiffName(dir(fullfile(tc.folder, 'veri', 'isi_*')), 'isi_uygulama.csv'))));
            rows = readlines(fullfile(tc.folder, 'isi.csv'), 'EmptyLineRule', 'skip');
            tc.verifyNumElements(rows, 3);
            % a housing the app cannot solve warm: no file promises it
            A.heat = [];
            files = gbd.ansys.write(A, tc.folder, 'en');
            tc.verifyFalse(any(contains(files, 'isi')) || any(strcmp(files, '3_ISIL.bat')));
            tc.verifyEmpty([dir(fullfile(tc.folder, 'veri', 'isi*')); dir(fullfile(tc.folder, 'isi*')); dir(fullfile(tc.folder, '3_*'))]);
        end

        function testFilesAloneGiveTheTemperaturesOfTheApp(tc)
            % A second solver that knows only the files of ANSYS finds the temperatures the app has: so the files say what the
            % app means. It shares no line with the app. In M1 two shafts lie in one line, so two seats share faces.
            res = designCase('M1');
            A = gbd.ansys.model(res);
            gbd.ansys.write(A, tc.folder, 'en');
            T = warmFromFiles(fullfile(tc.folder, 'veri'));
            tc.verifyEqual(T.mean, reshape(A.heat.mean, 1, []), 'RelTol', 1e-7);
            tc.verifyEqual(T.seat, A.heat.warm.', 'RelTol', 1e-7);
        end

        function testHeatStandsBesideThatOfTheApp(tc)
            gbd.ansys.write(small(), tc.folder, 'tr');
            solved(tc.folder, 'isil', 1.01, true);
            R = gbd.ansys.read(tc.folder);
            tc.verifyEqual({R.route}, {'isil'});
            tc.verifyNumElements(R.loads, 3);
            tc.verifyEqual(R.loads{1}, 'Sürekli güç, yağın ısı geçişi: 200 W/(m²·K)');
            tc.verifySubstring(R.loads{2}, '100 W/(m²·K)');
            of = @(kind, k) R.rows(strcmp({R.rows.kind}, kind) & [R.rows.load] == k);
            tc.verifyEqual([of('mean', 1).app, of('mean', 1).ansys, of('mean', 1).diff], [101.25, 1.01 * 101.25, 1], 'RelTol', 1e-6);
            tc.verifyEqual([of('warm', 3).app], 99);
            tc.verifyEqual([of('grow', 1).app], 30, 'RelTol', 1e-9);
            tc.verifyEqual([of('hot', 1).allowed], 90);
            tc.verifyEmpty(of('hot', 2));
        end

        % ---- the propeller shaft in its files
        function testShaftOfThePackage(tc)
            files = gbd.ansys.write(small(), tc.folder, 'en');
            tc.verifyFalse(any(contains(files, {'4_PERVANE.bat', 'mil.inp', 'pervane'})));      % no data for the propeller
            A = turning();
            files = gbd.ansys.write(A, tc.folder, 'en');
            tc.verifyTrue(all(ismember({'4_PERVANE.bat', fullfile('betik', 'mil.inp'), fullfile('betik', 'pervane.inp')}, files)));
            of = @(name) string(fileread(fullfile(tc.folder, 'veri', name)));
            % the nodes of the shaft, from 2001 on, at most 10 mm apart, with one at each place, and beams between them
            shaft = of('pervane_mil.mac');
            n = regexp(shaft, 'N,(2\d+),0,0,([-\d.]+)', 'tokens');
            n = str2double(vertcat(n{:}));
            tc.verifyLessThanOrEqual(max(diff(n(:, 2))), 10);
            tc.verifyTrue(all(ismember([0 10 20 30 60 100], n(:, 2))));
            tc.verifyEqual(count(shaft, sprintf('\r\nE,')), size(n, 1) - 1);
            tc.verifySubstring(shaft, sprintf('SECTYPE,1,BEAM,CTUBE\r\nSECDATA,10,30,24'));
            tc.verifyEqual(count(extractAfter(shaft, 'MAT,3'), sprintf('\r\nE,')), 1);     % the hub, from the end at 90 to 100
            at = @(z) n(abs(n(:, 2) - z) < 1e-9, 1);
            values = of('pervane_sayilar.inp');
            for line = ["N_DRIVE=" + at(10), "N_PROP=" + at(100), "B_NODE(3)=" + at(60), "B_AXIAL(2)=1", "B_AXIAL(3)=0", ...
                    "M_ON(2,2)=0.06", "S_THRUST(1)=9000", "K_MOUNT=0", "TURN=-1"]
                tc.verifySubstring(values, line + sprintf('\r\n'));
            end
            A.prop.tilt = 2e9;
            gbd.ansys.write(A, tc.folder, 'en');
            tc.verifySubstring(of('pervane_sayilar.inp'), sprintf('K_MOUNT=2000000000\r\n'));
            % the tooth at (50, 0) with F = (-300, 800, -100): the moments about the shaft are r x F
            teeth = regexp(of('pervane_dis.mac'), 'F,(\d+),(\w+),OVER\*\(([^)]*)\)', 'tokens');
            teeth = vertcat(teeth{:});
            tc.verifyEqual(unique(str2double(teeth(:, 1))), at(10));
            tc.verifyEqual(teeth(:, 2).', ["FX" "MX" "FY" "MY" "FZ" "MZ"]);
            tc.verifyEqual(str2double(teeth(:, 3)).', [-300 0 800 5000 -100 40000]);
            % a bearing rests on its seat by the area of each node
            tc.verifyEqual(sscanf(of('pervane_yuva_3.txt'), '%f', [2 Inf]), [2 3 6; 0.25 0.25 0.5]);
        end

        function testShaftStandsBesideThatOfTheApp(tc)
            gbd.ansys.write(turning(), tc.folder, 'en');
            solved(tc.folder, 'pervane', 1.1, true);
            R = gbd.ansys.read(tc.folder);
            tc.verifyEqual({R.route}, {'pervane'});
            tc.verifyEqual(R.loads, {'Load B', 'Load D', 'Load A'});
            of = @(kind) R.rows(strcmp({R.rows.kind}, kind) & [R.rows.load] == 1);
            row = of('bearing');
            tc.verifyEqual([row.app], [500 9000 1300], 'RelTol', 1e-9);
            tc.verifyEqual([row.ansys], 1.1 * [500 9000 1300], 'RelTol', 1e-9);
            tc.verifySubstring(row(3).name, 'NU 1010');
            row = of('slope');
            tc.verifyEqual([row.item], [1 3]);              % the ball bearing holds no tilt
            tc.verifyEqual([row.app], [0.2 0.4], 'RelTol', 1e-9);
            tc.verifyEqual([row.ansys], [0.5 0.5], 'RelTol', 1e-9);
            row = [of('tip'), of('tip_slope')];
            tc.verifyEqual([row.ansys], [0.5 1], 'RelTol', 1e-9);
            tc.verifyTrue(all(isnan([row.app])));
            row = of('critical');
            tc.verifyEqual([row.app], [Inf 9000]);
            tc.verifyEqual([row.ansys], [Inf 7000]);
            row = of('stress');
            tc.verifyEqual([row.app], [30 40]);
        end

        function testFolderOfOthersIsRefused(tc)
            for name = {'a.txt', 'b.txt'}
                fclose(fopen(fullfile(tc.folder, name{1}), 'w'));
            end
            tc.verifyError(@() gbd.ansys.write(small(), tc.folder, 'tr'), 'gbd:ansys:folder');
            tc.verifyTrue(isfile(fullfile(tc.folder, 'a.txt')));
        end

        function testStepOfCatiaGoesAlong(tc)
            step = fullfile(tc.folder, 'RGB-montaj.stp');
            writelines("ISO-10303-21;", step);
            to = fullfile(tc.folder, 'p');
            gbd.ansys.write(small(), to, 'tr', step, {'RGB-04-013', 'RGB-04-014'});
            tc.verifyEqual(fileread(fullfile(to, 'geometri', 'govde.stp')), fileread(step));
            tc.verifyEqual(strsplit(strtrim(fileread(fullfile(to, 'veri', 'parca.txt'))), sprintf('\r\n')), {'RGB-04-013', 'RGB-04-014'});
            % the next package in the same folder goes without it
            gbd.ansys.write(small(), to, 'tr');
            tc.verifyFalse(isfile(fullfile(to, 'geometri', 'govde.stp')));
        end

        % ---- what ANSYS found
        function testResultsStandBesideThoseOfTheApp(tc)
            gbd.ansys.write(small(), tc.folder, 'tr');
            tc.verifyEmpty(gbd.ansys.read(tc.folder));
            solved(tc.folder, 'mapdl', 1.02, false);
            tc.verifyEmpty(gbd.ansys.read(tc.folder));      % ANSYS did not reach its end
            solved(tc.folder, 'mapdl', 1.02, true);
            solved(tc.folder, 'workbench', 1.2, true);
            R = gbd.ansys.read(tc.folder);
            tc.verifyEqual({R.route}, {'mapdl', 'workbench'});
            tc.verifyEqual(R(1).version, '2023 R1');
            tc.verifyEqual(R(1).loads, {'Yük A', 'Yük B'});
            s = R(1).rows(strcmp({R(1).rows.kind}, 'stress') & [R(1).rows.load] == 2);
            tc.verifyEqual([s.app], [30 40]);
            tc.verifyEqual([s.ansys], 1.02 * [30 40], 'RelTol', 1e-9);
            tc.verifyEqual([s.diff], [2 2], 'AbsTol', 1e-6);
            tc.verifyEqual([s.allowed], [90 45]);
            tc.verifyError(@() gbd.ansys.read(fullfile(tc.folder, 'veri')), 'gbd:ansys:folder');
        end

        % ---- the page
        function testPageWritesAndReads(tc)
            ctx = StubContext();
            ctx.Result = designCase('M0');
            ctx.OutputFolder = fullfile(tc.folder, 'Çıktı');
            mkdir(ctx.OutputFolder);
            P = gbd.tools.cad.AnsysPage(panelOf(tc), ctx, struct('model', @(res, say) small()));
            shown(P, true);
            tc.verifyTrue(logical(P.Buttons.package.Enable));
            tc.verifyFalse(logical(P.Buttons.show.Enable));
            tc.verifyEqual(P.GeometryLabel.Text, gbd.ui.str('ansyspack_geometry_mesh', 'tr'));
            tc.verifyEqual(P.ResultLabel.Text, gbd.ui.str('ansyspack_none', 'tr'));
            writePackage(P);
            tc.verifyTrue(isfile(fullfile(P.Folder, 'BENI_OKU.txt')));
            tc.verifyEqual(fileparts(P.Folder), ctx.OutputFolder);
            tc.verifyTrue(logical(P.Buttons.show.Enable));
            readResults(P, P.Folder);
            tc.verifyEmpty(P.ResultTable.Data);
            solved(P.Folder, 'mapdl', 1.2, true);
            readResults(P, P.Folder);
            tc.verifyEqual(P.LoadMenu.Value, 2);            % the limit load first
            row = P.ResultTable.Data(strcmp(P.ResultTable.Data(:, 1), gbd.ui.str('ansyspack_kind_stress', 'tr')), :);
            tc.verifyEqual(row(:, 5), {'20,0'; '20,0'});
            % the kind of comparison stands above the table and, for the table of the package, in one of its files
            tc.verifyEqual(P.KindLabel.Text, [gbd.ui.str('compare_same_inputs', 'tr') '.']);
            words = fileread(fullfile(P.Folder, 'veri', 'etiket.txt'), 'Encoding', 'UTF-8');
            tc.verifySubstring(words, ['same_inputs;' gbd.ui.str('compare_same_inputs', 'tr')]);
            tc.verifySubstring(words, ['own_model;' gbd.ui.str('compare_own_model', 'tr')]);
            tc.verifySize(P.SourceTable.Data, [6 5]);
            tc.verifyEqual(row(:, 6), {'90,0'; '45,0'});
            tc.verifySize(P.ResultTable.StyleConfigurations, [2 3]);        % 48 MPa of 45 is red
            ctx.Lang = 'en';
            relabel(P);
            tc.verifyTrue(any(strcmp(P.ResultTable.Data(:, 1), gbd.ui.str('ansyspack_kind_stress', 'en'))));
            solved(P.Folder, 'workbench', 1.2, true);       % with the geometry from CATIA
            readResults(P, P.Folder);
            showLoad(P, 2, 1);
            tc.verifyEqual(P.KindLabel.Text, [gbd.ui.str('compare_own_model', 'en') '. ' gbd.ui.str('ansyspack_kept_workbench', 'en')]);
            readResults(P, tc.folder);
            tc.verifyEmpty(ctx.Errors);
        end

        function testPageShowsThePropellerShaft(tc)
            ctx = StubContext();
            ctx.Result = designCase('M0');
            ctx.OutputFolder = tc.folder;
            P = gbd.tools.cad.AnsysPage(panelOf(tc), ctx, struct('model', @(res, say) turning()));
            shown(P, true);
            P.MountField.Value = 2.5;                       % kN m/mrad
            writePackage(P);
            values = fileread(fullfile(P.Folder, 'veri', 'pervane_sayilar.inp'));
            tc.verifySubstring(values, sprintf('K_MOUNT=2500000000\r\n'));
            solved(P.Folder, 'pervane', 1.1, true);
            readResults(P, P.Folder);
            tc.verifyEqual(P.KindLabel.Text, [gbd.ui.str('compare_own_model', 'tr') '. ' gbd.ui.str('ansyspack_kept_pervane', 'tr')]);
            rows = P.ResultTable.Data;
            row = rows(strcmp(rows(:, 1), gbd.ui.str('ansyspack_kind_critical', 'tr')), :);
            tc.verifyEqual(row(:, 3:4), {'—', '—'; '9.000', '7.000'});
            row = rows(strcmp(rows(:, 1), gbd.ui.str('ansyspack_kind_bearing', 'tr')), :);
            tc.verifySize(row, [3 6]);
            tc.verifyEqual(row(:, 5), {'10,0'; '10,0'; '10,0'});
            tc.verifyEmpty(ctx.Errors);
        end

        function testPageWithoutDesign(tc)
            ctx = StubContext();
            ctx.Result = [];
            P = gbd.tools.cad.AnsysPage(panelOf(tc), ctx);
            shown(P, true);
            tc.verifyFalse(logical(P.Work.Visible));
            tc.verifyEmpty(ctx.Errors);
        end
    end
end

% ================================================================ a housing of one element

function A = small()
X = 10 * [0 0 0; 1 0 0; 0 1 0; 0 0 1].';
X = [X, (X(:, [1 2 1 1 2 3]) + X(:, [2 3 3 4 4 4])) / 2];
seat = struct('part', 'input', 'role', 'roller', 'x', 0, 'y', 0, 'z0', 0, 'z', 5, 'D', 20, 'B', 10, 'nodes', [2 3 6], ...
    'G', reshape(1:54, 18, 3) / 54, 'share', [1 1 2]);
zone = @(id, number, node) struct('id', id, 'number', number, 'wall', 5, 'reach', 5, 'nodes', node, 'points', X(:, node));
F = zeros(3, 10);
F(:, 6) = [100; 0; -20];
set = @(name, f) struct('label_tr', ['Yük ' name], 'label_en', ['Load ' name], 'load', f * [100; 0; -20; 0], 'F', f * F, ...
    'seat', f * [0.1; 0.2; 0; 1e-3; 0; 0], 'u_max', 0.3 * f, 'peak', f * [15 20], 'at', [2 3], 'allowed', [90 45], ...
    'total', f * [100; 0; -20; 0; 1000; 0], 'given', [f f 10 20]);
A = struct('name_tr', 'Deneme, M0', 'name_en', 'Trial, M0', 'arch', 'M0', 'over', 2, 'E', 72400, 'nu', 0.33, 'rho', 2.7e-9, ...
    'alloy', 'A357', 'X', X, 'n_corner', 4, 'T', (1:10).', 'held', [1 4], 'rim', {{[0 1 1; 0 0 1], [0 9 9; 0 0 9]}}, ...
    'seats', seat, 'zones', [zone('shell', 1, 2), zone('rib', 9, 3)], 'sets', [set('A', 1), set('B', 2)], ...
    'prop', []);
warm = struct('part', 'input', 'role', 'roller', 'x', 0, 'y', 0, 'z0', 0, 'z', 5, 'D', 20, 'B', 10, 'Q', 40, 'flux', 2000, ...
    'faces', [1; 1], 'nodes', [2 3 6], 'W', reshape(1:66, 22, 3) / 66);
A.heat = struct('label_tr', 'Sürekli güç', 'label_en', 'Continuous power', 'given', struct('name_tr', 'Yağ', 'name_en', 'Oil', ...
    'value', 110, 'unit', '°C'), 'k', 150, 'alpha', 2.1e-5, 'E', 72400, 'nu', 0.33, 'T0', 20, 'X', X, 'n_corner', 4, ...
    'T', (1:10).', 'held', [1 1 1 3 3; 1 2 3 1 2], 'films', struct('h', {200, 20}, 'T', {110, 40}, 'faces', {[1; 2], [1; 3]}), ...
    'other', [100 500], 'seats', warm, 'shape', struct('outline', [0 9 9; 0 0 9], 'shell', [2 50], 'nose', 5, 'noses', [-5 60]), ...
    'mean', [101.25 95 105], 'most', [110 105 115], 'least', [90 80 100], 'warm', [100; 95; 99], ...
    'q', [0; 0.1; 0.2; 1e-3; 0; 0], 'grow', 0.03, 'read', [2 3], 'stress', 45, 'at', 2, 'allowed', 90, 'points', X(:, 2:3));
end

function A = turning()
% The same with a propeller shaft: a gear at z = 10, bearings at 20, 30 (along the axis) and 60, the propeller at 100.
A = small();
A.seats = repmat(A.seats, 1, 4);
[A.seats(2:4).part] = deal('prop');
A.seats(3).role = 'qj';
[A.seats(2:4).z] = deal(20, 30, 60);
for k = 1:2
    A.sets(k).load(:, 2:4) = k * [300 0 700; 400 0 1100; 0 4500 0; 0 0 0];
    A.sets(k).seat = repmat(A.sets(k).seat, 1, 4);
end
spring = @(seat, role, K, power, name) struct('seat', seat, 'role', role, 'K', K, 'power', power, 'count', 14, 'd_w', 9, 'l_w', 9, ...
    'C0', 7e4, 'name', name);
set = @(name, housing, k, thrust) struct('label_tr', ['Yük ' name], 'label_en', ['Load ' name], 'housing', housing, 'over', housing, ...
    'nz', 3, 'thrust', thrust, 'torque', 4e5, 'moment', 2e5, 'F', (100 - 10 * k) / 100 * A.sets(1).F, ...
    'app', struct('force', [300 0 500; 400 0 1200; 0 9000 0], 'slope', [2e-4 NaN 4e-4]));
A.prop = struct('E', 205000, 'nu', 0.3, 'rho', 7.85e-9, 'steps', [0 40 60 20; 40 90 50 20], ...
    'points', struct('id', {'drive', 'propeller', 'bearing', 'thrust', 'bearing'}, 'z', {10, 100, 20, 30, 60}, 'seat', {NaN, NaN, 2, 3, 4}), ...
    'masses', [10 0.005 0 0; 100 0.06 2e4 4e4], ...
    'springs', [spring(2, 'roller', 1e6, 10 / 9, 'NU 1012'), spring(3, 'qj', 3e5, 3 / 2, 'QJ 212'), spring(4, 'roller', 9e5, 10 / 9, 'NU 1010')], ...
    'teeth', struct('x', 50, 'y', 0, 'z', 10, 'T', 40, 'd', 100, 'alpha', 20, 'beta', 7, 'Ft', 800, 'Fr', 300, 'Fa', 100, 'F', [-300 800 -100]), ...
    'sets', [set('B', 2, 1, 9000), set('D', 2, 2, 9000), set('A', 1, 3, 3000)], 'turn', -1, 'n', 1500, 'n_max', 1600, 'blades', 5, ...
    'app', struct('n_fwd', NaN, 'n_bwd', 9000), 'g', 9806.65, 'tilt', []);
end

function shaftInBalance(tc, A)
% The loads given to ANSYS and the forces of the bearings that the app found, turned round, hold the balance. The app leaves out
% the weight of the shaft and of its gear, and so does this.
P = A.prop;
z = [A.seats([P.springs.seat]).z];
for s = P.sets
    weight = [0, -s.nz * P.masses(end, 2) * P.g, 0];
    F = [0 0 s.thrust] + weight;
    M = cross([0 0 P.masses(end, 1)], F) + [s.moment 0 0];
    for t = P.teeth
        F = F + s.over * t.F;
        M = M + s.over * cross([t.x t.y t.z], t.F);
    end
    for i = 1:numel(z)
        F = F - s.app.force(:, i).';
        M = M - cross([0 0 z(i)], s.app.force(:, i).');
    end
    most = max(vecnorm(s.app.force));
    tc.verifyEqual(F, [0 0 0], 'AbsTol', 1e-3 * most, s.label_en);
    tc.verifyEqual(M(1:2), [0 0], 'AbsTol', 1e-3 * most * (max(z) - min(z)), s.label_en);
end
end

function pressedAsTheAppHasIt(tc, A)
% With the forces of the bearings of the propeller shaft, which ANSYS spreads evenly round their seats, the loads of way 4 are
% those of way 1 at every node; what they hold of these bearings themselves moves no force, only the place that is pressed.
for s = A.prop.sets
    F = s.F;
    for b = 1:numel(A.prop.springs)
        seat = A.seats(A.prop.springs(b).seat);
        F(:, seat.nodes) = F(:, seat.nodes) + s.app.force(:, b) * seat.share / sum(seat.share);
        if strcmp(seat.role, 'roller')
            f = s.app.force(1:2, b);
            pressed = f.' * (A.X(1:2, seat.nodes) - [seat.x; seat.y]) > 0;
            own = s.F(1:2, seat.nodes);
            tc.verifyLessThan(norm(sum(own, 2)), 1e-6 * norm(f), s.label_en);
            tc.verifyGreaterThan(f.' * sum(own(:, pressed), 2) / (f.' * f), 0.05, s.label_en);   % more than an even half here
        end
    end
    way1 = A.sets(s.housing).F;
    tc.verifyLessThan(max(vecnorm(F - way1)), 1e-6 * max(vecnorm(way1)), s.label_en);
end
end

function list = setdiffName(list, name)
list = list(~strcmp({list.name}, name));
end

function solved(folder, route, factor, whole)
% The results as ANSYS writes them: those of the app times factor.
names = {'uygulama.csv', 'isi_uygulama.csv', 'pervane_uygulama.csv'};
lines = readlines(fullfile(folder, 'veri', names{1 + startsWith(route, 'isil') + 2 * strcmp(route, 'pervane')}));
out = "kind,load,item,1,2,3,4,5,6" + newline + "model,0,0,23.1,10,1" + string(repmat(',1', 1, endsWith(route, 'workbench')));
for line = lines(2:end).'
    c = split(extractBefore(line + ',"', ',"'), ",");
    if any(c(1) == ["displacement", "seat", "reaction", "stress", "heat", "warm", "grow", "hot"])
        v = double(c(4:end));
        out = out + newline + join([c(1:3); string(compose('%.9g', factor * v(~isnan(v))))], ",");
    elseif c(1) == "force"                                % with the propeller shaft, 300 + its load
        v = [string(compose('%.9g', factor * double(c(4:6)))); "3e-4"; "4e-4"; "0"];
        out = out + newline + join(["bearing"; string(300 + double(c(2))); c(3); v], ",");
    elseif c(1) == "peak"
        out = out + newline + join(["stress"; c(2:3); string(factor * double(c(4)))], ",");
    end
end
if strcmp(route, 'pervane')
    out = out + newline + join("place,30" + (1:3) + ",1,0.3,0.4,0.1,6e-4,8e-4", newline);
    writelines(["kind,load,item,1,name"; "critical,3,1,Inf,""forward"""; "critical,3,2,7000,""backward"""], ...
        fullfile(folder, 'sonuc', 'pervane_devir.csv'));
end
if whole
    out = out + newline + "end,0,0,1";
end
writelines(out, fullfile(folder, 'sonuc', [route '.csv']));
end

function p = panelOf(tc)
fig = uifigure('Visible', 'off', 'Position', [40 40 1500 900]);
tc.addTeardown(@() delete(fig));
p = uipanel(fig, 'Position', [1 1 1500 900], 'BorderType', 'none');
end

function r = warmFromFiles(veri)
% The temperatures of the housing from isi_*.cdb, .mac and .inp alone: 10-node tetrahedra, four points in each.
lines = readlines(fullfile(veri, 'isi_ag.cdb'));
i = find(startsWith(lines, 'NBLOCK'));
N = sscanf(lines(i), 'NBLOCK,6,SOLID,%d,%d');
X = sscanf(strjoin(lines(i + 2:i + 1 + N(1)), newline), '%f', [6 N(1)]);
X = X(4:6, :);
i = find(startsWith(lines, 'EBLOCK'));
M = sscanf(lines(i), 'EBLOCK,19,SOLID,%d,%d');
T = sscanf(strjoin(lines(i + 2:i + 1 + 2 * M(1)), newline), '%d', [21 M(1)]);
T = T(12:21, :);
text = string(fileread(fullfile(veri, 'isi_sayilar.inp')));
of = @(name) str2double(extractBefore(extractAfter(newline + text, newline + name + "="), regexpPattern('\r?\n')));
k = str2double(extractAfter(lines(startsWith(lines, 'MP,KXX')), 'MP,KXX,1,'));
pair = [1 2; 2 3; 1 3; 1 4; 2 4; 3 4];
[I, J, S] = deal(zeros(100, M(1)));
volume = zeros(1, M(1));
for e = 1:M(1)
    E = [ones(1, 4); X(:, T(1:4, e))];
    volume(e) = abs(det(E)) / 6;
    G = inv(E);
    G = G(:, 2:4).';                                 % the slopes of the four corner functions
    Ke = zeros(10);
    for p = 1:4
        L = 0.1381966011250105 * ones(1, 4);
        L(p) = 0.5854101966249685;
        B = [G .* (4 * L - 1), 4 * (L(pair(:, 1)) .* G(:, pair(:, 2)) + L(pair(:, 2)) .* G(:, pair(:, 1)))];
        Ke = Ke + k * volume(e) / 4 * (B.' * B);
    end
    [I(:, e), J(:, e), S(:, e)] = deal(repmat(T(:, e), 10, 1), repelem(T(:, e), 10), Ke(:));
end
K = sparse(I, J, S, N(1), N(1));
[oil, oil_1] = film(fullfile(veri, 'isi_yag.mac'));
[air, air_1] = film(fullfile(veri, 'isi_hava.mac'));
[~, Q] = film(fullfile(veri, 'isi_giren.mac'));
weight = accumarray(T(:), reshape([-1 / 20 * ones(4, 1); 1 / 5 * ones(6, 1)] * volume, [], 1), [N(1) 1]) / sum(volume);
for j = 3:-1:1
    h = of("H_IN(" + j + ")");
    u = (K + h * oil + of("H_AIR") * air) \ (Q + h * of("T_OIL") * oil_1 + of("H_AIR") * of("T_AIR") * air_1);
    r.mean(j) = weight.' * u;
    for i = of("N_SEAT"):-1:1
        W = readmatrix(fullfile(veri, sprintf('isi_yuva_%d.txt', i)));
        r.seat(i, j) = W(:, 2).' * u(W(:, 1));
    end
end

    function [C, one] = film(file)
        % The faces of a file SFE,element,face,...: the matrix of a film and the share of each node, or the flux itself.
        w = split(strip(readlines(file, 'EmptyLineRule', 'skip')), ',');
        keep = w(:, 4) == "HFLUX" | w(:, 5) == "1";
        w = w(keep, :);
        [~, last] = unique(w(:, 2:3), 'rows', 'last');            % as ANSYS: the last value given to a face counts
        w = w(last, :);
        corner = [2 1 3; 1 2 4; 2 3 4; 3 1 4];
        middle = [5 7 6; 5 9 8; 6 10 9; 7 8 10];
        q = zeros(6, size(w, 1));
        for f = 1:size(w, 1)
            q(:, f) = T([corner(double(w(f, 3)), :), middle(double(w(f, 3)), :)], double(w(f, 2)));
        end
        area = vecnorm(cross(X(:, q(2, :)) - X(:, q(1, :)), X(:, q(3, :)) - X(:, q(1, :)))) / 2;
        m = [6 -1 -1 0 -4 0; -1 6 -1 0 0 -4; -1 -1 6 -4 0 0; 0 0 -4 32 16 16; -4 0 0 16 32 16; 0 -4 0 16 16 32] / 180;
        C = sparse(repmat(q, 6, 1), repelem(q, 6, 1), m(:) * area, N(1), N(1));
        flux = ones(1, size(w, 1));
        if w(1, 4) == "HFLUX"
            flux = double(w(:, end)).';
        end
        one = accumarray(reshape(q(4:6, :), [], 1), reshape(repmat(area / 3 .* flux, 3, 1), [], 1), [N(1) 1]);
    end
end
