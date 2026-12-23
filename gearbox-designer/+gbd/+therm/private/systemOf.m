function [K, E] = systemOf(N)
%SYSTEMOF The linear system of a thermal network.
%   [K, E] = systemOf(N): the heat that flows into each node is K T + N.Q [W], K sparse
%   [W/K]. A stream brings the node it ends in mcp (T_from - T) and the heat it took up from
%   its part, E (T_part - T_from), E its share mcp (1 - exp(-hA/(share mcp))) [W/K].

n = numel(N.id);
L = N.link;
S = N.stream;
c = S.share .* S.mcp;
E = zeros(size(c));
on = c > 0 & S.part > 0;
E(on) = c(on) .* (1 - exp(-S.hA(on) ./ c(on)));
p = max(S.part, 1);                         % E is 0 where there is no part
i = [L.from; L.from; L.to; L.to; S.to; S.to; S.to; p; p];
j = [L.from; L.to; L.to; L.from; S.from; S.to; p; p; S.from];
v = [-L.G; L.G; -L.G; L.G; S.mcp - E; -S.mcp; E; -E; E];
K = sparse(i, j, v, n, n);
end
