classdef CatiaSketchTest < matlab.unittest.TestCase
    %CATIASKETCHTEST A free drawing in a running CATIA V5 (gbd.sketch.out.catia). CATIA is never
    %   started: open it first. While it is closed or does not answer, the tests are
    %   incomplete, none fails. No other script may drive CATIA at the same time.

    methods (TestClassSetup)
        function catiaAnswers(tc)
            c = gbd.cad.probe();
            tc.assumeEqual(c.state, 'connected', [c.msg_en ' ' c.action_en]);
        end
    end

    methods (Test)
        function testSketchInAPart(tc)
            % a slot with arcs and a circle, and a centre line that becomes construction geometry
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            r = gbd.sketch.out.catia(drawing(), 'part', fullfile(f.Folder, 'Çentik.CATPart'), 'tr');
            tc.verifyEqual(r.state, 'done', [r.step ' ' r.text]);
            tc.verifyEqual(r.curves, 6);
            tc.verifyEqual(r.length, 2 * 40 + 2 * 10 * pi + 8 * pi + 80, 'AbsTol', 1e-4);
        end

        function testDrawingAtScale(tc)
            % the PDF CATIA writes of it: the slot of 40 mm is 20 mm long at 1:2
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            M = gbd.sketch.paper(drawing(), struct('scale', 0.5, 'title', 'Çentik'));
            r = gbd.sketch.out.catia(M, 'drawing', fullfile(f.Folder, 'Çentik.CATDrawing'), 'tr', struct('pdf', true));
            tc.verifyEqual(r.state, 'done', [r.step ' ' r.text]);
            tc.verifyEqual([r.curves, r.length], r.want, 'AbsTol', 1e-4);
            tc.verifyTrue(gbd.report.checkPdf(fullfile(f.Folder, 'Çentik_catia.pdf')).ok);
        end
    end
end

function M = drawing()
D = gbd.sketch.Desk();
for t = {'pl', '0;0', '40;0', 'yay', '40;20', 'çizgi', '0;20', 'yay', '0;0', 'c', '20;10', '4', ...
        'dli', '0;0', '40;0', '20;-15'}
    D.type(t{1});
end
D.escape();
D.S.apply('add', struct('entities', struct('type', 'line', 'geom', struct('p', [-20 10; 60 10]), 'layer', 'YARDIMCI')));
M = D.S.Model;
end
