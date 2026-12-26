function P = partsMass(P)
%PARTSMASS The masses of the parts a plan holds now, written into P.mass.
%   P = gbd.cad.partsMass(P): cad_kg [kg] is the sum over the parts of the reducer, qty times
%   mass_kg, NaN when one of them is not known. With an
%   accessory gearbox in the plan (parts of the group 6) agb_kg is the sum over its parts, without
%   the accessories themselves and without the bought parts whose mass only their maker knows.
%   With an oil system (group 5, gbd.cad.oil.addTo) oil_kg is the sum over its parts on the
%   gearbox whose mass is known, and oil_unknown holds the ids of the others on it.

parts = reshape(P.parts, 1, []);
box = [parts.group] == 6;
oil = [parts.group] == 5;
own = parts(~box & ~oil);
P.mass.cad_kg = sum([own.qty] .* [own.mass_kg]);
if isfield(P, 'oil')
    q = parts(oil & ~ismember({parts.id}, P.oil.beside));
    known = isfinite([q.mass_kg]);
    P.mass.oil_kg = sum([q(known).qty] .* [q(known).mass_kg]);
    P.mass.oil_unknown = {q(~known).id};
end
if any(box)
    b = parts(box & ~startsWith({parts.id}, 'agb_unit_'));
    P.mass.agb_kg = sum([b.qty] .* [b.mass_kg], 'omitnan');
end
end
