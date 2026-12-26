function [ok, why] = printPdf(htmlFile, pdfFile, opts)
%PRINTPDF An HTML page printed to PDF by Microsoft Edge, headless.
%   [ok, why] = gbd.report.printPdf(htmlFile, pdfFile)
%   [ok, why] = gbd.report.printPdf(htmlFile, pdfFile, 'Edge', exe, 'Timeout', seconds)
%   [ok, why] = gbd.report.printPdf(htmlFile, pdfFile, 'Bookmarks', true)
%
%   Bookmarks makes an outline of the PDF from the headings of the page (h1 to h6), for a
%   long report (Edge's --generate-pdf-document-outline; an Edge too old for it prints the
%   page without one). The page numbers are the page's own: gbd.report.doc.html writes
%   them, with the foot of the document, into the margin of the printed page (CSS @page).
%
%   Edge (exe; gbd.report.edgePath when not given) opens htmlFile as a file URL with no
%   window, in a profile of its own made for this print (so an Edge the user has open
%   is not touched), and prints it without header and footer into a temporary PDF:
%     msedge.exe --headless --disable-gpu --no-first-run --user-data-dir=<profile>
%       --no-pdf-header-footer --print-to-pdf-no-header --print-to-pdf=<pdf> <URL>
%   Edge runs as a process of its own without a window (System.Diagnostics.Process),
%   awaited at most Timeout seconds (by default 60, and 10 more for each megabyte of the
%   page, at most 600); one still running then is stopped with the processes it started, so
%   a hung Edge never holds the app. The process may hand the page to another one and end at
%   once (Edge 159 does): the PDF is awaited as long as an Edge holds the profile (its
%   lockfile), and 2 s after that, until it begins with %PDF- and its last kilobyte holds
%   %%EOF; it is then put in place as pdfFile (gbd.io.writeAtomic). The profile and the
%   temporary PDF are deleted in every case.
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
    opts.Timeout double {mustBeScalarOrEmpty, mustBePositive} = []
    opts.Bookmarks (1, 1) logical = false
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
timeout = opts.Timeout;
if isempty(timeout)
    timeout = min(600, 60 + 10 * dir(htmlFile).bytes / 1e6);
end
outline = '';
if opts.Bookmarks
    outline = '--generate-pdf-document-outline ';
end
work = tempname;
if ~mkdir(work)
    return
end
cleaner = onCleanup(@() removeFolder(work));
printed = fullfile(work, 'print.pdf');
args = sprintf(['--headless --disable-gpu --no-first-run --user-data-dir="%s" ' ...
    '--no-pdf-header-footer --print-to-pdf-no-header %s--print-to-pdf="%s" "%s"'], ...
    fullfile(work, 'profile'), outline, printed, fileUrl(htmlFile));
clock = tic;
[started, ended] = runFor(exe, args, timeout);
if ~started
    return
end
if ~ended
    why = 'timeout';
    return
end
profile = fullfile(work, 'profile');
grace = tic;
while ~isWhole(printed)
    if isfile(fullfile(profile, 'lockfile'))
        grace = tic;                        % an Edge is still at work
        if toc(clock) > timeout
            stopHolder(profile);
            why = 'timeout';
            return
        end
    elseif toc(grace) >= 2
        return
    end
    pause(0.1);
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

function stopHolder(profile)
% Stops the Edge that runs with this profile, known by its command line.
[~, ~] = system(sprintf(['powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter ' ...
    '\\"Name=''msedge.exe''\\" | Where-Object { $_.CommandLine -like ''*%s*'' } | ' ...
    'ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"'], profile));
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
