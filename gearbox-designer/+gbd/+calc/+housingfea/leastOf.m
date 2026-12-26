function [SH, SF] = leastOf(M, SH_min, SF_min)
%LEASTOF The safety factors asked of each mesh.
%   [SH, SF] = gbd.calc.housingfea.leastOf(M, SH_min, SF_min): per element of the struct array M, as
%   gbd.calc.housingfea.correction takes it, the pitting and the root safety factor its teeth must have:
%   those asked for the design, or [S_H S_F] of its field least where it has one.

[SH, SF] = deal(repmat(SH_min, 1, numel(M)), repmat(SF_min, 1, numel(M)));
if isfield(M, 'least')
    for k = find(~cellfun(@isempty, {M.least}))
        [SH(k), SF(k)] = deal(M(k).least(1), M(k).least(2));
    end
end
end
