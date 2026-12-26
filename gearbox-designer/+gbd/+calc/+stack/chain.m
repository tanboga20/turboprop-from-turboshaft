function S = chain(T, opt)
%CHAIN A linear tolerance chain: worst case, root sum square and Monte Carlo.
%   S = gbd.calc.stack.chain(T)
%   S = gbd.calc.stack.chain(T, opt)
%
%   T is a table with one row per contributor: name (cellstr), nominal, upper, lower (its
%   size and limit deviations) [mm], coef (its signed sensitivity, the change of the result
%   per unit of the contributor) and dist ('normal' or 'uniform'). The result is
%   R = sum c_i x_i. opt has the optional fields lo, hi (the range asked for [mm]; empty
%   or absent: no limit) and nMC (number of samples, 100,000).
%
%   S has the fields
%     nominal   sum c_i nominal_i [mm]
%     mean      the same with every contributor at the middle of its tolerance [mm]
%     wc        [min max], every contributor at the limit that moves the result most [mm]
%     rss       [min max], mean -+ sqrt(sum (c_i t_i/2)²), t_i the tolerance width: every
%               tolerance taken as +-3 sigma of an independent normal contributor [mm]
%     mc        mean, std, p00135, p99865 [mm] and ppm (samples outside [lo, hi] per
%               million) of the samples: normal with sigma = t_i/6 about the middle, or
%               uniform between the limits; edges, counts: their histogram
%     share     nx1, the part of each contributor in the RSS sum of squares (0 without
%               tolerance)
%   The samples come from a stream of their own (mt19937ar, seed 0): the same call gives
%   the same numbers and the session's random state is not touched. The rows must hold
%   finite numbers with upper >= lower (gbd.calc.stack.compute checks them); no row gives
%   NaN everywhere.
%   Source of the methods: NISTIR 6223 (1998), 4.1 (worst case; linear propagation, RSS;
%   Monte Carlo). That a tolerance is +-3 sigma is the app's assumption.

if nargin < 2
    opt = struct();
end
lo = optionOf(opt, 'lo', -Inf);
hi = optionOf(opt, 'hi', Inf);
n = optionOf(opt, 'nMC', 1e5);
c = T.coef(:);
half = abs(c) .* (T.upper(:) - T.lower(:)) / 2;
S = struct('nominal', NaN, 'mean', NaN, 'wc', [NaN NaN], 'rss', [NaN NaN], 'mc', ...
    struct('mean', NaN, 'std', NaN, 'p00135', NaN, 'p99865', NaN, 'ppm', NaN, 'edges', [], 'counts', []), ...
    'share', zeros(height(T), 1));
if height(T) == 0
    return
end
S.nominal = sum(c .* T.nominal(:));
S.mean = S.nominal + sum(c .* (T.upper(:) + T.lower(:)) / 2);
S.wc = S.mean + [-1 1] * sum(half);
total = sum(half.^2);
S.rss = S.mean + [-1 1] * sqrt(total);
if total > 0
    S.share = half.^2 / total;
end

stream = RandStream('mt19937ar', 'Seed', 0);
dist = cellstr(T.dist);
d = zeros(n, 1);                                % the deviation from the mean
for k = 1:height(T)
    if half(k) == 0
        continue
    elseif strcmp(dist{k}, 'uniform')
        d = d + half(k) * (2 * rand(stream, n, 1) - 1);
    else
        d = d + half(k) / 3 * randn(stream, n, 1);
    end
end
d = sort(d);
S.mc.mean = S.mean + mean(d);
S.mc.std = std(d);
S.mc.p00135 = S.mean + d(max(1, round(0.00135 * n)));
S.mc.p99865 = S.mean + d(min(n, round(0.99865 * n)));
S.mc.ppm = 1e6 * nnz(S.mean + d < lo | S.mean + d > hi) / n;
if d(end) > d(1)
    S.mc.edges = S.mean + linspace(d(1), d(end), 61);
    S.mc.counts = histcounts(S.mean + d, S.mc.edges);
end
end

function x = optionOf(opt, name, default)
% The field name of opt, default when absent or empty.
x = default;
if isfield(opt, name) && ~isempty(opt.(name))
    x = opt.(name);
end
end
