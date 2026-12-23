function p = couplingPart(K)
%COUPLINGPART The crowned spline coupling in its place in the assembly.
%   p = gbd.cad.plan.couplingPart(K): K of gbd.cad.plan.coupling. The mass model of the search
%   has no coupling, so its share of that mass is 0.

p = gbd.cad.part.coupling(K.part, K);
p.mass_model_kg = 0;
p = gbd.cad.plan.place(p, [0 0 K.z0]);
end
