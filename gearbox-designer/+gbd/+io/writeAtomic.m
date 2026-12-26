function writeAtomic(file, writer)
%WRITEATOMIC A file written whole or not at all: a temporary file, then a rename.
%   gbd.io.writeAtomic(file, writer) calls writer(tmp), which writes the whole content
%   to tmp, then renames tmp to file, replacing a file of that name. tmp is
%   <name>.tmp-<6 hex digits><ext> in the folder of file, with the extension of file, so
%   a writer that takes the format from the extension (exportgraphics, writecell)
%   writes the format of file, and the rename never crosses a drive. A rename that fails
%   (the file held open for a moment by another program) is tried again every 0.2 s,
%   five times in all. MATLAB does not see a file replaced by a rename as changed, so
%   after a .m file the file caches of MATLAB are refreshed (rehash): a script written
%   again runs its new content.
%   gbd.io.writeAtomic(file, text) writes the text text (char or string) as UTF-8,
%   without a byte order mark, exactly as given (the pages and scripts of the app).
%   When writer raises an error, tmp is deleted and the error is raised again as it
%   was: file is left as it was, an earlier one intact. Every file the app writes goes
%   through this function, so a run, an export or a crash half way never leaves a
%   broken file behind. A read-only file is replaced like any other (the user chose to
%   write it); the new file is writable.
%   Error gbd:io:write when the folder of file takes no file (missing or closed to
%   writing), when writer wrote nothing, or when file cannot be replaced (open in
%   another program); file is then left as it was and tmp deleted.

file = char(file);
[folder, name, ext] = fileparts(file);
tmp = tempIn(folder, name, ext);
fid = fopen(tmp, 'w');
if fid < 0
    error('gbd:io:write', 'Cannot write %s: its folder takes no file.', file);
end
fclose(fid);
delete(tmp);                                % the writer makes it new
if ischar(writer) || isstring(writer)
    writer = @(f) writeText(f, writer);
end
try
    writer(tmp);
catch err
    removeTemp(tmp);
    rethrow(err);
end
if ~isfile(tmp)
    error('gbd:io:write', 'Cannot write %s: the writer wrote nothing.', file);
end
for attempt = 1:5
    [ok, msg] = movefile(tmp, file, 'f');
    if ok
        if strcmpi(ext, '.m') && ~isdeployed
            rehash
        end
        return
    end
    if attempt < 5
        pause(0.2);
    end
end
removeTemp(tmp);
error('gbd:io:write', 'Cannot replace %s (is it open in another program?): %s', file, msg);
end

function tmp = tempIn(folder, name, ext)
% A file name in folder that is not taken: <name>.tmp-<6 hex digits><ext>, the digits
% from a fresh tempname (so the random numbers of MATLAB are not drawn).
while true
    [~, t] = fileparts(tempname);
    hex = regexprep(lower(t), '[^0-9a-f]', '');
    tmp = fullfile(folder, sprintf('%s.tmp-%s%s', name, hex(end - 5:end), ext));
    if ~isfile(tmp)
        return
    end
end
end

function writeText(file, text)
% text into file as UTF-8, exactly as given.
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('gbd:io:write', 'Cannot write %s.', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s', text);
end

function removeTemp(tmp)
% Deletes tmp when it is there; a file that cannot be deleted stays, silently.
if isfile(tmp)
    state = warning('off', 'MATLAB:DELETE:Permission');
    restore = onCleanup(@() warning(state));
    try
        delete(tmp);
    catch
    end
end
end
