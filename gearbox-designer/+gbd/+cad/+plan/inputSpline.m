function [z0, L, sized] = inputSpline(part, in, sh, z0, z1)
%INPUTSPLINE The spline at the engine end of the input shaft, long enough for its torque.
%   [z0, L, sized] = gbd.cad.plan.inputSpline(part, in, sh, z0, z1): the shaft sh (d_o, d_i) of
%   the part with the id part starts at z0 and has room for the spline up to z1 [mm]. in are the
%   inputs of the run in the form of the sizing functions. The spline is as long as the diameter (assumption of
%   the app: a plain proportion) or as the room, and never shorter than the torque at limit load
%   asks for (gbd.cad.plan.plainSpline). Where the room is too short for that, the shaft starts
%   further back: z0 and L [mm] are its start and the length of the spline. sized is the record of
%   the change for the list of sizes (gbd.size.record), empty where the proportion is enough.

T_lim = in.K_over * in.T_PT;
usual = max(1, min(sh.d_o, z1 - z0));
need = gbd.cad.plan.plainSpline(T_lim, sh.d_o, sh.d_i, in.shaft_sy);
L = max(usual, need.L);
sized = gbd.size.record();
if L > usual
    was = gbd.cad.plan.plainSpline(T_lim, sh.d_o, sh.d_i, in.shaft_sy, usual);
    sized = gbd.size.record('spline_length', part, 'mm', [usual, L], 'spline', [was.p, need.p, need.p_all]);
end
z0 = min(z0, z1 - L);
end
