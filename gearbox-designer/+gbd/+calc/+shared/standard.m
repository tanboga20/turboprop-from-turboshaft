function in = standard(page)
%STANDARD The inputs of a calculator page as they stand when it is opened, kept.
%   in = gbd.calc.shared.standard('lube') is gbd.calc.defaults(gbd.calc.lube.spec()). A design asks
%   for the same ones many times, and they never change.

persistent kept
if isempty(kept)
    kept = struct();
end
if ~isfield(kept, page)
    kept.(page) = gbd.calc.defaults(gbd.calc.(page).spec());
end
in = kept.(page);
end
