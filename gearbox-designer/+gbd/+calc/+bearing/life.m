function r = life(b, L)
%LIFE The rating life, modified life and static safety of one rolling bearing.
%   r = gbd.calc.bearing.life(b, L) evaluates the bearing b under the loads and
%   requirements L.
%     b   type ('deep_groove', 'cyl_roller', 'angular_40' or 'four_point', a type of
%         gbd.calc.bearing.factors().types), C, C0 and Pu (the fatigue load limit C_u)
%         [N], f0 [-] (deep groove only), d and D [mm], n_lim [rpm] (not used here)
%     L   spectrum (rows [t F_r F_a] of the duty: time share, the shares adding up to
%         1, and loads [N]), n [rpm], Fr0 and Fa0 [N] (the static loads), kos (the
%         overspeed factor), L10req [h], s0min, a1 (life modification factor for
%         reliability), ec (contamination factor e_C), nu [mm²/s] (the oil's viscosity at
%         its operating temperature, one number or a column with one per step)
%     ft  (optional) what the heat leaves of the rating C at each step (column, or one number for
%         all), gbd.calc.bearing.heatFactor; 1 without it. The step counts as ft^-p times as long,
%         which is the same as the rating ft C
%     a_steel   (optional) the life factor of the steel, gbd.calc.bearing.steel; 1 without it
%     enough    (optional) a life [h]: a bearing whose Lnm_h is shorter or not known is not followed slice by slice,
%         so Lnmr_h, which is only asked for the shorter of the two, is NaN
%   r has the fields, in this order:
%     P        dynamic equivalent load of each step, P = X F_r + Y F_a [N] (column)
%     X, Y, e  the load factors and the limit e of Fa/Fr of each step (columns): X1, Y1
%              for Fa/Fr <= e, X2, Y2 above it, from the type's row of factors().types;
%              for a deep groove bearing e and Y by linear interpolation in f0 Fa/C0 of
%              factors().xy (its first or last row beyond its ends) and X2 = 0.56
%     P_eq     (Σ t P^p)^(1/p) [N], p the type's life exponent
%     L10      (C/P_eq)^p [10^6 revolutions] (ISO 281:2007, (4), (16))
%     L10h     L10 10^6/(60 n) [h]
%     nu1      the reference viscosity at n and D_pw = (d + D)/2 [mm²/s]
%              (gbd.calc.bearing.ratedViscosity)
%     kappa    nu/nu1 (ISO 281:2007, (27)), the smallest one of the steps with a load
%     x        e_C C_u/P of each step (column); 0 for e_C = 0, whatever C_u is, so L_nm
%              is exact there without it
%     aISO     a_ISO of each step (gbd.calc.bearing.aiso; column)
%     a1       L.a1
%     Lnm_h    the modified rating life [h], the Palmgren–Miner sum of the steps:
%              1/L_nm = Σ t_j/L_nm,j with L_nm,j = a1 a_j (C/P_j)^p 10^6/(60 n), a_j being
%              a_ISO,j with the steel (gbd.calc.bearing.steelLife), a_ISO,j itself for a_steel = 1
%              (ISO 281:2007, (23) for each step); a step without load does no damage
%     P0       the static equivalent load at the static loads, the greater of
%              X0 F_r0 + Y0 F_a0 and F_r0 (ISO 76:2006, (5), (6), (13), (14)) [N]
%     s0       C0/P0 (ISO 76:2006, (19))
%     C_req    P_eq (L10req 60 n/(10^6 a_steel))^(1/p): the dynamic rating that gives L10req [N]
%     C0_req   s0min P0: the static rating that gives s0min [N]
%     DN       d n kos [mm·rpm]
%     n_need   n kos [rpm]
%     L10r_h, Lnmr_h   the life of a cylindrical roller bearing by ISO 16281:2025 [h], when L
%              gives its running clearance: L.gap [mm], L.tilt_load, the tilt of the shaft in
%              the bearing at the largest radial load, which falls with the load, and
%              L.tilt_case, the tilt that stays the same at every load [rad]. L10r_h is the
%              basic one, Lnmr_h the one with a1 and the oil; NaN without a clearance. The
%              rollers are estimated from C0 (gbd.calc.bearing.rollerSize)
%     slice    {b, q}, the bearing and its running conditions behind them
%              (gbd.calc.bearing.sliceLife), {} without
%     a_steel  the factor of the steel
%   C_req, C0_req and DN are the design's relations (bearing_req): the design's
%   duty of one of its bearings gives its stored P_eq, C_req and DN again; its C0_req for
%   a roller, and 0.58 times its C0_req for a four-point bearing, which the design sizes
%   with P0 = F_a. An input that is NaN gives NaN where it enters.
%   Error gbd:calc:bearing:type for a type the factor table does not hold (a programming
%   error).

F = gbd.calc.bearing.factors();
if isfield(F.types_of, char(b.type))
    ty = F.types_of.(char(b.type));
else
    error('gbd:calc:bearing:type', 'life: no load factors for the bearing type ''%s''.', char(string(b.type)));
end
p = ty.p;
t = L.spectrum(:, 1);
Fr = L.spectrum(:, 2);
Fa = L.spectrum(:, 3);
k = numel(t);
w = t;                                  % the shares of the time as the life counts them
if isfield(L, 'ft')
    w = t .* L.ft(:).^-p;
end
a_steel = 1;
if isfield(L, 'a_steel')
    a_steel = L.a_steel;
end

% the load factors of each step
if ty.type == "deep_groove"
    xy = F.xy;
    q = b.f0 .* Fa ./ b.C0;
    q(q < xy.f0FaC0(1)) = xy.f0FaC0(1);
    q(q > xy.f0FaC0(end)) = xy.f0FaC0(end);
    e = interp1(xy.f0FaC0, xy.e, q);
    Yhigh = interp1(xy.f0FaC0, xy.Y, q);
else
    e = repmat(ty.e, k, 1);
    Yhigh = repmat(ty.Y2, k, 1);
end
high = Fa ./ Fr > e;
X = repmat(ty.X1, k, 1);
Y = repmat(ty.Y1, k, 1);
X(high) = ty.X2;
Y(high) = Yhigh(high);
if ty.type == "deep_groove"
    % no factors without the table's e (C0 or f0 not known)
    X(isnan(e)) = NaN;
    Y(isnan(e)) = NaN;
end
P = X .* Fr + Y .* Fa;

% rating life
P_eq = sum(t .* P.^p)^(1 / p);
P_hot = sum(w .* P.^p)^(1 / p);         % what the heat makes of it
L10 = (b.C / P_hot)^p;
L10h = L10 * 1e6 / (60 * L.n);

% modified rating life, step by step
nu1 = gbd.calc.bearing.ratedViscosity(L.n, (b.d + b.D) / 2);
kappa_j = L.nu(:) / nu1 .* ones(k, 1);
on = P > 0 & t > 0;
kappa = min(kappa_j(on), [], 'includenan');
if isempty(kappa)
    kappa = min(kappa_j, [], 'includenan');
end
x = L.ec * b.Pu ./ P;
if L.ec == 0
    x(P > 0) = 0;
end
aISO = arrayfun(@(q, u) gbd.calc.bearing.aiso(char(ty.kind), q, u), kappa_j, x);
Lnm_j = L.a1 .* gbd.calc.bearing.steelLife(aISO, a_steel) .* (b.C ./ P).^p * 1e6 / (60 * L.n);
damage = w ./ Lnm_j;
damage(P == 0 | t == 0) = 0;
Lnm_h = 1 / sum(damage);

% static safety and the design's requirements
P0 = ty.X0 * L.Fr0 + ty.Y0 * L.Fa0;
if P0 < L.Fr0
    % not max(): a static load that is NaN stays NaN
    P0 = L.Fr0;
end
s0 = b.C0 / P0;
C_req = P_hot * (L.L10req * 60 * L.n / 1e6 / a_steel)^(1 / p);
C0_req = L.s0min * P0;
DN = b.d * L.n * L.kos;
n_need = L.n * L.kos;

% tilt, clearance and the length of the rollers
[L10r_h, Lnmr_h] = deal(NaN);
slice = {};
if ty.type == "cyl_roller" && isfield(L, 'gap') && ~isempty(L.gap) && any(on) && ~any(isnan([b.C, b.C0, b.D])) ...
        && ~(isfield(L, 'enough') && ~(Lnm_h >= L.enough))
    s = gbd.calc.bearing.rollerSize(b.d, b.D, b.C, b.C0);
    s.C_u = b.Pu;
    q = struct('F', P(on).', 'share', w(on).', 'n', L.n, ...
        'tilt', L.tilt_load * P(on).' / max(P) + L.tilt_case, 'rest', L.tilt_case, 'gap', L.gap, ...
        'kappa', kappa_j(on).', 'e_C', L.ec, 'a_steel', a_steel);
    if isscalar(L.nu)
        q.kappa = kappa;
    end
    if isnan(b.Pu) && L.ec == 0
        s.C_u = 0;
    end
    m = gbd.calc.bearing.sliceLife(s, q);
    L10r_h = m.L10r_h / sum(w(on));
    if ~isnan(kappa)                    % sliceLife takes NaN as "without the oil"
        Lnmr_h = L.a1 * m.Lnm_h / sum(w(on));
    end
    slice = {s, q};
end

r = struct('P', P, 'X', X, 'Y', Y, 'e', e, 'P_eq', P_eq, 'L10', L10, 'L10h', L10h, ...
    'nu1', nu1, 'kappa', kappa, 'x', x, 'aISO', aISO, 'a1', L.a1, 'Lnm_h', Lnm_h, 'P0', P0, ...
    's0', s0, 'C_req', C_req, 'C0_req', C0_req, 'DN', DN, 'n_need', n_need, ...
    'L10r_h', L10r_h, 'Lnmr_h', Lnmr_h, 'slice', {slice}, 'a_steel', a_steel);
end
