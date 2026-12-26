function names = shotPart(names, part, root)
%SHOTPART One part of the screenshots of the manual, for one of several machines.
%   names = gbman.shotPart(names, [p n], root) is part p of n of the screenshots names, a
%   cellstr ({}: all of gbman.shotList), of the sources root (manual of the app when not
%   given). The parts together hold each of them once. They are cut from the row of the
%   screenshots with those of the same window side by side (gbman.setups), where the seconds
%   of root/shot_seconds.csv ('shot;seconds', measured on a machine of GitHub) reach the
%   next n-th of their sum; one without a row there counts as the middle one.
%   Errors: gbman:shots for a part that is none.

if nargin < 3
    root = manualFolder();
end
[p, n] = deal(part(1), part(2));
if any(part ~= fix(part)) || p < 1 || p > n
    error('gbman:shots', 'There is no part %g of %g.', p, n);
end
T = gbman.shotList(root);
if ~isempty(names)
    T = T(ismember(T.shot, names), :);
end
[~, ~, window] = unique(cellfun(@gbman.setups, cellstr(T.setup), 'UniformOutput', false), 'stable');
[~, order] = sort(window);
names = reshape(cellstr(T.shot(order)), 1, []);
seconds = ones(1, numel(names));
file = fullfile(root, 'shot_seconds.csv');
if isfile(file)
    M = gbd.lib.readLibrary(file, {'seconds'});
    [known, at] = ismember(names, M.shot);
    if any(known)
        seconds(known) = M.seconds(at(known));
        seconds(~known) = median(seconds(known));
    end
end
middle = cumsum(seconds) - seconds / 2;
names = names(min(n, floor(middle / sum(seconds) * n) + 1) == p);
end
