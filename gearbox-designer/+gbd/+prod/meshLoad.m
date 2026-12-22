function c = meshLoad(m, i)
%MESHLOAD What the mesh of a design asks of the hard layer of one of its gears.
%   c = gbd.prod.meshLoad(m, i): m a mesh of gbd.arch.parts, i 1 for its smaller gear, 2 for
%   the other one. Fields of c:
%     p0       largest Hertz pressure of the gear [MPa]: the contact stress of the design with
%              its single pair factor, at the continuous torque with K_A or at the limit
%              torque without it, whichever is larger
%     R        relative radius of curvature at the pitch point, normal section [mm]
%     E        modulus of the pair [MPa], pi Z_E² (ISO 6336-2)
%     heat     'carburize' or 'nitride', the steel the design took for this gear
%     quality  'ML' or 'MQ', the ISO 6336-5 quality of its strength values
%     sHlim, sFlim   those values [MPa]
%   Source of the two loads: earlier project, calc/manufacturing/mf_casedepth.m.

g = m.ref.g;
r = m.ref.r;
factor = [r.Z_B, r.Z_D];
c.p0 = r.sigma_H * factor(i) * sqrt(max(1, m.K_st / m.f.KA));
r1 = g.d1 / 2 * sin(g.alpha_t);
r2 = g.d2 / 2 * sin(g.alpha_t);
c.R = r1 * r2 / (r2 + (1 - 2 * g.internal) * r1) / cos(g.beta_b);
c.E = pi * m.f.ZE^2;
limits = [m.f.sHlim1, m.f.sFlim1; m.f.sHlim2, m.f.sFlim2];
[c.sHlim, c.sFlim] = deal(limits(i, 1), limits(i, 2));
G = gbd.arch.gearSteels();
k = find([G.sHlim] == c.sHlim & [G.sFlim] == c.sFlim, 1);
if isempty(k)                              % the ring: nitrided steel of quality MQ
    [c.heat, c.quality] = deal('nitride', 'MQ');
else
    [c.heat, c.quality] = deal('carburize', G(k).grade);
end
end
