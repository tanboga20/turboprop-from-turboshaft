function tf = takes(part)
%TAKES Whether the part editor can take a part of the plan.
%   tf = gbd.cad.edit.takes(part): true for the shafts, pins and gears, whose bodies are steps
%   round one straight bore. The crowned spline coupling is a shaft too, but its mouth is
%   bored wider than the rest, which the editor has no step for.

tf = any(strcmp(part.kind, {'shaft', 'pin', 'gear'})) && ~any(ismember({part.params.name}, {'D_mouth', 'd_core', 'disc_d'}));
end
