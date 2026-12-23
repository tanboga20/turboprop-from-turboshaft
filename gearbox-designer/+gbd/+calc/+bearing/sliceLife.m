function L = sliceLife(b, q)
%SLICELIFE The life of a cylindrical roller bearing whose rings are tilted, by ISO 16281:2025.
%   L = gbd.calc.bearing.sliceLife(b, q) cuts every roller into slices, finds the load of each
%   slice at each place of the roller and adds up the life of all slices.
%   b, the bearing [mm, N]:
%     D_w, D_pw, Z, L_w   diameter of the rollers, their pitch diameter, number, length in contact
%     C, C_u              dynamic rating and fatigue load limit
%     load_on             the ring that stands still to the load: 'inner' (a planet on its pin) or
%                         'outer' (a shaft that turns under a load that stands still)
%   q, the running conditions:
%     F, share            the loads of the mission [N] and their shares of the time
%     n                   speed of one ring against the other [rpm]
%     tilt                angle between the axes of the rings, in the plane of the load [rad]; one
%                         number, or one for each load
%     gap                 radial clearance while it runs [mm]
%     kappa, e_C          viscosity ratio and contamination factor (ISO 281); a NaN kappa leaves
%                         the oil out
%     relief              optional: false for straight rollers, true otherwise
%   Fields of L:
%     L10r_h              basic reference rating life [h], Formulae (29), (30)
%     Lnm_h               modified reference rating life for 90 % reliability [h], (33), (34);
%                         equal to L10r_h without a kappa
%     L10r_step, Lnm_step   the same for each load alone
%     shift               how far the shaft moves under each load [mm]
%     q_max               the largest load of a slice over its width [N/mm], for each load
%     rollers             number of rollers that carry, for each load
%     ok                  false where no balance was found; the lives are NaN then
%
%   The steps, with the numbers of the formulas in ISO 16281:2025:
%     rating of a slice   (17) to (19), (23), (24): the rating of the bearing shared among the
%                         rollers and the slices
%     load of a slice     (42) to (46), (A.9) to (A.13): a slice is a spring of the stiffness of a
%                         steel line contact; clearance, tilt and end relief take from its approach
%     end relief          (B.7) for rollers up to 2.5 D_w long, (B.8), (B.9) for longer ones
%     edge stress         (C.4), written for relieved rollers with less than 4' of tilt
%     mean load           (25) to (28), life (29) to (34), a_ISO of ISO 281:2007 (34) to (36)
%   Left out: the bending of a thin ring under the teeth, the centrifugal force of the rollers.
%   The rollers stand where the standard puts them, one of them in the line of the load.

if ~isfield(q, 'kappa')
    error('gbd:calc:bearing:input', 'sliceLife: kappa is missing.');
end
N_S = 40;                                   % slices; the standard asks for 30 at least
r = b.D_w / b.D_pw;
c = 1.038 * ((1 - r) / (1 + r))^(143 / 108);
Q_i = b.C / (0.83 * 0.378 * b.Z) * (1 + c^4.5)^(2 / 9);
Q_e = b.C / (0.83 * 0.364 * b.Z) * (1 + c^-4.5)^(2 / 9);
q_i = Q_i * N_S^(-7 / 9);
q_e = Q_e * N_S^(-7 / 9);

x = ((1:N_S)' - 0.5) / N_S * b.L_w - b.L_w / 2;     % the middle of each slice
cut = gbd.calc.bearing.endRelief(b.D_w, b.L_w, x);
if isfield(q, 'relief') && ~q.relief
    cut(:) = 0;
end
j = 0:floor(b.Z / 2);                       % the other half is its mirror image
w = 2 * ones(size(j));
w(1) = 1;
if mod(b.Z, 2) == 0
    w(end) = 1;
end
cosj = cos(2 * pi * j / b.Z);
F = max(reshape(q.F, 1, 1, []), 1);          % a load below 1 N counts as 1 N
slope = reshape(tan(q.tilt), 1, 1, []) + zeros(size(F));
free = x .* (slope .* cosj) - 2 * cut - q.gap / 2;      % what a slice nears without a shift
k_s = 35948 * b.L_w^(8 / 9) / N_S;
[load, shift, ok] = balance(F, free, cosj, w, k_s);
edge = 1 - 0.01 ./ log(1.985 * abs(x) / b.L_w);
p = load .* edge;

if strcmp(b.load_on, 'inner')
    e = [4.5, 4];
else
    e = [4, 4.5];
end
m_i = (sum(w .* p.^e(1), 2) / b.Z).^(1 / e(1));     % slice by slice, for each load
m_e = (sum(w .* p.^e(2), 2) / b.Z).^(1 / e(2));
damage = (m_i / q_i).^4.5 + (m_e / q_e).^4.5;
hours = 1e6 / (60 * q.n);
L.L10r_step = reshape(sum(damage, 1).^(-8 / 9), 1, []) * hours;
L.Lnm_step = L.L10r_step;
if all(isfinite(q.kappa))
    s = (1.038 * q_i / q_e)^4.5;
    P_s = 0.323 * b.Z * N_S * ((m_i.^4.5 + s * m_e.^4.5) / (1 + s)).^(2 / 9);
    x = q.e_C * b.C_u ./ max(P_s, realmin);
    kappa = reshape(q.kappa, 1, []) .* ones(1, size(x, 3));
    a = x;
    for i = 1:numel(kappa)
        a(:, 1, i) = gbd.calc.bearing.aiso('roller', kappa(i), x(:, 1, i));
    end
    L.Lnm_step = reshape(sum(a.^(-9 / 8) .* damage, 1).^(-8 / 9), 1, []) * hours;
end
L.L10r_step(~ok) = NaN;
L.Lnm_step(~ok) = NaN;
share = reshape(q.share, 1, []) / sum(q.share);
L.L10r_h = 1 / sum(share ./ L.L10r_step);
L.Lnm_h = 1 / sum(share ./ L.Lnm_step);
L.shift = reshape(shift, 1, []);
L.q_max = reshape(max(max(load, [], 1), [], 2), 1, []) / (b.L_w / N_S);
L.rollers = reshape(sum(w .* any(load > 1e-9 * max(max(load, [], 1), [], 2), 1), 2), 1, []);
L.ok = all(ok);
for f = {'L10r_step', 'Lnm_step', 'L10r_h', 'Lnm_h', 'shift', 'q_max'}
    L.(f{1}) = round(L.(f{1}), 10, 'significant');  % the last digits differ from processor to processor
end
end

function [load, shift, ok] = balance(F, free, cosj, w, k_s)
% The shift of the shaft at which the slices together carry F, by Newton's method: the force
% grows with the shift almost in a straight line, so a start above the answer comes down to it
% in a few steps.
shift = max(-min(free(:, 1, :), [], 1), 0) + (F / (k_s * size(free, 1))).^0.9;
for step = 1:60
    near = max(free + shift .* cosj, 0);
    root = near.^(1 / 9);
    load = k_s * root .* near;
    rest = sum(sum(load, 1) .* (w .* cosj), 2) - F;
    if all(abs(rest) <= 1e-9 * F)
        break
    end
    slope = 10 / 9 * k_s * sum(sum(root, 1) .* (w .* cosj.^2), 2);
    shift = shift - rest ./ slope;
end
ok = reshape(abs(rest) <= 1e-6 * F, 1, []);
end
