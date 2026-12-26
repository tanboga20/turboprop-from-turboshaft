function r = corner(build, ids, read, own)
%CORNER The range of a result when the heat transfer coefficients are uncertain.
%   r = gbd.therm.corner(build, ids, read, own)
%     build   a function N = build(K) that makes the thermal network for the coefficients K,
%             a struct with a value per id of gbd.therm.coef; or the network itself, of
%             gbd.therm.assemble or gbd.calc.thermal.network. Its cases are then solved together
%             (gbd.therm.many), which takes a small part of the time
%     ids     the coefficients that are uncertain, a cellstr; {} for all of them. The others
%             keep their middle value
%     read    a function x = read(s) that reads the result from the solution s of
%             gbd.therm.solve: a number, or a vector of numbers with a range for each. For a
%             network it gets temperatures instead, a row per case and a column per node, and
%             gives a row of numbers for each
%     own     optional: coefficients that stand in the place of the middle value, a struct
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
%     all_lo    the whole result with the coefficients of each lo, a row per number; all_hi the
%               same for hi

T = gbd.therm.coef();
if isempty(ids)
    ids = cellstr(T.id);
end
ids = reshape(cellstr(ids), [], 1);
names = cellstr(T.id);
mid = T.mid;
if nargin > 3
    for f = reshape(fieldnames(own), 1, [])
        mid(strcmp(names, f{1})) = own.(f{1});
    end
end
[~, rows] = ismember(ids, names);
if any(rows == 0)
    gbd.therm.coef(ids{find(rows == 0, 1)});        % says which one is unknown
end
ends = [mid, T.lo, T.hi];                   % middle, low and high value of each
if isstruct(build)
    at = @(states) read(gbd.therm.many(build, valuesOf(states, rows, ends)));
else
    at = @(states) oneByOne(build, read, valuesOf(states, rows, ends), names);
end

n = numel(ids);
none = ones(n, 1);
x0 = at(none);
m = numel(x0);
X = cat(3, repmat(x0, n, 1), at(none + eye(n)), at(none + 2 * eye(n)));     % each coefficient alone at an end
[~, up] = max(X, [], 3);                    % the end of each coefficient that raises, a column per number
[~, down] = min(X, [], 3);
[patterns, ~, which] = unique([up, down].', 'rows');
Y = at(patterns.');
[hi, lo] = deal(x0);
[S_hi, S_lo] = deal(up, down);              % the ends of the coefficients behind hi and lo
[all_hi, all_lo] = deal(zeros(m));
single = reshape(permute(X, [1 3 2]), 3 * n, m);
for k = 1:m
    [hi(k), w] = max([Y(which(k), k); single(:, k)]);
    [S_hi(:, k), all_hi(k, :)] = behind(w, up(:, k), Y(which(k), :), X);
    [lo(k), w] = min([Y(which(m + k), k); single(:, k)]);
    [S_lo(:, k), all_lo(k, :)] = behind(w, down(:, k), Y(which(m + k), :), X);
end
K = @(states) cell2struct(num2cell(valuesOf(states, rows, ends)), names, 1).';
r = struct('mid', x0, 'lo', lo, 'hi', hi, 'ids', {ids}, 'at_lo', X(:, :, 2) - x0, 'at_hi', X(:, :, 3) - x0, ...
    'K_mid', K(none), 'K_lo', K(S_lo), 'K_hi', K(S_hi), 'all_lo', all_lo, 'all_hi', all_hi);
end

function [s, x] = behind(w, all, at_all, X)
% The ends of the coefficients behind the w-th value compared, and the whole result there: all of
% them at once, or one alone.
[s, x] = deal(all, at_all);
if w > 1
    s = ones(size(all));
    [i, j] = ind2sub([numel(all), 3], w - 1);
    s(i) = j;
    x = X(i, :, j);
end
end

function H = valuesOf(states, rows, ends)
% The coefficients of each case, a column per column of states: the one in row rows(k) of the table
% at the column of ends that states(k, :) names.
m = size(states, 2);
H = repmat(ends(:, 1), 1, m);
for k = 1:numel(rows)
    H(rows(k), :) = ends(rows(k), states(k, :));
end
end

function x = oneByOne(build, read, H, names)
% The numbers of each case, a row for each.
x = [];
for k = 1:size(H, 2)
    one = read(gbd.therm.solve(build(cell2struct(num2cell(H(:, k)), names, 1))));
    x(k, :) = one(:); %#ok<AGROW>
end
end
