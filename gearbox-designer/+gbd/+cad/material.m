function M = material(id)
%MATERIAL A material of the parts, as the mass and the texts of the plan take it.
%   M = gbd.cad.material(id) returns the fields id, name_tr, name_en, rho [kg/mm³],
%   source_tr and source_en, from the material library (gbd.mat.takes, user 'mass'). The densities
%   of the gearbox parts are those of the mass model (rgb_inputs). Ids: 'carb_steel' (gears,
%   shafts, pins, carrier), 'nitr_steel' (ring gears), 'a357' (housing), 'bearing_steel'
%   (bearings), for the oil system 'stainless' (jets, tubes), 'steel_304' (clamps) and 'al6061'
%   (manifold), and any
%   grade of the library.
%   A bought part whose mass only its maker knows has the material '': its name is '–', its
%   density NaN.
%   Error gbd:cad:material for an unknown id.

if isempty(id)
    M = struct('id', '', 'name_tr', '–', 'name_en', '–', 'rho', NaN, 'source_tr', '', 'source_en', '');
    return
end
M = gbd.calc.shared.known('part_material', {char(id)}, @() read(id));
end

function M = read(id)
try
    [x, s] = gbd.mat.takes(id, 'mass');
catch err
    if ~strcmp(err.identifier, 'gbd:mat:grade')
        rethrow(err);
    end
    error('gbd:cad:material', 'Unknown material: %s.', char(id));
end
if ismember(id, {'carb_steel', 'nitr_steel', 'bearing_steel', 'a357', 'stainless', 'steel_304', 'al6061'})
    name = gbd.calc.shared.say(['materials_name_' char(id)]);
else
    g = gbd.mat.grade(id);
    name = strcat({g.name_tr, g.name_en}, {', '}, gbd.calc.shared.say(['materials_family_' g.family]));
end
M = struct('id', char(id), 'name_tr', name{1}, 'name_en', name{2}, 'rho', x.rho, ...
    'source_tr', s.source_tr, 'source_en', s.source_en);
end
