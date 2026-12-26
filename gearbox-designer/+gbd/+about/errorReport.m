function file = errorReport(zipFile, err, settingsFile)
%ERRORREPORT An error report: a ZIP of what is needed to look into an error.
%   file = gbd.about.errorReport(zipFile, err, settingsFile) writes the ZIP file
%   zipFile (.zip added when it has another extension) and returns its name. It holds
%     report.json    version (gbd.version), matlab (struct with version), os (the
%                    output of the system command ver), computer (computer()) and
%                    error: identifier, message and stack (one entry per line of the
%                    stack: file, name, line) of the MException err, or null when err
%                    is [] (a report without an error)
%     settings.json  a copy of the settings file settingsFile, when it is given (not
%                    '') and there
%   with the user name and the user profile folder masked in every text
%   (gbd.about.mask): a report can be sent on without saying whose computer it came
%   from. The ZIP is written whole through gbd.io.writeAtomic; the files are put
%   together in a temporary folder, which goes.

zipFile = char(zipFile);
[~, ~, ext] = fileparts(zipFile);
if ~strcmpi(ext, '.zip')
    zipFile = [zipFile '.zip'];
end
work = tempname;
mkdir(work);
cleaner = onCleanup(@() rmdir(work, 's'));
report = struct('version', gbd.version(), 'matlab', struct('version', version()), ...
    'os', osVersion(), 'computer', computer(), 'error', NaN);   % NaN: null
if ~isempty(err)
    stack = arrayfun(@(s) struct('file', gbd.about.mask(s.file), 'name', s.name, 'line', s.line), ...
        reshape(err.stack, 1, []), 'UniformOutput', false);
    report.error = struct('identifier', err.identifier, 'message', gbd.about.mask(err.message), ...
        'stack', {stack});
end
names = {'report.json'};
writeText(fullfile(work, 'report.json'), gbd.about.mask(jsonencode(report, 'PrettyPrint', true)));
if ~isempty(settingsFile) && isfile(settingsFile)
    fid = fopen(settingsFile, 'r', 'n', 'UTF-8');
    if fid >= 0
        text = fread(fid, [1 Inf], '*char');
        fclose(fid);
        writeText(fullfile(work, 'settings.json'), gbd.about.mask(text));
        names{end + 1} = 'settings.json';
    end
end
gbd.io.writeAtomic(zipFile, @(tmp) zip(tmp, names, work));
file = zipFile;
end

function s = osVersion()
% The version of the operating system, as the command ver gives it ('' when it cannot).
s = '';
try
    [status, out] = system('ver');
    if status == 0
        s = strtrim(out);
    end
catch
end
end

function writeText(file, text)
% text into file as UTF-8.
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s', text);
end
