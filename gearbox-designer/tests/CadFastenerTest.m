classdef CadFastenerTest < matlab.unittest.TestCase
    %CADFASTENERTEST The assembly with its bolts, nuts, washers and pins: the plan
    %   (gbd.cad.fastenerPlan), its script (gbd.cad.vbs.fastenerScript, MakePieces of catlib.vbs with
    %   stand-ins for CATIA's objects) and its comparison (gbd.cad.compareFasteners). That CATIA
    %   itself builds it is CatiaCadTest's.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    properties
        Root
    end

    methods (TestClassSetup)
        function paths(~)
            gbd_setup();
        end
    end

    methods (TestMethodSetup)
        function folder(tc)
            tc.Root = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
        end
    end

    methods (Test)
        % ---- the plan
        function testEveryPieceOfTheListHasItsPlace(tc, arch)
            [P, X] = planOf(arch);
            H = P.layout.hardware;
            tc.verifyEqual({X.id, X.file}, {'assembly_fasteners', 'RGB-montaj-civatali'});
            tc.verifyEqual({X.instances(1).partId, X.instances(1).file}, {'assembly', 'RGB-montaj'});
            tc.verifyEqual(X.instances(1).M, [1 0 0 0 1 0 0 0 1 0 0 0]);
            q = X.instances(2:end);
            tc.verifyNumElements(unique({q.name}), numel(q));
            for id = unique({q.partId})
                tc.verifyEqual(nnz(strcmp({q.partId}, id{1})), H(strcmp({H.id}, id{1})).qty, id{1});
            end
            tc.verifyTrue(all(ismember({'joint_bolt', 'joint_nut', 'joint_washer', 'joint_dowel'}, {q.partId})));
            % the list and the places together are all there is; what has no place is named
            tc.verifyEqual(sort([unique({q.partId}), X.left]), sort({H.id}));
            tc.verifyTrue(all(cellfun(@isempty, regexp({q.file}, '[^A-Za-z0-9_]', 'once'))));
            tc.verifyTrue(all(ismember({q.standard}, {'ISO 4014', 'ISO 4017', 'ISO 4032', 'ISO 7089', 'ISO 8734'})));
            for k = 1:numel(q)
                R = reshape(q(k).M(1:9), 3, 3);
                tc.verifyEqual(R.' * R, eye(3), 'AbsTol', 1e-12);
                tc.verifyEqual(det(R), 1, 'AbsTol', 1e-12);
            end
            tc.verifyEqual({X.constraints.instance}, {X.instances.name});
            tc.verifyEqual(unique({X.constraints.type}), {'fix'});
        end

        function testBoltHoldsTheFlanges(tc, arch)
            % washer, flanges, washer and nut stand on the shank of each bolt one after the other, in the
            % holes of the flanges, and the thread comes out of the nut
            [P, X] = planOf(arch);
            q = X.instances;
            of = @(id) q(strcmp({q.partId}, id));
            [bolt, nut, washer] = deal(of('joint_bolt'), of('joint_nut'), of('joint_washer'));
            T = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'cad', 'fasteners.csv'), ...
                'Delimiter', ';', 'TextType', 'string');
            B = T(T.size == nut(1).size, :);
            f = P.parts(strcmp({P.parts.kind}, 'housing') & [P.parts.group] ~= 6);
            f = arrayfun(@(p) p.features(strcmp({p.features.name}, 'Flange')).args, f);
            z = [min([f.z0]), max([f.z1])];
            tc.verifyEqual(washer(1).size, sprintf('%gx%g', B.d, B.washer_d2));
            L = str2double(extractAfter(bolt(1).size, 'x'));
            for k = 1:numel(bolt)
                M = bolt(k).M;
                w = washer(sum((vertcat(washer.M) - M).^2 .* [zeros(1, 9) 1 1 0], 2) < 1e-12);
                n = nut(sum((vertcat(nut.M) - M).^2 .* [zeros(1, 9) 1 1 0], 2) < 1e-12);
                tc.verifyEqual([numel(w), numel(n)], [2 1]);
                tc.verifyEqual(M([1:3, 12]), [0 0 -1, z(1) - B.washer_h], 'AbsTol', 1e-9);       % the head outside the flange
                tc.verifyEqual(sort([w(1).M(12), w(2).M(12)]), z, 'AbsTol', 1e-9);
                tc.verifyEqual(n.M([1:3, 12]), [0 0 1, z(2) + B.washer_h], 'AbsTol', 1e-9);
                tc.verifyGreaterThan(M(12) + L, n.M(12) + B.m);
            end
        end

        function testPinsStandInTheirHoles(tc, arch)
            [P, X] = planOf(arch);
            f = P.parts(strcmp({P.parts.kind}, 'housing') & [P.parts.group] ~= 6);
            c = f(1).features(strcmp({f(1).features.name}, 'DowelHoles')).args.circles;
            d = X.instances(strcmp({X.instances.partId}, 'joint_dowel'));
            at = vertcat(d.M);
            tc.verifyEqual(sortrows(at(:, 10:11)), sortrows(c(:, 1:2)), 'AbsTol', 1e-9);
            tc.verifyEqual(str2double(extractBefore(d(1).size, 'x')), c(1, 3), 'AbsTol', 0.05);
        end

        function testPinsOfTheBearingRingsStandInTheLiners(tc, arch)
            % one pin in each hole that a liner has for it, as thick as the hole, its outer end at the
            % outside of the liner, where the housing closes the hole
            [P, X] = planOf(arch);
            q = X.instances(startsWith({X.instances.partId}, 'slot_pin'));
            n = 0;
            for p = P.parts(strcmp({P.parts.kind}, 'liner'))
                R = p.params(strcmp({p.params.name}, 'D_out')).value / 2;
                for f = p.features(startsWith({p.features.name}, 'PinHole_'))
                    e = (f.args.from - f.args.to) / norm(f.args.from - f.args.to);
                    for i = p.instances
                        t = (i.R * (f.args.to + (R - norm(f.args.to(1:2))) * e).').' + i.t;
                        k = find(arrayfun(@(x) norm(x.M(10:12) - t) < 1e-6, q));
                        tc.assertNumElements(k, 1, p.id);
                        tc.verifyEqual(q(k).M(1:3), (i.R * e.').', 'AbsTol', 1e-9, p.id);
                        tc.verifyEqual(str2double(extractBefore(q(k).size, 'x')), f.args.d, p.id);
                        n = n + 1;
                    end
                end
            end
            tc.verifyNumElements(q, n);
            tc.verifyFalse(any(startsWith(X.left, 'slot_pin')));
        end

        function testScrewsOfTheClampsAreClear(tc)
            % each stands in the middle of the hole of its clamp, its head on the tab, and at least
            % 1 mm is free between the corners of the head and the loop round the tube
            P = gbd.cad.partPlan(designCase('M1'), struct('lube', true));
            X = gbd.cad.fastenerPlan(P);
            q = X.instances(strcmp({X.instances.partId}, 'clamp_screw'));
            tc.assertNumElements(q, numel(P.oil.clamps));
            tc.assertGreaterThan(numel(q), 5);
            i = arrayfun(@(p) p.instances, P.parts(startsWith({P.parts.id}, 'oil_clamp')), 'UniformOutput', false);
            i = [i{:}];
            for k = 1:numel(q)
                c = P.oil.clamps(k);
                own = i(arrayfun(@(x) norm(x.t - c.at) < 1e-6, i));
                tc.assertNumElements(own, 1, c.id);
                tc.verifyEqual((q(k).M(10:12) - own.t) * own.R, [c.reach, 2 * c.band - c.R, 0], 'AbsTol', 1e-9, c.id);
                tc.verifyEqual(q(k).M(1:3) * own.R, [0 1 0], 'AbsTol', 1e-9, c.id);
                tc.verifyGreaterThan(c.reach - c.screw.s / sqrt(3) - c.R, 1, c.id);
            end
        end

        function testNoPieceNoProduct(tc)
            tc.verifyEmpty(gbd.cad.fastenerPlan(cadKindsPlan()));
            some = gbd.cad.partPlan(designCase('M1'), struct('include', {{'housing_rear', 'housing_mid', 'pinion'}}));
            tc.verifyEmpty(gbd.cad.fastenerPlan(some));
            tc.verifyEmpty(gbd.cad.compareFasteners(cadKindsPlan(), tc.Root));
        end

        function testPlanFromTheJobFile(tc)
            [P, X] = planOf('M1');
            Y = gbd.cad.fastenerPlan(jsondecode(jsonencode(P)));
            tc.verifyEqual({Y.instances.name}, {X.instances.name});
            tc.verifyEqual(vertcat(Y.instances.M), vertcat(X.instances.M), 'AbsTol', 1e-9);
        end

        % ---- the script
        function testJobRunsItAfterTheAssemblies(tc)
            [P, X] = planOf('M1');
            J = gbd.cad.writeJob(P, tc.Root, struct('staging', fullfile(tc.Root, 's')));
            k = find(strcmp({J.scripts.partId}, 'assembly_fasteners'));
            tc.assertNumElements(k, 1);
            tc.verifyEqual(k, find(strcmp({J.scripts.kind}, 'assembly'), 1, 'last'));
            tc.verifyEqual(J.scripts(k).result, 'CAD\RGB-montaj-civatali.CATProduct');
            [row, head] = cadTable(fileread(fullfile(J.user, 'Betikler', 'RGB-montaj-civatali.csv'), 'Encoding', 'UTF-8'));
            tc.verifyEqual(head(19:20), {'standard', 'size'});
            tc.verifyEqual(row(:, 1).', {X.instances.name});
            tc.verifyEqual(row(1, [15:20, 2]), [repmat({''}, 1, 6), {'RGB-montaj'}]);
            tc.verifyEqual(row(2:end, 19:20), [{X.instances(2:end).standard}; {X.instances(2:end).size}].');
            tc.verifyEqual(str2double(row(:, 3:14)), vertcat(X.instances.M), 'AbsTol', 1e-7);
            txt = fileread(fullfile(J.user, 'Betikler', J.scripts(k).file), 'Encoding', 'UTF-8');
            tc.verifySubstring(txt, 'NeedParts Array("RGB-montaj")');
            % without the assembly there is nothing to put them round
            J = gbd.cad.writeJob(P, tc.Root, struct('staging', fullfile(tc.Root, 's'), 'products', {{}}));
            tc.verifyFalse(any(strcmp({J.scripts.partId}, X.id)));
        end

        function testPiecesFromTheCatalogue(tc)
            % each size once, the line of the table that names it as a whole word; what the catalogue
            % does not have leaves the table
            [r, report] = tc.pieces(true);
            tc.assertEqual({r.status, r.exitCode}, {'ok', 0}, [r.stdout r.stderr]);
            out = strsplit(strtrim(r.stdout), sprintf('\r\n'));
            tc.verifyEqual(out(1:7), {'open;ISO_4017_GRADES_A_B_HEXAGON_HEAD_SCREW.CATPart', 'size;SCREW M8x45 STEEL', ...
                'number;ISO_4017_M8x45', 'open;ISO_4032_HEXAGON_NUT_STYLE_1.CATPart', 'size;NUT M8 STEEL', ...
                'number;ISO_4032_M8', 'open;ISO_4017_GRADES_A_B_HEXAGON_HEAD_SCREW.CATPart'});
            tc.verifyEqual(out{8}, 'left;RGB-montaj ISO_4017_M8x45 ISO_4017_M8x45 ISO_4032_M8');
            RB = gbd.cad.readback(report);
            tc.verifyTrue(RB.complete && isempty(RB.errors));
            tc.verifyEqual(RB.catalogue, 1);
            tc.verifyEqual([{RB.pieces.name}; {RB.pieces.size}; {RB.pieces.result}].', ...
                {'ISO_4017_M8x45', 'ISO 4017 M8x45', 'ok'; 'ISO_4032_M8', 'ISO 4032 M8', 'ok'; ...
                'ISO_4017_M8x200', 'ISO 4017 M8x200', 'no_size'; 'ISO_8734_4x40', 'ISO 8734 4x40', 'no_model'});
            folder = fullfile(fileparts(fileparts(report)), 'CAD');
            made = dir(fullfile(folder, '*.CATPart'));
            tc.verifyEqual({made.name}, {'ISO_4017_M8x45.CATPart', 'ISO_4032_M8.CATPart'});
        end

        function testCatiaWithoutTheCatalogue(tc)
            [r, report] = tc.pieces(false);
            tc.assertEqual({r.status, r.exitCode}, {'ok', 0}, [r.stdout r.stderr]);
            tc.verifyTrue(startsWith(r.stdout, 'no_catalogue;'));
            RB = gbd.cad.readback(report);
            tc.verifyTrue(RB.complete);
            tc.verifyEqual(RB.catalogue, 0);
        end

        % ---- the comparison and the report of the run
        function testComparison(tc)
            [P, X] = planOf('M1');
            C = gbd.cad.compareFasteners(P, tc.Root);
            tc.verifyTrue(gbd.tools.cad.JobState.notBuilt(C));
            cadProductReport(X, tc.Root);
            C = gbd.cad.compareFasteners(P, tc.Root);
            tc.verifyEqual({C.state, C.catalogue, C.absent}, {'pass', true, cell(1, 0)});
            tc.verifyEqual([C.planned, C.created], [1 1] * numel(X.instances));
            r = C.rows(strcmp({C.rows.id}, 'pieces'));
            tc.verifyEqual([r.value, r.limit], [1 1] * numel(unique({X.instances(2:end).file})));
            % a size the catalogue does not have: named, and the rest is as planned
            pin = X.instances(find(strcmp({X.instances.partId}, 'ring_pin'), 1));
            Y = X;
            keep = ~strcmp({X.instances.file}, pin.file);
            [Y.instances, Y.constraints] = deal(X.instances(keep), X.constraints(keep));
            file = cadProductReport(Y, tc.Root);
            text = strrep(fileread(file), sprintf('%s;catalogue', X.file), ...
                sprintf('%s;piece;%s;%s %s;no_size\r\n%s;catalogue', X.file, pin.file, pin.standard, pin.size, X.file));
            delete(file);
            gbd.io.writeAtomic(file, text);
            C = gbd.cad.compareFasteners(P, tc.Root);
            tc.verifyEqual({C.state, C.absent}, {'not_evaluated', {[pin.standard ' ' pin.size]}});
            other = C.rows(~strcmp({C.rows.id}, 'pieces'));
            tc.verifyEqual(unique({other.state}), {'pass'});
            r = C.rows(strcmp({C.rows.id}, 'pieces'));
            tc.verifySubstring(r.reason_tr, [pin.standard ' ' pin.size]);
        end

        function testNoCatalogueIsSaidAndNoError(tc)
            [P, X] = planOf('M1');
            tc.noCatalogue(X, tc.Root);
            C = gbd.cad.compareFasteners(P, tc.Root);
            tc.verifyEqual({C.state, C.catalogue}, {'not_evaluated', false});
            tc.verifyEqual({C.rows.id}, {'catalogue'});
            tc.verifyEqual(C.rows.reason_en, gbd.ui.str('cadassembly_catalogue_none', 'en'));
            run = struct('status', 'ok', 'exitCode', 0, 'pid', 1, 'seconds', 1, 'stdout', ['no_catalogue;' X.file], ...
                'stderr', '', 'killed', false, 'step', '', 'stepNo', NaN);
            B = gbd.cad.batchReport(struct('parts', {{struct('id', X.id, 'partNo', X.file, 'name_tr', X.name_tr, 'name_en', X.name_en)}}), ...
                struct('file', [X.file '.wsf'], 'partId', X.id), run, struct('parts', {{C}}, 'summary', struct('text_tr', '', 'text_en', '')));
            tc.verifyEqual({B.rows.state, B.rows.reason_en}, {'skipped', gbd.ui.str('cadassembly_catalogue_none', 'en')});
        end

        function testRunOfAJob(tc)
            % the files are there, so that no script asks for CATIA: the comparison is made all the same
            [P, X] = planOf('M0');
            J = gbd.cad.writeJob(P, tc.Root, struct('staging', fullfile(tc.Root, 's')));
            for s = J.scripts
                gbd.io.writeAtomic(fullfile(J.stage, s.result), 'file');
            end
            cadProductReport(X, J.stage);
            R = gbd.cad.runJob(J, struct('probe', struct('state', 'connected')));
            tc.verifyEqual({R.fasteners.id, R.fasteners.state}, {X.id, 'pass'});
            tc.verifyFalse(any(strcmp({R.products.id}, X.id)));
            tc.verifyEqual({R.report.rows(end).id, R.report.rows(end).name_en}, {X.id, 'Assembly with its bolts'});
        end
    end

    methods (Access = private)
        function [r, report] = pieces(tc, has)
            % MakePieces with a catalogue of three sizes that stands in for the one of CATIA
            % (fixtures/cad/catalogue.vbs), for a table of these pieces.
            size_ = {'', ''; 'ISO 4017', 'M8x45'; 'ISO 4017', 'M8x45'; 'ISO 4032', 'M8'; 'ISO 4017', 'M8x200'; 'ISO 8734', '4x40'};
            file = regexprep(strcat(size_(:, 1), {' '}, size_(:, 2)), '[ .]', '_');
            file{1} = 'RGB-montaj';
            at = struct('partId', '', 'partNo', file, 'file', file, 'name', strcat(file, '.1'), 'M', [1 0 0 0 1 0 0 0 1 0 0 0], ...
                'color', [176 180 186], 'opacity', 255, 'standard', size_(:, 1), 'size', size_(:, 2)).';
            folder = fullfile(tc.Root, 'job');
            for d = {'Betikler', 'GeriOkuma', 'CAD'}
                mkdir(fullfile(folder, d{1}));
            end
            here = fileparts(mfilename('fullpath'));
            copyfile(fullfile(fileparts(here), 'cad_templates', 'catlib.vbs'), fullfile(folder, 'Betikler'));
            word = {'False', 'True'};
            stand = strsplit(strrep(fileread(fullfile(here, 'fixtures', 'cad', 'catalogue.vbs')), sprintf('\r'), ''), newline).';
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', 'a.wsf'), gbd.cad.vbs.scriptFile('a.wsf', 'a test', ...
                [{['Const HasCatalogue = ' word{1 + has}]}; stand; {'StartReport "a", ""'; 'On Error Resume Next'; ...
                'BeginStep "Pieces"'; 'MakePieces'; 'Check'; 'Dim line, text'; 'text = "left;"'; 'For Each line In AllRows'; ...
                'text = text & line(1) & " "'; 'Next'; 'WScript.Echo RTrim(text)'; 'EndReport'}]));
            gbd.io.writeAtomic(fullfile(folder, 'Betikler', 'a.csv'), gbd.cad.vbs.placeTable(at));
            r = gbd.cad.runScript(fullfile(folder, 'Betikler', 'a.wsf'), 30);
            report = fullfile(folder, 'GeriOkuma', 'a.csv');
        end

        function noCatalogue(~, X, folder)
            % The report of a CATIA that was installed without the parts catalogue.
            line = strcat(X.file, {';start;;;2026-01-02T03:04:05', ';catalogue;;;0', ';end;;;0.4'});
            mkdir(fullfile(folder, 'GeriOkuma'));
            gbd.io.writeAtomic(fullfile(folder, 'GeriOkuma', [X.file '.csv']), strjoin([line, {''}], sprintf('\r\n')));
        end
    end
end

% ================================================================ local functions

function [P, X] = planOf(arch)
P = gbd.cad.partPlan(designCase(arch));
X = gbd.cad.fastenerPlan(P);
end
