function [idx, near] = order(keys, select_band)
%ORDER The order of designs by their keys: the selection rule of the earlier project.
%   [idx, near] = gbd.arch.select.order(keys, select_band)
%
%   keys is a struct array of design keys (L.key of gbd.arch.catalog; the fields mass,
%   hunt and ratio_err are read), select_band [kg] the mass within which designs count as
%   equally light (rgb_inputs.select_band). The lightest mass m_min is found; near (1xn
%   logical) marks the keys with mass <= m_min + select_band. idx (1xn) lists the keys
%   best first: those of near in the lexicographic order of (1 - hunt, ratio_err, mass),
%   hunting teeth first, then the smaller ratio error, then the lower mass (the Phase 1
%   rule: turboprop-from-turboshaft calc/rgb_sizing/run_rgb_sizing.m:113-124), then the
%   others by mass. The ratio errors are compared rounded to 1e-12 of the ratio
%   (gbd.arch.select.ratioKey): two tooth sets of the same ratio can give errors that
%   differ in the last bits of a double, and such noise must not decide a tie; the mass
%   decides it.
%   Equal keys keep their order. Without keys both are 1x0.
%   gbd.arch.select.pick selects a design with it, gbd.arch.rank orders the candidates
%   of an automatic run with it.

keys = reshape(keys, 1, []);
if isempty(keys)
    idx = zeros(1, 0);
    near = false(1, 0);
    return
end
m = [keys.mass];
near = m <= min(m) + select_band;
first = find(near);
rest = find(~near);
err = gbd.arch.select.ratioKey([keys(first).ratio_err]);   % rounding noise is no ratio difference
[~, a] = sortrows([1 - double([keys(first).hunt]); err; m(first)].');
[~, b] = sort(m(rest));
idx = [reshape(first(a), 1, []), reshape(rest(b), 1, [])];
end
