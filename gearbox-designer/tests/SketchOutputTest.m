classdef SketchOutputTest < matlab.unittest.TestCase
    %SKETCHOUTPUTTEST What leaves the drawing workspace has the true size: PDF, picture, DXF and
    %   what goes to CATIA (gbd.sketch.out); and what comes into it: DXF files of other programs
    %   and the sheets of the design.
    %
    %   The drawing is made with the tools of the page. The files are read back by the
    %   functions below, not by those that wrote them. The run in CATIA itself is that of
    %   CatiaSketchTest. fixtures/sketch/ezdxf.dxf was written by ezdxf 1.4 (R2010, inches),
    %   fixtures/sketch/make_ezdxf.py says how.

    properties (Constant)
        EXACT = 1e-4    % mm: the files have five decimals
    end

    methods (Test)
        % ---- the paper
        function testPdfHasTheTrueSize(tc)
            % the plate of 120 x 60 on every size of paper, at three scales, both ways round
            M = plate();
            n = 0;
            for size1 = {'A4', 'A3', 'A2', 'A1', 'A0'}
                for scale = [1 0.5 5]
                    for frame = [true false]
                        N = gbd.sketch.paper(M, struct('size', size1{1}, 'scale', scale, 'frame', frame, 'upright', frame));
                        W = gbd.sketch.out.page(N, 'tr');
                        if ~W.fits
                            continue
                        end
                        n = n + 1;
                        file = tc.tempFile('.pdf');
                        gbd.sketch.out.pdf(file, W);
                        [paper, S] = readPdf(file);
                        want = struct('A4', [210 297], 'A3', [297 420], 'A2', [420 594], 'A1', [594 841], 'A0', [841 1189]);
                        tc.verifyEqual(paper, want.(size1{1})([1 2] + [1 -1] * ~frame), 'AbsTol', tc.EXACT);
                        L = S(abs(S(:, 5) - 0.5) < 1e-9, :);        % the thick lines
                        long = abs(vecnorm(L(:, 1:2) - L(:, 3:4), 2, 2) - 120 * scale) < tc.EXACT;
                        high = abs(vecnorm(L(:, 1:2) - L(:, 3:4), 2, 2) - 60 * scale) < tc.EXACT;
                        tc.verifyEqual([nnz(long), nnz(high)], [2 2], sprintf('%s %g', size1{1}, scale));
                        tc.verifyTrue(gbd.report.checkPdf(file).ok);
                    end
                end
            end
            tc.verifyGreaterThan(n, 15);
        end

        function testTextsKeepTheirHeightOnPaper(tc)
            % 3.5 mm stay 3.5 mm at every scale; beside the part they are drawn larger
            M = plate();
            for scale = [2 1 0.5 0.1]
                N = gbd.sketch.paper(M, struct('scale', scale, 'size', 'A0'));
                W = gbd.sketch.out.page(N, 'tr');
                t = W.items(strcmp({W.items.s}, '120'));
                tc.verifyEqual(t.h, 3.5, 'AbsTol', 1e-9);
                p = gbd.sketch.prims(N, N.entities(strcmp({N.entities.type}, 'dim')), 'tr');
                tc.verifyEqual(p(strcmp({p.type}, 'text')).h, 3.5 / scale, 'AbsTol', 1e-9);
                file = tc.tempFile('.pdf');
                gbd.sketch.out.pdf(file, W);
                [~, ~, sizes] = readPdf(file);
                tc.verifyTrue(any(abs(sizes - 3.5 * 2048 / 1467) < 1e-4));
            end
        end

        function testTextOfThePdfCanBeRead(tc)
            % the map to Unicode gives the letters back, Turkish ones and signs
            M = plate();
            M = gbd.sketch.paper(M, struct('title', 'Çığ Şöför İĞÜ Ø25 ±0,1°'));
            file = tc.tempFile('.pdf');
            gbd.sketch.out.pdf(file, gbd.sketch.out.page(M, 'tr'));
            [~, ~, ~, texts] = readPdf(file);
            tc.verifyTrue(any(strcmp(texts, 'Çığ Şöför İĞÜ Ø25 ±0,1°')), strjoin(texts, ' | '));
            tc.verifyTrue(any(strcmp(texts, 'Ölçek')));
        end

        function testDrawingLiesInTheFrame(tc)
            % centred, clear of the title block; what does not fit is said to
            M = plate();
            W = gbd.sketch.out.page(M, 'tr');
            tc.verifyTrue(W.fits);
            b = boxOnPaper(W);
            tc.verifyTrue(all(b(1:2) >= W.area(1:2) & b(3:4) <= W.area(3:4)));
            tc.verifyTrue(b(2) >= W.block(4) || b(3) <= W.block(1));
            M = gbd.sketch.paper(M, struct('scale', 5));            % 600 mm wide
            tc.verifyFalse(gbd.sketch.out.page(M, 'tr').fits);
            [scale, size1] = gbd.sketch.out.proposal(M);
            tc.verifyEqual({scale, size1}, {2, 'A1'});
            tc.verifyTrue(gbd.sketch.out.layout(gbd.sketch.paper(M, struct('scale', scale))).fits);
            tc.verifyTrue(gbd.sketch.out.layout(gbd.sketch.paper(M, struct('size', size1))).fits);
            % a paper in a fixed place keeps it, and its middle when it changes
            M = gbd.sketch.paper(M, struct('scale', 1, 'at', [-20 -40]));
            tc.verifyEqual(gbd.sketch.out.layout(M).origin, [-20 -40]);
            N = gbd.sketch.paper(M, struct('size', 'A3'));
            tc.verifyEqual(N.paper.at + [420 297] / 2, [-20 -40] + [297 210] / 2, 'AbsTol', 1e-9);
        end

        function testPictureStatesItsSize(tc)
            % the dots of the file by its resolution are the paper, and the plate is 120 wide
            M = plate();
            file = tc.tempFile('.png');
            dpi = gbd.sketch.out.png(file, gbd.sketch.out.page(M, 'tr'));
            I = imfinfo(file);
            tc.verifyEqual(dpi, 300);
            tc.verifyEqual([I.Width, I.Height] / dpi * 25.4, [297 210], 'AbsTol', 0.05);
            tc.verifyEqual(I.XResolution * 0.0254, 300, 'AbsTol', 0.1);     % dots per metre
            A = imread(file);
            W = gbd.sketch.out.page(M, 'tr');
            y = round((210 - (45 - W.origin(2))) / 25.4 * dpi);             % a row across the plate at 45
            dark = find(A(y, :, 1) < 128);
            x = (0 - W.origin(1)) / 25.4 * dpi;
            left = dark(abs(dark - x) < 12);
            right = dark(abs(dark - x - 120 / 25.4 * dpi) < 12);
            tc.verifyEqual((mean(right) - mean(left)) / dpi * 25.4, 120, 'AbsTol', 0.1);
            % a large sheet gets fewer dots to the inch, never a smaller size
            N = gbd.sketch.paper(M, struct('size', 'A0'));
            dpi = gbd.sketch.out.png(file, gbd.sketch.out.page(N, 'tr'));
            I = imfinfo(file);
            tc.verifyLessThan(dpi, 300);
            tc.verifyEqual([I.Width, I.Height] / dpi * 25.4, [1189 841], 'AbsTol', 0.2);
        end

        function testPrinterGetsTheWholeSheet(tc)
            % the printer of Windows that writes a file, where there is one
            name = 'Microsoft Print to PDF';
            tc.assumeTrue(any(strcmp(gbd.sketch.out.printers(), name)), 'no Microsoft Print to PDF');
            file = tc.tempFile('.pdf');
            W = gbd.sketch.out.page(plate(), 'tr');
            [how, why] = gbd.sketch.out.toPrinter(W, name, file);
            tc.assertEqual(how, 'printed', why);
            text = fileread(file);
            box = str2double(regexp(text, '/MediaBox\s*\[\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+([\d.]+)', 'tokens', 'once'));
            tc.verifyEqual(box(3:4) / 72 * 25.4, [297 210], 'AbsTol', 0.2);
            W.size = [100 100];
            tc.verifyEqual(gbd.sketch.out.toPrinter(W, name, file), 'no_paper');
            tc.verifyEqual(gbd.sketch.out.toPrinter(W, 'no such printer'), 'failed');
        end

        function testHiddenLayersStayAway(tc)
            M = plate();
            all1 = gbd.sketch.out.page(M, 'tr');
            M = gbd.sketch.layers(M, 'layer_set', struct('name', 'OLCU', 'visible', false));
            W = gbd.sketch.out.page(M, 'tr');
            tc.verifyLessThan(numel(W.items), numel(all1.items));
            tc.verifyFalse(any(strcmp({W.items.s}, '120')));
        end

        function testPaperIsKeptWithTheDrawing(tc)
            % in the drawing's file; one of an earlier version gets the paper of a new drawing
            M = gbd.sketch.paper(plate(), struct('size', 'A2', 'scale', 0.2, 'title', 'Kapak "A"', 'at', [1 2], 'color', true));
            text = gbd.sketch.encode(M);
            tc.verifyEqual(gbd.sketch.decode(text), M);
            J = rmfield(jsondecode(text), 'paper');
            J.layers = rmfield(J.layers, 'width');
            [N, msg] = gbd.sketch.decode(jsonencode(J));
            tc.verifyEmpty(msg);
            tc.verifyEqual(N.paper, gbd.sketch.paper());
            tc.verifyEqual([N.layers.width], [M.layers.width]);
            tc.verifyEqual({N.entities.type}, {M.entities.type});
            for bad = {struct('size', 'A7'), struct('scale', 0), struct('title', repmat('x', 1, 200)), struct('at', [1 2 3])}
                [N, msg] = gbd.sketch.paper(M, bad{1});
                tc.verifyNotEmpty(msg);
                tc.verifyEqual(N, M);
            end
        end

        % ---- DXF
        function testDxfHasTheRealSize(tc)
            % whatever the scale of the paper; read back by the reader of the CAD exports
            M = gbd.sketch.paper(plate(), struct('scale', 0.5, 'size', 'A3'));
            file = tc.tempFile('.dxf');
            [ok, notes] = gbd.sketch.out.dxf(file, M, 'tr');
            tc.verifyTrue(ok);
            tc.verifyEqual({notes.key}, {'dxf_parts'});
            [E, T] = gbd.cad.dxf.read(file);
            p = E(strcmp({E.type}, 'POLYLINE')).xy;
            tc.verifyEqual(max(p) - min(p), [120 60], 'AbsTol', 1e-9);
            tc.verifyEqual(T.ltscale, 2);
            tc.verifyEqual(E(strcmp({E.text}, '120')).h, 7, 'AbsTol', 1e-9);     % as high as it looks beside the part
            tc.verifyTrue(contains(fileread(file), 'arial.ttf'));
            [N, R] = gbd.sketch.readDxf(file);
            tc.verifyEqual(R.state, 'read');
            tc.verifyEqual(N.paper.scale, 0.5);
            tc.verifyEqual(N.entities(strcmp(arrayfun(@textOf, N.entities, 'UniformOutput', false), '120')).geom.h, 3.5, 'AbsTol', 1e-9);
            % the text of a dimension leaves room in the hatch
            c = E(strcmp({E.layer}, 'TARAMA'));
            tc.verifyTrue(all(strcmp({c.type}, 'LINE')));
        end

        function testDxfOfAnotherProgram(tc)
            % a file of ezdxf in inches: what comes in has its size in mm, the rest is counted
            [M, R] = gbd.sketch.readDxf(fixture('ezdxf.dxf'));
            tc.verifyEqual({R.state, R.unit}, {'read', 'inch'});
            type = {M.entities.type};
            of = @(t) M.entities(strcmp(type, t));
            tc.verifyEqual(of('line').geom.p, 25.4 * [0 0; 4 0], 'AbsTol', 1e-6);
            c = of('circle');
            tc.verifyEqual([c(1).geom.p, c(1).geom.r], 25.4 * [2 1 0.5], 'AbsTol', 1e-6);
            tc.verifyEqual([c(2).geom.p, c(2).geom.r], 25.4 * [-6 1 0.25], 'AbsTol', 1e-6, 'seen from below: x runs back');
            p = of('polyline');
            slot = p(1).geom;
            tc.verifyEqual({slot.b.', slot.closed}, {[0 1 0 1], true}, 'AbsTol', 1e-9);
            tc.verifyEqual(slot.p, 25.4 * [0 2; 2 2; 2 3; 0 3], 'AbsTol', 1e-6);
            tc.verifyEqual(R.smooth, 2);
            e = p(2).geom;                          % the ellipse 2 x 1 about (6, 2)
            d = (e.p / 25.4 - [6 2]) ./ [2 1];
            tc.verifyEqual(vecnorm(d, 2, 2), ones(size(d, 1), 1), 'AbsTol', 1e-6);
            s = p(3).geom.p / 25.4;                 % the spline starts and ends at its control points
            tc.verifyEqual(s([1 end], :), [0 5; 3 5], 'AbsTol', 1e-6);
            b = of('block');
            tc.verifyEqual(numel(b), 3, 'two inserts and a dimension');
            inside = gbd.sketch.geom.contents(M, b(1));
            tc.verifyEqual(inside(1).geom.r, 25.4 * 0.1 * 2, 'AbsTol', 1e-6);
            tc.verifyEqual(inside(1).geom.p, 25.4 * [8 1], 'AbsTol', 1e-6);
            t = of('text');
            tc.verifyEqual(arrayfun(@textOf, t, 'UniformOutput', false), {'Göbek Ø40', 'dik yazı', 'birinci satır', 'ikinci ±0,1'});
            tc.verifyEqual(t(2).geom.dir, 90, 'AbsTol', 1e-9);
            tc.verifyEqual(t(1).geom.h / M.paper.scale, 25.4 * 0.2, 'AbsTol', 1e-6);
            tc.verifyLessThan(t(4).geom.p(2), t(3).geom.p(2));
            h = of('hatch');
            tc.verifyEqual(gbd.sketch.geom.info(M, h.id).area, 25.4 ^ 2 * (1 - pi * 0.04), 'RelTol', 1e-6);
            y = M.layers(strcmp({M.layers.name}, 'EKSEN'));
            tc.verifyEqual({y.linetype, y.color, y.width, y.locked}, {'center', 1, 0.18, true});
            tc.verifyFalse(M.layers(strcmp({M.layers.name}, 'GIZLI')).visible);
            left = [string({R.left.type}); string([R.left.count])];
            tc.verifyTrue(any(left(1, :) == "3DFACE") && any(left(1, :) == "INSERT"), strjoin(left(:)));
            tc.verifyTrue(gbd.sketch.out.layout(M).fits);
        end

        function testHatchOfASingleLineIsCutByABox(tc)
            % a narrow face may hold one hatch line only: not touched, shortened and divided
            line = gbd.cad.drw.prim('line', [0 0; 10 0]);
            cut = @(box) cat(3, gbd.sketch.geom.cutOut(line, box).p);
            tc.verifyEqual(cut([2 1 4 3]), [0 0; 10 0]);
            tc.verifyEqual(cut([-1 -1 4 1]), [4 0; 10 0], 'AbsTol', 1e-12);
            tc.verifyEqual(cut([2 -1 4 1]), cat(3, [0 0; 2 0], [4 0; 10 0]), 'AbsTol', 1e-12);
        end

        function testWhatIsNoDxf(tc)
            file = tc.tempFile('.dxf');
            put(file, uint8(['AutoCAD Binary DXF' char([13 10 26 0]) 'xxxx']));
            [M, R] = gbd.sketch.readDxf(file);
            tc.verifyEqual({R.state, isempty(M.entities)}, {'binary', true});
            for text = {'', 'no drawing', sprintf('  0\nSECTION\n  2\nENTITIES\n  0\nLINE\n'), sprintf('0\nEOF\n')}
                put(file, uint8(text{1}));
                [~, R] = gbd.sketch.readDxf(file);
                tc.verifyEqual(R.state, 'bad', text{1});
            end
            put(file, uint8(sprintf('0\nSECTION\n2\nENTITIES\n0\nLINE\n8\n0\n10\n1\n20\n1\n11\n1\n21\n1\n0\nENDSEC\n0\nEOF\n')));
            [~, R] = gbd.sketch.readDxf(file);
            tc.verifyEqual({R.state, R.left.type, R.left.count}, {'empty', 'LINE', 1});     % a line without a length
            [~, R] = gbd.sketch.readDxf([file '.none']);
            tc.verifyEqual(R.state, 'bad');
        end

        % ---- what goes to CATIA
        function testCatiaSketchIsTiedAndMeasured(tc)
            % the script and its data, with a stand-in for CATIA that reads them
            [M, target] = deal(slot(), fullfile(tc.tempFolder(), 'Çentik.CATPart'));
            seen = struct();
            r = gbd.sketch.out.catia(M, 'part', target, 'tr', struct('probe', @answers, 'run', @run, 'staging', tc.tempFolder()));
            tc.verifyEqual(r.state, 'done');
            tc.verifyEqual(r.want, [5, 2 * 40 + 2 * 10 * pi + 2 * pi * 4], 'AbsTol', 1e-9);
            rows = split(string(seen.data), newline);
            tc.verifyEqual(nnz(startsWith(rows, 'N;')), 4, 'the slot has four corners, each once');
            a = str2double(split(rows(find(startsWith(rows, 'A;'), 1)), ';'));
            tc.verifyEqual(mod(a(6) - a(5), 2 * pi), pi, 'AbsTol', 1e-9);
            tc.verifyTrue(isfile(target));
            tc.verifyEqual(r.opened, 'no', 'CATIA cannot name this path');
            tc.verifyTrue(all(seen.script <= 126 | seen.script == newline));
            tc.verifyTrue(contains(seen.script, 'DrawSketch "Centik"'));
            % CATIA measures something else, or does not answer; texts alone are no sketch
            seen.length = 100;
            r = gbd.sketch.out.catia(M, 'part', target, 'tr', struct('probe', @answers, 'run', @run, 'staging', tc.tempFolder()));
            tc.verifyEqual(r.state, 'differs');
            off = @() struct('state', 'not_running', 'msg_tr', 'a', 'msg_en', 'b', 'action_tr', 'c', 'action_en', 'd');
            r = gbd.sketch.out.catia(M, 'part', target, 'tr', struct('probe', off, 'run', @run, 'staging', tc.tempFolder()));
            tc.verifyEqual({r.state, r.tr, r.en}, {'off', 'a c', 'b d'});
            N = gbd.sketch.apply(gbd.sketch.empty(), 'add', struct('entities', struct('type', 'text', 'geom', ...
                struct('p', [0 0]), 'props', struct('text', 'a'))));
            r = gbd.sketch.out.catia(N, 'part', target, 'tr', struct('probe', @answers, 'run', @run, 'staging', tc.tempFolder()));
            tc.verifyEqual(r.state, 'nothing');

            function c = answers()
                c = struct('state', 'connected');
            end

            function s = run(script, varargin)
                % What CATIA would leave behind: its report and the file.
                root = fileparts(fileparts(script));
                s = struct('status', 'ok', 'stdout', '', 'stderr', '', 'step', '', 'seconds', 1);
                seen.script = fileread(script);
                bytes = fileread(fullfile(root, 'Betikler', 'cizim.txt'), 'Encoding', 'UTF-16LE');
                seen.data = bytes(2:end);
                long = 2 * 40 + 2 * 10 * pi + 2 * pi * 4;
                if isfield(seen, 'length')
                    long = seen.length;
                end
                put(fullfile(root, 'GeriOkuma', 'Centik.csv'), uint8(sprintf('part;item;name;type;value\nCentik;curves;;;5\nCentik;length;;;%.6f\n', long)));
                put(fullfile(root, 'CAD', 'Centik.CATPart'), uint8('CATPart'));
            end
        end

        % ---- a sheet of the design
        function testSheetOfTheDesignOpens(tc)
            P = gbd.cad.partPlan(designCase('M1'));
            for id = {'pinion', 'carrier'}
                D = gbd.cad.drawingPlan(P, struct('res', designCase('M1'), 'include', {id}));
                sheet = D.sheets(1);
                M = gbd.sketch.fromSheet(sheet);
                W = gbd.sketch.out.page(M, 'tr');
                tc.verifyEqual({M.paper.size, M.paper.scale, W.size}, {sheet.size, sheet.scale, sheet.paper});
                % every dimension of the sheet is there with its text
                said = arrayfun(@textOf, M.entities, 'UniformOutput', false);
                for d = sheet.dims
                    tc.verifyTrue(any(strcmp(said, d.text)), [id{1} ' ' d.id ' ' d.text]);
                end
                % the outlines have the real size and lie on the paper where the sheet has them
                v = sheet.views(1);
                x = zeros(0, 2);
                for w = sheet.views
                    q = w.outline(strcmp({w.outline.style}, 'visible') & strcmp({w.outline.type}, 'line'));
                    for k = 1:numel(q)
                        x = [x; (w.origin + w.scale * q(k).p - v.origin) / sheet.scale]; %#ok<AGROW>
                    end
                end
                tc.assertNotEmpty(x, id{1});
                L = M.entities(strcmp({M.entities.type}, 'line') & strcmp({M.entities.layer}, 'KESIM'));
                y = arrayfun(@(e) e.geom.p, L, 'UniformOutput', false);
                y = vertcat(y{:});
                for p = unique(round(x, 6), 'rows').'
                    tc.verifyLessThan(min(vecnorm(y - p.', 2, 2)), 1e-5, id{1});
                end
                tc.verifyEqual((0 - W.origin) * W.scale, v.origin, 'AbsTol', 1e-6);
                types = {M.entities.type};
                straight = arrayfun(@(d) ~strcmp(d.kind, 'radius') && size(d.line, 1) == 2, sheet.dims);
                tc.verifyEqual(nnz(strcmp(types, 'dim')), nnz(straight), [id{1} ': dimensions that measure']);
                tc.verifyEqual(nnz(strcmp(types, 'gdt')), sum(arrayfun(@(m) numel(m.frames), sheet.marks)), id{1});
                locked = M.layers([M.layers.locked]);
                tc.verifyEqual(sort({locked.name}), {'CERCEVE', 'PAFTA'});
                tc.verifyEmpty(setdiff({sheet.title.name}, said));
            end
        end

        function testSheetGivesWayToChanges(tc)
            % a copy like any other drawing: its dimensions follow, its scale can change
            P = gbd.cad.partPlan(designCase('M1'));
            D = gbd.cad.drawingPlan(P, struct('res', designCase('M1'), 'include', {{'pinion'}}));
            M = gbd.sketch.fromSheet(D.sheets(1));
            d = M.entities(strcmp({M.entities.type}, 'dim'));
            tied = d(arrayfun(@(e) all(e.geom.ref(:, 1)), d));
            tc.assertNotEmpty(tied);
            id = tied(1).geom.ref(1, 1);
            [N, msg] = gbd.sketch.apply(M, 'move', struct('ids', id, 'by', [3 3]));
            tc.verifyEmpty(msg);
            now = N.entities([N.entities.id] == tied(1).id);
            tc.verifyNotEqual(now.geom.p, tied(1).geom.p);
            tc.verifyEqual(gbd.sketch.decode(gbd.sketch.encode(M)), M);
        end

        function testSheetOpensOnThePage(tc)
            fig = uifigure('Visible', 'off', 'Position', [50 50 1150 700]);
            tc.addTeardown(@() delete(fig));
            panel = uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none');
            ctx = StubContext();
            P = gbd.tools.cad.SketchPage(panel, ctx);
            tool(P, 'sheet');
            tc.verifySubstring(P.Desk.Note.tr, 'Motor ve görev');
            ctx.Result = designCase('M1');
            tool(P, 'sheet');
            parts = [P.Offered.items{:}];
            tc.verifyTrue(any(strcmp({parts.id}, 'pinion')));
            tc.verifyFalse(any(startsWith({parts.id}, 'brg_')), 'bought parts have no drawing');
            receive(P, 'sheet', struct('id', 'pinion'));
            tc.verifyEqual(P.Desk.Note.tone, 'info', P.Desk.Note.tr);
            tc.verifyGreaterThan(numel(P.Desk.S.Model.entities), 50);
            tc.verifyEqual(P.State.file, parts(strcmp({parts.id}, 'pinion')).name);
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            ctx.SaveFile = fullfile(f.Folder, 'pinyon.pdf');
            output(P, 'pdf');
            tc.verifyTrue(isfile(ctx.SaveFile), P.Desk.Note.tr);
            tc.verifyEmpty(ctx.Errors);
        end
    end

    methods (Access = private)
        function file = tempFile(tc, ext)
            file = [tempname ext];
            tc.addTeardown(@() deleted(file));
        end

        function folder = tempFolder(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = f.Folder;
        end
    end
end

% ==================================================================== drawings
function M = plate()
% A plate of 120 x 60 with a hole, hatched, with its length, drawn with the tools.
D = gbd.sketch.Desk();
for t = {'rec', '0;0', '@120;60', 'c', '30;30', '15', 'h', '100;10', 'dli', '0;0', '120;0', '60;-12'}
    D.type(t{1});
end
D.escape();
M = D.S.Model;
assert(isequal(sort({M.entities.type}), {'circle', 'dim', 'hatch', 'polyline'}));
end

function M = slot()
% A slot of 40 and R10 as one polyline with arcs, and a circle in it.
D = gbd.sketch.Desk();
for t = {'pl', '0;0', '40;0', 'yay', '40;20', 'çizgi', '0;20', 'yay', '0;0', 'c', '20;10', '4'}
    D.type(t{1});
end
M = D.S.Model;
end

function s = textOf(e)
s = '';
if strcmp(e.type, 'dim')
    s = gbd.sketch.dimText(e, 'tr');
elseif isfield(e.props, 'text')
    s = e.props.text;
end
end

function b = boxOnPaper(W)
b = [];
for q = W.items
    if strcmp(q.kind, 'path') && ~isequal(q.lw, 0.7)
        one = gbd.sketch.geom.boxes(q.P);
        in = one(:, 4) > W.block(4) + 1e-6 | one(:, 3) < W.block(1) - 1e-6;
        one = one(in, :);
        b = [min([b(1:end / 2); one(:, 1:2)], [], 1), max([b(end / 2 + 1:end); one(:, 3:4)], [], 1)];
    end
end
end

% ==================================================================== files
function file = fixture(name)
file = fullfile(fileparts(mfilename('fullpath')), 'fixtures', 'sketch', name);
end

function put(file, bytes)
fid = fopen(file, 'w');
fwrite(fid, bytes, 'uint8');
fclose(fid);
end

function deleted(file)
if isfile(file)
    delete(file);
end
end

function [paper, S, sizes, texts] = readPdf(file)
% The paper [mm], the lines [x1 y1 x2 y2 width] [mm], the sizes of the letters [mm] and the
% texts of a PDF of one page: its streams unpacked, its operators read.
fid = fopen(file, 'r');
raw = char(fread(fid, [1 Inf], 'uint8'));
fclose(fid);
box = str2double(regexp(raw, '/MediaBox \[([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)\]', 'tokens', 'once'));
paper = (box(3:4) - box(1:2)) / 72 * 25.4;
page = unpacked(raw, regexp(raw, '/Contents (\d+) 0 R', 'tokens', 'once'));
map = unpacked(raw, regexp(raw, '/ToUnicode (\d+) 0 R', 'tokens', 'once'));
unit = str2double(regexp(page, '([\d.]+) 0 0 ([\d.]+) 0 0 cm', 'tokens', 'once')) / 72 * 25.4;
S = zeros(0, 5);
[width, at] = deal(0, [0 0]);
[sizes, texts] = deal(zeros(1, 0), cell(1, 0));
for line = splitlines(string(page)).'
    t = strsplit(char(line), ' ');
    v = str2double(t(1:end - 1));
    switch t{end}
        case 'd'
            width = str2double(regexp(char(line), '([\d.]+) w', 'tokens', 'once')) * unit(1);
        case 'm'
            [at, start] = deal(v * unit(1));
        case 'l'
            S(end + 1, :) = [at, v * unit(1), width]; %#ok<AGROW>
            at = v * unit(1);
        case 'c'
            at = v(5:6) * unit(1);
        case 'h'
            at = start;
        case 'ET'
            sizes(end + 1) = str2double(regexp(char(line), '/F1 ([\d.]+) Tf', 'tokens', 'once')) * unit(1); %#ok<AGROW>
            code = regexp(regexp(char(line), '<(\w+)>', 'tokens', 'once'), '\w{4}', 'match');
            texts{end + 1} = strjoin(cellfun(@(c) char(hex2dec(regexp(map, ['<' c '> <(\w{4})>'], 'tokens', 'once'))), ...
                code{1}, 'UniformOutput', false), ''); %#ok<AGROW>
    end
end
end

function s = unpacked(raw, number)
% The content of the stream object of this number.
[from, last] = regexp(raw, ['\n' number{1} ' 0 obj\n<<[^\n]*>>\nstream\n']);
long = str2double(regexp(raw(from:last), '/Length (\d+)', 'tokens', 'once'));
out = java.io.ByteArrayOutputStream();
in = java.util.zip.InflaterOutputStream(out);
in.write(typecast(uint8(raw(last + 1:last + long)), 'int8'), 0, long);
in.close();
s = char(typecast(out.toByteArray(), 'uint8')).';
end
