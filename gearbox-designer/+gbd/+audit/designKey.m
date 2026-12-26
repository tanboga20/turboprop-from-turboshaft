function s = designKey(d, sized)
%DESIGNKEY The name by which the check of a design is found again.
%   s = gbd.audit.designKey(d) for a gbd.run result with a design or a design of
%   gbd.goal.search: a text that is the same for two designs with the same arrangement, tooth
%   counts, modules, mass and details. It says nothing about the inputs: who keeps checks keeps
%   those of one set of inputs.
%   s = gbd.audit.designKey(d, false) leaves out what the sizing of the housing and the planet carriers added
%   (gbd.calc.housingfea.sizeDesign) and the bearings chosen from the catalogue: the design is then the one the search
%   found.

L = [];
detail = struct();
if isfield(d, 'R')
    L = d.R.best;
    if isfield(d, 'detail') && isstruct(d.detail)
        detail = d.detail;
    end
else
    L = d.L;
    if isfield(d, 'choice') && isstruct(d.choice) && isfield(d.choice, 'detail')
        detail = d.choice.detail;
    end
end
if nargin > 1 && ~sized
    detail = rmfield(detail, intersect(fieldnames(detail), {'coupling', 'mount', 'crown_um', 'wall_mm', 'walls', 'ribs', 'helix', ...
        'carriers', 'bearings', 'wider'}));
end
w = gbd.arch.byCode(gbd.arch.catalog(), d.arch).describe(L, 'en');
s = sprintf('%s|%s|%s|%.10g|%s', d.arch, w.teeth, w.modules, L.mass.total, jsonencode(detail));
end
