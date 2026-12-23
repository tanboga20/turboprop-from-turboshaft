function M = material(id)
%MATERIAL A material of the parts (data/cad/materials.csv).
%   M = gbd.cad.material(id) returns the fields id, name_tr, name_en, rho [kg/mm³],
%   source_tr and source_en. The densities of the gearbox parts are those of the mass model
%   (legacy rgb_inputs). Ids: 'carb_steel' (gears, shafts, pins, carrier), 'nitr_steel' (ring
%   gears), 'a357' (housing), 'bearing_steel' (bearings), and for the oil system 'stainless'
%   (jets, tubes) and 'al6061' (manifold), whose densities come from the pages of their rows.
%   A bought part whose mass only its maker knows has the material '': its name is '–', its
%   density NaN.
%   Error gbd:cad:material for an unknown id.

if isempty(id)
    M = struct('id', '', 'name_tr', '–', 'name_en', '–', 'rho', NaN, 'source_tr', '', 'source_en', '');
    return
end

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'cad', 'materials.csv'), {'rho_kg_mm3'});
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:cad:material', 'Unknown material: %s.', char(id));
end
M = struct('id', char(T.id(k)), 'name_tr', char(T.name_tr(k)), 'name_en', char(T.name_en(k)), ...
    'rho', T.rho_kg_mm3(k), 'source_tr', char(T.source_tr(k)), 'source_en', char(T.source_en(k)));
end
