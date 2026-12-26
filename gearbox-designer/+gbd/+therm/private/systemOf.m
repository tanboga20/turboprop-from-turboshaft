function [K, E] = systemOf(N)
%SYSTEMOF The linear system of a thermal network.
%   [K, E] = systemOf(N): the heat that flows into each node is K T + N.Q [W], K a full matrix
%   [W/K]: with about a hundred nodes that is solved faster than a sparse one. A stream brings the node it ends in mcp (T_from - T) and the heat it took up from
%   its part, E (T_part - T_from), E its share mcp (1 - exp(-hA/(share mcp))) [W/K].

n = numel(N.id);
L = N.link;
S = N.stream;
c = S.share .* S.mcp;
E = zeros(size(c));
on = c > 0 & S.part > 0;
E(on) = c(on) .* (1 - exp(-S.hA(on) ./ c(on)));
K = reshape(full(patternOf(N) * [L.G; S.mcp; E]), n, n);
end
