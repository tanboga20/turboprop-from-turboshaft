function H = st_khb(gi, defl_um, k, how)
%ST_KHB  Back-check of K_Hbeta of a mesh with a deflection of the 3-D models (step 3.5).
%   H = st_khb(gi, defl_um)
%   H = st_khb(gi, defl_um, k)          mesh k of gd_meshes (default 3, planet-ring; 1 = first stage)
%   H = st_khb(gi, defl_um, k, how)     how: 'fma' (default), 'tilt' or 'redesign'
%
%   gi = gd_inputs; defl_um = misalignment over the face width at maximum
%   continuous torque from a 3-D model: the ring seat twist of the case
%   (st_case3d), the slope of the first-stage bores (st_fscase3d) or the
%   pin tilt of the carrier (st_carrier3d, tangential over the 70 mm face).
%   The mesh is rated again at maximum continuous torque with K_gamma P99
%   (gd_rate, the tested step 2.4 tool, Method C).
%   'fma': the deflection is added in full to the manufacturing
%   misalignment f_ma (enters F_betax with the weight 0.5, at no load
%   factor).
%   'tilt' (planetary meshes, k = 2 or 3; defl_um = the whole 3-D pin
%   tilt): the carrier term of the elastic misalignment f_sh is taken from
%   the 3-D pin tilt instead of the step 2.4 beam model of the posts, so it
%   grows with the rating load F_m = F_t K_A K_gamma K_v like the beam term
%   did; the helix correction stays the drawn one, designed on the beam
%   model (gd_rate k_sh_corr). Sun-planet: k_sh = |k_twist - k_3D|, planet-
%   ring: k_sh = k_3D, as in gd_meshes.
%   'redesign': the same, with a helix correction re-designed on the 3-D
%   pin tilt (not the drawn design; for comparison).
%   Output H: how, f_ma [um], k_sh [um per N/mm], fsh [um], KHb, KFb, Kv,
%   sigma_H [MPa], S_H1, S_H2 (pitting, gear 1 and 2), S_F1, S_F2 (root),
%   each [before after]; Kgam (the P99 used).
%   Source: Phase 3 report, Section 3.5 ("K_Hbeta back-check").

if nargin < 3 || isempty(k), k = 3; end
if nargin < 4 || isempty(how), how = 'fma'; end
M = gd_meshes(gi);
ref = struct('KA', gi.KA, 'mode', 'ref', 'oil', gi.oil(1), 'ZNT10', gi.ZNT_ref, 'fpb_share', gi.fpb_share);
r0 = arrayfun(@(k) gd_rate(setfield(M(k), 'Kgam', 1), M(k).T1, M(k).n1, ref), 2:3);
ls = gd_loadshare(M(2), M(3), M(2).Ts, r0(1).c_ga * M(2).g.b, r0(2).c_ga * M(3).g.b, gi);
m3 = M(k);
if k > 1, m3.Kgam = ls.Kgam_p99; end
a = gd_rate(m3, m3.T1, m3.n1, ref);
m3b = m3;
switch how
    case 'fma'
        m3b.f_ma = m3.f_ma + defl_um;
    case {'tilt', 'redesign'}
        assert(k > 1, 'st_khb: the pin tilt applies to the planetary meshes (k = 2, 3)');
        Ftb = 2000 * m3.T1 / m3.g.d1 / m3.g.b;       % N/mm, nominal line load at maximum continuous torque
        k3d = defl_um * cos(m3.g.alpha_wt) / Ftb;     % um per N/mm along the line of action (as k_carrier)
        if k == 2
            m3b.k_sh = abs(m3.k_twist - k3d);
        else
            m3b.k_sh = k3d;
        end
        if strcmp(how, 'tilt'), m3b.k_sh_corr = m3.k_sh; end     % the drawn correction of step 2.4
    otherwise
        error('st_khb: unknown method %s', how);
end
b = gd_rate(m3b, m3b.T1, m3b.n1, ref);
H = struct('how', how, 'f_ma', [m3.f_ma m3b.f_ma], 'k_sh', [m3.k_sh m3b.k_sh], 'fsh', [a.fsh b.fsh], ...
           'KHb', [a.KHb b.KHb], 'KFb', [a.KFb b.KFb], 'Kv', [a.Kv b.Kv], 'sigma_H', [a.sigma_H1 b.sigma_H1], ...
           'S_H1', [a.S_H1 b.S_H1], 'S_H2', [a.S_H2 b.S_H2], 'S_F1', [a.S_F1 b.S_F1], 'S_F2', [a.S_F2 b.S_F2], ...
           'Kgam', m3.Kgam);
end
