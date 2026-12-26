function t = zoneWalls(H)
%ZONEWALLS The thickness of each zone of a housing.
%   t = gbd.calc.housingfea.zoneWalls(H): 1x9 [mm] in the order of gbd.calc.housingfea.zoneNames, H the
%   housing of gbd.calc.housingfea.readHousing. Without ribs theirs is that of the shell.

T = H.thick;
rib = T.shell;
if ~isempty(H.ribs)
    rib = H.ribs.t;
end
t = [T.shell, T.rear, T.front, T.nose, max(T.tip, T.nose), T.hub, T.plate, gbd.cad.rule('housing_flange_t'), rib];
end
