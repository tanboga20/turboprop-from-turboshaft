function u = unitOf(unit)
%UNITOF A unit as {' mm'} behind its number, {''} for a pure number.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

u = {''};
if ~any(strcmp(unit, {'', '–'}))
    u = {[' ' unit]};
end
end
