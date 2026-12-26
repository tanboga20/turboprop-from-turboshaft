function [moved, skipped, failed] = copyNew(from, to, grows)
%COPYNEW The files of a folder copied to another one that does not have them yet.
%   [moved, skipped, failed] = copyNew(from, to, grows): rows of file names. Folders inside
%   from are left out. A file that is there is skipped; with grows true, for the reports, a
%   longer one replaces it and the notes of a running script (.step, .alerts) are left out.
%   Every copy is made under a temporary name and compared in size (gbd.io.writeAtomic).

[moved, skipped, failed] = deal(cell(1, 0));
list = dir(from);
if grows
    list = list(~endsWith({list.name}, {'.step', '.alerts'}));
end
for f = reshape(list(~[list.isdir]), 1, [])
    target = fullfile(to, f.name);
    there = dir(target);
    if ~isempty(there) && ~(grows && f.bytes > there(1).bytes)
        skipped{end + 1} = f.name; %#ok<AGROW>
        continue
    end
    try
        gbd.io.writeAtomic(target, @(tmp) copyWhole(fullfile(from, f.name), tmp, f.bytes));
        moved{end + 1} = f.name; %#ok<AGROW>
    catch
        failed{end + 1} = f.name; %#ok<AGROW>
    end
end
end

function copyWhole(from, to, bytes)
[ok, why] = copyfile(from, to, 'f');
made = dir(to);
if ~ok || isempty(made) || made.bytes ~= bytes
    error('gbd:io:write', 'The copy of %s is not whole. %s', from, why);
end
end
