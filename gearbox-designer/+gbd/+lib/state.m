function n = state()
%STATE A number that changes with the library files a calculation reads.
%   n = gbd.lib.state() stays the same as long as the csv files of data and of its folders stay as
%   they are, and is another one after a change of any of them. What was calculated with them and kept
%   (gbd.calc.shared.remember, gbd.calc.shared.known) then goes. The files are looked at every AGAIN
%   seconds. The tables are kept as well, for up to SETTLED seconds (gbd.lib.readLibrary,
%   gbd.mat.data), so the number goes on changing until that time after a change is over.

[AGAIN, SETTLED] = deal(1, 4);
persistent now files looked changed
if ~isempty(now) && toc(looked) < AGAIN
    n = now;
    return
end
if isempty(now)
    now = 0;
end
d = dir(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', '**', '*.csv'));
found = [sprintf('%s ', d.name), sprintf('%.9f %d ', [d.datenum; d.bytes])];
if ~strcmp(found, files)
    now = now + 1;
    if ~isempty(files)                      % not at the first look
        changed = tic;
    end
elseif ~isempty(changed)
    now = now + 1;
    if toc(changed) > SETTLED
        changed = [];
    end
end
[n, files, looked] = deal(now, found, tic);
end
