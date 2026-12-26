function T = many(N, H)
%MANY The steady temperatures of a network for many sets of coefficients at once.
%   T = gbd.therm.many(N, H) for a network of gbd.therm.assemble or gbd.calc.thermal.network. H has
%   a column per case and a row per coefficient, in the order of the table gbd.therm.coef(). T has
%   a row per case and a column per node [°C]: what gbd.therm.solve(gbd.therm.retune(N, K)) gives
%   for the coefficients K of that case. All systems are written as one array and solved together.
%   Whether each node hangs on a known temperature is not looked at again: solve N once before.

AT_ONCE = 256;                              % cases whose systems are in memory at the same time
m = size(H, 2);
if m > AT_ONCE
    T = zeros(m, numel(N.id));
    for k = 1:AT_ONCE:m
        some = k:min(k + AT_ONCE - 1, m);
        T(some, :) = gbd.therm.many(N, H(:, some));
    end
    return
end
free = isnan(N.T);
n = numel(free);
A = reshape(full(patternOf(N) * variants(N, H)), n, n, m);
q = repmat(N.Q(free), 1, m);
if isfield(N, 'drag')
    q = q + (H(strcmp(cellstr(gbd.therm.coef().id), 'ball_drag'), :) - N.ball_drag) .* N.drag(free);
end
q = reshape(q, [], 1, m) + pagemtimes(A(free, ~free, :), N.T(~free));
T = repmat(N.T.', m, 1);
T(:, free) = -permute(pagemldivide(A(free, free, :), q), [3 1 2]);
end
