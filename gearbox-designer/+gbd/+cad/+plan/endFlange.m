function F = endFlange(params, in, d_o, d_i)
%ENDFLANGE The propeller flange of a shaft at the loads of the run.
%   F = gbd.cad.plan.endFlange(params, in, d_o, d_i): gbd.cad.plan.propFlange for the shaft with
%   the diameters d_o and d_i [mm], params with the propeller (D_prop_m, prop_mass_kg,
%   prop_blades), in the inputs of the calculation. Drawing and mass estimate both ask here.

holds = @(d) gbd.cad.plan.flangeNose(in, d_o, d_i, d) == d;
F = gbd.cad.plan.propFlange(params, d_o, struct('T', in.K_over * in.T_prop, ...
    'M', gbd.arch.layout.limitMoment(in) + in.nz_gyro * in.m_prop * in.g * in.prop_overhang / 1000, ...
    'F', in.thrust, 'sy', in.shaft_sy, 'T0', in.T_prop, 'su', in.shaft_su, 'holds', holds));
end
