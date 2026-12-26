function b = leastWidth(z1, z2, mn, F, Fs, both1, both2, in, r, bound)
%LEASTWIDTH The narrowest width of spur gear pairs of the accessory train, for arrays of pairs.
%   b = gbd.agb.leastWidth(z1, z2, mn, F, Fs, both1, both2, in, r)
%   b = gbd.agb.leastWidth(..., true)
%
%   The same choice as gbd.agb.mesh makes for one pair without profile shift, written for
%   arrays of one size (or numbers): teeth z1, z2, module mn [mm], tangential force F at the
%   pitch circle [N] in the first load case and Fs in the static one, both1 and both2 true
%   for a gear whose teeth bend both ways, in the inputs of the design (gbd.arch.baseInputs),
%   r the rules (gbd.agb.rules). b [mm] is a whole number from width_min on, NaN where the
%   widest pair (width_max times the smaller pitch diameter) is too weak.
%     S_H goes with sqrt(b/F): b_H follows directly
%     S_F goes with b/(F K_Fbeta(b)): b_F is the first whole b that passes
%   The relations are those of gbd.calc.gearpair.rate at beta = 0, x = 0, root 'design'.
%   With the last argument true the single pair factors Z_B and Z_D are left at 1. With z2 the
%   most teeth a mate can have, b is then not wider than gear 1 beside any smaller mate: the
%   stress falls and the contact ratio grows with z2, but Z_B grows too.

f = in.f;
a = deg2rad(in.alpha_n);
d1 = z1 .* mn;
d2 = z2 .* mn;
[db1, db2] = deal(d1 * cos(a), d2 * cos(a));
t1 = sqrt(((d1 + 2 * mn) ./ db1).^2 - 1);
t2 = sqrt(((d2 + 2 * mn) ./ db2).^2 - 1);
eps_a = (z1 .* (t1 - tan(a)) + z2 .* (t2 - tan(a))) / (2 * pi);

% contact: S_H at 1 mm of width
Z2 = 2 / (cos(a) * sin(a)) * f.ZE^2 * (4 - eps_a) / 3;         % (Z_H Z_E Z_eps)^2
M1 = tan(a) ./ sqrt((t1 - 2 * pi ./ z1) .* (t2 - (eps_a - 1) * 2 * pi ./ z2));
M2 = tan(a) ./ sqrt((t2 - 2 * pi ./ z2) .* (t1 - (eps_a - 1) * 2 * pi ./ z1));
if nargin > 9 && bound
    [M1, M2] = deal(1);
end
K = f.KA * f.Kgam * f.Kv * f.KHa;
sigma2 = Z2 .* F .* (1 ./ d1 + 1 ./ d2) * K * f.KHb;
limit = min(f.sHlim1 ./ max(M1, 1), f.sHlim2 ./ max(M2, 1)) * f.ZNT * f.ZLvR;
k = Fs ./ F;
needH = max(max(in.SH_min, sqrt(1.5)), sqrt(k) * f.ZNT / in.ZNT_static);
b_H = (needH ./ limit).^2 .* sigma2;

% root: S_F = C b/K_Fbeta(b)
Y_eps = 0.25 + 0.75 ./ eps_a;
YM = @(own, both) own * (1 + (in.YM_planet - 1) * both);
C = min(f.sFlim1 * YM(f.YM1, both1) ./ (3.47 + 13.2 ./ z1), f.sFlim2 * YM(f.YM2, both2) ./ (3.47 + 13.2 ./ z2)) ...
    * 2 * f.YNT .* mn ./ (F .* Y_eps * K);
needF = max(max(in.SF_min, 1.5), k * f.YNT / in.YNT_static);
h = 2.25 * mn;
KF = @(b) f.KHb .^ (1 ./ (1 + 1 ./ max(b ./ h, 3) + 1 ./ max(b ./ h, 3).^2));
whole = @(x) ceil(x - 1e-9);
b = max(max(whole(b_H), r.width_min), whole(needF ./ C));
for j = 1:6                                 % K_Fbeta rises slowly with b: a few steps settle it
    b = max(b, whole(needF ./ C .* KF(b)));
end
b(~(b <= floor(r.width_max * min(d1, d2) + 1e-9))) = NaN;
end
