function P = partsMass(P)
%PARTSMASS The masses of the parts a plan holds now, written into P.mass.
%   P = gbd.cad.partsMass(P): cad_kg and model_parts_kg [kg] are the sums over the parts of the
%   reducer, qty times mass_kg and mass_model_kg, NaN when one of them is not known. With an
%   accessory gearbox in the plan (parts of the group 6) agb_kg is the sum over its parts, without
%   the accessories themselves and without the bought parts whose mass only their maker knows.

parts = reshape(P.parts, 1, []);
box = [parts.group] == 6;
own = parts(~box);
P.mass.cad_kg = sum([own.qty] .* [own.mass_kg]);
P.mass.model_parts_kg = sum([own.qty] .* [own.mass_model_kg]);
if any(box)
    b = parts(box & ~startsWith({parts.id}, 'agb_unit_'));
    P.mass.agb_kg = sum([b.qty] .* [b.mass_kg], 'omitnan');
end
end
