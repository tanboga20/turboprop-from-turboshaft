function ok = writeScript(file, text, data)
%WRITESCRIPT A script of a CATIA job written whole, false when it was taken away at once.
%   ok = writeScript(file, text): file and text of gbd.io.writeAtomic.
%   ok = writeScript(file, text, data) writes the table data beside it, <script>.csv (gbd.cad.vbs.table),
%   nothing for ''.
%   A virus scanner may take a script for a harmful one and remove it while it is written. That
%   stops the write as a full disk does, but the folder still takes other files: a line of text
%   beside it tells the two apart. ok is false in the first case, and the job goes on without
%   this script (gbd.cad.lostScripts says so). In the second one, or when an older file of this
%   name stays in its place, the error gbd:io:write goes on.

if nargin > 2 && ~isempty(data)
    [folder, name] = fileparts(file);
    gbd.io.writeAtomic(fullfile(folder, [name '.csv']), data);
end
ok = true;
try
    gbd.io.writeAtomic(file, text);
catch err
    if ~strcmp(err.identifier, 'gbd:io:write') || isfile(file)
        rethrow(err);
    end
    try
        note = [file '.txt'];
        gbd.io.writeAtomic(note, 'x');
        delete(note);
    catch
        rethrow(err);
    end
    ok = false;
end
end
