function [n, list] = countPlanetary(r, win, N_list, c_min)
%COUNTPLANETARY The tooth sets of one planetary stage, counted with array operations.
%   [n, list] = countPlanetary(r, win, N_list, c_min) counts the (zs, zp, N) sets of a
%   planetary stage (sun input, fixed ring, carrier output: zr = zs + 2 zp, i = 1 +
%   zr/zs) over the search ranges r.zs and r.zp and the planet counts N_list, without a
%   loop and independently of gbd.arch.stage.planetarySets: n holds the number of all
%   of them, then of those passing each rule in turn (the ratio window win(1) <= i <=
%   win(2), the published upper limit i <= 10, the assembly rule and the gap of at least
%   c_min modules between neighbouring planet tips); list holds [N zs zp] of the sets
%   passing every rule, sorted by N, zs, zp (0x3 when none does).
%
%   Shared helper of the tests (not a test itself).

[zs, zp, N] = ndgrid(r.zs, r.zp, N_list);
zr = zs + 2 * zp;
i = 1 + zr ./ zs;
a = i >= win(1) & i <= win(2);
b = a & i <= 10;
c = b & mod(zs + zr, N) == 0;
d = c & (zs + zp) .* sin(pi ./ N) - (zp + 2) >= c_min;
n = [numel(zs), nnz(a), nnz(b), nnz(c), nnz(d)];
list = sortrows([N(d), zs(d), zp(d)]);
if isempty(list)
    list = zeros(0, 3);
end
end
