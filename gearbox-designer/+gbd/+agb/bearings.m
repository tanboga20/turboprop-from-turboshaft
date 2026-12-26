function b = bearings(R, n, d, req)
%BEARINGS The pair of catalogue bearings of an accessory shaft.
%   b = gbd.agb.bearings(R, n, d, req)
%
%   R     loads, a struct with Fr and Fr0 (1x2: radial load of the bearings at x = 0 and
%         x = L, rated and static [N]), Fa and Fa0 (axial load, rated and static [N]) and
%         psi (1x2: slope of the shaft in the bearings [rad], 0 when left out); an output of
%         gbd.agb.shaft
%   n, d  speed [rpm] and diameter [mm] of the shaft, the bore asked for
%   req   the inputs of the design (gbd.arch.baseInputs): L10_req [h], s0_min, overspeed,
%         DN_max [mm·rpm]; req.brg how the bearings run (gbd.agb.brgRun)
%
%   The bearing with the smaller radial load is a deep groove ball bearing and also takes
%   the axial load. The other is a cylindrical roller bearing, free to move along the shaft,
%   when its load is at least 0.02 of its dynamic rating C: below that the rollers slide
%   instead of rolling (the limit is an assumption of the app, the least load bearing makers
%   advise for roller bearings). A lighter load, or a bore without a roller bearing that
%   lasts, gets a second ball bearing. Of the bearings of a type that pass the lightest is
%   taken, those within their catalogue speed first. A bearing passes with
%     L10h = (C/P)^p 10^6/(60 n) >= L10_req,  s0 = C0/P0 >= s0_min,  d n overspeed <= DN_max
%   and when it also lasts L10_req in the hot oil with its dirt: L_nm by ISO 281, and for a
%   roller bearing L_nmr by ISO 16281 with the tilt and the clearance as well. The tilt of a
%   roller bearing stays within 4 minutes of arc. The functions are those of the bearings of
%   the reduction gearbox (gbd.calc.bearing.life, withTilt, contamination); the life with tilt
%   takes the longest to calculate, so only a bearing that passes everything else gets it, and
%   the first one that holds, from the lightest on, ends the search. Above the
%   catalogue speed of the bearing the limit of its best cage holds too (gbd.calc.bearing.speed,
%   from Timken, Aerospace Design Guide): of the two the lower one decides.
%
%   b has the fields
%     ok        true when both bearings were found
%     pair      'roller_ball', 'ball_ball' or ''
%     brg       1x2 struct array, the bearings at 0 and L: designation, type, d, D, B
%               [mm], C, C0 [N], mass [kg], n_lim [rpm], Fr, Fa, P [N], PC (P/C), L10h, Lnm,
%               Lnmr (NaN for a ball bearing) and life, the shortest of them [h], s0, psi (slope
%               of the shaft) and tilt (with that of the housing) [rad], locating (takes the
%               axial load), order ('' for the catalogue bearing, else the plainest cage that
%               stands the speed: 'brass', 'bronze' or 'steel'); empty when none was found
%     mass      of the pair [kg], NaN without one
%     L_ref_h   35000 h, the design life NASA CR-135192 (4.1.1.1) sets for every part of a
%               turboprop drive but turbine blades and controls: to compare L10h with, no
%               criterion
%     findings  gbd.calc.warn list: bearing_bore (the catalogue has no such bore),
%               bearing_life, bearing_static or bearing_dn (what the best bearing lacks),
%               bearing_fast (above the catalogue speed of a standard bearing: the cage to order)

T = gbd.calc.bearing.catalog();
b = struct('ok', false, 'pair', '', 'brg', [], 'mass', NaN, 'L_ref_h', 35000, 'findings', gbd.calc.warn());
balls = T(T.type == "deep_groove" & T.d == d, :);
if isempty(balls)
    bores = unique(T.d(T.type == "deep_groove"));
    b.findings = gbd.agb.finding('bearing_bore', '', 'warning', {d}, {min([bores(bores > d); max(bores)])});
    return
end
rollers = T(T.type == "cyl_roller" & T.d == d, :);
[~, heavy] = max(R.Fr);
light = 3 - heavy;
Fa = abs(R.Fa);
Fa0 = abs(R.Fa0);
psi = [0 0];
if isfield(R, 'psi')
    psi = R.psi;
end
run = gbd.agb.brgRun(req);

first = lightest(balls, R.Fr(light), Fa, R.Fr0(light), Fa0, psi(light), n, req, run);
first.locating = true;
pair = 'roller_ball';
second = lightest(rollers, R.Fr(heavy), 0, R.Fr0(heavy), 0, psi(heavy), n, req, run);
if isempty(second) || ~second.pass || second.PC < 0.02
    pair = 'ball_ball';
    second = lightest(balls, R.Fr(heavy), 0, R.Fr0(heavy), 0, psi(heavy), n, req, run);
end
for c = [first, second]
    if ~c.pass
        b.findings(end + 1) = lacking(c, d, n, req);
        return
    end
end
brg = rmfield([first, second], {'pass', 'fast', 'worst', 'DN_max'});
b.ok = true;
b.pair = pair;
b.brg = brg;
b.brg([light, heavy]) = brg;
b.mass = first.mass + second.mass;
q = [first, second];
q = q([q.fast]);
if ~isempty(q)                              % the better cage where both are too fast
    [~, k] = max(cellfun(@(c) find(strcmp(c, {'brass', 'bronze', 'steel'})), {q.order}));
    cage = gbd.calc.shared.say(['bearing_cage_' q(k).order]);
    b.findings(end + 1) = gbd.agb.finding('bearing_fast', '', 'info', {n * req.overspeed, min([q.n_lim])}, ...
        {cage, d * n * req.overspeed, q(k).DN_max});
end
end

function c = lightest(rows, Fr, Fa, Fr0, Fa0, psi, n, req, run)
% The lightest bearing of rows that passes, one within its catalogue speed before one above
% it; when none passes the one that comes closest. [] for no rows.
c = [];
L = struct('spectrum', [1, Fr, Fa], 'n', n, 'Fr0', Fr0, 'Fa0', Fa0, 'kos', req.overspeed, ...
    'L10req', req.L10_req, 's0min', req.s0_min, 'a1', 1, 'ec', NaN, 'nu', run.nu);
tilt = psi + run.tilt_case;
best = [Inf Inf];
[~, order_] = sortrows([n * req.overspeed > rows.n_lim, rows.mass]);
for k = order_.'
    t = rows(k, :);
    L.ec = gbd.calc.bearing.contamination(run.clean, (t.d + t.D) / 2);
    q = struct('type', char(t.type), 'C', t.C, 'C0', t.C0, 'Pu', t.Pu, 'f0', t.f0, 'd', t.d, 'D', t.D, ...
        'n_lim', t.n_lim);
    r = gbd.calc.bearing.life(q, L);
    fast = r.n_need > t.n_lim;
    [DN_max, order] = deal(req.DN_max, '');
    if fast
        s = gbd.calc.bearing.speed(q.type, t.d, r.n_need, t.n_lim);
        [DN_max, order] = deal(min(req.DN_max, s.DN_best), s.cage);
    end
    lives = [r.L10h, r.Lnm_h, NaN];
    ratio = [req.L10_req / min(lives(1:2), [], 'includenan'), req.s0_min / r.s0, r.DN / DN_max, 0];
    if strcmp(q.type, 'cyl_roller')
        ratio(4) = tilt / run.tilt_max;
        gap = run.gap(t.d);
        if all(ratio <= 1) && isfinite(gap)
            r = gbd.calc.bearing.life(q, gbd.calc.bearing.withTilt(L, struct('gap_um', 1000 * gap, ...
                'shaft_tilt_mrad', 1000 * psi, 'case_tilt_mrad', 1000 * run.tilt_case)));
            lives(3) = r.Lnmr_h;
            ratio(1) = req.L10_req / min(lives(1), gbd.calc.bearing.judgedLife(r), 'includenan');
        end
    end
    ratio(isnan(ratio)) = Inf;              % what cannot be calculated does not pass
    pass = all(ratio <= 1);
    key = [max(ratio), t.mass];
    if pass || issortedrows([key; best])
        best = key;
        [~, worst] = max(ratio);
        c = struct('designation', char(t.designation), 'type', q.type, 'd', t.d, 'D', t.D, 'B', t.B, ...
            'C', t.C, 'C0', t.C0, 'mass', t.mass, 'n_lim', t.n_lim, 'Fr', Fr, 'Fa', Fa, 'P', r.P, ...
            'PC', r.P / t.C, 'kappa', r.kappa, 'L10h', lives(1), 'Lnm', lives(2), 'Lnmr', lives(3), 'life', min(lives), ...
            's0', r.s0, 'psi', psi, 'tilt', tilt, 'locating', false, 'order', order, ...
            'pass', pass, 'fast', fast, 'worst', worst, 'DN_max', DN_max);
    end
    if pass                                 % the rows come in the order of their mass
        return
    end
end
end

function w = lacking(c, d, n, req)
% The finding of a bearing that comes closest and does not pass.
if isnan(c.Lnm)                             % ISO 281:2007, 9.3.3.4: no life without a film
    w = gbd.agb.finding('bearing_oil', '', 'warning', {n, d, c.designation, c.kappa, 0.1}, {});
    return
end
switch c.worst
    case 1
        w = gbd.agb.finding('bearing_life', '', 'warning', {d, c.designation, c.life, req.L10_req}, {});
    case 2
        w = gbd.agb.finding('bearing_static', '', 'warning', {d, c.designation, c.s0, req.s0_min}, {});
    otherwise
        w = gbd.agb.finding('bearing_dn', '', 'warning', {d * n * req.overspeed, c.DN_max}, {});
end
end
