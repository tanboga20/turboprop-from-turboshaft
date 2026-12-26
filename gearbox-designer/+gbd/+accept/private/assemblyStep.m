function r = assemblyStep(C)
%ASSEMBLYSTEP The assembly of the part plan, its exploded view and the moving one.
%   The value is the plan of the three (gbd.cad.assemblyPlan); its scripts are of cad.scripts.

say = @gbd.calc.shared.say;
A = gbd.cad.assemblyPlan(C.got.cad_plan);
if isempty(A)
    r = gbd.accept.outcome('error', say('accept_assembly_none'));
    return
end
r = gbd.accept.outcome('ok', say('accept_assembly_text', numel(A.normal.instances), ...
    numel(A.normal.constraints)), A);
end
