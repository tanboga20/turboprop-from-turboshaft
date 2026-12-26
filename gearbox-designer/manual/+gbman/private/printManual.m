function [ok, why] = printManual(htmlFile, pdfFile)
%PRINTMANUAL An HTML page printed to PDF by Microsoft Edge with a bookmark per heading.
%   [ok, why] = printManual(htmlFile, pdfFile) runs Edge (gbd.report.edgePath) as
%   gbd.report.printPdf does, without a window and in a profile of its own, with the
%   option --generate-pdf-document-outline besides, and waits at most TIMEOUT seconds.
%   ok is false, and why says so, when there is no Edge, it runs too long or it leaves
%   no whole PDF; pdfFile is then left as it was.

TIMEOUT = 300;
ok = false;
exe = gbd.report.edgePath();
if isempty(exe)
    why = 'it is not installed';
    return
end
work = tempname;
mkdir(work);
cleaner = onCleanup(@() removeFolder(work));
printed = fullfile(work, 'print.pdf');
url = char(java.io.File(absolute(htmlFile)).toURI().toASCIIString());
url = regexprep(url, '^file:/(?!/)', 'file:///');
info = System.Diagnostics.ProcessStartInfo(exe, sprintf(['--headless --disable-gpu --no-first-run ' ...
    '--user-data-dir="%s" --no-pdf-header-footer --generate-pdf-document-outline --print-to-pdf="%s" "%s"'], ...
    fullfile(work, 'profile'), printed, url));
info.UseShellExecute = false;
info.CreateNoWindow = true;
p = System.Diagnostics.Process.Start(info);
closer = onCleanup(@() p.Dispose());
if ~p.WaitForExit(int32(1000 * TIMEOUT))
    [~, ~] = system(sprintf('taskkill /T /F /PID %d', p.Id));
    why = sprintf('it was stopped after %d s', TIMEOUT);
    return
end
wait = tic;
while ~isWhole(printed) && toc(wait) < 10
    pause(0.25);
end
if ~isWhole(printed)
    why = 'it left no whole PDF';
    return
end
gbd.io.writeAtomic(pdfFile, @(tmp) copyfile(printed, tmp));
ok = true;
why = '';
end

function file = absolute(file)
file = char(file);
if ~(numel(file) > 1 && file(2) == ':') && ~startsWith(file, '\\')
    file = fullfile(pwd, file);
end
end

function tf = isWhole(file)
% Whether the last kilobyte of the file holds the end of a PDF.
tf = false;
fid = fopen(file, 'r');
if fid < 0
    return
end
closer = onCleanup(@() fclose(fid));
fseek(fid, 0, 'eof');
n = ftell(fid);
fseek(fid, -min(1024, n), 'eof');
tf = contains(fread(fid, Inf, '*char').', '%%EOF');
end

function removeFolder(folder)
% Deletes the folder; Edge may hold its profile for a moment after printing.
for attempt = 1:10
    if ~isfolder(folder) || rmdir(folder, 's')
        return
    end
    pause(0.3);
end
end
