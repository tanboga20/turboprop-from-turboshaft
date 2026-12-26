function p = couplingPart(K)
%COUPLINGPART The parts of the coupling behind the last carrier in their places in the assembly.
%   p = gbd.cad.plan.couplingPart(K): K of gbd.cad.plan.coupling. The crowned spline coupling is
%   one part; the coupling with diaphragms is followed by the flange that holds it on the
%   propeller shaft, 'coupling_hub'. The mass model of the search has no coupling, so its share of
%   that mass is 0.

if strcmp(K.type, 'diaphragm')
    p = [gbd.cad.plan.place(gbd.cad.part.diaphragmCoupling(K.part, K), [0 0 K.z1 - K.rim_t / 2]), ...
        gbd.cad.plan.place(gbd.cad.part.diaphragmCoupling('coupling_hub', K), [0 0 K.shaft(1)])];
else
    p = gbd.cad.plan.place(gbd.cad.part.coupling(K.part, K), [0 0 K.z0]);
end
[p.mass_model_kg] = deal(0);
end
