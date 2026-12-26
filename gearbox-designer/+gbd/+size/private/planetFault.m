function f = planetFault(res)
%PLANETFAULT The planet bearing of a design that misses the life asked for by most.
%   f = planetFault(res): [] when all reach it, else a struct with cause 'planet_life', value and
%   limit, the life it reaches and the life asked for [h].

f = [];
L = vertcat(gbd.size.planetLives(res).life);
if ~isempty(L) && any(L(:, 1) < L(:, 2))
    [~, k] = min(L(:, 1) ./ L(:, 2));
    f = struct('cause', 'planet_life', 'value', L(k, 1), 'limit', L(k, 2));
end
end
