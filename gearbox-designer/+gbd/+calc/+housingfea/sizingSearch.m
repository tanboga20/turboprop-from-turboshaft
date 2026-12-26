function [t, use] = sizingSearch(M, lo, hi, goal)
%SIZINGSEARCH The lightest housing that solved ones let expect to hold.
%   [t, use] = gbd.calc.housingfea.sizingSearch(M, lo, hi, goal) looks, without a new solution, for the thicknesses t
%   (1x9, on steps of 0.5 mm between lo and hi) with the least mass whose conditions all come to goal at most,
%   as a part of what is allowed (one value, or one for each condition). M tells how the housing answers to its thickness (gbd.calc.housingfea.sizingRate).
%   A search step by step may stop beside the lightest one, so it starts from many housings, WAYS of them
%   drawn at random, always the same ones.
%   M.room, where it is there and not empty: a rib is at most M.room * [1; t] mm thick with a nose of t mm.
%   It is an estimate: only the solution of the housing that is found says whether it holds. use is what
%   the conditions would come to. Where nothing holds within lo and hi, t is the housing that misses least.

[STEP, WAYS] = deal(0.5, 60);
[M.lo, M.hi, M.goal] = deal(lo, hi, goal .* ones(1, numel(M.use)));
if ~isfield(M, 'room') || isempty(M.room)
    M.room = [Inf, 0];
end
M.zones = find(M.free & hi > lo);
base = min(max(round(M.t / STEP) * STEP, lo), hi);
starts = [base; lo; (lo + hi) / 2; hi];
for z = M.zones                                  % more ways in: one zone as thick as it may be
    x = base;
    x(z) = hi(z);
    starts(end + 1, :) = x; %#ok<AGROW>
end
starts = [starts; lo + rand(RandStream('mt19937ar', 'Seed', 0), WAYS, 9) .* (hi - lo)];
starts = min(max(round(starts / STEP) * STEP, lo), hi);
starts(:, ~M.free) = repmat(M.t(~M.free), size(starts, 1), 1);
if M.free(9)
    starts(:, 9) = max(min([starts(:, 9), floor(M.ratio * starts(:, 3) / STEP + 1e-9) * STEP, ...
        floor((M.room(1) + M.room(2) * starts(:, 4)) / STEP + 1e-9) * STEP], [], 2), lo(9));
end
[t, best] = deal([], [Inf, Inf]);
starts = ended(M, starts);
for k = 1:size(starts, 1)
    [x, r] = lighter(M, repaired(M, starts(k, :)));
    if isempty(t) || better(r, best)
        [t, best] = deal(x, r);
    end
end
[~, use] = rate(M, t);
end

function t = repaired(M, t)
% Thicker where a kilogram takes most away from what is missed.
r = rate(M, t);
while r(1) > 0
    c = moves(M, t, [0.5 1 2 4 -0.5 -1 -2]);
    if isempty(c)
        return
    end
    s = rate(M, c);
    gain = (r(1) - s(:, 1)) ./ max(s(:, 2) - r(2), 1e-3);
    gain(s(:, 1) >= r(1) * (1 - 1e-6)) = -Inf;
    [most, j] = max(gain);
    if most <= 0
        return
    end
    [t, r] = deal(c(j, :), s(j, :));
end
end

function [t, r] = lighter(M, t)
% Thinner somewhere, if need be against a little more elsewhere, as long as nothing more is missed.
r = rate(M, t);
while true
    c = moves(M, t, [-0.5 -1 -2 -4]);
    d = moves(M, t, [-0.5 -1 -2]);
    for i = 1:size(d, 1)
        c = [c; moves(M, d(i, :), [0.5 1 2])]; %#ok<AGROW>
    end
    if isempty(c)
        return
    end
    s = rate(M, c);
    s(s(:, 1) > r(1) + 1e-9, 2) = Inf;
    [kg, j] = min(s(:, 2));
    if kg > r(2) - 1e-4
        return
    end
    [t, r] = deal(c(j, :), s(j, :));
end
end

function c = moves(M, t, steps)
[z, s] = ndgrid(M.zones, steps);
c = repmat(t, numel(z), 1);
i = sub2ind(size(c), (1:numel(z)).', z(:));
c(i) = c(i) + s(:);
if all(ismember([3 9], M.zones))                  % a rib and its wall together
    c = [c; repmat(t, numel(steps), 1)];
    c(end - numel(steps) + 1:end, [3 9]) = t([3 9]) + [steps(:), fix(2 * M.ratio * steps(:)) / 2];
end
if all(ismember([4 9], M.zones))                  % a thicker rib that takes a thicker nose, as the room is short
    s = steps(steps > 0 & t(9) + steps > M.room(1) + M.room(2) * t(4) + 1e-9).';
    n = ceil(((t(9) + s - M.room(1)) / M.room(2) - t(4)) / 0.5 - 1e-9) * 0.5;
    c = [c; repmat(t, numel(s), 1)];
    c(end - numel(s) + 1:end, [4 9]) = t([4 9]) + [n, s];
end
ok = all(c >= M.lo - 1e-9 & c <= M.hi + 1e-9 | ~M.free, 2);
if M.free(9)
    ok = ok & (c(:, 9) <= M.ratio * c(:, 3) + 1e-9 | c(:, 9) <= M.lo(9) + 1e-9) ...
        & c(:, 9) <= M.room(1) + M.room(2) * c(:, 4) + 1e-9;
end
c = unique(ended(M, c(ok, :)), 'rows');
c = c(any(c ~= t, 2), :);
end

function t = ended(M, t)
% The free end of the nose is at least as thick as the nose: the ring stands on it.
if M.free(5)
    t(:, 5) = min(max(t(:, 5), t(:, 4)), M.hi(5));
end
end

function tf = better(a, b)
tf = a(1) < b(1) - 1e-6 || a(1) < b(1) + 1e-6 && a(2) < b(2);
end

function [r, use] = rate(M, T)
% What is missed in all, and the mass [kg], one row for each row of T.
[use, kg] = gbd.calc.housingfea.sizingRate(M, T);
r = [sum(max(use(:, M.judged) - M.goal(M.judged), 0), 2), kg];
r(r(:, 1) < 1e-9, 1) = 0;
end
