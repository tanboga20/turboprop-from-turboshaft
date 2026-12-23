function res = asResult(S, code, in, L, st)
%ASRESULT A design of a search in the form of a run result, as the calculators read it.
%   res = gbd.goal.asResult(S, code, in, L, st): S the parameter values, code the
%   architecture, in its legacy-form inputs, L the design (gbd.arch.catalog, build) and st its
%   stages (1xS struct with mn, psi and KHb; [] for those of the ordinary search). res has the
%   fields gbd.arch.parts, gbd.calc.efficiency.designLosses, gbd.maint.life and
%   gbd.cad.partPlan read: ok, arch, params, R with best, designs and in, and the empty choice,
%   detail and candidates of a run. It has no trace.

if ~isempty(st)
    in.stage = st;
end
res = struct('ok', true, 'message', '', 'message_en', '', 'params', S, 'sources', struct(), ...
    'R', struct('arch', code, 'in', in, 'designs', L, 'best', L), 'trace', [], 'revision', 0, 'arch', code, ...
    'mode', 'chosen', 'candidates', [], 'catalog', gbd.arch.catalog(), 'choice', [], 'detail', struct(), 'stale', []);
end
