function [ok, why] = printPdf(htmlFile, pdfFile, opts)
%PRINTPDF An HTML page printed to PDF by Microsoft Edge, headless.
%   [ok, why] = gbd.report.printPdf(htmlFile, pdfFile)
%   [ok, why] = gbd.report.printPdf(htmlFile, pdfFile, 'Edge', exe, 'Timeout', seconds)
%
%   Edge (exe; gbd.report.edgePath when not given) opens htmlFile as a file URL with no
%   window, in a profile of its own made for this print (so an Edge the user has open
%   is not touched), and prints it without header and footer into a temporary PDF:
%     msedge.exe --headless --disable-gpu --no-first-run --user-data-dir=<profile>
%       --no-pdf-header-footer --print-to-pdf-no-header --print-to-pdf=<pdf> <URL>
%   Edge runs as a process of its own without a window (System.Diagnostics.Process),
%   awaited at most Timeout seconds (60 by default); one still running then is stopped
%   with the processes it started, so a hung Edge never holds the app. Once Edge has
%   ended, the temporary PDF is awaited a little longer (2 s, every 0.25 s) until it
%   begins with %PDF- and its last kilobyte holds %%EOF; it is then put in place as
%   pdfFile (gbd.io.writeAtomic). The profile and the temporary PDF are deleted in every
%   case.
%   ok is true when pdfFile was written; why is then '', else
%     'no_edge'   exe is '' or names no file (Edge is not installed)
%     'timeout'   Edge ran longer than Timeout seconds and was stopped
%     'failed'    htmlFile is missing, Edge could not be started, it ended without a
%                 whole PDF, or pdfFile could not be replaced (open in a PDF viewer)
%   and pdfFile is left as it was. Never an error: the caller says why to the user.

arguments
    htmlFile
    pdfFile
    opts.Edge = []
    opts.Timeout (1, 1) double {mustBePositive} = 60
end
ok = false;
why = 'no_edge';
exe = opts.Edge;
if ~(ischar(exe) || isstring(exe))
    exe = gbd.report.edgePath();
end
exe = char(exe);
if isempty(exe) || ~isfile(exe)
    return
end
why = 'failed';
if ~isfile(htmlFile)
    return
end
work = tempname;
if ~mkdir(work)
    return
end
cleaner = onCleanup(@() removeFolder(work));
printed = fullfile(work, 'print.pdf');
args = sprintf(['--headless --disable-gpu --no-first-run --user-data-dir="%s" ' ...
    '--no-pdf-header-footer --print-to-pdf-no-header --print-to-pdf="%s" "%s"'], ...
    fullfile(work, 'profile'), printed, fileUrl(htmlFile));
[started, ended] = runFor(exe, args, opts.Timeout);
if ~started
    return
end
if ~ended
    why = 'timeout';
    return
end
grace = tic;
while ~isWhole(printed) && toc(grace) < 2
    pause(0.25);
end
if ~isWhole(printed)
    return
end
try
    gbd.io.writeAtomic(pdfFile, @(tmp) copyfile(printed, tmp));
catch
    return
end
ok = true;
why = '';
end

function [started, ended] = runFor(exe, args, timeout)
% Runs exe with args, without a window, and waits at most timeout seconds for it to
% end; one still running then is stopped with the processes it started (taskkill /T,
% then Kill). started is false when exe could not be started, ended false when it was
% stopped.
[started, ended] = deal(false);
try
    info = System.Diagnostics.ProcessStartInfo(exe, args);
    info.UseShellExecute = false;           % exe itself, never the program of a file type
    info.CreateNoWindow = true;
    p = System.Diagnostics.Process.Start(info);
catch
    return
end
started = true;
closer = onCleanup(@() p.Dispose());
ended = p.WaitForExit(int32(round(1000 * timeout)));
if ended
    return
end
[~, ~] = system(sprintf('taskkill /T /F /PID %d', p.Id));
if ~p.HasExited
    try
        p.Kill();
    catch
    end
end
p.WaitForExit(int32(5000));
end

function url = fileUrl(file)
% The file URL of file (made absolute): its path with forward slashes, every byte of
% its UTF-8 outside the unreserved characters percent-encoded (spaces, Turkish letters).
file = char(file);
if ~(numel(file) >= 2 && file(2) == ':') && ~startsWith(file, {'\\', '/'})
    file = fullfile(pwd, file);
end
file = strrep(file, '\', '/');
bytes = unicode2native(file, 'UTF-8');
plain = bytes < 128 & (isstrprop(char(bytes), 'alphanum') | ismember(char(bytes), '-._~/:'));
parts = cell(1, numel(bytes));
parts(plain) = cellstr(char(bytes(plain))')';
parts(~plain) = arrayfun(@(b) sprintf('%%%02X', b), bytes(~plain), 'UniformOutput', false);
url = [parts{:}];
if startsWith(url, '//')
    url = ['file:' url];                    % a network path: file://server/share/...
else
    url = ['file:///' url];
end
end

function tf = isWhole(file)
% Whether file is a whole PDF: it begins with %PDF- and its last kilobyte holds %%EOF.
tf = false;
d = dir(file);
if isempty(d) || d.bytes < 16
    return
end
fid = fopen(file, 'r');
if fid < 0                                  % still held by Edge
    return
end
closer = onCleanup(@() fclose(fid));
head = fread(fid, 5, '*uint8').';
fseek(fid, -min(1024, d.bytes), 'eof');
tail = fread(fid, Inf, '*uint8').';
tf = strcmp(char(head), '%PDF-') && contains(char(tail), '%%EOF');
end

function removeFolder(folder)
% Deletes folder with what it holds; Edge may hold its profile for a moment after
% printing, so it is tried again every 0.2 s, five times, then left in the temporary
% folder.
for attempt = 1:5
    if ~isfolder(folder) || rmdir(folder, 's')
        return
    end
    pause(0.2);
end
end
