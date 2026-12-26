function [mass, D_h] = ringMass(in, d_r, m, b)
%RINGMASS The mass [kg] and the outer diameter [mm] of a ring gear.
%   [mass, D_h] = gbd.arch.stage.ringMass(in, d_r, m, b): legacy rgb_mass('ring', ...), whose rim is
%   3.5 modules thick, or with in.ring_rim, the rim the user gives [modules] (input ring_rim_m,
%   gbd.arch.baseInputs), the ring with that rim. d_r is the pitch diameter, m the module and b the
%   face width [mm].

[mass, D_h] = rgb_mass('ring', in, d_r, m, b);
if isfield(in, 'ring_rim')
    D = d_r + 2.5 * m + 2 * in.ring_rim * m;
    bore = d_r - 2 * m;
    mass = mass * (D^2 - bore^2) / (D_h^2 - bore^2);
    D_h = D;
end
end
