function m = drawnOf(L)
%DRAWNOF The mass of the drawn parts of a weighed design [kg]; NaN when there is none.

m = NaN;
if ~isempty(L) && isfield(L.mass, 'drawn') && ~isempty(L.mass.drawn)
    m = L.mass.drawn;
end
end
