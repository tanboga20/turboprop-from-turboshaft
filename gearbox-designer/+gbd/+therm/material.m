function m = material(id)
%MATERIAL The thermal properties of a material of the parts.
%   m = gbd.therm.material(id) for an id of gbd.cad.material ('carb_steel', 'nitr_steel',
%   'bearing_steel', 'a357') has the fields
%     id
%     k          thermal conductivity [W/(m·K)]
%     cp         specific heat [J/(kg·K)]
%     alpha      linear expansion [1/K]
%     rho        density [kg/m³], that of gbd.cad.material
%     source_tr, source_en, source_url, read_date
%   The values of data/thermal/materials.csv, one for all temperatures.
%   Error gbd:therm:material for an id without a row.

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'thermal', 'materials.csv'), {'k_WmK', 'cp_JkgK', 'alpha_1K'});
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:therm:material', 'No thermal properties for the material %s.', char(id));
end
m = struct('id', char(id), 'k', T.k_WmK(k), 'cp', T.cp_JkgK(k), 'alpha', T.alpha_1K(k), ...
    'rho', gbd.cad.material(id).rho * 1e9, 'source_tr', char(T.source_tr(k)), 'source_en', char(T.source_en(k)), ...
    'source_url', char(T.source_url(k)), 'read_date', char(T.read_date(k)));
end
