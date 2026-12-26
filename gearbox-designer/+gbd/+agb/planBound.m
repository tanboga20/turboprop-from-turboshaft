function [bound, est, x] = planBound(R, t, A, in)
%PLANBOUND A lower bound of the mass of accessory trains, before anything is placed.
%   [bound, est, x] = gbd.agb.planBound(R, t, A, in)
%
%   R holds N speed plans of up to P gear planes and K accessories, as arrays:
%     host  NxP  what turns the drive gear of the plane: 0 the take-off, k the shaft of
%                accessory k; NaN for a plane that is not used
%     zd    NxP  teeth of the drive gear;  m  NxP  module of the plane [mm]
%     at    NxK  the plane of each accessory, 0 for one on the end of the take-off shaft
%     z     NxK  teeth of its gear
%   t is the take-off (gbd.agb.site), with the optional field least, 1xK: the distance each
%   accessory has to keep from its axis [mm]. A are the accessories (gbd.agb.duties), in the
%   inputs of the design.
%
%   In a plane all gears have one module and one pitch line speed, so the power of an
%   accessory is a tangential force F = 2000 T/d wherever its gear stands. The forces of a
%   plane add up in the torque of the shaft that drives it. The static force is that of all
%   accessories at their rated torque and one of them jammed. A starter gives torque only
%   while the engine starts: its force is taken alone, and teeth that carry it and other
%   accessories bend both ways. A starter-generator is both: it gives torque while the engine
%   starts and takes it afterwards, so its own teeth bend both ways too.
%
%   bound [kg], Inf for a plan that cannot carry its load, holds
%     the gears    each as narrow as its own force allows beside the largest mate (teeth_max),
%                  the drive gear as the largest force of its plane allows
%     the shafts   as thick as the hub of the quill asks for, with the lightest bearings of
%                  that bore, over the least depth of the box
%     the housing  least area: the pitch circles of a plane do not cover each other, neither do
%                  the pads of one side; least outline: that of a circle of this area
%                  (P >= 2 sqrt(pi A)); 2A and P times the depth, times wall and factor as in
%                  the mass model of the reducer
%     one idler    for each plane in which no accessory can mesh with the drive gear itself,
%                  because the two shafts would then stand too close to each other. From axis
%                  to axis the chain is at most r_d + d_i + r_k long, so the idler has at least
%                  the diameter d_i = least - r_d - r_k. gbd.agb.place puts one idler between
%                  two gears, never two in a row
%   est [kg] is the same with the widths beside the real drive gear, or the widest gear allowed
%   where that pair is too weak and an idler has to stand between: the order in which the plans
%   are tried. x has the fields Fc, Fst, Fj (NxK: the force of each gear while the
%   accessories run, while the engine starts, and what a jam adds [N]), T, T_lim (NxK rated
%   and static torque of each shaft [N·m]), T0, T0_lim (Nx1, of the take-off), w (NxP, the
%   widths of the planes in est [mm]) and close (NxP, true where an idler is needed).

r = gbd.agb.rules();
[N, P] = size(R.zd);
K = numel(A);
rho = in.rho_steel;
v = @(name) reshape([A.(name)], 1, K);
starter = v('starter');
Tc = repmat(v('T') .* ~starter, N, 1);      % at rest while the engine starts
Tst = repmat(v('T') .* v('starts'), N, 1);
J = repmat(v('T_train') - v('T') .* ~starter, N, 1);    % what a jam adds
[T0, T0st, J0] = deal(zeros(N, 1));
[Gc, Gst, Gj, m_lb, m_est] = deal(zeros(N, K));
[area, w_lb, w_est, m_drive, m_drive_est, close, idler] = deal(zeros(N, P));
ok = true(N, 1);
D = driveOf(t, in, r);
[~, seat] = seats(v('d_min'));
D_pad = v('D_pad');
for p = P:-1:1
    used = ~isnan(R.host(:, p));
    if ~any(used)
        continue
    end
    on = R.at == p;
    m = R.m(:, p);
    zd = R.zd(:, p);
    [m(~used), zd(~used)] = deal(0);        % plans of fewer planes stand among the others
    d = R.z .* m .* on;
    Fc = 2000 * Tc ./ d .* on;
    Fst = 2000 * Tst ./ d .* on;
    Fj = 2000 * J ./ d .* on;
    f1 = max(Fc, Fst);
    f3 = Fc + Fj;
    [Fc(~on), Fst(~on), Fj(~on), f1(~on), f3(~on)] = deal(0);
    both = Fc > 0 & Fst > 0;
    k = find(on);
    [row, ~] = ind2sub([N, K], k);
    b = zeros(N, K);
    b(k) = gbd.agb.leastWidth(R.z(k), r.teeth_max, m(row), f1(k), f3(k), both(k), both(k), in, r, true);
    be = zeros(N, K);
    be(k) = gbd.agb.leastWidth(R.z(k), zd(row), m(row), f1(k), f3(k), both(k), both(k), in, r);
    ok = ok & ~any(isnan(b), 2);
    weak = isnan(be);                       % beside the drive gear itself, not beside an idler
    widest = max(b, r.width_max * min(d, zd .* m));
    be(weak) = widest(weak);
    m_lb = m_lb + gearMass(d, b, r, rho) .* on;
    m_est = m_est + gearMass(d, be, r, rho) .* on;
    w_lb(:, p) = max(b, [], 2);
    w_est(:, p) = max(be, [], 2);
    dd = zd .* m;
    [F1, F3] = deal(max(f1, [], 2), max(f3, [], 2));    % the drive gear passes on every force
    bd = zeros(N, 1);
    bd(used) = gbd.agb.leastWidth(zd(used), r.teeth_max, m(used), F1(used), F3(used), false, false, in, r, true);
    ok = ok & ~isnan(bd);
    m_drive(used, p) = gearMass(dd(used), bd(used), r, rho);
    m_drive_est(used, p) = gearMass(dd(used), w_est(used, p), r, rho);
    area(:, p) = pi / 4 * (sum(d.^2 .* on, 2) + dd.^2 .* used);
    [Gc, Gst, Gj] = deal(Gc + Fc, Gst + Fst, Gj + Fj);

    % can one of them mesh with the drive gear, or do the shafts stand too close?
    [least, tip] = nearest(p);
    a = (d + dd) / 2;
    near = on & a < max(least, tip);
    close(:, p) = used & ~any(on & ~near, 2);
    di = max(max(least, tip) - a, r.teeth_second_min * m);
    mi = gearMass(di, max(b, r.width_min), r, rho);     % as wide as the gear it stands beside
    mi(~on) = Inf;
    mi = min(mi, [], 2);
    mi(~close(:, p)) = 0;
    idler(:, p) = mi;

    % the torque of the plane goes to the shaft that drives it
    T = [sum(Fc, 2), sum(Fst, 2), max(Fj, [], 2)] .* dd / 2000;
    own = R.host(:, p) == 0;
    T0(own) = T0(own) + T(own, 1);
    T0st(own) = T0st(own) + T(own, 2);
    J0(own) = max(J0(own), T(own, 3));
    q = find(R.host(:, p) > 0);
    j = q + (R.host(q, p) - 1) * N;
    Tc(j) = Tc(j) + T(q, 1);
    Tst(j) = Tst(j) + T(q, 2);
    J(j) = max(J(j), T(q, 3));
end
direct = R.at == 0;                         % on the end of the take-off shaft
T0 = T0 + sum(Tc .* direct, 2);
T0st = T0st + sum(Tst .* direct, 2);
J0 = max(J0, max(J .* direct, [], 2));

n = sum(~isnan(R.host), 2);                 % planes in use
B = 8;                                      % mm, the narrowest bearing of the catalogue
depth = @(w) sum(w, 2) + r.gap_wall * (n + 1) + 2 * B;
sides = [strcmp({A.side}, 'rear'); strcmp({A.side}, 'front')];
padArea = pi / 4 * D_pad.^2;
pads = max([sum(padArea(sides(1, :))), sum(padArea(sides(2, :))), sum(padArea) / 2]);
rim = r.gap_wall + r.wall;
Ap = max(area, [], 2);
mu = min(R.m, [], 2, 'omitnan');
A0 = max(Ap + 2 * sqrt(pi * Ap) .* (mu + rim) + pi * (mu + rim).^2, pads);
box = @(w) in.rho_al * r.wall * r.housing_factor * (2 * A0 + 2 * sqrt(pi * A0) .* depth(w));
steel = @(w) rho * pi / 4 * (1 - in.shaft_bore^2) * overGears(seatBore(v('d_min')).^2, R.at > 0) .* depth(w);
fixed = overGears(seat, R.at > 0) + D.m_seats + K * r.pad_mass + rho * sum([0, arrayfun(@(a) a.q.V, A)]);
[~, small] = seats(10);
extra = idler + close * small;
bound = sum(m_lb, 2) + sum(m_drive + extra, 2) + fixed + steel(w_lb) + box(w_lb);
est = sum(m_est, 2) + sum(m_drive_est + extra, 2) + fixed + steel(w_est) + box(w_est);
bound(~ok) = Inf;
est(~ok) = Inf;
x = struct('Fc', Gc, 'Fst', Gst, 'Fj', Gj, 'T', max(Tc, Tst), 'T_lim', Tc + J, 'T0', max(T0, T0st), ...
    'T0_lim', T0 + J0, 'w', w_est, 'close', close > 0);

    function [least, tip] = nearest(p)
        % Least distance of each accessory from the shaft that drives plane p: its envelope
        % beside that of the host on the same side, its shaft beside the other gear of the host
        least = zeros(N, K);
        tip = zeros(N, K);
        rs = v('d_min') / 2;
        if isfield(t, 'least')
            own = R.host(:, p) == 0;
            least(own, :) = repmat(t.least, sum(own), 1);
        end
        for h = 1:K
            on_h = R.host(:, p) == h;
            if ~any(on_h)
                continue
            end
            same = arrayfun(@(k) ~strcmp(A(k).side, 'any') && strcmp(A(k).side, A(h).side), 1:K);
            least(on_h, same) = repmat(([A(same).D] + A(h).D) / 2 + r.gap_unit, sum(on_h), 1);
            gear = R.z(on_h, h) / 2 + 1;
            other = R.at(on_h, h);
            row = find(on_h);
            mh = zeros(size(row));
            geared = other > 0;
            mh(geared) = R.m(row(geared) + (other(geared) - 1) * N);
            tip(on_h, :) = gear .* mh + rs + r.gap_tip;
        end
    end
end

function s = overGears(x, on)
% The sum of the 1xK values x over the accessories with a gear, row by row of on. One on the end
% of the shaft has no bearings; x is NaN where the catalogue has none for its shaft.
x = repmat(x, size(on, 1), 1);
x(~on) = 0;
s = sum(x, 2);
end

function d = seatBore(d)
d = seats(d);
end
