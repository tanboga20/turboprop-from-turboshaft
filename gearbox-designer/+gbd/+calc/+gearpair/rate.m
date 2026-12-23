function r = rate(G, T1, n1, f, root)
%RATE Forces, stresses and safety factors of a gear pair with profile shift.
%   r = gbd.calc.gearpair.rate(G, T1, n1, f, root) rates the pair of geometry G
%   (gbd.calc.gearpair.geometry) under the torque T1 [N·m] and speed n1 [rpm] of gear 1
%   with the factor struct f of legacy iso6336_lite (KA Kv KHb KHa Kgam ZNT YNT ZLvR ZE
%   sHlim1 sFlim1 sHlim2 sFlim2 YM1 YM2; optional ZNT2, YNT2, fZCa and YX). root names the
%   tooth root method:
%     'design'  the design's tooth form and stress correction factor Y_FS = 3.47 +
%               13.2/z_n with Y_eps, which leaves the profile shift out;
%     'iso_b'   Method B of ISO 6336-3:2019 (gbd.calc.gearpair.rootFormB; G then carries
%               the tool's basic rack as G.hfP and G.rhofP, in modules). The ring of an
%               internal pair keeps the design's approach.
%
%   With 'design' r has the fields of iso6336_lite in its order (Ft Fr Fa v Z_H Z_eps
%   Z_beta Z_B Z_D sigma_H S_H1 S_H2 S_H K_Fbeta Y_eps Y_beta Y_FS1 Y_FS2 sigma_F1
%   sigma_F2 S_F1 S_F2) and follows its steps with one change: the working transverse
%   pressure angle alpha_wt of G takes the place of alpha_t where the pair works off its
%   reference centre distance:
%     Fr = Ft sin(alpha_wt)/cos(alpha_t), the radial force Ft_w tan(alpha_wt) on the
%       working pitch circle (Ft = 2000 T1/d1, ISO 6336-1:2019, (1); d_w of ISO
%       21771-1:2024, (67)); Fa = Ft tan(beta) = Ft_w tan(beta_w) (ISO 21771-1:2024,
%       (71))
%     Z_H = sqrt(2 cos(beta_b) cos(alpha_wt)/(cos(alpha_t)^2 sin(alpha_wt)))
%       (ISO 6336-2:2019, (16))
%     M1, M2 with tan(alpha_wt) and the tip diameters of G (ISO 6336-2:2019, (17),
%       (18)); helical pairs with eps_beta >= 1 take sqrt(f_ZCa) (19), 0 < eps_beta < 1
%       interpolate. In an internal pair Z_D = 1 (ISO 6336-2:2019, 6.3) and Z_B = 1, the
%       design's assumption for the pinion (iso6336_lite does the same).
%     K_Fbeta with the tooth depth h = (d_a - d_f)/2 of the deeper tooth and b/h at
%       least 3 (ISO 6336-1:2019, (72)); iso6336_lite takes 2.25 mn and no bound.
%   With 'iso_b' the fields up to K_Fbeta are the same, then Y_beta, eps_alphan, f_eps,
%   for each gear k s_Fnk rho_Fk h_Fek alpha_Fenk q_sk Lk Y_Fk Y_Sk (rootFormB; NaN for
%   the ring), Y_eps and Y_FS2 (the ring's, by the design's approach; NaN in an external
%   pair), Y_B, Y_DT, sigma_F1, sigma_F2, S_F1, S_F2:
%     sigma_F = Ft/(b mn) Y_F Y_S Y_beta Y_B Y_DT K_A K_gamma K_v K_Fbeta K_Falpha
%       (ISO 6336-3:2019, (3), (4)); no Y_eps, the 2019 edition's f_eps is in Y_F;
%       K_Falpha = K_Halpha, as the design takes it
%     Y_B = 1 and Y_DT = 1, the app's assumption: a solid rim, s_R/h_t at least 1.2
%       (ISO 6336-3:2019, (68)), and Y_DT = 1 of (72) (eps_alphan at most 2.05 or an ISO
%       tolerance class above 4; below it Y_DT would only lower the stress)
%   Both methods: Y_beta = (1 - eps_beta beta/120 deg)/cos(beta)^3 with eps_beta at most
%   1 and beta at most 30 deg (ISO 6336-3:2019, (66), (67)), and S_F = sigma_Flim Y_ST
%   Y_NT Y_M Y_deltarelT Y_RrelT Y_X/sigma_F with Y_ST = 2 (ISO 6336-3:2019, (5)), the
%   two relative factors 1, the design's assumption, and the size factor Y_X of the
%   optional field f.YX (gbd.calc.gearpair.compute gives gbd.calc.shared.sizeFactor for
%   the rated check, 1 for the static one), 1 when f has none.
%   At zero shift on the standard rack (h = 2.25 mn) with b/h of at least 3, alpha_wt is
%   alpha_t and the 'design' rating equals iso6336_lite(gear_geometry(...)) to rounding.
%   A square root of a negative number (a contact ratio or a single pair factor outside
%   its relation) gives NaN, never a complex number.
%   Error gbd:calc:gearpair:root for a root method other than 'design' and 'iso_b' (a
%   programming error).

if ~any(strcmp(root, {'design', 'iso_b'}))
    error('gbd:calc:gearpair:root', ...
        'The tooth root method ''%s'' is not known; ''design'' and ''iso_b'' are.', root);
end

% forces and pitch line velocity
u = G.z2 / G.z1;
Ft = 2000 * T1 / G.d1;
Fr = Ft * sin(G.alpha_wt) / cos(G.alpha_t);
Fa = Ft * tan(G.beta);
v = pi * G.d1 * n1 / 60000;

% zone, helix and contact ratio factors
Z_H = root2(2 * cos(G.beta_b) * cos(G.alpha_wt) / (cos(G.alpha_t)^2 * sin(G.alpha_wt)));
Z_beta = 1 / sqrt(cos(G.beta));
if G.eps_beta < 1
    Z_eps = root2((4 - G.eps_alpha) / 3 * (1 - G.eps_beta) + G.eps_beta / G.eps_alpha);
else
    Z_eps = root2(1 / G.eps_alpha);
end

% the curvatures add in an external pair and subtract in an internal one
if G.internal
    ratio_term = (u - 1) / u;
else
    ratio_term = (u + 1) / u;
end

% contact stress and pitting safety
sigma_H = Z_H * f.ZE * Z_eps * Z_beta * root2(Ft / (G.d1 * G.b) * ratio_term) ...
    * sqrt(f.KA * f.Kgam * f.Kv * f.KHb * f.KHa);
ZNT2 = f.ZNT;
YNT2 = f.YNT;
if isfield(f, 'ZNT2')
    ZNT2 = f.ZNT2;
end
if isfield(f, 'YNT2')
    YNT2 = f.YNT2;
end
f_ZCa = 1;
if isfield(f, 'fZCa')
    f_ZCa = f.fZCa;
end
[Z_B, Z_D] = singlePairFactors(G, f_ZCa);
S_H1 = f.sHlim1 * f.ZNT * f.ZLvR / (Z_B * sigma_H);
S_H2 = f.sHlim2 * ZNT2 * f.ZLvR / (Z_D * sigma_H);
S_H = min(S_H1, S_H2);
if isnan(S_H1) || isnan(S_H2)
    S_H = NaN;
end

% face load factor for bending from K_Hbeta (ISO 6336-1:2019, (71), (72)): b/h the
% smaller of the two gears', so with the deeper tooth h = (d_a - d_f)/2, and at least 3
h = max(abs(G.da1 - G.df1), abs(G.df2 - G.da2)) / 2;
bh = max(G.b / h, 3);
N_F = bh^2 / (1 + bh + bh^2);
K_Fbeta = f.KHb ^ N_F;

% bending factors
Y_eps = 0.25 + 0.75 * cos(G.beta_b)^2 / G.eps_alpha;
beta_c = min(G.beta, deg2rad(30));
Y_beta = (1 - min(G.eps_beta, 1) * rad2deg(beta_c) / 120) / cos(beta_c)^3;
zn = @(z) z / (cos(G.beta_b)^2 * cos(G.beta));
Y_FSring = 3.47 + 13.2 / zn(400);               % the ring as a gear of 400 teeth
K_F = f.KA * f.Kgam * f.Kv * K_Fbeta * f.KHa;
F0 = Ft / (G.b * G.mn);

head = struct('Ft', Ft, 'Fr', Fr, 'Fa', Fa, 'v', v, 'Z_H', Z_H, 'Z_eps', Z_eps, ...
    'Z_beta', Z_beta, 'Z_B', Z_B, 'Z_D', Z_D, 'sigma_H', sigma_H, ...
    'S_H1', S_H1, 'S_H2', S_H2, 'S_H', S_H, 'K_Fbeta', K_Fbeta);
if strcmp(root, 'design')
    Y_FS1 = 3.47 + 13.2 / zn(G.z1);
    if G.internal
        Y_FS2 = Y_FSring;
    else
        Y_FS2 = 3.47 + 13.2 / zn(G.z2);
    end
    sigma_F1 = F0 * Y_FS1 * Y_eps * Y_beta * K_F;
    sigma_F2 = F0 * Y_FS2 * Y_eps * Y_beta * K_F;
    tail = struct('Y_eps', Y_eps, 'Y_beta', Y_beta, 'Y_FS1', Y_FS1, 'Y_FS2', Y_FS2);
else
    % Method B for every external gear; the ring keeps the design's approach
    Y_B = 1;
    Y_DT = 1;
    B1 = gbd.calc.gearpair.rootFormB(G, 1);
    sigma_F1 = F0 * B1.Y_F * B1.Y_S * Y_beta * Y_B * Y_DT * K_F;
    if G.internal
        B2 = structfun(@(x) NaN, B1, 'UniformOutput', false);
        Y_FS2 = Y_FSring;
        sigma_F2 = F0 * Y_FS2 * Y_eps * Y_beta * K_F;
    else
        B2 = gbd.calc.gearpair.rootFormB(G, 2);
        Y_eps = NaN;
        Y_FS2 = NaN;
        sigma_F2 = F0 * B2.Y_F * B2.Y_S * Y_beta * Y_B * Y_DT * K_F;
    end
    tail = struct('Y_beta', Y_beta, 'eps_alphan', B1.eps_alphan, 'f_eps', B1.f_eps);
    for k = 1:2
        B = B1;
        if k == 2
            B = B2;
        end
        for name = {'s_Fn', 'rho_F', 'h_Fe', 'alpha_Fen', 'q_s', 'L', 'Y_F', 'Y_S'}
            tail.(sprintf('%s%d', name{1}, k)) = B.(name{1});
        end
    end
    tail.Y_eps = Y_eps;
    tail.Y_FS2 = Y_FS2;
    tail.Y_B = Y_B;
    tail.Y_DT = Y_DT;
end

% bending safeties (Y_ST = 2, ISO 6336-3:2019, (5); the relative factors 1; the size
% factor f.YX when given, else 1)
Y_X = 1;
if isfield(f, 'YX')
    Y_X = f.YX;
end
S_F1 = 2 * f.sFlim1 * f.YNT * f.YM1 * Y_X / sigma_F1;
S_F2 = 2 * f.sFlim2 * YNT2 * f.YM2 * Y_X / sigma_F2;
r = head;
for name = reshape(fieldnames(tail), 1, [])
    r.(name{1}) = tail.(name{1});
end
r.sigma_F1 = sigma_F1;
r.sigma_F2 = sigma_F2;
r.S_F1 = S_F1;
r.S_F2 = S_F2;
end

function [Z_B, Z_D] = singlePairFactors(G, f_ZCa)
% Single pair tooth contact factors of ISO 6336-2:2019, 6.3, with the working pressure
% angle: M_1 and M_2 at the inner points of single pair contact (17), (18), or 1 where
% they are smaller, for spur pairs; sqrt(f_ZCa) (19) for helical pairs with
% eps_beta >= 1; between the two for 0 < eps_beta < 1; 1 for an internal pair.
if G.internal
    Z_B = 1;
    Z_D = 1;
    return
end
if G.eps_beta >= 1
    Z_B = sqrt(f_ZCa);
    Z_D = Z_B;
    return
end
t1 = root2(G.da1^2 / G.db1^2 - 1);
t2 = root2(G.da2^2 / G.db2^2 - 1);
M_1 = tan(G.alpha_wt) / root2((t1 - 2 * pi / G.z1) * (t2 - (G.eps_alpha - 1) * 2 * pi / G.z2));
M_2 = tan(G.alpha_wt) / root2((t2 - 2 * pi / G.z2) * (t1 - (G.eps_alpha - 1) * 2 * pi / G.z1));
Z_B = atLeastOne(M_1) + G.eps_beta * (sqrt(f_ZCa) - atLeastOne(M_1));
Z_D = atLeastOne(M_2) + G.eps_beta * (sqrt(f_ZCa) - atLeastOne(M_2));
end

function y = atLeastOne(M)
% max(M, 1), keeping NaN (max would drop it).
y = max(M, 1);
if isnan(M)
    y = NaN;
end
end

function y = root2(x)
% The square root of x, NaN for x below zero (no complex result).
y = NaN;
if x >= 0
    y = sqrt(x);
end
end
