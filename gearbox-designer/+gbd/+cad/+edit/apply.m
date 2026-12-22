function P = apply(P, S)
%APPLY The edited parts in a part plan.
%   P = gbd.cad.edit.apply(P, S): P a plan of gbd.cad.partPlan, S the inputs of the part
%   editor (toolInputs of 'cad.partedit'). Every part with an edited list that makes a part
%   is put in the place of the design's one, and the mass P.mass.cad_kg follows; the plan of
%   the design itself is made again by gbd.cad.partPlan. A finding edit_left_out names a part
%   whose list has an error or cannot be read, edit_outdated one that was edited before the
%   design changed; the first stays as the design has it.

for k = 1:numel(P.parts)
    part = P.parts(k);
    if ~any(strcmp(part.kind, {'shaft', 'pin', 'gear'}))
        continue
    end
    if ~isstruct(S) || ~isfield(S, ['items_' part.id])
        continue
    end
    [E, state] = gbd.cad.edit.load(S, part);
    p = [];
    if any(strcmp(state, {'edited', 'outdated'}))
        p = gbd.cad.edit.toPart(E, part);
    end
    if isempty(p)
        P.findings = note(P.findings, 'edit_left_out', part);
        continue
    end
    if strcmp(state, 'outdated')
        P.findings = note(P.findings, 'edit_outdated', part);
    end
    P.parts(k) = p;
end
P.mass.cad_kg = sum([P.parts.qty] .* [P.parts.mass_kg]);
end

function F = note(F, code, part)
t = gbd.calc.shared.say(['cadedit_' code], {part.name_tr, part.name_en});
F(end + 1) = struct('code', code, 'msg_tr', t{1}, 'msg_en', t{2});
end
