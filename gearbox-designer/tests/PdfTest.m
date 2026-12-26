classdef PdfTest < matlab.unittest.TestCase
%PDFTEST PDF through Microsoft Edge, headless: where Edge is, a page printed (a path with
%   spaces and Turkish letters), Edge missing, and stand-ins in Edge's place (small
%   command files that note their arguments): one that hangs, stopped with what it
%   started after its time; one that ends without a PDF; one that ends while another
%   process still prints; a file that cannot be started;
%   a page that is not there; each leaving no file and no temporary folder. Then the
%   standard tool page writing its calculation sheet as HTML when the PDF cannot be
%   written. The tests that need Edge are skipped (assumption) on a computer without it.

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

        function testHungEdgeIsStopped(tc)
            % a stand-in that runs about 15 s, then notes that it ran to its end
            folder = newFolder(tc);
            html = page(folder);
            pdf = fullfile(folder, 'page.pdf');
            [fake, noted] = fakeEdge(folder, 'ping -n 16 127.0.0.1 > nul\r\necho late > "%s"\r\n', ...
                fullfile(folder, 'late.txt'));
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', fake, 'Timeout', 1);
            took = toc(clock);
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'timeout');
            tc.verifyGreaterThanOrEqual(took, 1);
            tc.verifyFalse(isfile(pdf));
            tc.verifyEmpty(dir(fullfile(folder, '*.tmp-*')));
            tc.verifyFalse(isfolder(workOf(noted)), 'the profile and its folder are deleted');
            pause(max(0, 18 - toc(clock)));         % past the end the stand-in would reach
            tc.verifyFalse(isfile(fullfile(folder, 'late.txt')), 'the stand-in was stopped');
        end

        function testEdgeThatPrintsNothingFails(tc)
            folder = newFolder(tc);
            html = page(folder);
            pdf = fullfile(folder, 'page.pdf');
            [fake, noted] = fakeEdge(folder, '');
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', fake, 'Timeout', 300);
            tc.verifyLessThan(toc(clock), 250, 'not the whole time given');
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'failed');
            tc.verifyFalse(isfile(pdf));
            args = fileread(noted);
            tc.verifySubstring(args, '--headless');
            tc.verifySubstring(args, '--print-to-pdf=');
            tc.verifyFalse(isfolder(workOf(noted)), 'the profile and its folder are deleted');
        end

        function testEdgeThatPrintsAfterItsProcessEnds(tc)
            % a stand-in that hands the print to another process and ends at once: the
            % profile holds a lockfile until the PDF is there, about 4 s later
            folder = newFolder(tc);
            html = page(folder);
            pdf = fullfile(folder, 'page.pdf');
            sample = fullfile(folder, 'sample.pdf');
            writeUtf8(sample, sprintf('%%PDF-1.4\n%s\n%%%%EOF', repmat(' ', 1, 40)));
            later = fullfile(folder, 'later.cmd');
            fid = fopen(later, 'w');
            fprintf(fid, ['@echo off\r\nping -n 5 127.0.0.1 > nul\r\ncopy /y "%s" "%%~2" > nul\r\n' ...
                'del "%%~1\\lockfile"\r\n'], sample);
            fclose(fid);
            fake = fakeEdge(folder, ['mkdir %%5\r\necho x > "%%~5\\lockfile"\r\n' ...
                'start "" /b cmd /c call "%s" %%5 %%9\r\n'], later);
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', fake, 'Timeout', 300);
            tc.verifyGreaterThan(toc(clock), 3);
            tc.verifyTrue(ok, why);
            tc.verifyEqual(readBytes(pdf), readBytes(sample));
            % one that holds the profile and never prints is given up after the time
            fake = fakeEdge(folder, 'mkdir %%5\r\necho x > "%%~5\\lockfile"\r\n');
            delete(pdf);
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', fake, 'Timeout', 3);
            tc.verifyLessThan(toc(clock), 200);
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'timeout');
            tc.verifyFalse(isfile(pdf));
        end

        function testEdgeThatCannotStartFails(tc)
            folder = newFolder(tc);
            html = page(folder);
            pdf = fullfile(folder, 'page.pdf');
            exe = fullfile(folder, 'msedge.exe');   % a text file, no program
            writeUtf8(exe, 'not a program');
            clock = tic;
            [ok, why] = gbd.report.printPdf(html, pdf, 'Edge', exe, 'Timeout', 300);
            tc.verifyLessThan(toc(clock), 250);        % not the whole time given
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'failed');
            tc.verifyFalse(isfile(pdf));
        end

        function testMissingPageFails(tc)
            folder = newFolder(tc);
            [fake, noted] = fakeEdge(folder, '');
            pdf = fullfile(folder, 'page.pdf');
            [ok, why] = gbd.report.printPdf(fullfile(folder, 'none.html'), pdf, 'Edge', fake);
            tc.verifyFalse(ok);
            tc.verifyEqual(why, 'failed');
            tc.verifyFalse(isfile(noted), 'Edge is not started');
            tc.verifyFalse(isfile(pdf));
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
            tc.verifyEqual(page, gbd.report.doc.html(document(P), 'tr'));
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
            % a PDF of that name from an earlier export stays, and the message says so
            writeUtf8(pdf, '%PDF-1.4 earlier');
            [file, ok] = exportPdf(P, pdf);
            tc.verifyFalse(ok);
            tc.verifyEqual(file, html);
            tc.verifyEqual(P.Message.Text, [sprintf(gbd.ui.str('export_pdf_failed', 'tr'), html) ' ' ...
                sprintf(gbd.ui.str('export_pdf_old_kept', 'tr'), pdf)]);
            tc.verifyEqual(char(readBytes(pdf)), '%PDF-1.4 earlier');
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
P = gbd.tools.CalcPage(panel, ctx, stubcalc.entry());
end

function html = page(folder)
% A small page to print, in folder.
html = fullfile(folder, 'page.html');
writeUtf8(html, '<!DOCTYPE html><html><body>x</body></html>');
end

function [fake, noted] = fakeEdge(folder, body, varargin)
% A command file in Edge's place: it notes its arguments in noted, then runs body
% (cmd lines, a format for sprintf with varargin) and ends without a PDF.
fake = fullfile(folder, 'fake edge.cmd');
noted = fullfile(folder, 'arguments.txt');
fid = fopen(fake, 'w');
fprintf(fid, '@echo off\r\necho %%* > "%s"\r\n', noted);
fprintf(fid, body, varargin{:});
fclose(fid);
end

function work = workOf(noted)
% The temporary folder of a print: the folder of the profile the stand-in was given.
profile = regexp(fileread(noted), '--user-data-dir="([^"]+)"', 'tokens', 'once');
work = fileparts(profile{1});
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
