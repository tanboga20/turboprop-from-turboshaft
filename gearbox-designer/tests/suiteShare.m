function mine = suiteShare(names, times, share)
%SUITESHARE Which tests of a suite belong to one of n shares of about equal time.
%   mine = suiteShare(names, times, [k n]) is true for the tests of names (matlab.unittest
%   names, 'Class/method' or 'Class/method(parameter)') that share k of n runs. times are
%   the lines of tests/durations.csv, 'name;seconds' in any order: 'Class/method' the time
%   of a test, 'Class' what the class spends outside its tests, before the first of them;
%   other lines are ignored, and a test without a line counts as DEFAULT seconds.
%   A class stays whole while it is shorter than a quarter of a share; a longer one is cut
%   into pieces of about that length, each with the class's own time again. The pieces go,
%   longest first, to the share with the least time so far. The split depends on names and
%   times alone, so n computers that compute it run every test once together.
%
%   Shared helper of the tests (not a test itself).

DEFAULT = 5;            % s, a test not measured yet
[k, n] = deal(share(1), share(2));
assert(all(share == round(share)) && k >= 1 && k <= n, 'suiteShare:share', ...
    'There is no share %g of %g.', k, n);
names = cellstr(names);
seconds = containers.Map();
for line = reshape(regexp(cellstr(times), '^([^;]+);([\d.]+)\s*$', 'tokens', 'once'), 1, [])
    if ~isempty(line{1})
        seconds(line{1}{1}) = str2double(line{1}{2});
    end
end
[classes, ~, of] = unique(regexp(names, '^\w+', 'match', 'once'));
t = cellfun(@(s) timeOf(s, DEFAULT), names);
own = cellfun(@(s) timeOf(s, 0), classes);
limit = (sum(t) + sum(own)) / n / 4;

pieces = struct('tests', {}, 'seconds', {});
for c = 1:numel(classes)
    in = find(of == c);
    cut = max(1, min(numel(in), ceil((own(c) + sum(t(in))) / limit)));
    for group = spread(t(in), cut)
        pieces(end + 1) = struct('tests', in(group{1}), 'seconds', own(c) + sum(t(in(group{1})))); %#ok<AGROW>
    end
end
shares = spread([pieces.seconds], n);
mine = false(size(names));
mine(vertcat(pieces(shares{k}).tests, zeros(0, 1))) = true;

    function s = timeOf(name, default)
        s = default;
        if isKey(seconds, name)
            s = seconds(name);
        end
    end
end

function groups = spread(t, n)
% The indices of t in n groups of about equal sums: the longest first, each to the group
% with the least so far (the first of equals).
groups = repmat({zeros(1, 0)}, 1, n);
total = zeros(1, n);
[~, order] = sort(t, 'descend');
for j = reshape(order, 1, [])
    [~, g] = min(total);
    groups{g}(end + 1) = j;
    total(g) = total(g) + t(j);
end
end
