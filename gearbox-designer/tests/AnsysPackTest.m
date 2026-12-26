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
        end

        % ---- the folder
        function testPackageHoldsNoPathOfThisComputer(tc)
            to = fullfile(tc.folder, 'Paket ğış');
            files = gbd.ansys.write(small(), to, 'tr');
            tc.verifyTrue(all(isfile(fullfile(to, files))));
            tc.verifyTrue(all(ismember({'BENI_OKU.txt', '1_MAPDL.bat', '2_WORKBENCH.bat', 'malzemeler.xml', 'yukler.csv', ...
                fullfile('betik', 'coz.inp'), fullfile('betik', 'proje.wbjn'), fullfile('veri', 'ag.cdb')}, files)));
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
            tc.verifyEqual(row(:, 6), {'90,0'; '45,0'});
            tc.verifySize(P.ResultTable.StyleConfigurations, [2 3]);        % 48 MPa of 45 is red
            ctx.Lang = 'en';
            relabel(P);
            tc.verifyTrue(any(strcmp(P.ResultTable.Data(:, 1), gbd.ui.str('ansyspack_kind_stress', 'en'))));
            readResults(P, tc.folder);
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
    'G', reshape(1:54, 18, 3) / 54);
zone = @(id, number, node) struct('id', id, 'number', number, 'wall', 5, 'reach', 5, 'nodes', node, 'points', X(:, node));
F = zeros(3, 10);
F(:, 6) = [100; 0; -20];
set = @(name, f) struct('label_tr', ['Yük ' name], 'label_en', ['Load ' name], 'load', f * [100; 0; -20; 0], 'F', f * F, ...
    'seat', f * [0.1; 0.2; 0; 1e-3; 0; 0], 'u_max', 0.3 * f, 'peak', f * [15 20], 'at', [2 3], 'allowed', [90 45], ...
    'total', f * [100; 0; -20; 0; 1000; 0], 'given', [f f 10 20]);
A = struct('name_tr', 'Deneme, M0', 'name_en', 'Trial, M0', 'arch', 'M0', 'over', 2, 'E', 72400, 'nu', 0.33, 'rho', 2.7e-9, ...
    'alloy', 'A357', 'X', X, 'n_corner', 4, 'T', (1:10).', 'held', [1 4], 'rim', {{[0 1 1; 0 0 1], [0 9 9; 0 0 9]}}, ...
    'seats', seat, 'zones', [zone('shell', 1, 2), zone('rib', 9, 3)], 'sets', [set('A', 1), set('B', 2)]);
end

function solved(folder, route, factor, whole)
% The results as ANSYS writes them: those of the app times factor.
lines = readlines(fullfile(folder, 'veri', 'uygulama.csv'));
out = "kind,load,item,1,2,3,4,5,6" + newline + "model,0,0,23.1,10,1,0";
for line = lines(2:end).'
    c = split(extractBefore(line + ',"', ',"'), ",");
    if any(c(1) == ["displacement", "seat", "reaction", "stress"])
        v = double(c(4:end));
        out = out + newline + join([c(1:3); string(compose('%.9g', factor * v(~isnan(v))))], ",");
    end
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
