function res = withWalls(res, t)
%WITHWALLS A design whose housing has these thicknesses.
%   res = gbd.calc.housingfea.withWalls(res, t): t 1x9 [mm] in the order of gbd.calc.housingfea.zoneNames. The first
%   seven go to res.detail.walls, that of the ribs to res.detail.ribs.t; the flange keeps its rule.

names = gbd.calc.housingfea.zoneNames();
if ~isfield(res, 'detail') || ~isstruct(res.detail) || ~isscalar(res.detail)
    res.detail = struct();
end
res.detail.walls = cell2struct(num2cell(reshape(t(1:7), [], 1)), names(1:7));
if ~isfield(res.detail, 'ribs') || ~isstruct(res.detail.ribs)
    res.detail.ribs = struct('n', [], 't', [], 'L', []);
end
res.detail.ribs.t = t(9);
end
