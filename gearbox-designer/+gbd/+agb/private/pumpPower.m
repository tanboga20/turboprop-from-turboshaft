function P = pumpPower(res)
%PUMPPOWER The shaft power of the oil pumps a design needs [W], from the lubrication calculator.
%   P.supply and P.scavenge are those of gbd.calc.lube.compute for the heat of the design
%   (gbd.calc.lube.designSets) with the defaults of its page for everything else; NaN
%   without a design.

P = struct('supply', NaN, 'scavenge', NaN);
if ~isstruct(res) || ~isfield(res, 'ok') || ~res.ok
    return
end
sets = gbd.calc.lube.designSets(res);
if isempty(sets)
    return
end
in = gbd.calc.defaults(gbd.calc.lube.spec());
for f = reshape(fieldnames(sets(1).values), 1, [])
    in.(f{1}) = sets(1).values.(f{1});
end
rows = gbd.calc.lube.compute(in).rows;
for f = {'supply', 'P_sup'; 'scavenge', 'P_scav'}.'
    k = strcmp({rows.id}, f{2});
    if any(k)
        P.(f{1}) = rows(k).value * 1000;
    end
end
end
