function X = splitShafts(in, u, s1, s2, a, top, oil)
%SPLITSHAFTS The smallest shafts of a design of M3 with its two stages given, for arrays.
%   X = gbd.goal.splitShafts(in, u, s1, s2, a, top, oil)
%
%   in are the sizing inputs of M3 and u the ratio of the first stage of one tooth set,
%   or a column with that of each row of the other arrays.
%   s1 and s2 are its stages as gbd.goal.bound takes them: a [mm], b [mm] and Ft, the
%   tangential force of one mesh [N], arrays that expand against each other. a and
%   top are an offset of the axes the design cannot be below and one it cannot be above
%   [mm], and oil a struct with nu, the viscosity
%   [mm²/s], and share, the load of the losses as a share of the design torque; [] leaves
%   the losses out. X has the fields
%     d_in, d_mid, d_prop   the outer diameters [mm]; Inf when none is enough
%     d_most                the largest the input shaft can have with an offset up to top [mm]
%     loss                  what the bearings of the input shaft and of both idler shafts
%                           lose [W]; 0 without oil
%     y                     how far the input or an idler shaft bends at least [mm], with the
%                           loads gbd.arch.parts gives them (one mesh force on an idler)
%     M_in, M_mid, M_prop   the least bending moments of the input and the idler shafts and what the
%                           gear adds to that of the propeller shaft [N·m]
%
%   The loads are those of gbd.arch.m3.build: the two meshes of the input pinion add up to
%   2 cos(alpha) times one of them, those of the output gear to 2 cos(beta) times, and the
%   forces on an idler meet at the angle gamma. Both cosines only grow with the offset. The
%   bending of the idler first rises and then falls with gamma, which grows with the offset,
%   so the smaller of its two end values is a bound. The strength rules
%   are those of shaft_check, solved for the bending moment each diameter carries.

t = tan(deg2rad(in.alpha_n));               % spur teeth: the separating force
F = @(s) s.Ft * sqrt(1 + t^2);
turn = @(p, q, r) min(max((p.^2 + q.^2 - r.^2) ./ (2 * p .* q), -1), 1);
d = in.shaft_d0_stage1 : in.shaft_step : in.shaft_d_max;

room = carried(in, d, in.T_PT);
R_in = abs(turn(s1.a, a, s2.a)) .* F(s1);   % each of its two bearings
L = s1.b + in.span1_extra;
X.M_in = R_in .* L / 2 / 1e3;
X.d_in = smallest(d, room, X.M_in);
thick = smallest(d, room, abs(turn(s1.a, top, s2.a)) .* F(s1) .* L / 2 / 1e3);
X.d_most = thick;
X.y = bending(in, thick, 2 * R_in, L);

two = 2 * atan(t);
meets = @(e) -cos(acos(turn(s1.a, s2.a, e)) + two);     % 1 where both bend the same way
[m1, m2] = deal(meets(a), meets(top));
most = max(m1, m2);
most(acos(turn(s1.a, s2.a, a)) <= pi - two & acos(turn(s1.a, s2.a, top)) >= pi - two) = 1;
L = s1.b + s2.b + 20 + in.span1_extra;
x2 = (in.span1_extra + s1.b) / 2;
x3 = (in.span1_extra + s2.b) / 2;           % from the other bearing
sum2 = @(p, q, meet) sqrt(max((p .* F(s1)).^2 + (q .* F(s2)).^2 + 2 * p .* q .* F(s1) .* F(s2) .* meet, 0));
M = @(meet) max(sum2(x2 .* (L - x2) ./ L, x2 .* x3 ./ L, meet), sum2(x2 .* x3 ./ L, x3 .* (L - x3) ./ L, meet)) / 1e3;
room = carried(in, d, in.T_PT * u / 2);
X.M_mid = M(min(m1, m2));
X.d_mid = smallest(d, room, X.M_mid);
X.y = max(X.y, bending(in, smallest(d, room, M(most)), max(F(s1), F(s2)), L));

[M_alt, M_lim] = gbd.arch.layout.propMoments(in);
d_p = in.shaft_d0_prop : in.shaft_step : in.shaft_d_max;
[fatigue, limit] = carried(in, d_p, in.T_prop, in.thrust);
room = min(fatigue - M_alt / 2, (limit - M_lim / 2) / in.K_over);
room(M_alt > fatigue | M_lim > limit) = -Inf;
X.M_prop = abs(turn(s2.a, a, s1.a)) .* F(s2) * in.prop_span / 2 / 1e3;
X.d_prop = smallest(d_p, room, X.M_prop);

X.loss = 0;
if ~isempty(oil)
    X.loss = bearingLosses(in, X.d_in, in.n_PT, R_in, 0, oil) ...
        + 2 * bearingLosses(in, X.d_mid, in.n_PT ./ u, sum2(1, 1, min(m1, m2)) / 2, 0, oil);
end
end

function [fatigue, limit] = carried(in, d, T, Fa)
% The bending moment [N·m] a shaft of each diameter d carries beside the torque T and the
% axial force Fa: fatigue the alternating one at the design torque, limit the one at the
% torque K_over T. With one output the smaller of the two, that at the design torque.
if nargin < 4
    Fa = 0;
end
A = pi / 4 * d.^2 * (1 - in.shaft_bore^2);
W = pi / 32 * d.^3 * (1 - in.shaft_bore^4);
k_b = 1.51 * d.^(-0.157);
k_b(d <= 51) = 1.24 * d(d <= 51).^(-0.107);
S_e = min(0.5 * in.shaft_su, 700) * in.ka * k_b * in.ke;
tau = T * 1e3 ./ (2 * W);
sigma_m = sqrt((Fa ./ A).^2 + 3 * (in.Kfs * tau).^2);
fatigue = W .* S_e / (1e3 * in.Kf) .* (1 / in.nf_min - sigma_m / in.shaft_su);
S = min(in.shaft_sy, in.shaft_su / in.ult_factor);
left = S^2 - 3 * (in.K_over * tau).^2;
limit = W / 1e3 .* (sqrt(max(left, 0)) - Fa ./ A);
[fatigue(fatigue < 0), limit(left < 0 | limit < 0)] = deal(-Inf);
if nargout < 2
    fatigue = min(fatigue, limit / in.K_over);
end
end

function x = smallest(d, room, M)
% The first of the diameters d whose room [N·m] is at least M; Inf when none is. room is one row for
% all of M, or a row for each element of the column M.
if size(room, 1) > 1
    [there, k] = max(cummax(room, 2) * (1 + 1e-9) >= M, [], 2);
    x = reshape(d(k), [], 1);
    x(~there) = Inf;
    return
end
[room, k] = unique(cummax(room * (1 + 1e-9)));
k(isinf(room)) = [];
room(isinf(room)) = [];
d = [d(k), Inf];
x = reshape(d(discretize(M, [-realmax, reshape(room, 1, []), Inf], 'IncludedEdge', 'right')), size(M));
end
