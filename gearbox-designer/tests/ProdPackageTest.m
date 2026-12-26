classdef ProdPackageTest < matlab.unittest.TestCase
    %PRODPACKAGETEST The production package: what it holds (gbd.prod.packageItems), how it is
    %   written and read back (gbd.prod.writePackage) and its page (gbd.tools.reports.PackagePage).
    %   CATIA is never asked and the PDF printer is a stand-in; the CATIA files of a job are
    %   small stand-ins too.

    properties
        root
        staging
    end

    methods (TestMethodSetup)
        function folders(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.root = fullfile(f.Folder, 'Çıktı ğüşıö');         % Turkish letters in the path
            tc.staging = fullfile(f.Folder, 'staging');
            mkdir(tc.root);
            mkdir(tc.staging);
        end
    end

    methods (Test)
        function testWholePackageReadsBack(tc)
            % every item of the study without CATIA, written and read back without a finding
            C = contextOf(tc);
            L = gbd.prod.packageItems(C, 'tr');
            G = gbd.prod.packageItems();
            tc.verifyEqual(unique({L.group}), sort({G.id}), 'every kind has a row');
            r = gbd.prod.writePackage(tc.root, L, struct('project', 'T700 kutusu', 'design', C.plan.design_line, ...
                'date', datetime(2026, 12, 22)));
            tc.verifyEmpty(r.errors);
            tc.verifyEqual(r.folder, fullfile(tc.root, 'T700_kutusu-uretim-paketi-20261222'));
            tc.verifyEmpty(r.checks(strcmp({r.checks.state}, 'finding')));
            again = gbd.prod.checkPackage(r.folder);
            tc.verifyEqual({again.state}, {r.checks.state}, 'the same at its place');
            % the six folders, each with something in it or the reason why not
            d = dir(r.folder);
            names = setdiff({d([d.isdir]).name}, {'.', '..'});
            tc.verifyEqual(sort(names), sort({'CAD', 'Resimler', 'Aktarım', 'Excel', 'Raporlar', 'Üretim'}));
            for f = names
                in = startsWith({r.rows.folder}, f{1});
                tc.verifyTrue(any(in), f{1});
                gone = r.rows(in & strcmp({r.rows.state}, 'skipped'));
                tc.verifyFalse(any(cellfun(@isempty, {gone.reason_tr})), f{1});
                tc.verifyFalse(any(cellfun(@isempty, {gone.reason_en})), f{1});
            end
            % no CATIA: the scripts with their layout, and the reason
            tc.verifyTrue(isfile(fullfile(r.folder, 'CAD', 'Betik paketi', 'run_all.bat')));
            tc.verifyTrue(isfile(fullfile(r.folder, 'CAD', 'Betik paketi', 'Betikler', 'catlib.vbs')));
            tc.verifyTrue(isfile(fullfile(r.folder, 'CAD', 'Betik paketi', 'job.json')));
            tc.verifyTrue(isfolder(fullfile(r.folder, 'CAD', 'Betik paketi', 'Aktarım')) ...
                || ~isempty(dir(fullfile(r.folder, 'CAD', 'Betik paketi', 'Betikler', '*.wsf'))));
            cad = r.rows(strcmp({r.rows.group}, 'cad'));
            tc.verifySubstring(cad.reason_tr, 'CATIA');
            tc.verifyEmpty(dir(fullfile(tc.staging, '*_*')), 'no working folder left');
            % a sheet per part, the workbook of the plan as the plan has it
            Q = C.production;
            tc.verifyNumElements(dir(fullfile(r.folder, 'Üretim', '*.pdf')), numel(Q.items));
            book = dir(fullfile(r.folder, 'Üretim', '*.xlsx'));
            tc.verifyEmpty(gbd.prod.compareWorkbook(Q, gbd.prod.readWorkbook(fullfile(book.folder, book.name))));
            % the project opens as the same design
            p = dir(fullfile(r.folder, 'Raporlar', '*.rgbproj.json'));
            P = gbd.project.read(fullfile(p.folder, p.name));
            tc.verifyEqual(P.design.inputs.engine_id.value, C.res.params.engine_id);
            % the state of the steps and how the parts can fail: in the report and in the workbook
            report = dir(fullfile(r.folder, 'Raporlar', '**', 'failure_tree.png'));
            tc.assertNumElements(report, 1);
            page = dir(fullfile(fileparts(report.folder), '*.html'));
            text = fileread(fullfile(page(1).folder, page(1).name), 'Encoding', 'UTF-8');
            tc.verifySubstring(text, 'id="status"');
            tc.verifySubstring(text, 'id="failure"');
            names = sheetnames(fullfile(r.folder, 'Excel', 'gearbox_workbook.xlsx'));
            tc.verifyTrue(all(ismember(["Parçaların durumu", "Arıza analizi"], names)));
            % the maintenance handbook with its tables
            for f = {'pdf', 'xlsx'}
                tc.verifyTrue(isfile(fullfile(r.folder, 'Raporlar', ['Bakım el kitabı.' f{1}])), f{1});
            end
            % the notes in both languages
            for t = {'OKU_BENI.txt', 'Pakette olmayanlar', 'üretim onayı değildir'; 'README.txt', 'What is not in the package', ...
                    'not a production release'}.'
                text = fileread(fullfile(r.folder, t{1}), 'Encoding', 'UTF-8');
                tc.verifySubstring(text, t{2});
                tc.verifySubstring(text, t{3});
                tc.verifyEmpty(regexp(text, 'package_\w+', 'match', 'once'));
            end
        end

        function testCatiaFilesOfThisDesign(tc)
            % the files of a job that built these parts are copied; those of another job are not
            C = contextOf(tc);
            C.res = [];                                            % the quick part of the package
            C.calcs = C.calcs([]);
            J = gbd.cad.writeJob(C.plan, tc.root, struct('staging', tc.staging));
            for f = {'CAD/RGB-01-001.CATPart', 'CAD/RGB.CATProduct', 'Aktarım/RGB-01-001.stp'}
                fid = fopen(fullfile(J.user, strrep(f{1}, '/', filesep)), 'w');
                fprintf(fid, 'x');
                fclose(fid);
            end
            [C.job, C.jobIsCurrent] = deal(J, true);
            L = gbd.prod.packageItems(C, 'tr');
            files = {L.file};
            tc.verifyTrue(all(ismember({'RGB-01-001.CATPart', 'RGB.CATProduct', 'RGB-01-001.stp'}, files)));
            s = L(strcmp({L.group}, 'scripts'));
            tc.verifySubstring(s.skip_tr, 'gerek kalmadı');
            C.jobIsCurrent = false;
            L = gbd.prod.packageItems(C, 'tr');
            tc.verifyFalse(any(contains({L.file}, 'CATPart')));
            c = L(strcmp({L.group}, 'cad'));
            tc.verifySubstring(c.skip_tr, J.name);
            tc.verifyNotEmpty(L(strcmp({L.group}, 'scripts')).write, 'the scripts of these parts are written');
        end

        function testSecondPackageDoesNotOverwrite(tc)
            L = smallItems(tc);
            opts = struct('date', datetime(2026, 12, 22), 'lang', 'en');
            a = gbd.prod.writePackage(tc.root, L, opts);
            b = gbd.prod.writePackage(tc.root, L, opts);
            tc.verifyTrue(endsWith(a.folder, 'RGB-production-package-20261222'));
            tc.verifyTrue(endsWith(b.folder, 'RGB-production-package-20261222-01'));
            tc.verifyEmpty(b.checks(strcmp({b.checks.state}, 'finding')));
        end

        function testCancelLeavesNothing(tc)
            L = smallItems(tc);
            n = 0;
            r = gbd.prod.writePackage(tc.root, L, struct('cancel', @stop));
            tc.verifyTrue(r.cancelled);
            tc.verifyEmpty(r.folder);
            tc.verifyNumElements(dir(tc.root), 2, 'nothing in the folder');

            function tf = stop()
                n = n + 1;
                tf = n == 2;
            end
        end

        function testItemThatFailsIsListed(tc)
            % the others are written, no half file stays, the reason is in the list
            L = smallItems(tc);
            L(1).write = @(to) broken(to);
            r = gbd.prod.writePackage(tc.root, L);
            tc.verifyNumElements(r.errors, 1);
            q = r.rows(1);
            tc.verifyEqual(q.state, 'skipped');
            tc.verifySubstring(q.reason_tr, 'disk dolu');
            tc.verifyFalse(isfile(fullfile(r.folder, 'Aktarım', L(1).file)));
            tc.verifyTrue(any(strcmp({r.rows.state}, 'written') & strcmp({r.rows.folder}, 'Aktarım')));
            tc.verifyEmpty(r.checks(strcmp({r.checks.state}, 'finding')));

            function broken(to)
                fid = fopen(to, 'w');
                fprintf(fid, 'yarım');
                fclose(fid);
                error('test:full', 'disk dolu');
            end
        end

        % ---- the page
        function testPage(tc)
            [P, ctx] = pageOf(tc);
            G = gbd.prod.packageItems();
            tc.verifyEqual(size(P.Table.Data, 1), numel(G));
            tc.verifyFalse(any(cellfun(@isempty, P.Table.Data(:, 4))), 'every line says what will be there');
            % the handbook is that of the maintenance page: the reliability chosen there counts
            it = P.Items(strcmp({P.Items.group}, 'handbook'));
            tc.assertEmpty(it.skip_tr);
            texts = cell(1, 2);
            ctx.PdfFcn = @(~, ~) deal(false, 'no_edge');           % the web page stays and can be read
            for k = 1:2
                setToolInputs(ctx, 'production.maintenance', struct('reliability_pct', 85 + 5 * k));
                it.write(tc.staging);
                texts{k} = fileread(fullfile(tc.staging, 'Bakım el kitabı.html'), 'Encoding', 'UTF-8');
            end
            ctx.PdfFcn = @smallPdf;
            tc.verifySubstring(texts{1}, 'Bu süre %90 güvenilirlik içindir');
            tc.verifySubstring(texts{2}, 'Bu süre %95 güvenilirlik içindir');
            tc.verifyNotEqual(texts{1}, texts{2});
            delete(fullfile(tc.staging, 'Bakım el kitabı.*'));
            % the page hands over the state of the steps and how the parts can fail
            it = P.Items(strcmp({P.Items.group}, 'workbook'));
            book = fullfile(tc.staging, 'kitap.xlsx');
            it.write(book);
            tc.verifyTrue(all(ismember(["Parçaların durumu", "Arıza analizi"], sheetnames(book))));
            delete(book);
            for g = {G.id}
                tick(P, g{1}, any(strcmp(g{1}, {'teeth', 'bom'})));
            end
            tc.assertEqual(exportWhy(P), '');
            tc.verifyNumElements(datasets(P), 1, 'no package yet, only what it would hold');
            checkReport(tc, P);
            folder = create(P);
            tc.verifyTrue(isfolder(folder));
            D = datasets(P);
            tc.verifyEqual(height(D(2).T), numel(P.Last.rows));
            checkReport(tc, P);
            tc.verifySubstring(P.Message.Text, 'Paket hazır');
            tc.verifyEqual(char(P.Buttons.open.Enable), 'on');
            tc.verifyNumElements(dir(fullfile(folder, 'Aktarım', '*.dxf')), 5, 'the five geared parts of the study');
            tc.verifyNumElements(dir(fullfile(folder, 'Excel', '*.*')), 4);
            tc.verifyEmpty(P.Last.checks(strcmp({P.Last.checks.state}, 'finding')));
            tc.verifySubstring(P.ResultLabel.Text, folder);
            for lang = {'tr', 'en'}
                ctx.Lang = lang{1};
                relabel(P);
                for t = visibleTexts(P.Root)
                    if ~contains(t{1}, tc.root) && ~contains(t{1}, {'.dxf', '.xlsx', '.csv', '.txt'})
                        tc.verifyEmpty(notationLeaks(t{1}), t{1});
                    end
                end
            end
            tc.verifyEmpty(ctx.Errors);
        end

        function testStalePackageIsRefused(tc)
            [P, ctx] = pageOf(tc);
            ctx.Stale = true;
            tc.verifyEqual(exportWhy(P), 'page_export_stale');
            tc.verifyEmpty(create(P));
            tc.verifySubstring(P.Message.Text, 'yeniden hesapla');
            tc.verifyNumElements(dir(tc.root), 2);
            [ctx.Stale, ctx.Result] = deal(false, []);
            designChanged(P);
            tc.verifyNotEmpty(P.StateLabel.Text);
            tc.verifyEmpty(create(P));
            tc.verifyEmpty(ctx.Errors);
        end
    end
end

function C = contextOf(tc)
% The study with its production plan, one calculator with a result and no CATIA job.
res = designCase('M1');
ctx = StubContext();
ctx.Result = res;
P = gbd.cad.partPlan(res);
Q = gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, res), ...
    'rates', table("lathe", 100, "teklif", 'VariableNames', {'item', 'price', 'source'})), res);
E = gbd.tools.catalog('All');
e = E(strcmp({E.id}, 'production.cutplan'));
spec = e.calc();
in = gbd.calc.defaults(spec);
inputs = struct('engine_id', struct('value', res.params.engine_id, 'source', 'test'));
project = struct('language', 'tr', 'design', struct('inputs', inputs), 'tools', ...
    containers.Map('KeyType', 'char', 'ValueType', 'any'), 'ui', struct('lastTool', ''));
C = struct('res', res, 'plan', P, 'production', Q, 'job', [], 'jobIsCurrent', false, 'compare', [], ...
    'project', project, 'calcs', struct('entry', e, 'spec', spec, 'in', in, 'out', e.compute(in)), ...
    'sensitivity', [], 'status', @() gbd.status.now(ctx), 'failures', @() gbd.failure.now(ctx), 'handbook', @() gbd.maint.plan(res), ...
    'print', @smallPdf, 'staging', tc.staging);
end

function L = smallItems(~)
% Tooth profiles and the parts list: quick to write.
C = struct('plan', gbd.cad.partPlan(designCase('M1')));
L = gbd.prod.packageItems(C, 'en');
L = L(ismember({L.group}, {'teeth', 'bom'}));
end

function checkReport(tc, P)
% The report of the page in both languages and its tables, read back.
B = document(P);
tc.verifyWarningFree(@() gbd.report.doc.validate(B));
for lang = {'tr', 'en'}
    html = gbd.report.doc.html(B, lang{1});
    tc.verifyEmpty(regexp(html, '<p class="error">(.*?)</p>', 'tokens', 'once'));
    tc.verifyFalse(contains(html, 'NaN'));
end
D = datasets(P);
tc.verifyWarningFree(@() gbd.report.validateDataset(D));
r = gbd.report.writeData(fullfile(tc.staging), D, 'tr', 'Name', 'paket', 'Csv', false);
[~, differ] = gbd.report.readData(r.file, 'tr', D);
tc.verifyEmpty(differ);
delete(r.file);
end

function [P, ctx] = pageOf(tc)
ctx = StubContext();
ctx.Result = designCase('M1');
ctx.OutputFolder = tc.root;
ctx.PdfFcn = @smallPdf;
fig = uifigure('Visible', 'off', 'Position', [60 60 1200 800]);
tc.addTeardown(@() delete(fig));
P = gbd.tools.reports.PackagePage(uipanel(uigridlayout(fig, [1 1]), 'BorderType', 'none'), ctx, tc.staging);
end

function [ok, why] = smallPdf(html, pdf)
assert(isfile(html));
fid = fopen(pdf, 'w');
fprintf(fid, '%%PDF-1.4\n1 0 obj << /Type /Page >> endobj\ntrailer << >>\n%%%%EOF\n');
fclose(fid);
[ok, why] = deal(true, '');
end
