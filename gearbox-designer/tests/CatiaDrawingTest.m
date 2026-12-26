classdef CatiaDrawingTest < matlab.unittest.TestCase
    %CATIADRAWINGTEST The drawings against a running CATIA V5. CATIA is never started: open it
    %   first, without a document. While it is closed or does not answer, every test of the
    %   class is incomplete, none fails. No other script may drive CATIA at the same time.

    methods (TestClassSetup)
        function catiaAnswers(tc)
            c = gbd.cad.probe();
            tc.assumeEqual(c.state, 'connected', [c.msg_en ' ' c.action_en]);
        end
    end

    methods (Test)
        function testNativeGdtProbe(tc)
            % whether scripts can make tolerance frames, as data/cad/gdt_mode.csv says
            r = gbd.cad.drw.gdtProbe();
            tc.assertTrue(r.answered, [r.run.stdout r.run.stderr]);
            tc.log(1, sprintf('frames read back: %d. %s', r.count, r.error));
            mode = {'prims', 'native'};
            tc.verifyEqual(gbd.cad.drw.gdtMode(), mode{1 + r.works});
        end

        function testStudySheetsBuildExportAndCompare(tc)
            % the parts and the assembly of M1 and a drawing of each, into a folder CATIA cannot name
            res = designCase('M1');
            P = gbd.cad.numbering(gbd.cad.partPlan(res));
            D = gbd.cad.drawingPlan(P, struct('res', res));
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            J = gbd.cad.writeJob(P, fullfile(f.Folder, 'Çıktı ğş'), struct('drawings', D, 'products', {{'normal'}}));
            clear = onCleanup(@() gbd.cad.clearStage(J));
            R = gbd.cad.runJob(J);
            tc.assertEqual(R.stopped, '', R.reason_en);
            tc.verifyNumElements(R.drawings, numel(D.sheets));
            for k = 1:numel(D.sheets)
                [s, C] = deal(D.sheets(k), R.drawings(k));
                r = R.report.rows(strcmp({R.report.rows.id}, C.id));
                bad = C.rows(~strcmp({C.rows.state}, 'pass'));
                tc.log(1, sprintf('%s: %s, %.1f s, %s', s.id, C.state, r.seconds, C.text_en));
                tc.verifyEqual(C.state, 'pass', strjoin([{s.id}, {bad.reason_en}], ' | '));
                tc.verifyTrue(isfile(fullfile(J.user, 'Resimler', [s.id '.CATDrawing'])), s.id);
                pdf = fopen(fullfile(J.user, 'Aktarım', [s.id '.pdf']));
                tc.assertGreaterThan(pdf, 0, s.id);
                head = fread(pdf, 4, '*char').';
                fclose(pdf);
                tc.verifyEqual(head, '%PDF', s.id);
                tc.verifySubstring(fileread(fullfile(J.user, 'Aktarım', [s.id '.dxf'])), 'ENTITIES', s.id);
            end
            tc.verifyEmpty(R.collect.failed);
        end

        function testBackgroundGeometryInCatDrawing(tc)
            % what the user has drawn on a sheet is in the background view: the comparison counts
            % its lines, circles and arcs there, and the texts
            res = designCase('M1');
            P = gbd.cad.numbering(gbd.cad.partPlan(res));
            M = gbd.sketch.empty();
            E = struct('type', {'line', 'arc', 'text'}, 'geom', {struct('p', [20 20; 90 20]), ...
                struct('p', [60 40], 'r', 12, 'a0', 20, 'a1', 160), struct('p', [20 60], 'h', 5, 'dir', 30)}, ...
                'props', {struct(), struct(), struct('text', 'Eklenen yazı')}, 'layer', '');
            [M, msg] = gbd.sketch.apply(M, 'add', struct('entities', E));
            tc.assertEmpty(msg);
            D = gbd.cad.drawingPlan(P, struct('res', res, 'include', {{'pinion'}}, ...
                'added', struct('partId', 'pinion', 'drawing', gbd.sketch.encode(M))));
            tc.assertEqual(D.sheets(1).added, 3);
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            J = gbd.cad.writeJob(P, f.Folder, struct('drawings', D, 'products', {{}}));
            clear = onCleanup(@() gbd.cad.clearStage(J));
            R = gbd.cad.runJob(J, struct('only', {{'pinion', ['drawing_' D.sheets(1).id]}}));
            tc.assertEqual(R.stopped, '', R.reason_en);
            C = R.drawings(1);
            bad = C.rows(~strcmp({C.rows.state}, 'pass'));
            tc.verifyEqual(C.state, 'pass', strjoin([{C.id}, {bad.reason_en}], ' | '));
        end
    end
end
