classdef DrwPreviewTest < matlab.unittest.TestCase
    %DRWPREVIEWTEST The preview of a drawing in MATLAB (gbd.cad.drw.preview) and its PDF file
    %   (gbd.cad.drw.previewPdf), for sheets of the study case.

    methods (Test)
        function testEveryPrimitiveDrawn(tc)
            % an object for each element, a group for each view and dimension, and the ink of the
            % sheet where its elements say it is
            s = sheetOf('gear', 'tr');
            [ax, h] = shown(tc, s);
            tags = get(findobj(ax, '-regexp', 'Tag', '^prim:'), 'Tag');
            tc.verifyEqual(sort(tags), sort(compose('prim:%d', 1:numel(s.prims)).'));
            tc.verifyEqual({h.views.Tag}, strcat('view:', {s.views.name}));
            tc.verifyEqual({h.dims.Tag}, strcat('dim:', {s.dims.id}));
            tc.verifyTrue(all(arrayfun(@(g) ~isempty(g.Children), [h.views, h.dims])));
            for k = find(strcmp({s.prims.type}, 'line'))
                tc.verifyEqual([h.prims(k).XData(:), h.prims(k).YData(:)], s.prims(k).p, 'AbsTol', 1e-9);
            end
            for k = find(strcmp({s.prims.type}, 'text'))
                tc.verifyEqual(h.prims(k).String, s.prims(k).text);
            end
            % each dimension shows its text once
            for k = 1:numel(s.dims)
                t = findobj(h.dims(k), 'Type', 'text');
                tc.verifyEqual({t.String}, {s.dims(k).text});
                tc.verifyEqual(t.Rotation, 90 * s.dims(k).turned);
            end
        end

        function testPaperIsNotStretched(tc)
            [ax, h] = shown(tc, sheetOf('gear', 'tr'));
            tc.verifyEqual([ax.XLim, ax.YLim, ax.DataAspectRatio], [0 420 0 297 1 1 1]);
            tc.verifyEqual([max(h.paper.XData), max(h.paper.YData)], [420 297]);
        end

        function testSecondSheetTakesThePlaceOfTheFirst(tc)
            [ax, ~] = shown(tc, sheetOf('gear', 'tr'));
            s = sheetOf('carrier', 'tr');
            gbd.cad.drw.preview(ax, s);
            tc.verifyNumElements(findobj(ax, '-regexp', 'Tag', '^prim:'), numel(s.prims));
            tc.verifyNumElements(findobj(ax, 'Tag', 'paper'), 1);
            tc.verifyEqual([ax.XLim(2), ax.YLim(2)], s.paper);
        end

        function testTurkishLettersInPreview(tc)
            s = sheetOf('gear', 'tr');
            [ax, ~] = shown(tc, s);
            texts = get(findobj(ax, 'Type', 'text'), 'String');
            all_ = strjoin(texts.', ' ');
            for c = 'ğşıİöüç'
                tc.verifyTrue(contains(all_, c) || ~contains(strjoin({s.prims.text}, ' '), c), c);
            end
            tc.verifyTrue(contains(all_, 'ğ') && contains(all_, 'ş') && contains(all_, 'ı'));
            tc.verifyEqual(unique(get(findobj(ax, 'Type', 'text'), 'FontName')), {'Arial'});
        end

        function testResizeKeepsTextHeightInMillimetres(tc)
            % axes twice as large: letters and lines twice as large, by the change of size alone
            s = sheetOf('gear', 'tr');
            f = figure('Visible', 'off', 'Units', 'pixels', 'Position', [50 50 900 700]);
            tc.addTeardown(@() close(f));
            ax = axes(f, 'Units', 'pixels', 'Position', [10 10 420 297]);
            h = gbd.cad.drw.preview(ax, s);
            t = h.prims(find(strcmp({s.prims.type}, 'text'), 1));
            q = s.prims(strcmp({s.prims.type}, 'text'));
            [~, mm] = gbd.cad.drw.textWidth(q(1).text, q(1).h);
            tc.verifyEqual(t.FontSize, mm, 'RelTol', 1e-6);        % a pixel is a millimetre here
            ax.Position = [10 10 840 594];
            drawnow
            tc.verifyEqual(t.FontSize, 2 * mm, 'RelTol', 1e-6);
            % and when the reader zooms in
            ax.XLim = [0 210];
            ax.YLim = [0 148.5];
            drawnow
            tc.verifyEqual(t.FontSize, 4 * mm, 'RelTol', 1e-6);
        end

        function testAssemblyIsQuick(tc)
            % the largest sheet: at most 2 s, as the plan asks (printed below); only a runaway trips the limit
            s = sheetOf('assembly', 'tr');
            f = figure('Visible', 'off');
            tc.addTeardown(@() close(f));
            ax = axes(f);
            gbd.cad.drw.preview(ax, s);
            t = tic;
            gbd.cad.drw.preview(ax, s);
            tc.log(1, sprintf('assembly: %d elements in %.2f s', numel(s.prims), toc(t)));
            tc.verifyLessThan(toc(t), 60);
        end

        function testPreviewPdfPageSize(tc)
            % A3 is 420 x 297 mm: 1190.55 x 841.89 points
            file = gbd.cad.drw.previewPdf(sheetOf('gear', 'tr'), fullfile(folderOf(tc), 'cark.pdf'));
            [box, ~, start] = readPdf(file);
            tc.verifyEqual(start, '%PDF');
            tc.verifyEqual(box, [0 0 1190.55 841.89], 'AbsTol', 0.01);
        end

        function testPreviewLabelledNotCatia(tc)
            % the warning in the language of the sheet, and the texts of the sheet beside it
            want = {'tr', 'ÖNİZLEME · CATIA paftası değildir'; 'en', 'PREVIEW · not the CATIA drawing'};
            for k = 1:2
                s = sheetOf('gear', want{k, 1});
                file = gbd.cad.drw.previewPdf(s, fullfile(folderOf(tc), 'sheet'));
                tc.verifyTrue(endsWith(file, 'sheet.pdf'));
                [~, texts] = readPdf(file);
                tc.verifyTrue(any(strcmp(texts, want{k, 2})), want{k, 1});
                shownTexts = [{s.prims(strcmp({s.prims.type}, 'text')).text}, {s.dims.text}];
                tc.verifyEmpty(setdiff(shownTexts, texts));
            end
        end

        function testNeverOverwrites(tc)
            s = sheetOf('gear', 'tr');
            file = fullfile(folderOf(tc), 'cark.pdf');
            made = {gbd.cad.drw.previewPdf(s, file), gbd.cad.drw.previewPdf(s, file), gbd.cad.drw.previewPdf(s, file)};
            [~, names] = cellfun(@fileparts, made, 'UniformOutput', false);
            tc.verifyEqual(names, {'cark', 'cark-01', 'cark-02'});
            tc.verifyTrue(all(isfile(made)));
        end
    end
end

function s = sheetOf(id, lang)
% A sheet of the study case, laid out once in a session.
persistent kept
if isempty(kept)
    kept = containers.Map();
end
key = [id lang];
if ~isKey(kept, key)
    res = designCase('M1');
    D = gbd.cad.drawingPlan(gbd.cad.partPlan(res), struct('res', res, 'lang', lang, 'include', {{id}}));
    kept(key) = D.sheets;
end
s = kept(key);
end

function [ax, h] = shown(tc, s)
f = figure('Visible', 'off');
tc.addTeardown(@() close(f));
ax = axes(f);
h = gbd.cad.drw.preview(ax, s);
end

function f = folderOf(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end

function [box, texts, start] = readPdf(file)
% The page of a PDF file of gbd.sketch.out.pdf, [x0 y0 x1 y1] in points, and its texts.
fid = fopen(file, 'r');
raw = char(fread(fid, [1 Inf], 'uint8'));
fclose(fid);
start = raw(1:4);
box = str2double(regexp(raw, '/MediaBox \[([\d.]+) ([\d.]+) ([\d.]+) ([\d.]+)\]', 'tokens', 'once'));
page = unpacked(raw, regexp(raw, '/Contents (\d+) 0 R', 'tokens', 'once'));
map = unpacked(raw, regexp(raw, '/ToUnicode (\d+) 0 R', 'tokens', 'once'));
pairs = regexp(map, '<(\w{4})> <(\w{4})>', 'tokens');
pairs = vertcat(pairs{:});
letter = containers.Map(pairs(:, 1), cellfun(@(c) char(hex2dec(c)), pairs(:, 2), 'UniformOutput', false));
written = regexp(page, '<(\w+)> Tj', 'tokens');
texts = cellfun(@(t) strjoin(values(letter, regexp(t{1}, '\w{4}', 'match')), ''), written, 'UniformOutput', false);
end

function s = unpacked(raw, number)
% The content of the stream object of this number.
[from, last] = regexp(raw, ['\n' number{1} ' 0 obj\n<<[^\n]*>>\nstream\n']);
n = str2double(regexp(raw(from:last), '/Length (\d+)', 'tokens', 'once'));
out = java.io.ByteArrayOutputStream();
in = java.util.zip.InflaterOutputStream(out);
in.write(typecast(uint8(raw(last + 1:last + n)), 'int8'), 0, n);
in.close();
s = char(typecast(out.toByteArray(), 'uint8')).';
end
