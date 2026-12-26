function F = goalSample(res)
%GOALSAMPLE The result of a search for the most efficient design, made up for the tests of the pages.
%   F = goalSample(res) for a gbd.run result with a design: the designs gbd.goal.others finds in it,
%   shown as if gbd.goal.search had found them for the goal 'efficiency': steps, a log and the end
%   of the search without a proof. Its designs are real, their order for the goal is not.
%
%   Shared helper of the tests (not a test itself).

F = gbd.goal.others(res);
F.q = gbd.goal.spec(res.params, 'goal', 'efficiency', 'mass_pct', 50, 'eta_min', 98);
F.goal = gbd.goal.catalog('efficiency');
for k = 1:numel(F.designs)
    F.designs(k).value = F.designs(k).M.efficiency.value;
end
D = F.designs;
D = D([2:end, 1]);
[~, k] = max([D(1:end - 1).mass]);           % the best for the goal: the heaviest, the mass is what it costs
D([1, k]) = D([k, 1]);
D(1).roles = {'best', 'step_free'};
ref = D(end);
D(1).M.efficiency.value = 0.8 * ref.value;
D(1).value = 0.8 * ref.value;
for k = 1:numel(D)
    D(k).X = gbd.goal.explain(D(k), ref, F.q);
end
[F.designs, F.reference] = deal(D, ref);
step = @(pct, v, m, d) struct('pct', pct, 'value', v, 'mass', m, 'design', d, 'proven', false);
F.steps = [step(10, NaN, NaN, 0), step(25, D(1).value, D(1).mass, 1), step(50, D(1).value, D(1).mass, 1), step(Inf, D(1).value, D(1).mass, 1)];
F.log = struct('arch', D(1).arch, 'teeth', D(1).choice.teeth, 'stage', D(1).choice.stage, 'bound', 0.7 * ref.value, ...
    'cause', 'eta_min', 'value', 97.6, 'limit', 98, 'margin', -0.4);
F.counts = struct('sets', 100, 'variants', 4200, 'opened', 40, 'built', 20, 'measured', 12);
[F.proven, F.bound_left] = deal(false, 0.75 * ref.value);
end
