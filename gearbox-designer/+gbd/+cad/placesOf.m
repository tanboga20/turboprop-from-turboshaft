function q = placesOf(A, beside)
%PLACESOF Every single part of an assembly at its place, those of the oil system too.
%   q = gbd.cad.placesOf(A): A of gbd.cad.assemblyPlan. The instances of A.normal, a struct
%   array of the same fields. The oil system, which stands in A.normal as one product, is
%   replaced by its parts (A.oil); all of them in the frame of the assembly.
%   q = gbd.cad.placesOf(A, true) with the parts that stand beside the gearbox at the end, the
%   pump and the tank (A.beside), which are in no product.

q = A.normal.instances;
if isfield(A, 'oil')
    q = [q(~strcmp({q.partId}, A.oil.id)), A.oil.instances];
    if nargin > 1 && beside
        q = [q, A.beside];
    end
end
end
