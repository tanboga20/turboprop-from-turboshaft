function [best, best_N, keep, why, shown] = pick(D, group, lim, G)
%PICK The selection among the valid designs of an architecture, after its limits.
%   [best, best_N, keep, why] = gbd.arch.select.pick(D, group, lim)
%   [best, best_N, keep, why, shown] = gbd.arch.select.pick(D, group, lim, G)
%
%   D is the struct array of the valid designs, each with its key (D(k).key of
%   gbd.arch.catalog: mass, ratio_err, hunt, v, v_max, offset), group(k) the index of the
%   group of design k (1 to G; G is max(group) when left out) and lim the limits:
%     m_max        mass limit [kg]
%     select_band  mass within which designs count as equally light [kg]
%     offset_min   smallest axis offset asked for [mm]; NaN when none is given
%   Three filters are applied in this order, each to the designs the earlier ones left:
%     mass     key.mass <= m_max
%     plv      all(key.v <= key.v_max): the pitch line speed of every stage within its limit
%     offset   offset_min is NaN, the design has no axis offset (key.offset NaN: a
%              coaxial architecture, to which offset_min does not apply), or
%              key.offset >= offset_min
%   keep (1xn logical) marks the designs that pass all three; why holds the number each
%   filter removed (why.mass, why.plv, why.offset), so numel(D) less the three is
%   nnz(keep). Among the kept designs the selection is the first of
%   gbd.arch.select.order: within select_band of the lightest, hunting teeth first, then
%   the smaller ratio error, then the lower mass. best is that design ([] when none is
%   kept) and best_N{j} the same selection among the kept designs of group j ([] where
%   the group has none).
%   shown is the index into D of the design a trace describes: best when there is one;
%   otherwise the lightest design of the set the emptying filter received, so that the
%   check of that filter fails on it (the lightest valid design when the mass limit left
%   none, the lightest within the mass limit when the pitch line speed left none, the
%   lightest within both when the offset left none). [] when D is empty.

D = reshape(D, 1, []);
group = reshape(group, 1, []);
if nargin < 4
    G = max([group, 0]);
end
best = [];
best_N = cell(1, G);
keep = false(1, numel(D));
why = struct('mass', 0, 'plv', 0, 'offset', 0);
shown = [];
if isempty(D)
    return
end
keys = reshape([D.key], 1, []);
m = [keys.mass];
ok_m = m <= lim.m_max;
ok_v = arrayfun(@(k) all(k.v <= k.v_max), keys);
a = [keys.offset];
ok_a = isnan(lim.offset_min) | isnan(a) | a >= lim.offset_min;
left = {true(size(m)), ok_m, ok_m & ok_v, ok_m & ok_v & ok_a};   % before and after each filter
keep = left{4};
why = struct('mass', nnz(~left{2}), 'plv', nnz(left{2} & ~left{3}), 'offset', nnz(left{3} & ~left{4}));

shown = first(keys, keep, lim.select_band);
if ~isempty(shown)
    best = D(shown);
else
    from = find(left{find(cellfun(@any, left), 1, 'last')});   % the last set that holds a design
    [~, k] = min(m(from));
    shown = from(k);
end
for j = 1:G
    k = first(keys, keep & group == j, lim.select_band);
    if ~isempty(k)
        best_N{j} = D(k);
    end
end
end

function k = first(keys, mask, select_band)
% The index of the selected design among the keys that mask marks; [] when it marks none.
k = find(mask);
if ~isempty(k)
    idx = gbd.arch.select.order(keys(k), select_band);
    k = k(idx(1));
end
end
