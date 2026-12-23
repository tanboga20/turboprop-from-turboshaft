function N = lifeCycles(Z, part, steel)
%LIFECYCLES Load cycles a gear lasts at a stress: the life curve read the other way.
%   N = gbd.std.iso6336.lifeCycles(Z, part, steel) is the N_i of ISO 6336-6:2019, Formula
%   (2), at a stress of Z times the endurance limit at the knee, element by element: the
%   inverse of gbd.std.iso6336.lifeFactor. A stress above the static value gives 0 cycles,
%   the static value itself the end of the static range, no stress Inf.

c = gbd.std.iso6336.lifeCurve(part, steel);
N = zeros(size(Z));
limited = Z > 1 & Z <= c.Z(1);
N(limited) = c.N(2) * Z(limited).^(-c.p(1));
long = Z <= 1;
N(long) = c.N(2) * Z(long).^(-c.p(2));
end
