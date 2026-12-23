function a = shaftAllowance(prop, in)
%SHAFTALLOWANCE What a sized propeller shaft still stands of the data that is not known.
%   a = gbd.arch.layout.shaftAllowance(prop, in) for the propeller shaft prop
%   (gbd.arch.layout.propShaft or gearPropShaft) and its legacy-form inputs in:
%     M_1P_max   the largest 1P moment with which its fatigue safety is still nf_min at its
%                diameter, the other loads as they are [N·m]; 0 when there is none
%     cg_max_mm  the farthest the propeller's centre of gravity may lie from the flange so
%                that the critical speed of the shaft keeps its margin [mm]: in.prop_overhang
%                is taken as the gearbox's own part, from the outer bearing to the flange
%                (its value while the centre of gravity is not known); at most 2000 mm
%   Fatigue (legacy shaft_check): 1/n_f = σ_a/S_e + σ_m/S_ut with σ_a proportional to the
%   bending moment, so the moment at n_f = nf_min is M_alt (1/nf_min − σ_m/S_ut) S_e/σ_a.
%   The propeller's own moment is that of its weight and the 1P moment; a gear on the
%   shaft takes half of it at its section (gearPropShaft).

sh = prop.sh;
M = prop.M_alt * (1 / in.nf_min - sh.sigma_m / in.shaft_su) * sh.S_e / sh.sigma_a;
if isfield(prop, 'gear')
    M = min(M, 2 * (M - hypot(prop.gear.M1, prop.gear.M2)));
end
a.M_1P_max = max(0, M - in.m_prop * in.g * in.prop_overhang / 1e3);

n_lim = in.ncr_margin * in.n_cont_max * in.n_prop;
[lo, hi] = deal(0, 2000);
if speed(prop, in, hi) >= n_lim
    lo = hi;
end
while hi - lo > 0.01                        % the critical speed falls with the distance
    x = (lo + hi) / 2;
    if speed(prop, in, x) >= n_lim
        lo = x;
    else
        hi = x;
    end
end
a.cg_max_mm = lo;
end

function n = speed(prop, in, cg)
% The critical speed [rpm] with the centre of gravity cg [mm] before the flange.
a = in.prop_overhang + cg;
n = critical_speed('overhung', prop.sh.d_o, prop.sh.d_i, in.prop_span, in.m_prop, a, in);
if isfield(prop, 'gear')
    I = pi / 64 * (prop.sh.d_o^4 - prop.sh.d_i^4);
    w = sqrt(48 * in.shaft_E * I / in.prop_span^3 * 1e3 / prop.gear.m);
    n = 1 / hypot(1 / n, 2 * pi / 60 / w);
end
end
