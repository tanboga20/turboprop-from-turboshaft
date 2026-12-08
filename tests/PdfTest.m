classdef PdfTest < matlab.unittest.TestCase
%PDFTEST PDF through Microsoft Edge, headless: where Edge is, a page printed (a path with
%   spaces and Turkish letters), Edge missing, a printer that never writes (where.exe
%   in Edge's place) given up after its time, and the standard tool page writing its
%   calculation sheet as HTML when the PDF cannot be written. The tests that need Edge
%   are skipped (assumption) on a computer without it.

    methods (Test)
        function testEdgePathOnThisComputer(tc)
            exe = gbd.report.edgePath();
            tc.assumeNotEmpty(exe, 'Microsoft Edge is not installed on this computer.');
            tc.verifyTrue(isfile(exe), exe);
            [~, name, ext] = fileparts(exe);
            tc.verifyEqual(lower([name ext]), 'msedge.exe');
        end

        function testPrintPdfWritesAPdf(tc)
            tc.assumeNotEmpty(gbd.report.edgePath(), 'Microsoft Edge is not installed on this computer.');
            folder = fullfile(newFolder(tc), 'hesap çıktısı');
            mkdir(folder);
            html = fullfile(folder, 'dişli çifti.html');
            writeUtf8(html, ['<!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><title>Dişli</title>' ...
                '</head><body><h1>Dişli çifti: ğüşıöç İĞÜŞÖÇ</h1><p>Eşdeğer gerilme 225,15 MPa.</p></body></html>']);
            pdf = fullfile(folder, 'dişli çifti.pdf');
            [ok, why] = gbd.report.printPdf(html, pdf);
            tc.verifyTrue(ok, why);
            tc.verifyEqual(why, '');
            bytes = readBytes(pdf);
            tc.verifyGreaterThan(numel(bytes), 1000);
            tc.verifyEqual(char(bytes(1:5)), '%PDF-');
            tc.verifySubstring(char(bytes(max(1, end - 1023):end)), '%%EOF');
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            files = dir(folder);
            tc.verifyEqual(sort({files(~[files.isdir]).name}), sort({'dişli çifti.html', 'dişli çifti.pdf'}));
        end

        function testMissingEdgeSaysSo(tc)
            folder = newFolder(tc);
            html = fullfile(folder, 'page.html');
            writeUtf8(html, '<!DOCTYPE html><html><body>x</body></html>');
            pdf = fullfile(folder, 'page.pdf');
            for exe = {'', fullfile(folder, 'no such folder', 'msedge.exe')}
                [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', exe{1});
                tc.verifyFalse(ok, exe{1});
                tc.verifyEqual(why, 'no_edge', exe{1});
                tc.verifyFalse(isfile(pdf), exe{1});
            end
        end

        function testTimeoutLeavesNoFile(tc)
            folder = newFolder(tc);
            html = fullfile(folder, 'page.html');
            writeUtf8(html, '<!DOCTYPE html><html><body>x</body></html>');
            pdf = fullfile(folder, 'page.pdf');
            where = fullfile(getenv('SystemRoot'), 'System32', 'where.exe');
            tc.assumeTrue(isfile(where), 'where.exe is not in System32.');
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', where, 'Timeout', 2);
            took = toc(clock);
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'timeout');
            tc.verifyGreaterThanOrEqual(took, 2);
            tc.verifyLessThan(took, 10);
            tc.verifyFalse(isfile(pdf));
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
        end

        function testCalcPagePdfFallsBackToHtml(tc)
            ctx = StubContext();                    % its printer writes nothing: 'no_edge'
            P = openPage(tc, ctx);
            compute(P);
            folder = newFolder(tc);
            pdf = fullfile(folder, 'mil hesabı.pdf');
            html = fullfile(folder, 'mil hesabı.html');
            [file, ok] = exportPdf(P, pdf);
            tc.verifyFalse(ok);
            tc.verifyEqual(file, html);
            tc.verifyTrue(isfile(html));
            tc.verifyFalse(isfile(pdf));
            page = native2unicode(readBytes(html), 'UTF-8');
            tc.verifyEqual(page, gbd.report.calcHtml(stubEntry(), P.Spec, P.In, P.Out, 'tr'));
            % the message says that Edge is missing and where the HTML is
            tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str('export_pdf_no_edge', 'tr'), html));
            tc.verifySubstring(P.Message.Text, 'Edge');
            tc.verifySubstring(P.Message.Text, html);
            tc.verifyEqual(P.Message.FontColor, P.AMBER);
            % a printer out of time or failing says that
            for why = {'timeout', 'failed'}
                ctx.PdfFcn = @(~, ~) deal(false, why{1});
                [file, ok] = exportPdf(P, pdf);
                tc.verifyFalse(ok, why{1});
                tc.verifyEqual(file, html, why{1});
                tc.verifyEqual(P.Message.Text, sprintf(gbd.ui.str(['export_pdf_' why{1}], 'tr'), html), why{1});
            end
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            tc.verifyEmpty(ctx.Errors);
        end
    end
end

% ---------------------------------------------------------------- helpers

function P = openPage(tc, ctx)
% The page of the stand-in calculator in a hidden window, closed after the test.
fig = uifigure('Visible', 'off', 'Position', [60 60 1280 860]);
tc.addTeardown(@() delete(fig));
g = uigridlayout(fig, [1 1], 'Padding', [0 0 0 0]);
panel = uipanel(g, 'BorderType', 'none');
P = gbd.tools.CalcPage(panel, ctx, stubEntry());
end

function e = stubEntry()
% A catalog entry of the stand-in calculator.
e = struct('id', 'calc.stub', 'group', 'calc', 'title_tr', 'Taslak mil', 'title_en', 'Stand-in shaft', ...
    'summary_tr', 'Taslak burulma hesabı.', 'summary_en', 'Stand-in torsion calculation.', ...
    'keywords_tr', {{'mil'}}, 'keywords_en', {{'shaft'}}, 'calc', @stubcalc.spec, 'build', [], ...
    'compute', @stubcalc.compute);
end

function writeUtf8(file, text)
fid = fopen(file, 'w', 'n', 'UTF-8');
fprintf(fid, '%s', text);
fclose(fid);
end

function b = readBytes(file)
fid = fopen(file, 'r');
c = onCleanup(@() fclose(fid));
b = fread(fid, Inf, '*uint8').';
end

function folder = newFolder(tc)
% A temporary folder of the running test, removed after it.
f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder = f.Folder;
end
