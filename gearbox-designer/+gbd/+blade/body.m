function S = body(B, mat, rpm, R)
%BODY Mass, inertia and steady stress of a propeller's blades.
%   S = gbd.blade.body(B, mat, rpm, R) with the blade B, a row of data/blades/materials.csv
%   (table row or its id), the shaft speed and R, the result of gbd.blade.analyse at the
%   flight point whose air load bends the blade.
%     .mass one blade [kg], .cg its centre of gravity from the shaft axis [m], .Ip polar
%     moment of inertia of all the blades about the shaft axis [kg·m²], .massAll [kg],
%     .propeller twice the blades' mass: the whole propeller with its hub and pitch
%     mechanism (USAAMRDL TR-73-34B, PDF p. 59: about twice the blades, for metal; for
%     a composite blade an assumption) [kg],
%     .force centrifugal force at the root [N], .moment bending moment there [N·m],
%     .x .sigma steady stress over r/R [MPa], .sigmaMax .xMax the largest, .limit [lo hi] =
%     1/4 and 1/3 of the ultimate strength (USAAMRDL TR-73-34B, p. 225, PDF p. 251: what
%     practice allows for the steady part), .hollow true for a blade that is empty inside,
%     .ok sigmaMax below the lower one, never true for a hollow blade (below),
%     .shank its diameter [m], .root radius of the root [m], .activity the blade's activity factor.
%
%   Shape: the sections from the first station outwards, and a round shank from 0.10 R to
%   it (assumption) with the thickness of the first section, at least 0.032 D (the blade
%   5868-9, NACA TR 640, fig. 2, PDF p. 6). A hollow section keeps the share .share of its
%   area as a wall inside the outline. A composite blade has a steel sleeve as its shank,
%   a share .shank_share of the blade's mass; its stress is not judged.
%   The bending by thrust and torque is taken in full: the centrifugal force pulls a real
%   blade straight again and takes part of it away (safe side). Changing loads (1P, gusts,
%   vibration) are not in it.
%   The thin wall of a hollow blade also bends by itself, which a beam does not know. ANSYS found
%   1.26 times this stress at the root and 1.28 times at 0.39 R in one blade (5868-9 of hollow
%   steel, 3.048 m, 1000 rpm, 25°, 40.64 m/s; gbd.flow.package), and 240 MPa against 60 where the
%   shank turns into the section (0.18 R). The shape there is an assumption, but nothing shows that
%   a real one is better. So this stress can fail a hollow blade, it cannot pass one.

M = gbd.blade.data().materials;
if ~istable(mat)
    mat = M(M.id == string(mat), :);
end
om = rpm * pi / 30;
R0 = B.D / 2;
n = numel(B.r);
[A, Z, I] = deal(zeros(n, 1));
for k = 1:n
    [~, ~, G] = gbd.blade.outline(B.family, B.tc(k), B.cld(k));
    A(k) = G.A * B.c(k)^2;
    I(k) = G.I * B.c(k)^4;
    Z(k) = I(k) / (max(G.top, G.bottom) * B.c(k));
end
% per length: the wall, and in a composite the foam (176 kg/m³, the middle of the 5 to
% 17 lb/ft³ of TR-73-34B, PDF p. 268)
wall = 1 - (1 - mat.share)^2;                       % its share of the second moment of area
line = A * mat.rho * mat.share;
if mat.shank_share > 0
    line = line + A * (1 - mat.share) * 176;
end
S.shank = max(B.tc(1) * B.c(1), 0.032 * B.D);
S.root = 0.10 * R0;
rs = linspace(S.root, B.r(1), 13)';
As = pi / 4 * S.shank^2;
if mat.shank_share > 0
    sleeve = trapz(B.r, line) * mat.shank_share / (1 - mat.shank_share) / (B.r(1) - S.root);
    ls = sleeve + 0 * rs;
else
    ls = As * mat.rho * mat.share + 0 * rs;
end
r = [rs(1:end - 1); B.r(:)];
l = [ls(1:end - 1); line];
S.mass = trapz(r, l);
S.cg = trapz(r, l .* r) / S.mass;
S.massAll = S.mass * B.blades;
S.propeller = 2 * S.massAll;
S.Ip = trapz(r, l .* r.^2) * B.blades;
f = [zeros(12, 1); R.dT(:, 1) / B.blades];
t = [zeros(12, 1); R.dQ(:, 1) ./ B.r(:) / B.blades];
out = @(v) flipud(-cumtrapz(flipud(r), flipud(v))); % from r to the tip
F = om^2 * out(l .* r);
Mt = out(f .* r) - r .* out(f);                     % moments of thrust and of torque load
Mq = out(t .* r) - r .* out(t);
be = (B.beta(:) + R.turn(1)) * pi / 180;
flap = Mt(13:end) .* cos(be) + Mq(13:end) .* sin(be);
sig = F(13:end) ./ (A * mat.share) + abs(flap) ./ (Z * wall);
S.x = B.r(:) / R0;
if mat.shank_share == 0
    Zs = pi / 32 * S.shank^3 * wall;
    sig = [F(1:12) / (As * mat.share) + hypot(Mt(1:12), Mq(1:12)) / Zs; sig];
    S.x = r / R0;
end
S.sigma = sig / 1e6;
S.force = F(1);
S.moment = hypot(Mt(1), Mq(1));
in = S.x <= 0.9;                                    % the tip carries nothing
[S.sigmaMax, k] = max(S.sigma .* in);
S.xMax = S.x(k);
S.limit = mat.UTS * [1/4 1/3];
S.hollow = mat.share < 1 && mat.shank_share == 0;
S.ok = ~S.hollow && S.sigmaMax <= S.limit(1);
S.activity = gbd.blade.activity(B);
end
