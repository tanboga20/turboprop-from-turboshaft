function T = hotWall(res)
%HOTWALL How warm the hottest place of the housing of a design gets.
%   T = gbd.calc.housingfea.hotWall(res) [°C]: the hottest node of the housing in the heat network of the
%   whole gearbox (gbd.therm.designNetwork) at the load of the design.

[~, B] = gbd.calc.shared.designPlan(res);
[~, info] = gbd.therm.designNetwork(res, B, struct());
r = info.solution;
T = max(r.T(startsWith(r.id, 'case.')));
end
