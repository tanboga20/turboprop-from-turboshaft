classdef ProdReadbackTest < matlab.unittest.TestCase
    %PRODREADBACKTEST Reading back what the production group writes: the workbook
    %   (gbd.prod.readWorkbook, compareWorkbook), a PDF (gbd.report.checkPdf) and a whole
    %   package against its list (gbd.prod.checkPackage).

    methods (Test)
        % ---- the workbook
        function testWorkbookReadsBack(tc)
            % a file the test writes itself from the columns, and the one of the app
            Q = prodFixture();
            folder = newFolder(tc);
            for lang = {'tr', 'en'}
                own = fullfile(folder, ['own ' lang{1} '.xlsx']);
                for w = gbd.prod.columns()
                    writecell(plain(Q, w.id, lang{1}), own, 'Sheet', w.(['label_' lang{1}]), 'UseExcel', false);
                end
                app = gbd.report.prodWorkbook(fullfile(folder, ['app ' lang{1} '.xlsx']), Q, lang{1});
                for file = {own, app}
                    R = gbd.prod.readWorkbook(file{1});
                    tc.verifyEqual(R.lang, lang{1});
                    for w = gbd.prod.columns()
                        c = gbd.prod.columns(w.id);
                        C = gbd.prod.rows(Q, w.id, lang{1});
                        T = R.(w.id);
                        tc.verifyEqual(T.Properties.VariableNames, {c.id}, w.id);
                        tc.assertEqual(height(T), size(C, 1), w.id);
                        for j = 1:numel(c)
                            if strcmp(c(j).type, 'number')
                                tc.verifyEqual(T.(c(j).id), cell2mat(C(:, j)), 'RelTol', 1e-12, [w.id ' ' c(j).id]);
                            else
                                tc.verifyEqual(T.(c(j).id), string(C(:, j)), [w.id ' ' c(j).id]);
                            end
                        end
                    end
                    tc.verifyEmpty(gbd.prod.compareWorkbook(Q, R));
                end
                tc.verifyEqual(R.notes(1), string(gbd.ui.str('production_disclaimer', lang{1})));
            end
            % the grade 4340 is a text, not a number
            tc.verifyTrue(any(R.materials.grade == "4340"));
        end

        function testColumnsAreFoundByTheirLabels(tc)
            % columns in another order are read; without one of them the file is refused
            Q = prodFixture();
            folder = newFolder(tc);
            file = fullfile(folder, 'moved.xlsx');
            for w = gbd.prod.columns()
                C = plain(Q, w.id, 'tr');
                writecell(fliplr(C), file, 'Sheet', w.label_tr, 'UseExcel', false);
            end
            tc.verifyEmpty(gbd.prod.compareWorkbook(Q, gbd.prod.readWorkbook(file)));
            file = fullfile(folder, 'short.xlsx');
            for w = gbd.prod.columns()
                C = plain(Q, w.id, 'tr');
                if strcmp(w.id, 'inspection')
                    C(:, strcmp(C(1, :), 'Yöntem')) = [];
                end
                writecell(C, file, 'Sheet', w.label_tr, 'UseExcel', false);
            end
            err = caught(@() gbd.prod.readWorkbook(file));
            tc.verifyEqual(err.identifier, 'gbd:prod:workbook');
            tc.verifySubstring(err.message, 'Muayene');
            tc.verifySubstring(err.message, 'Yöntem');
            writecell({'a', 1}, fullfile(folder, 'other.xlsx'), 'UseExcel', false);
            tc.verifyError(@() gbd.prod.readWorkbook(fullfile(folder, 'other.xlsx')), 'gbd:prod:workbook');
            write(fullfile(folder, 'text.xlsx'), 'no workbook');
            tc.verifyError(@() gbd.prod.readWorkbook(fullfile(folder, 'text.xlsx')), 'gbd:prod:workbook');
        end

        function testDifferenceIsNamed(tc)
            Q = prodFixture();
            file = gbd.report.prodWorkbook(fullfile(newFolder(tc), 'plan.xlsx'), Q, 'tr');
            R = gbd.prod.readWorkbook(file);
            k = find(R.inspection.part_no == "RGB-101", 1);
            R.inspection.hi(k) = 6.1;
            R.route.state(3) = "skipped";
            R.cost.price(1) = 0;
            D = gbd.prod.compareWorkbook(Q, R);
            tc.verifyEqual({D.sheet}, {'route', 'inspection', 'cost'});
            tc.verifyEqual({D.column}, {'state', 'hi', 'price'});
            tc.verifyEqual({D.part}, {'RGB-101', 'RGB-101', 'RGB-101'});
            tc.verifyEqual([D.row], [3 1 1]);
            tc.verifyEqual({D(2).written, D(2).read}, {'5,9', '6,1'});
            tc.verifyEqual({D(3).written, D(3).read}, {'boş', '0'}, 'an empty price is no zero');
            tc.verifyEqual(D(2).text_tr, '“Muayene” sayfası, RGB-101, satır 1, “Üst sınır” sütunu: yazılan 5,9, okunan 6,1.');
            tc.verifySubstring(D(2).text_en, 'column “Upper limit”');
            % a row that is gone is one difference, not one per cell
            R = gbd.prod.readWorkbook(file);
            R.route(2, :) = [];
            D = gbd.prod.compareWorkbook(Q, R);
            tc.verifyNumElements(D, 1);
            tc.verifyEqual({D.sheet, D.column, D.part, D.written, D.read}, {'route', '', 'RGB-101', '17', '16'});
            tc.verifySubstring(D.text_tr, 'okunan satır sayısı 16');
        end

        % ---- a PDF
        function testPdfWithoutItsEnd(tc)
            folder = newFolder(tc);
            page = sprintf('1 0 obj<</Type/Pages/Count 2>>endobj\n2 0 obj<</Type /Page>>endobj\n3 0 obj<</Type/Page/Parent 1 0 R>>endobj\n');
            cases = {
                ['%PDF-1.4' newline page '%%EOF'], true, 2, ''
                ['%PDF-1.4' newline page], false, NaN, 'readback_pdf_end'
                ['%PDF-1.4' newline page '%%EOF' repmat(' ', 1, 2000)], false, NaN, 'readback_pdf_end'
                [page '%%EOF'], false, NaN, 'readback_pdf_head'
                ['%PDF-1.4' newline '%%EOF'], false, 0, 'readback_pdf_no_page'
                ['%PDF-1.5' newline '4 0 obj<</Type/ObjStm>>' newline '%%EOF'], true, NaN, 'readback_pdf_packed'};
            for k = 1:size(cases, 1)
                file = fullfile(folder, sprintf('%d.pdf', k));
                write(file, cases{k, 1});
                r = gbd.report.checkPdf(file);
                tc.verifyEqual({r.ok, r.pages}, cases(k, 2:3), cases{k, 4});
                why = {'', ''};
                if ~isempty(cases{k, 4})
                    why = {gbd.ui.str(cases{k, 4}, 'tr'), gbd.ui.str(cases{k, 4}, 'en')};
                end
                tc.verifyEqual({r.why_tr, r.why_en}, why);
            end
            r = gbd.report.checkPdf(fullfile(folder, 'none.pdf'));
            tc.verifyFalse(r.ok);
            tc.verifyEqual(r.why_en, gbd.ui.str('readback_pdf_missing', 'en'));
        end

        function testPdfPages(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not installed on this computer.');
            folder = newFolder(tc);
            page = fullfile(folder, 'üç sayfa.html');
            write(page, ['<!DOCTYPE html><html><head><meta charset="utf-8"><style>p{break-after:page}</style></head>' ...
                '<body><p>bir</p><p>iki</p><div>üç</div></body></html>']);
            pdf = fullfile(folder, 'üç sayfa.pdf');
            [ok, why] = gbd.report.printPdf(page, pdf);
            tc.assertTrue(ok, why);
            r = gbd.report.checkPdf(pdf);
            tc.verifyTrue(r.ok, r.why_en);
            tc.verifyEqual(r.pages, 3);
            % a production sheet is whole too
            write(page, gbd.report.prodSheetHtml(prodFixture(), 1, 'tr'));
            [ok, why] = gbd.report.printPdf(page, pdf);
            tc.assertTrue(ok, why);
            r = gbd.report.checkPdf(pdf);
            tc.verifyTrue(r.ok, r.why_en);
            tc.verifyGreaterThanOrEqual(r.pages, 2);
        end

        % ---- a package
        function testWholePackage(tc)
            [folder, L] = package(tc);
            C = gbd.prod.checkPackage(folder);
            tc.verifyEqual(numel(C), size(L, 1) + 1);
            tc.verifyEqual(numel(unique({C.id})), numel(C));
            tc.verifyFalse(any(strcmp({C.state}, 'finding')), strjoin({C(strcmp({C.state}, 'finding')).reason_en}, ' '));
            c = @(name) C(endsWith({C.label_tr}, name));
            for name = {'icindekiler.csv', 'plan.xlsx', 'liste.xlsx', 'liste.csv', 'tablo.csv', 'dis.dxf', 'foy.pdf', ...
                    'rapor.html', 'kutu.rgbproj.json'}
                tc.verifyEqual(c(name{1}).state, 'pass', name{1});
                tc.verifyNotEmpty(c(name{1}).reason_tr, name{1});
            end
            tc.verifySubstring(c('foy.pdf').reason_tr, 'Sayfa sayısı: 2');
            tc.verifySubstring(c('plan.xlsx').reason_tr, '9');
            tc.verifyEqual(c('foy.pdf').value, c('foy.pdf').limit);
            % what was not written keeps its reason
            tc.verifyEqual({c('CAD').state, c('CAD').reason_tr}, {'not_evaluated', 'Dosya yazılmadı. Neden: CATIA; yok'});
        end

        function testPackageWithAMissingFile(tc)
            [folder, L] = package(tc);
            delete(fullfile(folder, 'Raporlar', 'rapor.html'));
            file = fullfile(folder, 'Excel', 'tablo.csv');
            write(file, 'a;b');
            write(fullfile(folder, 'Resimler', 'foy.pdf'), repmat('x', 1, L{strcmp(L(:, 3), 'foy.pdf'), 4}));
            C = gbd.prod.checkPackage(folder);
            bad = C(strcmp({C.state}, 'finding'));
            tc.verifyEqual(sort({bad.label_en}), {'Excel/tablo.csv', 'Raporlar/rapor.html', 'Resimler/foy.pdf'});
            c = @(name) bad(endsWith({bad.label_tr}, name));
            tc.verifySubstring(c('rapor.html').reason_tr, 'klasörde yok');
            tc.verifyEqual(c('tablo.csv').value, 3);
            tc.verifySubstring(c('tablo.csv').reason_tr, '3 bayt');
            tc.verifyEqual(c('foy.pdf').reason_tr, gbd.ui.str('readback_pdf_head', 'tr'), 'the size alone is not enough');
        end

        function testPackageWithAStrangeFile(tc)
            [folder, L] = package(tc);
            write(fullfile(folder, 'Excel', 'eklenmiş.txt'), 'x');
            C = gbd.prod.checkPackage(folder);
            tc.verifyEqual(numel(C), size(L, 1) + 2);
            tc.verifyEqual({C(end).label_tr, C(end).state}, {'Excel/eklenmiş.txt', 'finding'});
            tc.verifyEqual(C(end).reason_en, gbd.ui.str('readback_strange', 'en'));
        end

        function testDamagedFilesAreFindings(tc)
            [folder, L] = package(tc);
            broken = {'dis.dxf', sprintf('0\nSECTION\n'); 'kutu.rgbproj.json', '{"schema":'; 'plan.xlsx', 'PK'
                'tablo.csv', sprintf('a;b\n1;2;3\n'); 'rapor.html', '<!DOCTYPE html><html><body>'};
            for k = 1:size(broken, 1)
                i = strcmp(L(:, 3), broken{k, 1});
                write(fullfile(folder, L{i, 2}, broken{k, 1}), broken{k, 2});
                L{i, 4} = numel(broken{k, 2});
            end
            list(folder, L);
            C = gbd.prod.checkPackage(folder);
            for k = 1:size(broken, 1)
                c = C(endsWith({C.label_tr}, broken{k, 1}));
                tc.verifyEqual(c.state, 'finding', broken{k, 1});
                tc.verifyNotEmpty(c.reason_tr, broken{k, 1});
            end
            c = C(endsWith({C.label_tr}, 'tablo.csv'));
            tc.verifySubstring(c.reason_en, 'Row 2 has 3 cells, the first row has 2');
        end

        function testFileWithoutAReader(tc)
            [folder, L] = package(tc);
            write(fullfile(folder, 'CAD', 'RGB-101_planet.CATPart'), 'part');
            write(fullfile(folder, 'CAD', 'RGB-101_planet.stp'), 'ISO-10303-21;');
            L(end + 1, :) = {'1', 'CAD', 'RGB-101_planet.CATPart', 4, 'cad.build', 'written', ''};
            L(end + 1, :) = {'1', 'CAD', 'RGB-101_planet.stp', 13, 'cad.export', 'written', ''};
            list(folder, L);
            C = gbd.prod.checkPackage(folder);
            c = C(endsWith({C.label_tr}, '.CATPart'));
            tc.verifyEqual(c.state, 'not_evaluated');
            tc.verifyEqual(c.reason_tr, gbd.ui.str('readback_no_reader', 'tr'));
            c = C(endsWith({C.label_tr}, '.stp'));     % half a file: never passed
            tc.verifyTrue(any(strcmp(c.state, {'not_evaluated', 'finding'})));
        end

        function testPriceListInAPackage(tc)
            tc.assumeNotEmpty(which('gbd.prod.readShop'), 'The price list of a shop has no reader yet.');
            [folder, L] = package(tc);
            file = fullfile(folder, 'Üretim', 'fiyatlar.csv');
            gbd.prod.writeShop(file, table("lathe", 1650.5, "teklif", 'VariableNames', {'item', 'price', 'source'}), 'tr');
            for price = {'1650,50', 'pass'; '1.650', 'finding'}.'
                text = regexprep(fileread(file, 'Encoding', 'UTF-8'), '1650,50?|1\.650', price{1});
                write(file, text);
                d = dir(file);
                list(folder, [L; {'1', 'Üretim', 'fiyatlar.csv', d.bytes, 'production.cost', 'written', ''}]);
                C = gbd.prod.checkPackage(folder);
                c = C(endsWith({C.label_tr}, 'fiyatlar.csv'));
                tc.verifyEqual(c.state, price{2}, price{1});
            end
            tc.verifySubstring(c.reason_tr, '1.650');
        end

        function testNewerManifestIsRefused(tc)
            [folder, L] = package(tc);
            L(:, 1) = {'2'};
            list(folder, L);
            C = gbd.prod.checkPackage(folder);
            tc.verifyNumElements(C, 1, 'no file is judged');
            tc.verifyEqual(C.state, 'not_evaluated');
            tc.verifySubstring(C.reason_tr, 'liste sürümü 2');
            % no list, or one of another form
            write(fullfile(folder, 'icindekiler.csv'), sprintf('version;file\n1;a\n'));
            C = gbd.prod.checkPackage(folder);
            tc.verifyEqual({C.state, C.reason_en}, {'finding', gbd.ui.str('readback_list_form', 'en')});
            delete(fullfile(folder, 'icindekiler.csv'));
            C = gbd.prod.checkPackage(folder);
            tc.verifyEqual({C.state, C.reason_en}, {'finding', gbd.ui.str('readback_no_list', 'en')});
        end
    end
end

function C = plain(Q, id, lang)
% The table id of the plan as cells for writecell: labels, then the rows.
c = gbd.prod.columns(id);
C = gbd.prod.rows(Q, id, lang);
for j = 1:numel(c)
    for i = 1:size(C, 1)
        if strcmp(c(j).type, 'state')
            C{i, j} = gbd.ui.str(['production_state_' C{i, j}], lang);
        elseif strcmp(c(j).type, 'number') && isnan(C{i, j})
            C{i, j} = [];
        end
    end
end
C = [{c.(['label_' lang])}; C];
end

function [folder, L] = package(tc)
% A small package with a file for every reader, its list written.
folder = fullfile(newFolder(tc), 'dişli kutusu-uretim-paketi');
for f = {'CAD', 'Resimler', 'Aktarım', 'Excel', 'Raporlar', 'Üretim'}
    mkdir(fullfile(folder, f{1}));
end
Q = prodFixture();
in = @(varargin) fullfile(folder, varargin{:});
gbd.report.prodWorkbook(in('Üretim', 'plan.xlsx'), Q, 'tr');
P = struct('project', 'RGB', 'arch', 'M1', 'mass', struct('model_kg', NaN), 'parts', Q.items(1).part);
P.parts.instances = struct('name', 'planet', 'R', eye(3), 't', [0 0 0], 'explode', [0 0 0], 'phase', 0);
[T, S] = gbd.cad.bom(P, [], 'tr');
gbd.cad.writeBom(T, S, in('Excel'), 'liste', 'tr');
gbd.io.writeCsv(in('Excel', 'tablo.csv'), {'Kalem', 'Not'; 'çelik', sprintf('iki "satır";\nnot')}, 'tr');
gbd.cad.toothDxf(in('Aktarım', 'dis.dxf'), Q.items(1).part);
write(in('Resimler', 'foy.pdf'), sprintf('%%PDF-1.4\n1 0 obj<</Type/Page>>endobj\n2 0 obj<</Type/Page>>endobj\n%%%%EOF'));
write(in('Raporlar', 'rapor.html'), '<!DOCTYPE html><html><body>çıktı</body></html>');
gbd.project.write(in('Raporlar', 'kutu.rgbproj.json'), struct('language', 'tr', 'design', struct('inputs', struct()), ...
    'tools', containers.Map(), 'ui', struct('lastTool', '')));
L = cell(0, 7);
for d = reshape(dir(in('**', '*')), 1, [])
    if ~d.isdir
        [~, own] = fileparts(d.folder);
        L(end + 1, :) = {'1', own, d.name, d.bytes, 'production.sheet', 'written', ''}; %#ok<AGROW>
    end
end
L(end + 1, :) = {'1', 'CAD', '', [], 'cad.build', 'yazılmadı', 'CATIA; yok'};
list(folder, L);
end

function list(folder, L)
% The list of a package.
gbd.io.writeCsv(fullfile(folder, 'icindekiler.csv'), ...
    [{'version', 'folder', 'file', 'bytes', 'tool', 'state', 'reason'}; L], 'tr');
end

function write(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
fwrite(fid, unicode2native(text, 'UTF-8'));
fclose(fid);
end

function folder = newFolder(tc)
folder = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
end

function err = caught(fcn)
err = MException('none:none', 'no error');
try
    fcn();
catch err
end
end
