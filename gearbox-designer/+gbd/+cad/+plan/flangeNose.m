function nose = flangeNose(in, d_o, d_i, room)
%FLANGENOSE The outer diameter of the propeller shaft under its flange.
%   nose = gbd.cad.plan.flangeNose(in, d_o, d_i, room): in are the sizing inputs of the design,
%   d_o and d_i the diameters of the propeller shaft [mm] and room the largest shaft that a published
%   flange leaves room for inside its bolt heads [mm] (gbd.cad.plan.flangeRoom). nose is d_o where
%   that is small enough. Otherwise the shaft is turned down ahead of its bearing: nose is room in
%   whole millimetres when a shaft that thin carries the loads of the propeller with the bore d_i
%   (shaft_check with gbd.arch.layout.propMoments), and d_o when it does not.

nose = d_o;
d = floor(room + 1e-9);
if d_o <= room + 1e-9 || d <= d_i
    return
end
[M_alt, M_lim] = gbd.arch.layout.propMoments(in);
if shaft_check(d, d_i, in.T_prop, M_alt, in.thrust, in.K_over * in.T_prop, M_lim, in.thrust, in).ok
    nose = d;
end
end
