function tf = hasSection(part)
%HASSECTION True for a part one plane section shows: turned parts, housing halves and carriers.
%   tf = gbd.cad.hasSection(part), part of gbd.cad.partPlan. It is false for a bent tube and for
%   the block of the oil manifold, whose drillings lie in many planes. They get no DXF drawing of
%   their own and are left out of the section of the assembly; their shape is in the STEP file.

tf = ~isempty(part.profile) || any(strcmp(part.kind, {'carrier', 'housing'}));
end
