function p = flexPin(t, s, in, plate)
%FLEXPIN A planet pin that bends, sized with everything that has to hold it.
%   p = gbd.calc.housingfea.flexPin(t, s, in, plate): t the tooth set of a planetary stage (N), s the
%   stage as sized (b, ds, dp, n_c, brg), in the inputs of the run. plate (optional) what the front
%   plate of the carrier is like: r_in, the radius of its bore [mm], and r_hold, the radius on which the shaft
%   holds it, [] when nothing stiff does (a coupling with thin discs). Lengths in mm, stresses in MPa.
%
%   The pin is a core with a thicker seat at its front end, pressed into the front plate of the carrier. A
%   sleeve stands round the core and is welded to the head at its rear end; the rollers run on the
%   sleeve (R. J. Hicks, US patent 3,303,713: the seat pressed or shrunk, the sleeve fast on the free
%   end, the middle of the teeth between the two points where the core leaves plate and sleeve). It goes in from
%   behind through the rear plate, whose holes are larger than the sleeve and catch it should
%   the core ever break.
%
%   Loads. The largest load P of a planet at the rated torque holds the uneven share K_gamma.
%   Within a turn of the carrier the load swings by K_gamma - 1 of its mean, at least by a tenth
%   (Dudley's Gear Handbook, chapter 22, page 1089: 1.1 is the share to count on with three
%   planets and a sun that finds its place). P_max is the load at the short-time torque and the overspeed.
%   Every part is checked twice: at P_max against the yield strength over 1.5, and over the life
%   with gbd.calc.housingfea.fatigueSum and .loadCases, with the notch factor Kf of the shafts.
%
%   Core. a is the way from the plate to the middle of the teeth, l the free length. The moment is P a at
%   the seat and P (l - a) at the head, about P l/2 at both, with the other sign; in the middle there is
%   none. The sleeve and the plate also give way, and both in proportion to the load. l is
%   chosen so that the three slopes cancel and the planet stays upright at every load.
%   The core is as thick as the stress needs when the carrier tilts by TILT against the planet once a
%   turn at the rated load, and by the second value at the largest one. The moment of this tilt adds to
%   that of the load in the core, the sleeve, the seat, the plate and the weld. angle [rad] has the
%   two tilts the pin bears in the end: over the life, and at the largest load.
%   Sleeve. A tube held at the head; shear and bending along it, and round it the moment 0.043 q R of a thin
%   ring that carries the load q per length of the rollers over its half to the sides.
%   Seat. The load and its moment press the pin against the hole with P (6 a + 4 s)/(d s²)
%   (Springer Handbook of Mechanical Engineering, 2nd ed. (2021), (15.18)) as long as only one side of the pin bears. In a press fit
%   both sides do while the joint stays closed, and the pressure changes with the cosine round the pin: 2/π
%   of that. The joint must stay closed at P, so that nothing works loose or
%   rubs, and at P_max the hole must keep S_P = 1.3 against yield, the most (15.95) asks for. The fit is H6/u6 or
%   H6/x6, the lengths go in steps of 1 mm; the lightest seat that holds is taken. For joining the pin lies in
%   liquid nitrogen, and the carrier may get no warmer than 200 °C ((15.104), Tables 15.43 and 15.44).
%   Plate. The moments of the N pins balance each other through the plate: the ring between two pins
%   carries M/(2 sin(π/N)). Its slope is that of gbd.calc.housingfea.plateSlope. The seat is as long as its boss
%   is high; the plate is thicker than in the design when it needs to be.
%   Metals. The pin and its sleeve are steel, the plate is of the metal of the carrier (in.mat.carrier): its
%   modulus, its yield and fatigue strength, and how it expands. A titanium plate grows less than the pin, so the
%   joint is tightest at the highest temperature of the oil, and it is checked there against yield.
%   Weld. An electron beam seam round the head, as deep as the head is thick, counts half as strong as the steel
%   (assumption of the app).
%
%   Fields of p: ok, why (ids of what does not hold: 'core', 'sleeve', 'seat', 'plate', 'weld', 'room'), race (outer diameter
%   of the sleeve), bore (for the oil), d, l, a, sleeve
%   (inner diameter), wall, d_seat, s_seat, boss (diameter), fit, dev (lower limit of the seat, µm), plate_t, head, hole (in the rear plate), gap,
%   k [N m/rad] of the core against tilting, angle, slope [mrad] of plate, sleeve and core at P, P,
%   P_max, swing, and checks, a struct array (id, value, limit, unit, D: how much of the life is
%   used up, NaN where nothing swings, ok).

TILT = [1e-3 2e-3];                                  % rad, to size the pin (assumption)
WALL = 3;                                            % mm, the thinnest sleeve (assumption)
HEAD = 8;                                            % mm, the least depth of the seam (assumption)
SEAT = [1.2 1.4 1.6];                                % the seat over the core (assumption)
S_P = 1.3;                                           % safety of the hole against yield, 1 to 1.3 in (15.95)
HOT = 200;                                           % °C, the carrier for joining: case-hardened steel (Table 15.44)
if isfield(in, 'shaft_rho')                          % shafts of titanium: the pin stays steel
    in = gbd.mat.put(in, struct('shaft', '4340'));
end
E = in.shaft_E;
G = E / 2.6;
[cin, nu_c, grow, warm] = deal(in, 0.3, 11e-6, 0);   % the plate of the carrier
if isfield(in, 'carrier_E')                          % not steel (gbd.mat.put)
    cin = gbd.mat.put(in, struct('shaft', in.mat.carrier));
    c = gbd.mat.physics(in, 'carrier');
    [nu_c, grow] = deal(c.nu, c.alpha);
    if isfield(in, 'T_oil_out_C')
        warm = max(11e-6 - grow, 0) * (in.T_oil_out_C - 20);     % of the diameter, tighter than at 20 °C
    end
end
Kf = in.Kf;
yield = in.shaft_sy / gbd.audit.limit('joint_yield', 'L');
g = s.brg;
side = gbd.cad.rule('planet_side_clearance');
c0 = gbd.cad.rule('running_clearance');
tc = gbd.cad.plan.carrierPlate(s);
R = (s.ds + s.dp) / 2;
r_out = s.ds / 2 + s.dp;
if nargin < 4 || isempty(plate)
    plate = struct('r_in', 0.3 * R, 'r_hold', []);
end
P = hypot(g.F_gear, g.F_c);
P_max = hypot(g.F_gear * in.K_over, g.F_c * in.overspeed^2);
swing = max(in.Kgam(in.N_list == t.N) - 1, 0.1);
cases = gbd.calc.housingfea.loadCases(in, s.n_c, swing);
rowsOf = @(sigma, tilt) [cases(:, 1), sigma * cases(:, 2) + tilt * (cases(:, 4) == 2), sigma * cases(:, 3)];
damage = @(sigma, tilt) gbd.calc.housingfea.fatigueSum(in, rowsOf(sigma, tilt), Kf);

a = s.b / 2 + side;
l = 2 * a;
D = g.d_pin;                                         % the race
wall = WALL;
d = 0.4 * D;
[seat, sl, pl] = deal([]);
slopes = [0 0];
atLeast = [0 0];                                      % the shortest seat and the thinnest plate that may be taken
for pass = 1:40
    was = [d, l, wall];
    if pass > 20                                     % both go in steps: from here on they only grow, or the search goes round
        atLeast = max(atLeast, [seat.s, pl.t]);
    end
    arm = max(a, l - a);
    coreOf = @(d) 32 * arm / (pi * d^3);
    tiltOf = @(d) E * d / 2 / l * TILT(1);           % the core bent evenly by the tilt
    d = least(@(d) P_max * coreOf(d) <= yield && damage(P * coreOf(d), 0) <= 1, 5, 3 * D);
    % a hair on the safe side: just above the endurance limit the damage jumps from nothing to a lot
    holds = @(d) damage(1.000001 * P * coreOf(d), 1.000001 * tiltOf(d)) <= 1 ...
        && P_max * coreOf(d) + tiltOf(d) * TILT(2) / TILT(1) <= yield;
    steps_ = d * 1.01.^(0:70);                       % a thicker core bends less, but the tilt strains it more
    k = find(arrayfun(holds, steps_), 1);
    if ~isempty(k) && k > 1
        d = least(holds, steps_(k - 1), steps_(k));
    end
    Mt = E * pi / 64 * d^4 / l * TILT;               % N mm, with which the tilt bends everything
    [wall, sl] = sleeveOf(WALL);
    pl = plateOf();
    slopes = [pl.slope * P * (a + seat.s / 2), sl.slope * P];     % the plate feels the load about its middle
    next = a + sqrt(max(a^2 + 2 * E * pi / 64 * d^4 * (slopes(1) - slopes(2)) / P, (0.6 * a)^2));
    if pass == 40 || max(abs([d, next, wall] - was)) < 1e-6
        break                                        % all parts are sized for this length
    end
    l = next;
end
head = 2 * a + tc - l;                               % its rear face lies in that of the carrier
bend = P_max * (l^3 / (12 * E * pi / 64 * d^4) + abs(slopes(1)) / P * l);     % at the head, across the pin
inner = D - 2 * wall;
gap = (inner - max(d, seat.d)) / 2;
[weld, twist] = weldOf(max(head, 1));
p = struct('ok', true, 'why', {{}}, 'race', D, 'bore', 0.2 * d, 'd', d, 'l', l, 'a', a, 'sleeve', inner, 'wall', wall, 'd_seat', seat.d, 's_seat', seat.s, ...
    'boss', seat.boss, 'fit', seat.fit, 'dev', seat.dev, 'plate_t', pl.t, 'head', head, 'hole', D + 2 * (c0 + bend), 'gap', gap, 'bend', bend, ...
    'k', E * pi / 64 * d^4 / l / 1000, 'angle', 0, 'slope', 1000 * [slopes, slopes(2) - slopes(1)], 'P', P, 'P_max', P_max, 'swing', swing);
[core, p.angle] = gbd.calc.housingfea.pinCore(p, in, s.n_c, TILT);
p.angle(2) = min(p.angle(2), TILT(2));               % the other parts are checked up to this one
C = [core, ...
    checkOf('sleeve', sl.max, yield, sl.D), ...
    checkOf('seat', seat.p, seat.p_min, NaN), checkOf('seat_yield', seat.total, seat.limit, NaN), ...
    setfield(checkOf('join', seat.hot, HOT, NaN), 'unit', '°C'), ...
    checkOf('plate', pl.max, cin.shaft_sy / gbd.audit.limit('joint_yield', 'L'), pl.D), ...
    checkOf('weld', (weld * P_max + twist * Mt(2)) * sqrt(3), yield, damage(weld * P * sqrt(3), twist * Mt(1) * sqrt(3)))];
C(end + 1) = struct('id', 'room', 'value', d + 2 * bend + 2 * wall + 1, 'limit', D, 'unit', 'mm', 'D', NaN, ...
    'ok', d + 2 * bend + 2 * wall + 1 <= D && gap >= 0.5 && head >= HEAD);
p.checks = C;
p.ok = all([C.ok]);
p.why = unique(regexprep({C(~[C.ok]).id}, {'_yield$', '^join$'}, {'', 'seat'}), 'stable');

    function [w, q] = sleeveOf(w)
        % The sleeve: beam from the head to the middle of the rollers, and ring.
        while true
            ri = D / 2 - w;
            Is = pi / 64 * (D^4 - (2 * ri)^4);
            As = pi / 4 * (D^2 - (2 * ri)^2);
            Rm = D / 2 - w / 2;
            x = linspace(0, l - a + g.L_w / 2, 400);            % from the head
            u = max(min((x - (l - a - g.L_w / 2)) / g.L_w, 1), 0);   % the part of the load already passed
            V = 1 - u;
            M = flip(cumtrapz(x, flip(V)));
            slope = cumtrapz(x, M) / (E * Is) + 2 * V / (G * As);
            q.slope = trapz(u, slope);                          % the mean over the rollers
            beam = M(1) * D / 2 / Is;
            ring = 0.0433 * Rm / g.L_w * 6 / w^2;
            both = sqrt(beam^2 + beam * ring + ring^2);
            bent = D / 2 / Is;                                  % by the moment of the tilt
            q.max = P_max * both + Mt(2) * bent;
            q.D = damage(P * both, Mt(1) * bent);
            if q.max <= yield && q.D <= 1 || w > 0.3 * D
                return
            end
            w = w + 0.5;
        end
    end

    function q = plateOf()
        % The seat in its boss, then the ring of the plate between the bosses.
        seat = seatOf();
        M = a + seat.s / 2;                                      % per load, about the middle of the seat
        alpha = pi / t.N;
        beta = min(seat.boss / 2 / R, 0.9 * alpha);
        w = r_out - plate.r_in;
        H = M / (2 * sin(alpha));
        q.t = max(tc, atLeast(2));
        while true
            sig = 6 * H * sin(alpha - beta) / (w * q.t^2);
            tau = 3 * H * cos(alpha - beta) / (w * q.t^2 * (1 - 0.63 * q.t / w));
            v = hypot(sig, sqrt(3) * tau);
            q.max = (P_max + Mt(2) / M) * v;                     % the moment of the tilt taken alike
            q.D = gbd.calc.housingfea.fatigueSum(cin, rowsOf(P * v, Mt(1) / M * v), Kf);
            if q.max <= cin.shaft_sy / gbd.audit.limit('joint_yield', 'L') && q.D <= 1 || q.t >= seat.s
                break
            end
            q.t = q.t + 0.5;
        end
        q.slope = gbd.calc.housingfea.plateSlope(t.N, R, seat.boss / 2, [plate.r_in, r_out], plate.r_hold, q.t, cin.shaft_E);
    end

    function q = seatOf()
        % The lightest seat that stays closed, does not yield and can be joined.
        q = [];
        worst = Inf;
        for ds = unique(min(SEAT * d, D - 2 * wall - 1))
            boss = min([1.6 * ds, 2 * (r_out - R), 1.8 * R * sin(pi / t.N)]);
            lim = cin.shaft_sy * (1 - (ds / boss)^2) / (sqrt(3) * S_P);   % what the hole may take, (15.95)
            for fit = {'u6', 'x6'}
                f = pressure(ds, boss, fit{1});
                for len = max([ceil(tc), 5, atLeast(1)]):max(ceil(2 * ds), atLeast(1))
                    pr = 2 / pi * (6 * a + 4 * len) / (ds * len^2);
                    pt = 2 / pi * 6 / (ds * len^2) * Mt;
                    now = struct('d', ds, 's', len, 'boss', boss, 'fit', ['H6/' fit{1}], 'dev', f.dev, 'p', P * pr + pt(1), ...
                        'p_min', f.p_min, 'p_max', f.p_max, 'total', f.p_max + P_max * pr + pt(2), 'limit', lim, 'hot', f.hot);
                    u = max([now.p / now.p_min, now.total / now.limit, now.hot / HOT]);
                    if u <= 1 || u < worst - 1e-9
                        shorter = isempty(q) || worst > 1 || len * boss^2 < q.s * q.boss^2;
                        if shorter
                            [q, worst] = deal(now, u);
                        end
                    end
                    if u <= 1
                        break
                    end
                end
            end
            if worst <= 1
                return
            end
        end
    end

    function f = pressure(ds, boss, class)
        F = gbd.calc.fits.fit(ds, 'H6', class, []);
        f = gbd.calc.shafthub.pressFit(struct('DF_mm', ds, 'DAa_mm', boss, 'DIi_mm', 0, 'LF_mm', ds, ...
            'ES_um', F.ES, 'EI_um', F.EI, 'es_um', F.es + 1000 * warm * ds, 'ei_um', F.ei, 'RzA_um', 4, 'RzI_um', 4, 'smooth', 0.4, ...
            'EA_MPa', cin.shaft_E, 'EI_MPa', E, 'nuA', nu_c, 'nuI', 0.3, 'mu', 0.12, 'alphaA', grow, 'clear_rel', 1e-3));
        f.dev = F.ei;
        % the pin comes out of liquid nitrogen at -196 °C, (15.104) with Table 15.43
        f.hot = 20 + (F.es - F.EI + ds) / 1000 / (grow * ds) - 8.5e-6 / grow * 216;
    end

    function [tau, twist] = weldOf(h)
        % The shear in the seam per load and per moment; it counts half as strong as the steel.
        r = D / 2 - wall;
        twist = 2 / (pi * r^2 * h);
        tau = twist * (l - a + h / 2) + 2 / (pi * r * h);
    end
end

function c = checkOf(id, value, limit, D)
c = struct('id', id, 'value', value, 'limit', limit, 'unit', 'MPa', 'D', D, 'ok', value <= limit * (1 + 1e-9) && ~(D > 1 + 1e-6));
end

function x = least(ok, lo, hi)
% The least x with ok(x), ok false below and true above it.
for k = 1:50
    x = (lo + hi) / 2;
    if ok(x)
        hi = x;
    else
        lo = x;
    end
end
x = hi;
end
