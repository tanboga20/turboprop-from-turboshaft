classdef DrwCheckTest < matlab.unittest.TestCase
    %DRWCHECKTEST What a drawing must hold (gbd.cad.drw.checklist) and the comparison with the
    %   report of the CATIA script (gbd.cad.compareSheet). The reports are written by hand after
    %   the format of the script, the changed ones come from them by one line.

    methods (Test)
        function testChecklistOfTheSheet(tc)
            K = gbd.cad.drw.checklist(smallSheet('prims'));
            tc.verifyEqual({K.views.name}, {'section_A', 'end'});
            tc.verifyEqual({K.dims.after}, {'', ' H7', ''});
            tc.verifyEqual({K.texts.text}, {'Güneş dişlisi', 'Üretim onayı değildir.', 'Modül', '3', ...
                'Köşeler; 0,3 x 45°', 'A', '0,0055', 'A'});
            tc.verifyEqual(K.drawn, struct('line', 6, 'circle', 1, 'arc', 1));
            tc.verifyEqual({K.exports.name}, {'gear.pdf', 'gear.dxf'});
            tc.verifyEqual(K.planned, 2 + 3 + 8 + 2);
            tc.verifyEmpty(K.frames);
            K = gbd.cad.drw.checklist(smallSheet('native'));
            tc.verifyEqual(K.drawn, struct('line', 4, 'circle', 0, 'arc', 1));
            tc.verifyEqual({K.frames.shown}, {'⌖ Ø0,0055 | A'});
            tc.verifyEqual(K.spare.texts, {'0,0055', 'A'});
        end

        function testCompleteChecklistPasses(tc)
            C = compared(tc, 'check_complete.csv', {});
            tc.verifyEqual(C.state, 'pass');
            tc.verifyEqual({C.rows.id}, {'report', 'views', 'dims', 'fits', 'texts', 'line', 'circle', 'arc', ...
                'pdf', 'dxf', 'saved', 'closed'});
            tc.verifyEqual(C.text_tr, 'planlanan = oluşan: 15/15');
            tc.verifyEqual(C.text_en, 'planned = created: 15/15');
            tc.verifyEmpty([C.missing, C.extra]);
        end

        function testMissingViewFinding(tc)
            C = compared(tc, 'check_complete.csv', {'gear;view;section_A;section;0.5', ''});
            tc.verifyEqual(C.missing, {'section_A'});
            tc.verifyEqual(C.text_tr, 'planlanan = oluşan: 14/15');
            said(tc, C, 'views', 'section_A');
        end

        function testSectionThatBecameASideView(tc)
            C = compared(tc, 'check_complete.csv', {'section_A;section', 'section_A;front'});
            said(tc, C, 'views', 'section_A kesiti kurulamadı, yerine yan görünüş kondu.');
        end

        function testScaleOff(tc)
            C = compared(tc, 'check_complete.csv', {'end;front;0.5', 'end;front;0.4'});
            said(tc, C, 'views', '0,4');
        end

        function testDimensionValueOff(tc)
            % 0.001 mm off; D02 of the report is 0.00004 mm off and passes
            C = compared(tc, 'check_complete.csv', {'42.125', '42.126'});
            r = said(tc, C, 'dim_D03', '0,001 mm');
            tc.verifyEqual([r.value, r.limit], [42.126, 42.125]);
            tc.verifyEqual(nnz(startsWith({C.rows.id}, 'dim_')), 1);
            said(tc, C, 'dims', 'D03');
        end

        function testDimensionThatIsNoNumber(tc)
            % the decimal comma of a script under Turkish settings is not guessed at
            C = compared(tc, 'check_complete.csv', {'42.125', '42,125'});
            tc.verifyEqual(C.rows(strcmp({C.rows.id}, 'dim_D03')).state, 'not_evaluated');
            tc.verifyEqual(C.rows(1).state, 'not_evaluated');
            tc.verifyNotEqual(C.state, 'pass');
        end

        function testFitTextMissing(tc)
            C = compared(tc, 'check_complete.csv', {'after; H7', 'after;'});
            said(tc, C, 'fits', 'D02: geçme yazısı eksik, “H7” olmalı.');
            C = compared(tc, 'check_complete.csv', {'after; H7', 'after; H8'});
            said(tc, C, 'fits', '“H8”');
        end

        function testFrameTextMissing(tc)
            C = compared(tc, 'check_complete.csv', {'gear;text;7;;0,0055', ''});
            said(tc, C, 'texts', '“0,0055” (tolerans çerçevesi)');
            tc.verifyEqual(C.missing, {'0,0055'});
        end

        function testTextThatStandsTwiceIsNeededTwice(tc)
            C = compared(tc, 'check_complete.csv', {'gear;text;8;;A', ''});
            tc.verifyEqual(C.missing, {'A'});
        end

        function testBrokenTurkishLetters(tc)
            C = compared(tc, 'check_complete.csv', {'Güneş dişlisi', 'Güne? di?lisi'});
            r = said(tc, C, 'texts', '“Güneş dişlisi” (antet)');
            tc.verifySubstring(r.reason_tr, 'planda yok: “Güne? di?lisi”');
        end

        function testTitleBlockFieldMissing(tc)
            C = compared(tc, 'check_complete.csv', {'gear;text;2;;Üretim onayı değildir.', ''});
            said(tc, C, 'texts', '“Üretim onayı değildir.” (antet)');
        end

        function testNumberOfLines(tc)
            C = compared(tc, 'check_complete.csv', {'geom;line;;6', 'geom;line;;5'});
            r = said(tc, C, 'line', '5');
            tc.verifyEqual([r.value, r.limit], [5, 6]);
        end

        function testNativeFrameCheckedFromGdtRows(tc)
            C = compared(tc, 'check_native.csv', {});
            tc.verifyEqual(C.state, 'pass');
            tc.verifyTrue(any(strcmp({C.rows.id}, 'frames')));
            C = compared(tc, 'check_native.csv', {'Ø0,0055|A', 'Ø0,055|A'});
            said(tc, C, 'frames', '“Ø0,055|A”');
            C = compared(tc, 'check_native.csv', {'gear;gdt;bore_position;position;Ø0,0055|A', ''});
            tc.verifyEqual(C.missing, {'bore_position'});
            % drawn in place of CATIA's own: that is said, and its elements are no other finding
            C = compared(tc, 'check_native.csv', {'gear;gdt;bore_position;position;Ø0,0055|A', ...
                sprintf('gear;gdt_fallback;bore_position;;\r\ngear;text;7;;0,0055\r\ngear;text;8;;A'), ...
                'geom;line;;4', 'geom;line;;6', 'geom;circle;;0', 'geom;circle;;1'});
            said(tc, C, 'frames', 'yerine çizilmiş çerçeve kondu');
            tc.verifyEqual({C.rows(strcmp({C.rows.state}, 'finding')).id}, {'frames'});
        end

        function testExportMissingFinding(tc)
            C = compared(tc, 'check_complete.csv', {'gear;export;gear.dxf;dxf;102400', ''});
            said(tc, C, 'dxf', 'gear.dxf');
            tc.verifyEqual(C.missing, {'gear.dxf'});
            C = compared(tc, 'check_complete.csv', {'dxf;102400', 'dxf;0'});
            said(tc, C, 'dxf', 'boş');
            C = compared(tc, 'check_complete.csv', {'dxf;102400', 'dxf;skipped_exists'});
            tc.verifyEqual(C.state, 'pass');
            tc.verifySubstring(C.rows(strcmp({C.rows.id}, 'dxf')).reason_tr, 'üzerine yazılmadı');
        end

        function testScriptErrorNamesItsStep(tc)
            C = compared(tc, 'check_complete.csv', {'gear;saved', sprintf('gear;error;AddDim;-2147467259;D03\r\ngear;saved')});
            said(tc, C, 'error_1', 'AddDim');
        end

        function testNoChecklistNotEvaluated(tc)
            C = gbd.cad.compareSheet(smallSheet('prims'), folderOf(tc));
            tc.verifyEqual(C.state, 'not_evaluated');
            tc.verifyFalse(any(strcmp({C.rows.state}, 'pass')));
            tc.verifyEqual(C.text_tr, 'planlanan = oluşan: 0/15');
        end

        function testHalfChecklistNotEvaluated(tc)
            C = compared(tc, 'check_complete.csv', {'gear;end;;;21.4', ''});
            tc.verifyEqual({C.rows.id}, {'report'});
            tc.verifyEqual(C.state, 'not_evaluated');
        end

        function testReportOfAnotherSheet(tc)
            C = compared(tc, 'check_complete.csv', {'gear;', 'carrier;'});
            tc.verifyEqual(C.state, 'not_evaluated');
        end

        function testBothLanguages(tc)
            % a sheet of which nothing came: each row speaks in both languages
            C = compared(tc, 'check_native.csv', {'section_A;section', 'section_A;front', 'end;front;0.5', 'end;front;1', ...
                '178.5', '178', 'after; H7', 'after;', 'Modül', 'Modul', 'Ø0,0055|A', 'Ø0,0055', 'line;;4', 'line;;9', ...
                'pdf;48213', 'pdf;0', 'gear;export;gear.dxf;dxf;102400', ''});
            for r = C.rows
                tc.verifyNotEmpty(r.label_tr);
                tc.verifyNotEmpty(r.label_en);
                tc.verifyNotEqual(r.label_tr, r.label_en);
                if ~strcmp(r.state, 'pass')
                    tc.verifyNotEmpty(r.reason_tr, r.id);
                    tc.verifyNotEqual(r.reason_tr, r.reason_en, r.id);
                end
            end
            tc.verifyGreaterThanOrEqual(nnz(strcmp({C.rows.state}, 'finding')), 7);
        end

        function testLongListsAreCut(tc)
            s = smallSheet('prims');
            for k = 1:12
                s.prims = [s.prims, gbd.cad.drw.prim('text', [0 0], sprintf('Not %d', k), 3)];
            end
            C = gbd.cad.compareSheet(s, reportOf(tc, 'check_complete.csv', {}));
            said(tc, C, 'texts', 've 7 tane daha');
            tc.verifyNumElements(C.missing, 12);
        end

        function testSheetsOfAGearbox(tc)
            % the report a faultless script would write for real sheets passes, every text of it
            res = designCase('M1');
            D = gbd.cad.drawingPlan(gbd.cad.partPlan(res), struct('res', res, 'lang', 'tr', ...
                'include', {{'gear', 'carrier', 'assembly'}}));
            for mode = {'prims', 'native'}
                for s = reshape(D.sheets, 1, [])
                    s.gdtMode = mode{1};
                    folder = folderOf(tc);
                    writeReport(fullfile(folder, [s.id '.check.csv']), gbd.cad.drw.checklist(s));
                    C = gbd.cad.compareSheet(s, folder);
                    why = strjoin({C.rows.reason_tr}, ' ');
                    tc.verifyEqual(C.state, 'pass', [s.id ' ' mode{1} ': ' why]);
                    tc.verifyEqual(C.created, C.planned);
                end
            end
        end
    end
end

function s = smallSheet(mode)
% The sheet the reports of tests/fixtures/drawing belong to.
prim = @gbd.cad.drw.prim;
s = struct('id', 'gear', 'lang', 'tr', 'gdtMode', mode, 'title', struct('partNo', 'RGB-01-001'));
s.views = struct('name', {'section_A', 'end'}, 'type', {'section', 'front'}, 'scale', 0.5);
s.dims = struct('id', {'D01', 'D02', 'D03'}, 'nominal', {178.5, 70, 42.125}, 'before', {'Ø', 'Ø', ''}, ...
    'after', {'', ' H7', ''});
s.frames = struct('key', 'bore_position', 'characteristic', 'position', 'cells', {{'⌖', 'Ø0,0055', 'A'}});
s.prims = [prim('line', [0 0; 4 0; 4 3; 0 3; 0 0], 'layer', 'border'), ...
    prim('text', [1 1], 'Güneş dişlisi', 5, 'lb', 'layer', 'title'), ...
    prim('text', [1 2], 'Üretim onayı değildir.', 3, 'lb', 'layer', 'title'), ...
    prim('text', [2 1], 'Modül', 3, 'lb', 'layer', 'table'), prim('text', [2 2], '3', 3, 'lb', 'layer', 'table'), ...
    prim('text', [3 1], 'Köşeler; 0,3 x 45°', 3), prim('arc', [1 1], 1, 0, 90), prim('text', [3 2], 'A', 3), ...
    prim('line', [0 0; 1 0; 1 1], 'layer', 'gdt'), prim('circle', [1 1], 1, 'layer', 'gdt'), ...
    prim('text', [3 3], '0,0055', 3, 'lb', 'layer', 'gdt'), prim('text', [3 3], 'A', 3, 'lb', 'layer', 'gdt')];
end

function C = compared(tc, file, changes)
mode = {'prims', 'native'};
C = gbd.cad.compareSheet(smallSheet(mode{1 + strcmp(file, 'check_native.csv')}), reportOf(tc, file, changes));
end

function folder = reportOf(tc, file, changes)
% A job folder with the report of the fixture, its texts replaced in pairs.
root = fileparts(mfilename('fullpath'));
text = fileread(fullfile(root, 'fixtures', 'drawing', file), 'Encoding', 'UTF-8');
for k = 1:2:numel(changes)
    tc.assertSubstring(text, changes{k});
    text = strrep(text, changes{k}, changes{k + 1});
end
folder = folderOf(tc);
mkdir(fullfile(folder, 'GeriOkuma'));
save_(fullfile(folder, 'GeriOkuma', 'gear.check.csv'), text);
end

function writeReport(file, K)
% The report of a script that made everything of a checklist.
r = {sprintf('%s;start;;;2026-12-22T03:00:00', K.id)};
for v = K.views
    r{end + 1} = sprintf('%s;view;%s;%s;%.10g', K.id, v.name, v.type, v.scale); %#ok<AGROW>
end
for d = K.dims
    r{end + 1} = sprintf('%s;dim;%s;;%.10g', K.id, d.name, d.value); %#ok<AGROW>
    r{end + 1} = sprintf('%s;dimtext;%s;before;%s', K.id, d.name, d.before); %#ok<AGROW>
    r{end + 1} = sprintf('%s;dimtext;%s;after;%s', K.id, d.name, d.after); %#ok<AGROW>
end
for k = 1:numel(K.texts)
    r{end + 1} = sprintf('%s;text;%d;;%s', K.id, k, K.texts(k).text); %#ok<AGROW>
end
for f = K.frames
    r{end + 1} = sprintf('%s;gdt;%s;%s;%s', K.id, f.name, f.type, f.text); %#ok<AGROW>
end
for type = {'line', 'circle', 'arc'}
    r{end + 1} = sprintf('%s;geom;%s;;%d', K.id, type{1}, K.drawn.(type{1})); %#ok<AGROW>
end
for e = K.exports
    r{end + 1} = sprintf('%s;export;%s;%s;1000', K.id, e.name, e.type); %#ok<AGROW>
end
r = [r, strcat(K.id, {';saved;x;;1', ';closed;;;1', ';end;;;20'})];
save_(file, strjoin(r, sprintf('\r\n')));
end

function save_(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
fwrite(fid, text, 'char');
fclose(fid);
end

function r = said(tc, C, id, text)
% The row id is a finding whose Turkish reason holds the text.
r = C.rows(strcmp({C.rows.id}, id));
tc.assertNumElements(r, 1, id);
tc.verifyEqual(r.state, 'finding');
tc.verifySubstring(r.reason_tr, text);
tc.verifyEqual(C.state, 'finding');
end

function f = folderOf(tc)
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end
