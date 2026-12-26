function T = shotList(root)
%SHOTLIST The screenshots of the written chapters, in the order of the manual.
%   T = gbman.shotList(root) is a table with the string columns chapter, shot, tool, setup,
%   callouts, caption_tr and caption_en: the rows of root/shots/<chapter>.csv of every
%   written chapter (root the folder manual of the app when not given). Error gbman:shots
%   for a file with other columns or a name used twice.

if nargin < 1
    root = manualFolder();
end
names = {'shot', 'tool', 'setup', 'callouts', 'caption_tr', 'caption_en'};
T = array2table(strings(0, 7), 'VariableNames', [{'chapter'}, names]);
C = gbman.chapters(root);
for c = C([C.written])
    file = fullfile(root, 'shots', [c.name '.csv']);
    if ~isfile(file)
        continue
    end
    R = gbd.lib.readLibrary(file, {});
    if ~isequal(R.Properties.VariableNames, names)
        error('gbman:shots', 'shots/%s.csv has the columns %s.', c.name, strjoin(names, ';'));
    end
    R.callouts = fillmissing(R.callouts, 'constant', "");
    R = [table(repmat(string(c.name), height(R), 1), 'VariableNames', {'chapter'}), R]; %#ok<AGROW>
    T = [T; R]; %#ok<AGROW>
end
[~, first] = unique(T.shot, 'stable');
twice = setdiff(1:height(T), first);
if ~isempty(twice)
    error('gbman:shots', 'shots/%s.csv: the name %s is used twice.', T.chapter(twice(1)), T.shot(twice(1)));
end
end
