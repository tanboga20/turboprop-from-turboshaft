function [n, N, from] = loads(part, B, op, run)
%LOADS How many loads a lot makes in a furnace, a deep cooling cabinet or a finishing bowl.
%   [n, N, from] = gbd.prod.loads(part, B, op, run)
%     part, B   a gbd.cad.newPart and its blank (gbd.prod.blank)
%     op        an operation done by the load (per = load in data/production/times.csv)
%     run       pieces of the lot
%     n         loads, ceil(run/N); N the most pieces in one load, at least 1
%     from      {tr, en} where N comes from
%   Furnace and cabinet: the parts, each the cylinder of gbd.prod.envelope, stand on their end
%   faces or lie along the length of the working space, whichever takes more, with a gap
%   between them for the oil and the gas; a ring only lies flat, or it sags to an oval. The
%   blanks weigh at most a share of the gross load, the rest are grids and baskets. Bowl: the
%   parts take a share of its volume, the rest is media, which keeps them apart. A part that
%   does not fit is a load of its own.
%   Sizes and shares with their sources: load_* and bowl_* of data/production/time_constants.csv.

T = gbd.prod.data('time_constants');
value = @(id) T.value(T.id == id);
E = gbd.prod.envelope(part);
O = gbd.prod.data('operations');
if O.machine(O.op == op) == "tumbler"
    N = 1e6 * value("bowl_volume") * value("bowl_parts") / (pi / 4 * E.D^2 * E.L);
    [key, args] = deal('cost_load_bowl', {value("bowl_volume")});
else
    space = [value("load_width"), value("load_length"), value("load_height")];
    gap = value("load_gap");
    fit = @(k, size) floor((space(k) + gap) / (size + gap));
    N = fit(1, E.D) * fit(2, E.D) * fit(3, E.L);
    if ~strcmp(part.kind, 'ring')
        N = max(N, fit(1, E.D) * fit(2, E.L) * fit(3, E.D));
    end
    N = min(N, value("load_mass") * value("load_net") / B.mass_kg);
    [key, args] = deal('cost_load_furnace', num2cell([space, value("load_mass")]));
end
if N < 1
    key = 'cost_load_large';
    args = {};
end
N = max(floor(N + 1e-9), 1);
n = ceil(run / N - 1e-9);
from = gbd.calc.shared.say(key, N, args{:});
end
