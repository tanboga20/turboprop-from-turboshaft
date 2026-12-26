function m = material(id)
%MATERIAL The thermal properties of a material of the parts.
%   m = gbd.therm.material(id) for an id of gbd.cad.material ('carb_steel', 'nitr_steel',
%   'bearing_steel', 'a357', or a grade of the material library) has the fields
%     id
%     k          thermal conductivity [W/(m·K)]
%     cp         specific heat [J/(kg·K)]
%     alpha      linear expansion [1/K]
%     rho        density [kg/m³], that of gbd.cad.material
%     source_tr, source_en, source_url, read_date
%   The values of the material library (gbd.mat.takes, user 'thermal'), one for all
%   temperatures; NaN for a value nobody gives.
%   Error gbd:therm:material for an id the library does not have.

try
    [x, s] = gbd.mat.takes(id, 'thermal');
catch err
    if ~strcmp(err.identifier, 'gbd:mat:grade')
        rethrow(err);
    end
    error('gbd:therm:material', 'No thermal properties for the material %s.', char(id));
end
m = struct('id', char(id), 'k', x.k, 'cp', x.cp, 'alpha', x.alpha, 'rho', gbd.cad.material(id).rho * 1e9, ...
    'source_tr', s.source_tr, 'source_en', s.source_en, 'source_url', s.source_url, 'read_date', s.read_date);
end
