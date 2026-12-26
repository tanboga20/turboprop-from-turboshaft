function P = pairs(S1, S2, i_t, i_tol)
%PAIRS The pairs of first- and second-stage tooth sets of M2 within the ratio window.
%   P = gbd.arch.m2.pairs(S1, S2, i_t, i_tol)
%
%   S1 and S2 are the tooth sets of the first and of the second stage, struct arrays
%   with the stage ratio i (gbd.arch.stage.planetarySets), i_t the target ratio and
%   i_tol its relative tolerance. A pair takes a set of each stage; its overall ratio is
%   the product of the stage ratios. P (Kx2) lists the index pairs [k1 k2] of the pairs
%   that meet
%     |S1(k1).i S2(k2).i / i_t - 1| <= i_tol
%   sorted by k1, then by k2; 0x2 when none does. The second-stage ratios are sorted
%   once, and each first-stage set finds the range of its partners by binary search
%   (its bounds i_t (1 -/+ i_tol)/i1 widened by a relative 1e-12, so that no partner is
%   lost to rounding); each partner of that range is then kept by the condition itself,
%   so P holds exactly the pairs of the condition. gbd.arch.m3.run pairs the sets of its
%   two parallel stages with it too (each set with its stage ratio i).

i1 = reshape([S1.i], [], 1);
i2 = reshape([S2.i], [], 1);
[v, order] = sort(i2);
first = lowerBound(v, i_t * (1 - i_tol) ./ i1 * (1 - 1e-12));
last = lowerBound(v, i_t * (1 + i_tol) ./ i1 * (1 + 1e-12)) - 1;
P = cell(numel(i1), 1);
for k1 = 1:numel(i1)
    k2 = sort(order(first(k1):last(k1)));
    k2 = k2(abs(i1(k1) * i2(k2) / i_t - 1) <= i_tol);
    P{k1} = [repmat(k1, numel(k2), 1), k2(:)];
end
P = vertcat(zeros(0, 2), P{:});
end

function j = lowerBound(v, q)
% For each value of q, the first index j of the ascending column v with v(j) >= q;
% numel(v) + 1 when there is none. A binary search over all of q at once.
lo = zeros(size(q));                        % v(lo) < q (lo = 0: before the first)
hi = (numel(v) + 1) * ones(size(q));        % v(hi) >= q (past the last: none)
while any(hi - lo > 1)
    mid = floor((lo + hi) / 2);
    open = hi - lo > 1;
    below = false(size(q));
    below(open) = v(mid(open)) < q(open);
    lo(open & below) = mid(open & below);
    hi(open & ~below) = mid(open & ~below);
end
j = hi;
end
