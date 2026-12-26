function [bars, complete] = pack(w, C, n, limit)
%PACK A cutting plan with as few bars as it can find.
%   [bars, complete] = gbd.calc.cutplan.pack(w, C, n) lays the pieces of weight w (a vector)
%   on bars of capacity C, whole numbers in one unit, every w at most C; n is a number of
%   bars no plan can go below (gbd.calc.cutplan.lowerBound).
%   bars is a 1xN cell of piece numbers (indices of w, the longest first), bars cut alike
%   side by side; every piece is in one bar. complete is true when no plan with fewer bars
%   exists: N is n, or the search itself has ruled every such plan out; false when the
%   search ended at its limit, so that a plan with fewer bars may exist.
%   pack(w, C, n, limit) sets that limit, in steps of the search (200000). It counts steps,
%   not seconds, so the same pieces always give the same plan.
%
%   Pieces of one weight are alike: a bar is a pattern, the number of pieces of each weight.
%     1. First fit decreasing (M. Delorme, doctoral thesis, University of Bologna 2017,
%        2.3.1). With n bars it is the plan.
%     2. The plan that may use parts of bars, by pattern generation (the same, 2.6.1, after
%        Gilmore and Gomory): its size, rounded up, is a second number no plan goes below,
%        and the whole bars of its patterns are kept.
%     3. The pieces left over are laid out by a search over all patterns, bar by bar, for
%        one bar fewer each time. When that does not reach the number of 2, one bar of each
%        pattern is given back to the search and it is tried again.

if nargin < 4
    limit = 200000;
end
w = reshape(double(w), 1, []);
if isempty(w)
    [bars, complete] = deal(cell(1, 0), true);
    return
end
if any(w <= 0) || any(w > C)
    error('gbd:calc:cutplan', 'Every piece must be above 0 and at most the capacity of a bar.');
end
[v, ~, type] = unique(-w);
v = -v;                                     % the weights, the largest first
m = numel(v);
d = accumarray(type(:), 1, [m 1]).';        % the pieces of each

best = firstFit(v, d, C);
low = n;
used = 0;
kept = zeros(0, m);                         % the patterns whose whole bars are kept
whole = zeros(1, 0);
if size(best, 1) > n && m <= 40             % more weights: the search alone
    [least, kept, x, used] = patternPlan(v, d, C, limit / 2);
    low = max(n, least);
    whole = floor(x + 1e-9);
end
complete = size(best, 1) <= low;
while size(best, 1) > low
    fixed = kept(repeated(whole), :);
    left = d - sum(fixed, 1);
    on = left > 0;
    part = firstFit(v(on), left(on), C);
    if size(fixed, 1) + size(part, 1) < size(best, 1)
        best = [fixed; wide(part, on)];
    end
    every = isempty(fixed);                 % the search sees every piece
    state = 'found';
    while size(best, 1) > low
        steps = limit - used;
        if ~every
            steps = min(steps, limit / 10);
        end
        [part, state, took] = search(v(on), left(on), C, size(best, 1) - 1 - size(fixed, 1), steps);
        used = used + took;
        if ~strcmp(state, 'found')
            break
        end
        best = [fixed; wide(part, on)];
    end
    complete = size(best, 1) <= low || (every && strcmp(state, 'none'));
    if complete || every || used >= limit
        break
    end
    whole = max(whole - 1, 0);
end

% the pieces of each weight handed out in their order, bars cut alike side by side
best = sortrows(best, 1:m, 'descend');
pieces = arrayfun(@(t) find(type(:).' == t), 1:m, 'UniformOutput', false);
next = zeros(1, m);
bars = cell(1, size(best, 1));
for k = 1:numel(bars)
    for t = find(best(k, :))
        bars{k} = [bars{k}, pieces{t}(next(t) + (1:best(k, t)))];
        next(t) = next(t) + best(k, t);
    end
end
end

function k = repeated(times)
% The indices 1, 2, ... of times, each as often as times says.
k = zeros(1, 0);
for j = 1:numel(times)
    k = [k, repmat(j, 1, times(j))]; %#ok<AGROW>
end
end

function P = wide(part, on)
% The patterns of the weights on as patterns of all weights.
P = zeros(size(part, 1), numel(on));
P(:, on) = part;
end

function P = firstFit(v, d, C)
% First fit decreasing: each piece, the longest first, in the first bar it fits in. A row
% per bar, a column per weight.
m = numel(v);
P = zeros(sum(d), m);
rest = zeros(1, sum(d));
n = 0;
for j = 1:m
    q = d(j);
    for k = 1:n
        if q == 0
            break
        end
        t = min(q, floor(rest(k) / v(j)));
        P(k, j) = t;
        rest(k) = rest(k) - t * v(j);
        q = q - t;
    end
    while q > 0
        n = n + 1;
        t = min(q, floor(C / v(j)));
        P(n, j) = t;
        rest(n) = C - t * v(j);
        q = q - t;
    end
end
P = P(1:n, :);
end

function [P, state, used] = search(v, d, C, K, limit)
% The pieces d(j) of weight v(j) (the largest first) on at most K bars: state 'found' with
% the patterns P, 'none' when there is no such plan, 'limit' when limit steps did not
% suffice. Depth first, bar by bar. Without loss
%   - a bar begins with the longest piece left, and takes every piece that still fits in it;
%   - bars that begin with the same piece come in falling order of their patterns;
%   - the lengths left over in all bars add up to K C - sum(v d), so no bar leaves more.
m = numel(v);
P = zeros(K, m);
used = 0;
slack = K * C - sum(v .* d);
state = 'none';
if slack < 0
    return
end
% a level is one choice: q pieces of weight j in bar k; S keeps what was before it
S = zeros(K * m, 8);
levels = 0;
first = zeros(1, K);
[k, j, least, rest, tail] = deal(0);
same = false;
step = 1;                                   % 1 the next bar, 2 the next weight, 3 back
while true
    if step == 1
        j = find(d > 0, 1);
        if isempty(j)
            P = P(1:k, :);
            state = 'found';
            return
        elseif k == K
            step = 3;
            continue
        end
        k = k + 1;
        first(k) = j;
        same = k > 1 && first(max(k - 1, 1)) == j;
        rest = C;
        tail = sum(v .* d);                 % the pieces the bar may still take
        least = 1;
        step = 2;
    end
    if step == 2
        while j <= m && (d(j) == 0 || v(j) > rest)
            if same && P(k - 1, j) > 0
                same = false;
            end
            tail = tail - v(j) * d(j);
            j = j + 1;
        end
        if j > m || rest == 0
            last = find(d > 0, 1, 'last');
            if rest <= slack && (isempty(last) || v(last) > rest)
                slack = slack - rest;
                step = 1;
            else
                step = 3;
            end
            continue
        end
        q = min(d(j), floor(rest / v(j)));
        if same
            q = min(q, P(k - 1, j));
        end
        if rest - tail > slack || q < least
            step = 3;
            continue
        end
        levels = levels + 1;
        S(levels, :) = [j, q, least, k, rest, tail, same, slack];
    else
        if levels == 0
            return
        end
        j = S(levels, 1);
        q = S(levels, 2);
        k = S(levels, 4);
        d(j) = d(j) + q;
        P(k, j) = 0;
        q = q - 1;
        if q < S(levels, 3)
            levels = levels - 1;
            continue
        end
        S(levels, 2) = q;
        rest = S(levels, 5);
        tail = S(levels, 6);
        same = S(levels, 7) == 1;
        slack = S(levels, 8);
    end
    used = used + 1;
    if used > limit
        state = 'limit';
        return
    end
    tail = tail - v(j) * d(j);
    d(j) = d(j) - q;
    P(k, j) = q;
    rest = rest - q * v(j);
    same = same && q == P(max(k - 1, 1), j);
    j = j + 1;
    least = 0;
    step = 2;
end
end
