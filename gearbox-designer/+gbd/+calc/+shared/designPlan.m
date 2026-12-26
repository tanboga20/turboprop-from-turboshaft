function [P, B] = designPlan(res)
%DESIGNPLAN The CAD part plan of a design for the pages that take joints and tolerances.
%   P = gbd.calc.shared.designPlan(res) is gbd.cad.partPlan(res) with the bearings chosen for
%   the design (res.detail.bearings), [] for an empty result or a run without a design. The plans of
%   the last designs are kept, as several pages ask for the same one.
%   [P, B] = ... also gives its bodies for the temperatures (gbd.therm.bodies).

[P, B] = deal([]);
if isempty(gbd.arch.parts(res).arch)
    return
end
res = gbd.calc.shared.oneDesign(res);
cold = res;                                 % the plan before the design is warm, but for its liners
if isfield(res.R, 'sized')
    cold.R.sized.running = [];
end
k = {gbd.size.linerHeat(res), res.arch, res.R.best, res.R.in, res.params, gbd.calc.shared.detailOf(res)};    % the propeller is one of the inputs
P = gbd.calc.shared.remember('design_plan', k, @() gbd.cad.partPlan(cold));
if nargout > 1
    B = gbd.calc.shared.remember('therm_bodies', k, @() gbd.therm.bodies(cold, P));
end
if isfield(res.R, 'sized') && isfield(res.R.sized, 'running') && ~isempty(res.R.sized.running)
    P.parts = gbd.cad.plan.bearingWants(P.parts, res);  % clearance and steel of the warm bearings
end
end
