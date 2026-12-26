function b = boxOf(res)
%BOXOF The mass of the accessory gearbox of a result, for a comparison: [] without one.
%   b = gbd.diff.boxOf(res) for a gbd.run result res whose field agb holds the result of
%   gbd.agb.run: a struct with mass, the box as drawn, estimate, that of the search, and both,
%   the two gearboxes together [kg] (gbd.agb.drawn). A result calculated again for a comparison
%   has no box; the field box then holds the one its record had.

b = [];
if isfield(res, 'agb') && isstruct(res.agb) && isfield(res.agb, 'drawn') && ~isempty(res.agb.drawn)
    D = res.agb.drawn;
    b = struct('mass', D.total, 'estimate', D.estimate, 'both', D.both);
elseif isfield(res, 'box')
    b = res.box;
end
end
