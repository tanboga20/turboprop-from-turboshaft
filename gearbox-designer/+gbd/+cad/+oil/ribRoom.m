function mm = ribRoom()
%RIBROOM The least room between two ribs of the nose that lets an oil line to a bearing pass.
%   mm = gbd.cad.oil.ribRoom() [mm], measured on the outside of the nose, straight from rib to rib. An oil line enters
%   through a boss between two ribs (gbd.cad.oil.routes): the narrowest drilling (size('drill_min')), the metal of the
%   casting round it (rule('housing_wall')) and on both sides the gap to a part at rest (size('tube_gap')).
%   The sizes are assumptions of the app, with their reasons in data/cad/oil.csv and data/cad/geometry.csv. A drilling that is
%   wider, for more oil, needs as much more.

mm = gbd.cad.oil.size('drill_min') + 2 * gbd.cad.rule('housing_wall') + 2 * gbd.cad.oil.size('tube_gap');
end
