function [s, top] = shaft(loads, T, n, in)
%SHAFT A shaft of the accessory train that carries several gears: diameter and critical speed.
%   s = gbd.agb.shaft(loads, T, n, in)
%   [s, top] = gbd.agb.shaft(loads, T, n, in)
%
%   loads   a struct with the fields
%             L       distance between the two bearings [mm]
%             F       the gear meshes at the rated torque (gbd.agb.shaftLoads)
%             discs   the gears as discs: struct array with x [mm] and m [kg]
%             F_lim   optional: the meshes at the static torque, such as with one
%                     accessory jammed at the breaking torque of its neck; K_over times F
%                     when left out
%             d_min   optional: least outer diameter [mm], such as the d_hub of a quill
%   T       [N·m] the largest torque in the shaft, or [T T_lim] with the static one; T_lim
%           is K_over T when left out
%   n       speed [rpm]
%   in      the inputs of the design (gbd.arch.baseInputs): steel, notch factors and safeties
%           of the shafts of the reduction gearbox
%
%   The diameters 10, 12, 15 and 17 mm, the small bores of the bearing catalogue, are tried
%   with legacy shaft_check, then those from 20 mm on in the steps of size_shaft: fatigue
%   with the rated loads, no yield and no fracture with the static ones. The axial forces of
%   the gears count by magnitude, since each loads a part of the shaft. The first bending
%   critical speed takes every disc at its place and the shaft's own mass
%   (gbd.calc.shaft.critical) and adds them by Dunkerley's formula, 1/n^2 = sum(1/n_k^2).
%   With one gear midway and d_min 20 the shaft is that of gbd.arch.layout.gearShaft.
%
%   s has the fields
%     sh           shaft_check at the diameter found (d_o, d_i, n_f, n_yield, n_ult, ...)
%     T, T_lim     torques [N·m]
%     M, M_lim     largest bending moments [N·m]
%     F_a, F_a_lim sum of the axial forces by magnitude [N]
%     Fr, Fr0      1x2: radial loads of the bearings at 0 and L, rated and static [N]
%     Fa, Fa0      axial load left for one of them, rated and static [N]
%     n, L         speed [rpm] and span [mm]
%     n_cr, ncr_ok critical speed [rpm], and whether it keeps the margin of the design
%                  (n_cr >= ncr_margin n_cont_max n)
%     lines        gbd.agb.shaftLoads at the rated torque
%   gbd.agb.bearings takes s as its loads. s is [] when no diameter up to shaft_d_max is
%   strong enough; top is then shaft_check at that diameter, else [].

T_lim = in.K_over * T(1);
if numel(T) > 1
    T_lim = T(2);
end
r = gbd.agb.shaftLoads(loads.L, loads.F);
if isfield(loads, 'F_lim')
    r0 = gbd.agb.shaftLoads(loads.L, loads.F_lim);
    F_a_lim = sum(abs([loads.F_lim.Fa]));
else
    r0 = struct('M_max', in.K_over * r.M_max, 'Fr', in.K_over * r.Fr, 'Fa', in.K_over * r.Fa);
    F_a_lim = in.K_over * sum(abs([loads.F.Fa]));
end
F_a = sum(abs([loads.F.Fa]));
section = {T(1), r.M_max, F_a, T_lim, r0.M_max, F_a_lim};

d_min = 0;
if isfield(loads, 'd_min')
    d_min = loads.d_min;
end
[sh, top] = smallest(d_min, section, in);
s = [];
if isempty(sh)
    return
end

% critical speed: the shaft alone, then each disc at its place
mat = struct('E', in.shaft_E, 'rho', in.rho_steel);
[~, ~, n_shaft] = gbd.calc.shaft.critical('simply_supported', sh.d_o, sh.d_i, loads.L, 0, [], [], mat);
flex = 1 / n_shaft^2;
for d = reshape(loads.discs, 1, [])
    [~, n_disc] = gbd.calc.shaft.critical('simply_supported', sh.d_o, sh.d_i, loads.L, d.m, [], d.x, mat);
    flex = flex + 1 / n_disc^2;
end
n_cr = 1 / sqrt(flex);
s = struct('sh', sh, 'T', T(1), 'T_lim', T_lim, 'M', r.M_max, 'M_lim', r0.M_max, 'F_a', F_a, ...
    'F_a_lim', F_a_lim, 'Fr', r.Fr, 'Fr0', r0.Fr, 'Fa', r.Fa, 'Fa0', r0.Fa, 'n', n, 'L', loads.L, ...
    'n_cr', n_cr, 'ncr_ok', n_cr >= in.ncr_margin * in.n_cont_max * n, 'lines', r);
end

function [sh, top] = smallest(d_min, section, in)
% The smallest section from d_min on that passes shaft_check, [] when none does; top is
% then the check of the largest one.
top = [];
for d = [10 12 15 17]
    if d >= d_min
        sh = shaft_check(d, in.shaft_bore * d, section{:}, in);
        if sh.ok
            return
        end
    end
end
d0 = in.shaft_d0_stage1 + in.shaft_step * ceil(max(d_min - in.shaft_d0_stage1, 0) / in.shaft_step);
sh = size_shaft(section{:}, d0, in);
if isempty(sh)
    top = shaft_check(in.shaft_d_max, in.shaft_bore * in.shaft_d_max, section{:}, in);
end
end
