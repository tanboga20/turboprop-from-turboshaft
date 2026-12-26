function idx = order(keys)
%ORDER The order of designs by their keys: the lightest first.
%   idx = gbd.arch.select.order(keys)
%
%   keys is a struct array of design keys (L.key of gbd.arch.catalog; the fields mass and
%   ratio_err are read). idx (1xn) lists them from light to heavy. Only two designs of exactly
%   the same mass are told apart by more: the smaller ratio error first, compared as
%   gbd.arch.select.ratioKey rounds it. Equal keys keep their order; without keys idx is 1x0.
%   Hunting teeth count nothing here: whether a design has them is shown as information.
%   What a design must have (its assembly, the gap of the planets, the place of the bearings,
%   the ratio, the pitch line speed) is a condition with a limit, checked before; no such thing
%   makes a heavier design win here.
%   gbd.arch.select.pick selects a design with it, gbd.arch.rank orders the candidates of an
%   automatic run with it.

idx = zeros(1, 0);
if ~isempty(keys)
    err = gbd.arch.select.ratioKey([keys.ratio_err]);
    [~, idx] = sortrows([[keys.mass]; err].');
    idx = reshape(idx, 1, []);
end
end
