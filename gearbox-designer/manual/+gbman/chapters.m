function C = chapters(root)
%CHAPTERS The chapters of the manual in reading order, with their files and numbers.
%   C = gbman.chapters(root) reads root/chapters.csv ('chapter;part;tool'; root the
%   folder manual of the app when not given) as a 1xN struct array with the fields
%     name     the name of its files, tr/<name>.md and en/<name>.md
%     part     1 to 5
%     tool     the id of its tool (gbd.tools.catalog), '' for none
%     written  whether both files are there
%     number   its number in the manual, 1 for the first written chapter; NaN when it
%              is not written
%   Error gbman:chapters for a name used twice, a part that is not 1 to 5, parts out of
%   order, or a tool whose chapter is not named after it (calc.bolt: calc_bolt).

if nargin < 1
    root = manualFolder();
end
T = gbd.lib.readLibrary(fullfile(root, 'chapters.csv'), {'part'});
C = struct('name', cellstr(T.chapter), 'part', num2cell(T.part), ...
    'tool', cellstr(fillmissing(T.tool, 'constant', "")), 'written', false, 'number', NaN);
C = reshape(C, 1, []);
[~, first] = unique({C.name}, 'stable');
twice = setdiff(1:numel(C), first);
if ~isempty(twice)
    error('gbman:chapters', 'chapters.csv: the chapter %s is listed twice.', C(twice(1)).name);
end
if ~all(ismember([C.part], 1:5)) || any(diff([C.part]) < 0)
    error('gbman:chapters', 'chapters.csv: a part is 1 to 5, in this order.');
end
number = 0;
for k = 1:numel(C)
    if ~isempty(C(k).tool) && ~strcmp(C(k).name, strrep(C(k).tool, '.', '_'))
        error('gbman:chapters', 'chapters.csv: the chapter of %s is %s, not %s.', C(k).tool, ...
            strrep(C(k).tool, '.', '_'), C(k).name);
    end
    C(k).written = isfile(fullfile(root, 'tr', [C(k).name '.md'])) ...
        && isfile(fullfile(root, 'en', [C(k).name '.md']));
    if C(k).written
        number = number + 1;
        C(k).number = number;
    end
end
end
