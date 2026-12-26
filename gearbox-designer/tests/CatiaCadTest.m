classdef CatiaCadTest < matlab.unittest.TestCase
    %CATIACADTEST The CAD side against a running CATIA V5. CATIA is never started: open it
    %   first, without a document. While it is closed or does not answer, every test of the
    %   class is incomplete, none fails. No other script may drive CATIA at the same time.

    properties (TestParameter)
        arch = {'M0', 'M1', 'M2', 'M3', 'M4'}
    end

    methods (TestClassSetup)
        function catiaAnswers(tc)
            c = gbd.cad.probe();
            tc.assumeEqual(c.state, 'connected', [c.msg_en ' ' c.action_en]);
        end
    end

    methods (Test)
        function testProbeConnects(tc)
            clock = tic;
            c = gbd.cad.probe();
            seconds = toc(clock);
            tc.verifyEqual(c.state, 'connected');
            tc.verifyMatches(c.version, '^V\d+ R\d+ SP\d+$');
            tc.log(1, sprintf('CATIA %s answered in %.1f s', c.version, seconds));
        end

        function testEveryKindOfPartBuildsAndCompares(tc)
            % a part of every kind (cadKindsPlan), into a user's folder CATIA cannot name
            tc.buildAndCompare(cadKindsPlan());
        end

        function testEditedPartsBuildAndCompare(tc)
            % every operation of the part editor, each with the change of the volume it was
            % planned with
            R = tc.buildAndCompare(cadEditedPlan());
            for c = R.compare.parts
                r = c.rows(startsWith({c.rows.id}, 'change_'));
                tc.verifyNotEmpty(r, c.id);
                tc.log(1, sprintf('%s: %s', c.id, strjoin(arrayfun(@(x) sprintf('%s %+.1e', extractAfter(x.id, 7), ...
                    x.value / x.limit - 1), r, 'UniformOutput', false), ', ')));
            end
        end

        function testStudyBuildsAndCompares(tc)
            % every part of the design of the study, its assembly, the exploded view and the moving one
            R = tc.buildAndCompare(gbd.cad.partPlan(designCase('M1')));
            tc.verifyEqual({R.products.id}, {'assembly', 'assembly_exploded', 'assembly_motion'});
            tc.verifyEqual(R.tree.state, 'pass');
        end

        function testEveryArchitectureFromThePage(tc, arch)
            % one press on the page Export: the parts are built, put together, exported, read back
            % and measured, into a user's folder CATIA cannot name. Nothing differs beyond the
            % tolerances, the moving assembly included
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            ctx = StubContext();
            ctx.Result = designCase(arch);
            ctx.OutputFolder = fullfile(f.Folder, 'Çıktı');
            mkdir(ctx.OutputFolder);
            P = gbd.tools.cad.ExportPage(panelOf(tc), ctx);
            check(P);
            tc.addTeardown(@() tellWhatFailed(tc, arch, P));       % also when the run ends with an error
            clock = tic;
            runInCatia(P);
            seconds = toc(clock);
            tc.assertEmpty(ctx.Errors);
            S = state(P);
            tc.log(1, sprintf('%s: %.0f s. %s', arch, seconds, P.Message.Text));
            tc.verifyEqual(S.Stopped, {'', ''});
            for c = S.Compare.parts
                tc.verifyEqual(c.state, 'pass', [c.id ': ' reasons(c.rows)]);
            end
            tc.verifyEqual({S.Products.id}, {'assembly_oil', 'assembly', 'assembly_exploded', 'assembly_motion'});
            for c = S.Products
                tc.verifyEqual(c.state, 'pass', [c.id ': ' reasons(c.rows)]);
            end
            tc.verifyEqual(S.Tree.state, 'pass', reasons(S.Tree.rows));
            % the bolts and pins of the catalogue; a size it does not have is left out and named
            tc.assertNotEmpty(S.Fasteners);
            tc.log(1, sprintf('%s: catalogue %d, left out: %s', arch, S.Fasteners.catalogue, strjoin(S.Fasteners.absent, ', ')));
            r = S.Fasteners.rows(~ismember({S.Fasteners.rows.id}, {'pieces', 'catalogue'}));
            tc.verifyTrue(all(strcmp({r.state}, 'pass')), reasons(r));
            tc.verifyEmpty(S.ExportFailed);
            tc.assertNotEmpty(S.Exports);
            for c = S.Exports
                tc.verifyEqual(c.state, 'pass', [c.name ': ' reasons(c.rows)]);
            end
            rows = [S.Exports.rows];
            for id = {'volume_', 'volume', 'area', 'bbox'}
                k = strcmp({rows.id}, id{1});
                if endsWith(id{1}, '_')
                    k = startsWith({rows.id}, id{1});
                end
                off = arrayfun(@(r) max(abs(r.value - r.limit) ./ max(abs(r.limit), 1)), rows(k));
                tc.verifyNotEmpty(off, id{1});
                tc.log(1, sprintf('%s: %s of %d, largest relative difference %.1e', arch, id{1}, numel(off), max(off)));
            end
            tc.log(1, sprintf('%s: %d parts, %s, %s, %s; %d files', arch, numel(S.Plan.parts), S.Compare.summary.text_en, ...
                S.Products(1).text_en, S.Products(3).text_en, numel(S.Exports)));
        end

        function testMovedProductOpensFromTheUserFolder(tc)
            % the folder of the user, taken elsewhere: the assembly finds its parts beside it
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            P = gbd.cad.numbering(gbd.cad.partPlan(designCase('M0')), [], 'RGB');
            J = gbd.cad.writeJob(P, fullfile(f.Folder, 'job'), struct('products', {{'normal'}}));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            tc.assertTrue(gbd.cad.clearStage(J));             % nothing left in the working folder
            away = fullfile(f.Folder, 'away');
            copyfile(fullfile(J.user, 'CAD'), away);
            rmdir(J.user, 's');
            script = fullfile(away, 'open_product.vbs');
            copyfile(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'open_product.vbs'), script);
            r = gbd.cad.runScript(script, 120, struct('args', {{'RGB-montaj.CATProduct'}}));
            tc.assertEqual(r.status, 'ok', [r.stdout r.stderr]);
            A = gbd.cad.assemblyPlan(P);
            tc.verifyEqual(r.stdout, sprintf('instances %d loaded %d parts %d', numel(A.normal.instances), ...
                numel(A.normal.instances), numel(P.parts)));
        end

        function testStageCapturesOnePerStep(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            P = gbd.cad.numbering(gbd.cad.partPlan(designCase('M0')), [], 'RGB');
            J = gbd.cad.writeJob(P, fullfile(f.Folder, 'Çıktı'), struct('products', {{'normal'}}));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            before = dir(fullfile(J.stage, 'CAD', 'RGB-montaj.CATProduct'));
            V = gbd.cad.stagePictures(J);
            tc.assertEqual(V.reason_en, '');
            tc.verifyNumElements(V.files, numel(gbd.cad.assemblySequence(P)));
            last = [];
            for k = 1:numel(V.files)
                x = imread(V.files{k});
                tc.verifyGreaterThan(nnz(any(x < 240, 3)), 500, V.files{k});      % not an empty window
                tc.verifyFalse(isequal(x, last), V.files{k});
                last = x;
            end
            after = dir(fullfile(J.stage, 'CAD', 'RGB-montaj.CATProduct'));
            tc.verifyEqual([after.bytes, after.datenum], [before.bytes, before.datenum]);     % as it was
            tc.verifyTrue(gbd.cad.clearStage(J));                % nothing the user has not got
        end

        function testMaterialTravelsWithThePart(tc)
            % a part copied away from its job, without the library, still has its material
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            J = gbd.cad.writeJob(oneSpurGearPlan(), fullfile(f.Folder, 'Çıktı'));
            clear = onCleanup(@() gbd.cad.clearStage(J));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            tc.assertEqual(R.report.rows.state, 'done', R.report.rows.reason_en);
            tc.verifyTrue(isfile(fullfile(J.user, 'CAD', 'malzemeler.CATMaterial')));
            away = fullfile(f.Folder, 'away');
            mkdir(away);
            copyfile(fullfile(J.user, J.scripts.result), fullfile(away, 'part.CATPart'));
            script = fullfile(away, 'read_material.vbs');
            copyfile(fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'cad', 'read_material.vbs'), script);
            r = gbd.cad.runScript(script, 60);
            tc.assertEqual(r.status, 'ok', [r.stdout r.stderr]);
            said = strsplit(r.stdout, ';');
            tc.verifyEqual(said{1}, 'Pyrowear 53');
            tc.verifyEqual(str2double(said(2:6)), [7850 206e9 0.3 1.182e-5 965e6], 'RelTol', 1e-9);
            tc.verifyEqual(str2double(said{7}), J.plan.parts.mass_kg, 'RelTol', gbd.cad.rule('volume_tol_teeth'));
        end
    end

    methods (Access = private)
        function R = buildAndCompare(tc, P)
            % Every part of a plan built by a job of its own: planned equals created, volume,
            % mass and bounding box within the rules, and the parts in the user's folder. The
            % same for its products: places, constraints and clashes.
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            J = gbd.cad.writeJob(P, fullfile(f.Folder, 'Çıktı'));
            clear = onCleanup(@() gbd.cad.clearStage(J));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            for k = 1:numel(P.parts)
                [c, r] = deal(R.compare.parts(k), R.report.rows(k));
                box = c.rows(strcmp({c.rows.id}, 'bbox'));
                tc.log(1, sprintf('%s %s: %s, %.1f s, volume %+.1e. %s', r.partNo, r.id, r.state, r.seconds, ...
                    c.volume_rel, box.reason_en));
                tc.verifyEqual(r.state, 'done', [r.id ': ' r.reason_en]);
                tc.verifyTrue(isfile(fullfile(J.user, J.scripts(k).result)), r.id);
            end
            for C = R.products
                r = R.report.rows(strcmp({R.report.rows.id}, C.id));
                places = C.rows(ismember({C.rows.id}, {'place', 'turn', 'motion', 'motion_turn', 'clashes'}));
                tc.log(1, sprintf('%s: %s, %.1f s, %s; %s', C.id, C.state, r.seconds, C.text_en, ...
                    strjoin(arrayfun(@(p) sprintf('%s %.2g', p.id, p.value), places, 'UniformOutput', false), ', ')));
                tc.verifyEqual(r.state, 'done', [C.id ': ' r.reason_en]);
                tc.verifyTrue(isfile(fullfile(J.user, 'CAD', [r.partNo '.CATProduct'])), C.id);
            end
            tc.log(1, R.compare.summary.text_en);
            tc.verifyEqual(R.compare.summary.created, R.compare.summary.planned);
            tc.verifyEmpty(R.collect.failed);
        end
    end
end

function tellWhatFailed(tc, arch, P)
% A line for each script and each file that did not end as planned, for the log of the run.
if ~isvalid(P)
    return
end
S = state(P);
if ~isempty(S.Report)
    for r = S.Report.rows(~strcmp({S.Report.rows.state}, 'done'))
        tc.log(1, sprintf('%s NOT DONE %s %s: %s, step "%s". %s', arch, r.partNo, r.id, r.state, r.step, r.reason_en));
    end
end
for C = {S.Compare, S.Products, S.Exports}
    c = C{1};
    if isfield(c, 'parts')
        c = c.parts;
    end
    for q = reshape(c, 1, [])
        for r = q.rows(~strcmp({q.rows.state}, 'pass'))
            if isfield(q, 'format')
                name = q.name;                                 % a file
            else
                name = q.id;                                   % a part or a product
            end
            tc.log(1, sprintf('%s NOT PASSED %s %s: %s, value %s, limit %s. %s', arch, name, r.id, r.state, ...
                mat2str(r.value, 10), mat2str(r.limit, 10), r.reason_en));
        end
    end
end
end

function s = reasons(rows)
% What did not pass, in one line.
rows = rows(~strcmp({rows.state}, 'pass'));
s = strjoin(arrayfun(@(r) [r.id ': ' r.reason_en], rows, 'UniformOutput', false), ' | ');
end

function p = panelOf(tc)
f = uifigure('Visible', 'off', 'Position', [50 50 1200 760]);
tc.addTeardown(@() delete(f));
p = uipanel(uigridlayout(f, [1 1], 'Padding', [0 0 0 0]), 'BorderType', 'none');
end
