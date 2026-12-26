function tf = hasSheet(part)
%HASSHEET Whether a part of the part plan gets a drawing of its own.
%   tf = gbd.cad.drw.hasSheet(part), one part of gbd.cad.partPlan: a part that is made, and is
%   turned with a tolerance grade, or is a carrier or a housing. Bought parts have the drawing
%   of their maker; those of the oil system have no tolerances yet.

oil = any(strcmp(part.kind, {'nozzle', 'tube', 'plug', 'block'}));
turned = ~isempty(part.profile) && (~isempty(part.grade) || ~oil && ~isempty(gbd.mat.today(part.kind)));
tf = strcmp(part.make_buy, 'make') && (turned || any(strcmp(part.kind, {'carrier', 'housing'})));
end
