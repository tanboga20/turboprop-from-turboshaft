function P = designPlan(res)
%DESIGNPLAN The CAD part plan of a design for the pages that take joints and tolerances.
%   P = gbd.calc.shared.designPlan(res) is gbd.cad.partPlan(res) with no bearing selected,
%   [] for an empty result or a run without a design. The plan of the last design is kept,
%   as several pages ask for the same one.

persistent key kept
P = [];
if isempty(gbd.arch.parts(res).arch)
    return
end
k = {res.arch, res.R.best, res.R.in, res.params};   % the propeller is one of the inputs
if isfield(res.R, 'sized') && isfield(res.R.sized, 'running')
    k{end + 1} = res.R.sized.running;               % the clearance classes stand in the plan
end
if isempty(key) || ~isequaln(key, k)
    kept = gbd.cad.partPlan(res);
    key = k;
end
P = kept;
end
