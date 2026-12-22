function m = elastic(id)
%ELASTIC The elastic constants of a material of the parts.
%   m = gbd.therm.elastic(id) for an id of gbd.cad.material ('carb_steel', 'nitr_steel',
%   'bearing_steel', 'a357') has the fields
%     id
%     E          modulus of elasticity [MPa]
%     nu         Poisson's ratio [-]
%     limit      highest stress a fit may cause in the part [MPa], NaN when not known here
%     source_tr, source_en, source_url, read_date
%   The rows of data/thermal/elastic.csv. With the expansion of gbd.therm.material they are
%   the materials gbd.therm.seat and gbd.therm.play take.
%   Error gbd:therm:material for an id without a row.

T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'thermal', 'elastic.csv'), {'E_MPa', 'nu', 'limit_MPa'});
k = find(T.id == string(id));
if ~isscalar(k)
    error('gbd:therm:material', 'No elastic constants for the material %s.', char(id));
end
m = struct('id', char(id), 'E', T.E_MPa(k), 'nu', T.nu(k), 'limit', T.limit_MPa(k), ...
    'source_tr', char(T.source_tr(k)), 'source_en', char(T.source_en(k)), ...
    'source_url', char(T.source_url(k)), 'read_date', char(T.read_date(k)));
end
