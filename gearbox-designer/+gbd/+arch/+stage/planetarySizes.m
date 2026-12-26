function [stages, tried, seen, gears] = planetarySizes(sets, Ts, ns, in, n_lo)
%PLANETARYSIZES Smallest module of many planetary stages.
%   stages = gbd.arch.stage.planetarySizes(sets, Ts, ns, in)
%   stages = gbd.arch.stage.planetarySizes(sets, Ts, ns, in, n_lo)
%
%   sets are tooth-count sets, Ts [N·m] and ns [rpm] the torque and the speed of the sun: one
%   number for all sets or one for each. stages{k} is what gbd.arch.stage.planetarySize gives for
%   set k alone, [] when no module passes.
%
%   The search does the work in three steps:
%     1. The rating formulas of the gears and of the planet bearing for all sets and all modules
%        in one array (mayPass). A module that fails here by more than a rounding error is left
%        out.
%     2. gbd.arch.stage.planetStage decides about the modules that are left, from the smallest on.
%     3. The rollers of all stages of step 2 are rated at once (gbd.arch.stage.rollerLives). A set
%        whose rollers fail goes back to step 2 with its next module.
%   The stages of step 2 of the last searches are kept. The search of a design is repeated when
%   the temperatures of its planets are known: only step 3 changes then.
%   With plain planet bearings step 1 looks at the gears and at the mean pressure of the bearing, and
%   gbd.arch.stage.plainPlanetarySize sizes each set from the modules that are left.
%   tried, for the tests: sets x modules, true where step 2 was needed. seen has the stages of step 2 in
%   the same places, those that came to step 3 with the lives of their rollers, and [] elsewhere. gears has the
%   margin of the gears from step 1 in the same places: the least of their safeties over its limit, to a
%   rounding error, or NaN where the formulas have no real value (with roller bearings only).

K = numel(sets);
stages = cell(1, K);
if K == 0
    [tried, seen] = deal(false(0, numel(in.modules)), cell(0, numel(in.modules)));
    return
end
[Ts, ns] = deal(Ts .* ones(1, K), ns .* ones(1, K));
if nargin < 5 || isempty(n_lo)
    n_lo = ns;
end
n_lo = n_lo .* ones(1, K);
M = in.modules;
seen = cell(K, numel(M));
if gbd.arch.stage.isPlain(in)
    life = arrayfun(@(t, n) gbd.arch.stage.planetLife(t.zs, t.zp, t.zr, t.N, n, in), sets, ns);
    tried = mayPass(sets, Ts, in, M, ns, life, false);
    own = in;
    for k = find(any(tried, 2)).'
        own.modules = M(tried(k, :));
        stages{k} = gbd.arch.stage.plainPlanetarySize(sets(k), Ts(k), ns(k), own, n_lo(k));
    end
    return
end

persistent old
if isempty(old)
    old = {};
end
KEPT = 4;
key = {sets, Ts, ns, rmfield(in, intersect(fieldnames(in), {'roller', 'sized'}))};
m = struct('key', {key}, 'may', [], 'gears', [], 'life', [], 'stage', {cell(K, numel(M))});
known = find(cellfun(@(o) isequaln(o.key, key), old), 1);
if ~isempty(known)
    m = old{known};
    old(known) = [];
else
    m.life = arrayfun(@(t, n) gbd.arch.stage.planetLife(t.zs, t.zp, t.zr, t.N, n, in), sets, ns);
    [m.may, m.gears] = mayPass(sets, Ts, in, M, ns, m.life, true);
end
gears = m.gears;
tried = false(size(m.may));
at = zeros(1, K);                           % the module each set stands at
open = 1:K;
while ~isempty(open)
    ready = false(size(open));
    for j = 1:numel(open)
        k = open(j);
        for i = at(k) + find(m.may(k, at(k) + 1:end))
            if isempty(m.stage{k, i})
                m.stage{k, i} = rated(sets(k), M(i), Ts(k), ns(k), in, m.life(k));
            end
            [tried(k, i), seen{k, i}] = deal(true, m.stage{k, i});
            if m.stage{k, i}.gears_ok && m.stage{k, i}.bearing_ok
                at(k) = i;
                ready(j) = true;
                break
            end
        end
    end
    open = open(ready);
    here = sub2ind(size(seen), open, at(open));
    found = m.stage(here);
    if isfield(in, 'roller')
        found = gbd.arch.stage.rollerLives(found, sets(open), in);
        seen(here) = found;
    end
    good = cellfun(@(s) s.bearing_ok, found);
    stages(open(good)) = found(good);
    open = open(~good);
end
if K > 1                                    % one stage alone is quickly rated again
    old = [{m}, old(1:min(end, KEPT - 1))];
end
end

function s = rated(t, m, Ts, ns, in, life)
b = ceil(in.psi2 * min(t.zs * m, t.zp * m));
s = gbd.arch.stage.planetStage(t.zs, t.zp, t.zr, t.N, m, b, Ts, ns, in, life);
end

function [may, gears] = mayPass(sets, Ts, in, m, ns, life, rollers)
% Sets x modules: false where a check of planetStage surely fails. The formulas are those of
% planet_stage, gear_geometry, iso6336_lite and planet_bearing for straight teeth. A check
% nearer to its limit than 1e-9 counts as passed: planetStage decides then. So does a set whose
% single pair of teeth in contact has no real place. rollers: false for plain planet bearings, of which only
% the mean pressure is checked here. gears: the margin of the gears (planetarySizes).
col = @(f) reshape([sets.(f)], [], 1);
[zs, zp, zr, N, gap] = deal(col('zs'), col('zp'), col('zr'), col('N'), col('gap'));
[Ts, ns, m] = deal(Ts(:), ns(:), m(:).');
may = m .* gap >= in.post_gap_min;
[~, k] = ismember(N, in.N_list);
kg = reshape(in.Kgam(k), [], 1);
b = ceil(in.psi2 * min(zs * m, zp * m));
[ds, dp] = deal(zs * m, zp * m);
n_c = ns ./ (1 + zr ./ zs);
n_p = (ns - n_c) .* zs ./ zp;
Tp = Ts ./ N .* zp ./ zs;                   % torque of the planet at one mesh
at = deg2rad(in.alpha_n);
Z = vertcat(life.Z) ./ vertcat(life.Zfull);  % sun, planet, ring
Y = vertcat(life.Y) ./ vertcat(life.Yfull);

% Sun and planet: gear 1 is the smaller one
[z1, z2] = deal(min(zs, zp), max(zs, zp));
sun = zs <= zp;                             % the sun is gear 1
T1 = Ts ./ N;
T1(~sun) = Tp(~sun);
f = in.f;
real = true(size(may));
YM = [f.YM1, f.YM2] .* ones(numel(sets), 2);
YM(sun, 2) = in.YM_planet;
YM(~sun, 1) = in.YM_planet;
[Z1, Z2, Y1, Y2] = deal(Z(:, 1), Z(:, 2), Y(:, 1), Y(:, 2));
[Z1(~sun), Z2(~sun), Y1(~sun), Y2(~sun)] = deal(Z(~sun, 2), Z(~sun, 1), Y(~sun, 2), Y(~sun, 1));
still = @(name) in.([name '_static']) / f.(name);
[H, F] = rating(z1, z2, false, [f.sHlim1, f.sHlim2], [f.sFlim1, f.sFlim2], YM);
S_H = {min(H{1} .* Z1, H{2} .* Z2), min(H{1}, H{2}) * still('ZNT') / sqrt(in.K_over)};
S_F = {min(F{1} .* Y1, F{2} .* Y2), min(F{1}, F{2}) * still('YNT') / in.K_over};

% Planet and ring
T1 = Tp;
YM = [in.YM_planet, f.YM2] .* ones(numel(sets), 2);
[H, F] = rating(zp, zr, true, [f.sHlim1, in.ring_sHlim], [f.sFlim1, in.ring_sFlim], YM);
S_H(3:4) = {min(H{1} .* Z(:, 2), H{2} .* Z(:, 3)), ...
    min(H{1} * still('ZNT'), H{2} * in.ring_ZNT_static / f.ZNT) / sqrt(in.K_over)};
S_F(3:4) = {min(F{1} .* Y(:, 2), F{2} .* Y(:, 3)), ...
    min(F{1} * still('YNT'), F{2} * in.ring_YNT_static / f.YNT) / in.K_over};
gears = Inf(size(may));
for j = 1:4
    gears = min(gears, min(S_H{j} / in.SH_min, S_F{j} / in.SF_min));
    may = may & ~(S_H{j} < in.SH_min * (1 - 1e-9)) & ~(S_F{j} < in.SF_min * (1 - 1e-9));
end
gears(~real) = NaN;
D_or = dp - 2.5 * m - 2 * in.rim * m;
F_gear = 2 * (2000 * Ts ./ N .* kg ./ ds);
w = n_c * 2 * pi / 60;
if ~rollers
    % A plain bearing: its mean pressure with the largest pin the planet has room for. A smaller one has less
    % area and, with more steel in the planet, more load (gbd.arch.stage.plainPlanetarySize)
    opt = gbd.arch.stage.plainOptions(in);
    F_c = in.rho_steel * pi / 4 * (dp.^2 - D_or.^2) .* b .* ((ds + dp) / 2) / 1000 .* w.^2;
    F = max(hypot(F_gear, F_c), hypot(in.K_over * F_gear, in.overspeed^2 * F_c));
    may = may & ~(opt.p_lim_MPa * D_or .* in.brg_Lw_ratio .* b ./ F < 1 - 1e-9);
    return
end

% The rollers: their basic life over the mission and their static safety
D_w = in.brg_Dw_ratio * D_or;
D_pw = D_or - D_w;
number = floor(pi * D_pw ./ (in.brg_pitch * D_w) * (1 + 1e-9));
L_w = in.brg_Lw_ratio * b;
C = 1.1 * 88 * L_w.^(7 / 9) .* number.^(3 / 4) .* D_w.^(29 / 27);
C0 = 44 * (1 - D_w ./ D_pw) .* number .* L_w .* D_w;
mass = in.rho_steel * pi / 4 * (dp.^2 - D_or.^2) .* b + number * in.rho_steel * pi / 4 .* D_w.^2 .* L_w;
F_c = mass .* ((ds + dp) / 2) / 1000 .* w.^2;
damage = 0;
for j = 1:size(in.mission, 1)
    P = hypot(F_gear * in.mission(j, 2), F_c);
    damage = damage + in.mission(j, 1) ./ ((C ./ P).^(10 / 3) * 1e6 ./ (60 * n_p));
end
s0 = C0 ./ hypot(F_gear * in.K_over, F_c * in.overspeed^2);
may = may & ~(1 ./ damage < gbd.arch.stage.leastL10(in) * (1 - 1e-9)) & ~(s0 < in.s0_min * (1 - 1e-9));

    function [H, F] = rating(z1, z2, internal, sH, sF, YM)
        % The safety of the flanks (H) and of the roots (F) of both gears at the torque T1
        side = 1 - 2 * internal;            % the ring lies outside
        [d1, d2] = deal(z1 * m, z2 * m);
        [db1, db2, da1, da2] = deal(d1 * cos(at), d2 * cos(at), d1 + 2 * m, d2 + side * 2 * m);
        a = (d2 + side * d1) / 2;
        path = positive((da1 / 2).^2 - (db1 / 2).^2) + side * positive((da2 / 2).^2 - (db2 / 2).^2) - side * a * sin(at);
        eps = path ./ (pi * m * cos(at));
        u = z2 ./ z1;
        Ft = 2000 * T1 ./ d1;
        sigma_H = sqrt(2 / (cos(at)^2 * tan(at))) * f.ZE * positive((4 - eps) / 3) .* ...
            sqrt(Ft ./ (d1 .* b) .* (u + side) ./ u) .* sqrt(f.KA * kg * f.Kv * f.KHb * f.KHa);
        pair = {1, 1};
        if ~internal
            [t1, t2] = deal(positive(da1.^2 ./ db1.^2 - 1), positive(da2.^2 ./ db2.^2 - 1));
            pair = {inner(t1, t2, z1, z2), inner(t2, t1, z2, z1)};
        end
        H = {sH(1) * f.ZNT * f.ZLvR ./ (pair{1} .* sigma_H), sH(2) * f.ZNT * f.ZLvR ./ (pair{2} .* sigma_H)};
        slim = b ./ (2.25 * m);
        K_F = f.KA * kg * f.Kv .* f.KHb.^(slim.^2 ./ (1 + slim + slim.^2)) * f.KHa;
        z = z2;
        z(:) = z2 * ~internal + 400 * internal;
        stress = @(z) Ft ./ (b .* m) .* (3.47 + 13.2 ./ z) .* (0.25 + 0.75 ./ eps) .* K_F;
        F = {2 * sF(1) * f.YNT * YM(:, 1) ./ stress(z1), 2 * sF(2) * f.YNT * YM(:, 2) ./ stress(z)};
        real = real & ~isnan(H{1} + H{2} + F{1} + F{2});

        function Z = inner(t1, t2, z1, z2)
            % From the pitch point to the inner point of single contact of the gear with t1
            Z = max(tan(at) ./ positive((t1 - 2 * pi ./ z1) .* (t2 - (eps - 1) * 2 * pi ./ z2)), 1);
            Z(isnan(eps) | t1 < 2 * pi ./ z1) = NaN;
        end
    end
end

function x = positive(x)
% The root, NaN where there is no real one.
x(x < 0) = NaN;
x = sqrt(x);
end
