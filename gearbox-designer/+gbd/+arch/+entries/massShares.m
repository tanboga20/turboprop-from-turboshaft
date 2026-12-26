function names = massShares()
%MASSSHARES The rows of the mass breakdown that are a share of another row, not a part.
%   names = gbd.arch.entries.massShares()
%
%   names is a cellstr of the output rows of the mass entry (gbd.arch.entries.mass) that
%   show how much of a part one of its pieces weighs: m_shaft,prop, the propeller shaft
%   with its flange, is a share of m_shafts. They are no part of the sum m_total, so the
%   breakdown figure (gbd.report.figures) leaves them out. A part of a tagged stage
%   (m_sun,2 of planetaryMass) is a part, not a share.

names = {'m_shaft,prop'};
end
