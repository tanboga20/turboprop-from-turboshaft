function [b, q, c] = rollerCase(s, t, in)
%ROLLERCASE The roller planet bearing of a stage as gbd.calc.bearing.sliceLife takes it.
%   [b, q, c] = gbd.arch.stage.rollerCase(s, t, in) for a stage s (legacy planet_stage, roller
%   planet bearings), its tooth set t and the inputs in of the search (gbd.arch.baseInputs).
%   b and q are the bearing and its running conditions. c says where they come from:
%     play_um     [smallest, largest] clearance of the finished parts [µm]. The smallest one is
%                 an input (in.roller.play_um). Where the design ran before, in.roller.tight_K
%                 asks for more, by the size of the bearing (gbd.size.planetPlay). The largest
%                 is wider by the tolerances tol_um of
%                 the pin and of the planet bore, IT4 each (ISO 286-1): what the rings of
%                 bearings of class P5 are ground to
%     hot_um      [smallest, largest] clearance while it runs: the planet is dT warmer than its
%                 pin and widens by alpha D_or dT
%     dT          that difference, 5 K: gbd.therm.states gives 1 to 5 K in the T700, T56 and
%                 CT7-9 designs, the most at take-off
%     wind_up     the tilt of the pin when the torque winds up the carrier [rad], at the take-off
%                 torque: 1.7 times that of beams between rigid plates
%                 (gbd.calc.carrierfea.windUp). Finite elements gave 1.46, 1.73 and 1.55 times
%                 the beams in the T700, T56 and CT7-9 designs, because the plates bend too
%     share       the part of it that the bearing takes. The planet stands between two springs:
%                 its two meshes hold it parallel to the sun and the ring, the bearing holds it
%                 parallel to the pin. Both springs grow with the cube of the width, so the part
%                 hardly changes from design to design: 0.58 to 0.69 in the T700, T56 and CT7-9
%                 designs (SliceLifeTest), 0.7 here
%     case        the tilt that comes from the housing [rad], an input (in.roller.tilt_mrad)
%     tilt        tilt in the bearing at the take-off torque, share wind_up + case [rad]
%     oil         viscosity of the oil at 40 and 100 °C [mm²/s]
%     T_C, nu, nu1   temperature of the bearing [°C], one for the life or a row with one per step
%                 of the mission, viscosity of the oil there and the one the speed asks for
%                 [mm²/s]
%   The life takes the largest running clearance: fewer rollers carry then. The part of the tilt
%   from the carrier falls with the torque of each step of the mission, the other one stays. The
%   teeth of the design have no helix correction against the wind-up; with one, the bearing
%   would see less tilt.

persistent oil
if isempty(oil)
    oil = gbd.calc.defaults(gbd.calc.bearing.spec());
end
g = s.brg;
r = in.roller;
c.tol_um = [tolerance(g.d_pin), tolerance(g.D_or)];
if isfield(r, 'tight_K') && r.tight_K > 0
    r.play_um = gbd.size.planetPlay(g.D_or, r.tight_K, r.play_um);
end
c.play_um = r.play_um + [0, sum(c.tol_um)];
c.dT = 5;
c.hot_um = c.play_um + 1000 * 12.5e-6 * g.D_or * c.dT;
c.wind_up = 1.7 * gbd.calc.carrierfea.windUp(struct('N', t.N, 'zs', t.zs, 'zp', t.zp, 'm', s.m, 'b', s.b, ...
    'd_pin', g.d_pin, 'F', g.F_gear));
c.share = 0.7;
c.case = r.tilt_mrad / 1000;
c.tilt = c.share * c.wind_up + c.case;
c.T_C = r.T_C;
c.oil = [oil.nu40_cSt, oil.nu100_cSt];
c.nu = gbd.calc.shared.walther(oil.nu40_cSt, oil.nu100_cSt, r.T_C);
c.nu1 = gbd.calc.bearing.ratedViscosity(s.n_p_rel, g.D_pw);
tau = in.mission(:, 2).';
b = struct('D_w', g.D_w, 'D_pw', g.D_pw, 'Z', g.Z, 'L_w', g.L_w, 'C', g.C, ...
    'C_u', gbd.calc.bearing.cuEstimate('roller', g.C0, g.D_pw), 'load_on', 'inner');
q = struct('F', hypot(tau * g.F_gear, g.F_c), 'share', in.mission(:, 1).', 'n', s.n_p_rel, ...
    'tilt', c.share * c.wind_up * tau + c.case, 'gap', c.hot_um(2) / 1000, 'kappa', c.nu / c.nu1, ...
    'e_C', gbd.calc.bearing.contamination(r.clean, g.D_pw));
end

function t = tolerance(D)
% IT4 at the diameter D [µm], kept for each size asked for: the search asks often.
persistent T
if isempty(T)
    T = containers.Map('KeyType', 'double', 'ValueType', 'double');
end
D = round(D, 3);
if ~isKey(T, D)
    T(D) = gbd.std.iso286.it(D, 'IT4');
end
t = T(D);
end
