function [margin, mode, exc, gap] = resonance(f, x)
%RESONANCE How far the natural frequencies of the housing stay away from what may excite it.
%   [margin, mode, exc, gap] = gbd.calc.housingfea.resonance(f, x): f the natural frequencies [Hz], x the
%   excitations [Hz] at the rated speed. An engine may turn up to 3 % faster than that (14 CFR 33.83(b)),
%   so each excitation is a band from x to 1.03 x. gap, one row per frequency and one column per
%   excitation, is the distance to its nearer end in per cent of that end, 0 inside the band; margin is
%   the smallest, between f(mode) and x(exc).

OVER = 1.03;
[f, x] = deal(f(:), reshape(x, 1, []));
gap = 100 * max(max(1 - f ./ x, f ./ (OVER * x) - 1), 0);
margin = min(gap(:));
[mode, exc] = find(gap == margin, 1);
end
