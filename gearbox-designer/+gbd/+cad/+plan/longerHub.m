function [more, sized] = longerHub(part, T_lim, sh, sy, L)
%LONGERHUB How much longer the hub of a part has to be for the spline that drives it.
%   [more, sized] = gbd.cad.plan.longerHub(part, T_lim, sh, sy, L): the part with the id part
%   sits with a spline of the length L [mm] on the shaft sh (d_o, d_i) of the yield strength sy
%   [MPa] and takes the torque T_lim [N m] at limit load. more [mm] is what its hub lacks, 0
%   where L is enough (gbd.cad.plan.plainSpline). sized is empty then, else the record of the
%   change for the list of sizes (gbd.size.record).

need = gbd.cad.plan.plainSpline(T_lim, sh.d_o, sh.d_i, sy);
more = max(0, need.L - L);
sized = gbd.size.record();
if more > 0
    was = gbd.cad.plan.plainSpline(T_lim, sh.d_o, sh.d_i, sy, L);
    sized = gbd.size.record('hub_length', part, 'mm', [L, need.L], 'spline', [was.p, need.p, need.p_all]);
end
end
