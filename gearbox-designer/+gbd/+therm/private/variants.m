function X = variants(N, H)
%VARIANTS What the links and streams of a network carry with several sets of coefficients.
%   X = variants(N, H): a column [G; mcp; E] of private/patternOf for each column of H, whose rows
%   are the ids of gbd.therm.coef. N is a network of gbd.therm.assemble or
%   gbd.calc.thermal.network.

m = size(H, 2);
ids = cellstr(gbd.therm.coef().id);
[L, S] = deal(N.link, N.stream);
of = @(id) H(strcmp(ids, id), :);
[has, at] = ismember(L.coef, ids);
h = inf(numel(L.G), m);
h(has, :) = H(at(has), :);
G = 1 ./ (L.R + 1 ./ (h .* L.A * 1e-6));
f = ones(numel(S.c), m);
f(strcmp(S.split, 'into'), :) = repmat(of('bearing_catch'), nnz(strcmp(S.split, 'into')), 1);
f(strcmp(S.split, 'past'), :) = 1 - repmat(of('bearing_catch'), nnz(strcmp(S.split, 'past')), 1);
mcp = f .* S.c;
on = S.part > 0;
E = zeros(size(mcp));
c = of('jet_catch') .* mcp(on, :);
taken = c .* (1 - exp(-of('jet_flank') .* S.A(on) * 1e-6 ./ c));
taken(c <= 0) = 0;
E(on, :) = taken;
X = [G; mcp; E];
end
