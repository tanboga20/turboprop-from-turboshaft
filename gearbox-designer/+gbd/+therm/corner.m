function r = corner(build, ids, read)
%CORNER The range of a result when the heat transfer coefficients are uncertain.
%   r = gbd.therm.corner(build, ids, read)
%     build   a function N = build(K) that makes the thermal network for the coefficients K,
%             a struct with a value per id of gbd.therm.coef
%     ids     the coefficients that are uncertain, a cellstr; {} for all of them. The others
%             keep their middle value
%     read    a function x = read(s) that reads the result from the solution s of
%             gbd.therm.solve: a number, or a vector of numbers with a range for each
%   Each coefficient is first set alone to the ends of its range, which shows in which
%   direction it moves the result. Then all of them are set at once to the ends that raise
%   the result, and to those that lower it. A sum of squares would hide the bad case of a
%   result that is a difference of temperatures.
%   r has the fields, a column per number of the result
%     mid       with every coefficient at its middle value
%     lo, hi    the smallest and the largest value found, single changes included
%     ids       the coefficients, a cellstr column
%     at_lo     the change of the result when one coefficient alone goes to its low end, a
%               row per coefficient
%     at_hi     the same for its high end
%     K_mid     the coefficients of mid; K_lo, K_hi a struct array of those of lo and hi

T = gbd.therm.coef();
if isempty(ids)
    ids = cellstr(T.id);
end
ids = reshape(cellstr(ids), [], 1);
mid = cell2struct(num2cell(T.mid), cellstr(T.id), 1);
ends = zeros(numel(ids), 3);                % middle, low and high value of each
for k = 1:numel(ids)
    c = gbd.therm.coef(ids{k});
    ends(k, :) = [c.mid, c.lo, c.hi];
end
at = @(state) reshape(read(gbd.therm.solve(build(setTo(mid, ids, ends, state)))), 1, []);

n = numel(ids);
none = ones(n, 1);
x0 = at(none);
m = numel(x0);
X = zeros(n, m, 3);
X(:, :, 1) = repmat(x0, n, 1);
for k = 1:n
    for j = 2:3
        s = none;
        s(k) = j;
        X(k, :, j) = at(s);
    end
end
[~, up] = max(X, [], 3);                    % the end of each coefficient that raises, a column per number
[~, down] = min(X, [], 3);
[patterns, ~, which] = unique([up, down].', 'rows');
Y = zeros(size(patterns, 1), m);
for k = 1:size(patterns, 1)
    Y(k, :) = at(patterns(k, :).');
end
[hi, lo] = deal(x0);
[Khi, Klo] = deal(repmat(mid, 1, m));
for k = 1:m
    [hi(k), w] = max([Y(which(k), k); reshape(X(:, k, :), [], 1)]);
    Khi(k) = setTo(mid, ids, ends, stateOf(w, up(:, k)));
    [lo(k), w] = min([Y(which(m + k), k); reshape(X(:, k, :), [], 1)]);
    Klo(k) = setTo(mid, ids, ends, stateOf(w, down(:, k)));
end
r = struct('mid', x0, 'lo', lo, 'hi', hi, 'ids', {ids}, 'at_lo', X(:, :, 2) - x0, 'at_hi', X(:, :, 3) - x0, ...
    'K_mid', mid, 'K_lo', Klo, 'K_hi', Khi);
end

function s = stateOf(w, all)
% The ends of the coefficients behind the w-th value compared: all of them at once, or one alone.
s = all;
if w > 1
    s = ones(size(all));
    [i, j] = ind2sub([numel(all), 3], w - 1);
    s(i) = j;
end
end

function K = setTo(K, ids, ends, state)
% The coefficients with each of ids at the column of ends that state names.
for k = 1:numel(ids)
    K.(ids{k}) = ends(k, state(k));
end
end
