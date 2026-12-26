function m = elastic(id)
%ELASTIC The elastic constants of a material of the parts.
%   m = gbd.therm.elastic(id) for an id of gbd.cad.material ('carb_steel', 'nitr_steel',
%   'bearing_steel', 'a357', or a grade of the material library) has the fields
%     id
%     E          modulus of elasticity [MPa]
%     nu         Poisson's ratio [-]
%     limit      highest stress a fit may cause in the part [MPa], NaN when not known here
%     source_tr, source_en, source_url, read_date
%   The values of the material library (gbd.mat.takes, user 'elastic'). With the expansion of
%   gbd.therm.material they are the materials gbd.therm.seat and gbd.therm.play take.
%   Error gbd:therm:material for an id the library does not have.

try
    [x, s] = gbd.mat.takes(id, 'elastic');
catch err
    if ~strcmp(err.identifier, 'gbd:mat:grade')
        rethrow(err);
    end
    error('gbd:therm:material', 'No elastic constants for the material %s.', char(id));
end
m = struct('id', char(id), 'E', x.E, 'nu', x.nu, 'limit', x.limit, ...
    'source_tr', s.source_tr, 'source_en', s.source_en, 'source_url', s.source_url, 'read_date', s.read_date);
end
