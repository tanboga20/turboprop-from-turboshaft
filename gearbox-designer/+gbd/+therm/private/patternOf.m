function P = patternOf(N)
%PATTERNOF Where the links and the streams of a network stand in its matrix.
%   P = patternOf(N): the matrix K of private/systemOf, column by column, is P [G; mcp; E], with G
%   of the links, mcp and E of the streams, the heat a stream takes from its part per kelvin. P
%   depends only on which nodes are joined, so it is kept from one call to the next.

persistent key kept
[L, S] = deal(N.link, N.stream);
now = {numel(N.id), L.from, L.to, S.from, S.to, S.part};
if ~isequal(key, now)
    n = now{1};
    [g, s] = deal((1:numel(L.from)).', numel(L.from) + (1:numel(S.from)).');
    e = s + numel(s);
    p = max(S.part, 1);                     % E is 0 where there is no part
    to = @(i, j) i + (j - 1) * n;
    at = [to(L.from, L.from); to(L.from, L.to); to(L.to, L.to); to(L.to, L.from); ...
        to(S.to, S.from); to(S.to, S.from); to(S.to, S.to); to(S.to, p); to(p, p); to(p, S.from)];
    sign = [-ones(size(g)); ones(size(g)); -ones(size(g)); ones(size(g)); ...
        ones(size(s)); -ones(size(s)); -ones(size(s)); ones(size(s)); -ones(size(s)); ones(size(s))];
    kept = sparse(at, [g; g; g; g; s; e; s; e; e; e], sign, n^2, numel(g) + 2 * numel(s));
    key = now;
end
P = kept;
end
