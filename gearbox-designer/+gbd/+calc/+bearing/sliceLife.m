function L = sliceLife(b, q)
%SLICELIFE The life of a cylindrical roller bearing whose rings are tilted, by ISO 16281:2025.
%   L = gbd.calc.bearing.sliceLife(b, q) cuts every roller into slices, finds the load of each
%   slice at each place of the roller and adds up the life of all slices.
%   b and q may be struct arrays of the same size: many bearings, each with its own running
%   conditions, are calculated at once, and L is a struct array of that size too. Each bearing gets
%   the result it gets alone.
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
%     ft                  optional: what the heat leaves of the rating, one number or one for each
%                         load (gbd.calc.bearing.heatFactor)
%     a_steel             optional: the life factor of the steel (gbd.calc.bearing.steel); it counts in
%                         L_nm together with a_ISO (gbd.calc.bearing.steelLife), never in L_10r
%   Fields of L:
%     L10r_h              basic reference rating life [h], Formulae (29), (30)
%     Lnm_h               modified reference rating life for 90 % reliability [h], (33), (34);
%                         a_steel L10r_h without a kappa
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
AT_ONCE = 256;                              % bearings in one array; more would not fit the cache
none = cell(size(b));
L = struct('L10r_step', none, 'Lnm_step', none, 'L10r_h', none, 'Lnm_h', none, 'shift', none, ...
    'q_max', none, 'rollers', none, 'ok', none);
alike = [floor(reshape([b.Z], [], 1) / 2), reshape(cellfun(@numel, {q.F}), [], 1), ...
    reshape(strcmp({b.load_on}, 'inner'), [], 1)];
[~, ~, alike] = unique(alike, 'rows');      % as many rollers and loads, the same ring at rest
for j = 1:max([alike; 0])
    k = find(alike == j);
    for from = 1:AT_ONCE:numel(k)
        now = k(from:min(end, from + AT_ONCE - 1));
        L(now) = lives(b(now), q(now), L(now));
    end
end
end

function L = lives(b, q, L)
% The arrays are slices x rollers x loads x bearings.
N_S = 40;                                   % slices; the standard asks for 30 at least
K = numel(b);
P = numel(q(1).F);
[D_w, D_pw, Z, L_w, C, C_u] = deal(one({b.D_w}), one({b.D_pw}), one({b.Z}), one({b.L_w}), one({b.C}), one({b.C_u}));
r = D_w ./ D_pw;
c = 1.038 * ((1 - r) ./ (1 + r)).^(143 / 108);
Q_i = C ./ (0.83 * 0.378 * Z) .* (1 + c.^4.5).^(2 / 9);
Q_e = C ./ (0.83 * 0.364 * Z) .* (1 + c.^-4.5).^(2 / 9);
q_i = Q_i * N_S^(-7 / 9);
q_e = Q_e * N_S^(-7 / 9);

x = ((1:N_S)' - 0.5) / N_S .* L_w - L_w / 2;        % the middle of each slice
cut = gbd.calc.bearing.endRelief(D_w, L_w, x);
if isfield(q, 'relief')
    cut(:, :, :, ~[q.relief]) = 0;
end
j = 0:floor(b(1).Z / 2);                    % the other half is its mirror image
w = repmat(2 * ones(size(j)), 1, 1, 1, K);
w(1, 1, 1, :) = 1;
w(1, end, 1, mod(Z(:), 2) == 0) = 1;
cosj = cos(2 * pi * j ./ Z);
F = max(each({q.F}, P), 1);                 % a load below 1 N counts as 1 N
slope = tan(each({q.tilt}, P));
free = x .* (slope .* cosj) - 2 * cut - one({q.gap}) / 2;     % what a slice nears without a shift
k_s = 35948 * L_w.^(8 / 9) / N_S;
[load, shift, ok] = balance(F, free, cosj, w, k_s);
edge = 1 - 0.01 ./ log(1.985 * abs(x) ./ L_w);
p = load .* edge;

if strcmp(b(1).load_on, 'inner')
    e = [4.5, 4];
else
    e = [4, 4.5];
end
m_i = (sum(w .* p.^e(1), 2) ./ Z).^(1 / e(1));      % slice by slice, for each load
m_e = (sum(w .* p.^e(2), 2) ./ Z).^(1 / e(2));
damage = (m_i ./ q_i).^4.5 + (m_e ./ q_e).^4.5;
hours = 1e6 ./ (60 * one({q.n}));
L10r = sum(damage, 1).^(-8 / 9) .* hours;
steel = ones(1, 1, 1, numel(q));
if isfield(q, 'a_steel')
    steel = one({q.a_steel});
end
Lnm = L10r .* steel;
kappa = each({q.kappa}, P);
oiled = all(isfinite(kappa), 3);
if any(oiled)
    s = (1.038 * q_i ./ q_e).^4.5;
    P_s = 0.323 * Z * N_S .* ((m_i.^4.5 + s .* m_e.^4.5) ./ (1 + s)).^(2 / 9);
    a = gbd.calc.bearing.aiso('roller', kappa, one({q.e_C}) .* C_u ./ max(P_s, realmin));
    a = gbd.calc.bearing.steelLife(a, steel);
    m = sum(a.^(-9 / 8) .* damage, 1).^(-8 / 9) .* hours;
    Lnm(:, :, :, oiled) = m(:, :, :, oiled);
end
L10r(~ok) = NaN;
Lnm(~ok) = NaN;
if isfield(q, 'ft')
    ft = each({q.ft}, P).^(10 / 3);
    [L10r, Lnm] = deal(L10r .* ft, Lnm .* ft);
end
share = each({q.share}, P);
share = share ./ sum(share, 3);
top = max(max(load, [], 1), [], 2);
R = struct('L10r_step', L10r, 'Lnm_step', Lnm, 'L10r_h', 1 ./ sum(share ./ L10r, 3), ...
    'Lnm_h', 1 ./ sum(share ./ Lnm, 3), 'shift', shift, 'q_max', top ./ (L_w / N_S), ...
    'rollers', sum(w .* any(load > 1e-9 * top, 1), 2), 'ok', all(ok, 3));
for f = {'L10r_step', 'Lnm_step', 'L10r_h', 'Lnm_h', 'shift', 'q_max'}
    R.(f{1}) = round(R.(f{1}), 10, 'significant');  % the last digits differ from processor to processor
end
for f = fieldnames(R)'
    v = num2cell(reshape(R.(f{1}), [], K), 1);
    if size(R.(f{1}), 3) > 1
        v = cellfun(@(y) y.', v, 'UniformOutput', false);
    end
    [L.(f{1})] = v{:};
end
end

function v = one(v)
% One number for each bearing.
v = reshape([v{:}], 1, 1, 1, []);
end

function v = each(v, P)
% One number for each load of each bearing, from one number or P of them.
n = cellfun(@numel, v);
if all(n == P) && all(cellfun(@isrow, v))
    v = reshape([v{:}], 1, 1, P, []);
    return
end
short = n < P;
v(short) = cellfun(@(y) repmat(y, 1, P), v(short), 'UniformOutput', false);
v = reshape(cell2mat(cellfun(@(y) reshape(y, [], 1), v, 'UniformOutput', false)), 1, 1, P, []);
end

function [load, shift, ok] = balance(F, free, cosj, w, k_s)
% The shift of the shaft at which the slices together carry F, by Newton's method: the force
% grows with the shift almost in a straight line, so a start above the answer comes down to it
% in a few steps. A bearing in balance leaves the arrays, so it makes the steps it makes alone.
[load, rest] = deal(zeros(size(free)), zeros(size(F)));
shift = max(-min(free(:, 1, :, :), [], 1), 0) + (F ./ (k_s * size(free, 1))).^0.9;
on = 1:size(F, 4);
[d, F0] = deal(shift, F);
for step = 1:60
    near = max(free + d .* cosj, 0);
    root = near.^(1 / 9);
    now = k_s .* root .* near;
    off = sum(sum(now, 1) .* (w .* cosj), 2) - F;
    [load(:, :, :, on), rest(:, :, :, on)] = deal(now, off);
    left = reshape(~all(abs(off) <= 1e-9 * F, 3), 1, []);
    if ~any(left)
        break
    end
    slope = 10 / 9 * k_s .* sum(sum(root, 1) .* (w .* cosj.^2), 2);
    d = d - off ./ slope;
    if ~all(left)
        [F, free, cosj] = deal(F(:, :, :, left), free(:, :, :, left), cosj(:, :, :, left));
        [w, k_s, d, on] = deal(w(:, :, :, left), k_s(:, :, :, left), d(:, :, :, left), on(left));
    end
    shift(:, :, :, on) = d;
end
ok = abs(rest) <= 1e-6 * F0;
end
