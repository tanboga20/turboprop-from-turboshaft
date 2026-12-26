function names = zoneNames()
%ZONENAMES The zones of a housing in the order of gbd.calc.housingfea.wallAt.
%   names = gbd.calc.housingfea.zoneNames(): 1x9 cell, the fields of gbd.cad.plan.thickness, then the
%   flange of the joint and the ribs of the noses.
names = {'shell', 'rear', 'front', 'nose', 'tip', 'hub', 'plate', 'flange', 'rib'};
end
