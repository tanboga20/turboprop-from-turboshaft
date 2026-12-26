function r = planStep(C)
%PLANSTEP The parts of the design with their sizes and places; the value is the part plan.
%   The bearings are those the bearing calculator chose for this design. An entry per finding
%   of the plan and of its parts, and one for the mass of the parts against the mass model.

res = C.got.design;
opts = struct();
if isfield(C.got, 'calc_bearing')
    B = [];
    for x = C.got.calc_bearing
        B = [B, reshape(gbd.cad.bearingSelections(x.in, x.out, res), 1, [])]; %#ok<AGROW>
    end
    if ~isempty(B)
        opts.bearings = B;
    end
end
say = @gbd.calc.shared.say;
try
    P = gbd.cad.partPlan(res, opts);
catch err
    if ~strcmp(err.identifier, 'gbd:cad:arch')
        rethrow(err);
    end
    r = gbd.accept.outcome('skipped', say('accept_plan_no_arch', res.arch));
    return
end
items = findingItems(P.findings, say('accept_plan_whole'));
for p = reshape(P.parts, 1, [])
    items = [items, findingItems(p.findings, {p.name_tr, p.name_en})]; %#ok<AGROW>
end
items(end + 1) = gbd.accept.item(say('accept_plan_mass'), 'ok', ...
    say('accept_plan_mass_text', numel(P.parts), round(gbd.arch.massOf(res.R.best), 2), round(P.mass.model_kg, 2)));
r = gbd.accept.outcome(items, [], P);
end
