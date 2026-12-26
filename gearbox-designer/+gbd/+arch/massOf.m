function [m, drawn] = massOf(L)
%MASSOF The mass of a design as the app shows it [kg].
%   m = gbd.arch.massOf(L) is the mass of the drawn parts of the design L (L.mass.drawn, which
%   the end of a search gives its best designs: gbd.arch.select.weigh). A design that was not
%   weighed has only the estimate of the search, L.mass.total; [m, drawn] = gbd.arch.massOf(L)
%   tells the two apart, for a list has to say that its numbers are the estimate. NaN and false
%   without a design.

[m, drawn] = deal(NaN, false);
if isempty(L)
    return
end
m = L.mass.total;
if isfield(L.mass, 'drawn') && isfinite(L.mass.drawn)
    [m, drawn] = deal(L.mass.drawn, true);
end
end
