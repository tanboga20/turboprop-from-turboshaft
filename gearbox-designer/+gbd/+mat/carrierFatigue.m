function x = carrierFatigue(res, id, P, T)
%CARRIERFATIGUE Whether the plates and posts of a planet carrier of the grade id stand the changing load of the pins.
%   x = gbd.mat.carrierFatigue(res, id) for a gbd.run result with a design is a struct array, an element
%   for each planetary stage and place:
%     stage            its name {tr, en}
%     place            'bore', the hole of a pin; 'fit', the edge of that hole, where the pin presses on it;
%                      'post', the fillet between a post and a plate
%     load             the load with the lowest safety: 'start', a start and a stop, or 'ripple'
%     mean, swing      mean and alternating part of the stress there [MPa]
%     allowed          the alternating stress the metal stands at this mean [MPa]
%     safety, least    allowed/swing, and the safety asked for (nf_min, that of the shafts)
%     bare, cured      bore: the safety of a pin pressed into the bare hole, and of a hole that is shot
%                      peened and coated, NaN where no source gives it; safety is the larger of the two
%     fillet           the radius at the foot of a post as the part plan draws it [mm], 0 for none
%     share            post: how much of the load that goes from plate to plate the posts carry, 0 to 1
%     ok               safety >= least; false where a value is not known
%   x = gbd.mat.carrierFatigue(res, id, P, T): P the part plan of the design, T the temperature of the
%   carrier [°C]. A plate of titanium grows less than its pins of steel, so their fit gets tighter when warm.
%   Without T the strength left at the hottest test counts, and the fit is that of 20 °C.
%
%   Loads. F = K_A K_g F_0 is the largest load of a pin, F_0 its even share of the design torque.
%     start    from nothing to F and back, twice in an hour of the life asked for
%     ripple   between F and (2 - K_A)(2 - K_g) F_0: the torque swings as far below its mean as K_A
%              takes it above, and a planet loses once a turn what the uneven sharing gave it. Any number of times
%   The bending of the propeller shaft (1P) stays between its two bearings. The carrier sits behind the
%   inner one, on the spline of the shaft, so 1P does not reach it.
%   Bore, at the plate on the hub:
%     sigma = 5 g V/(d t) + k 6 M/(d t^2),  g = N a d/(2 pi (a - d/2)^2),  k = max(0.8, 0.13/(w/d - 1))
%   V = 1.1 and M = 0.8 times the force and the moment at the end of the pin between rigid plates
%   (gbd.calc.carrierfea.carrierBeams), w twice the shorter way from the pin's middle to an edge. The first part
%   is the torque that flows round the holes to the hub, the second the pin that leans in its hole. The factors
%   cover finite element runs of the ten carriers of the four library engines in 4340 and Ti-6Al-4V:
%   plates with loose pins, which gave 1.0 to 1.35 times less, and whole carriers with the pins grown
%   in, which gave less still. A plane model of the same kind agrees within 5 % with the pin-loaded
%   holes of NASA TP-1862 (w/d 2, 3, 5 and 10). The hoop stress of the tightest press fit is
%   added to the mean. What the fit takes away from the swing is left out, on the safe side.
%   Posts and pins stand side by side between the plates and share the load that has to go from one plate
%   to the other by their stiffness (gbd.calc.carrierfea.carrierFrame). Two cases count:
%     the pin leans in its hole, with the least interference of its fit: that gives the posts the most
%     the pin does not lean: that gives the pins and their holes the most
%   Flexible pins (gbd.calc.housingfea.flexPin) stand in one plate only. Nothing goes from plate to plate, nothing is
%   shared, and there is no place 'post'. The plate then takes the whole force, V = F, and the seat its whole moment
%   about the middle of the seat, M = F (b/2 + the gap + s/2). For the hole the boss is the plate: w its diameter, and
%   6 M/(d s^2) with s, the length of the seat. The pressure of the seat is on both sides of the pin, 2/pi instead of
%   4/pi, because this fit stays closed. The ring of the plate between the pins is checked by flexPin.
%   Fit: p = p_max + 4/(pi d) (V/t + 6 M/t^2), the pressure of the tightest fit and that of the pin's force and moment
%   about the middle of the plate, with a cosine round the hole and a straight line along it. It may reach the yield strength.
%   Post: sigma = K_t 6 M/(t w^2), with more at the outer edge of a slim post, which is further from the axis than
%   its middle (carrierFrame). K_t: a flat bar with shoulder fillets in bending (filletFactor). The fillet is the
%   one the part plan draws (gbd.cad.plan.postFillet). A post without one has no known safety, and a
%   carrier without posts has no place 'post'.
%   Strength: the alternating stress a_0 at the mean m_0 of the test, moved along Haigh's line:
%     allowed = k (a_0 + M (m_0 - m)), at most the yield strength less m
%   k is the reliability factor k_e of the shafts, how much of the strength is left when hot, and at the post
%   the surface factor k_a of the shafts. At the bore the test was made with fretting.
%   Assumptions of the app: two starts an hour, the shape of the ripple, the factors of the shafts, the
%   stiffness and the friction of the fit.

STARTS = 2;                                           % in an hour
FEW = 5e4;                                            % cycles, what fatigue_start and fretting_start are good for
E_STEEL = 206000;                                     % MPa, the pins
if nargin < 3
    P = gbd.calc.shared.designPlan(res);
end
if nargin < 4
    T = NaN;
end
in = res.R.in;
[E, yield] = gbd.mat.plate(id);
v = @(name) gbd.mat.value(id, name, 20);
[metal, rate] = deal(in, 0);
if ~isnan(T)                                          % how much more a pin grows than its hole [µm/mm]
    metal.mat.carrier = id;
    rate = 1000 * (gbd.mat.physics(in, 'pin').alpha - gbd.mat.physics(metal, 'carrier').alpha) * (T - 20);
end
if isnan(T)
    T = 1e3;                                          % value() gives that of the hottest test
end
k = in.ke * gbd.mat.value(id, 'fatigue_left', T);
few = STARTS * in.L10_req <= FEW;
start = @(name) max(v(name), few * v([name '_start']));
back = @(a) a * 1.1 / 0.9;                            % the mean of a test at R = 0.1
slope = v('mean_slope');
haigh = @(a0, m0, m) a0 + slope * (m0 - m);

plan = P.parts(strcmp({P.parts.kind}, 'carrier'));
sets = gbd.calc.carrierfea.designSets(res);
in.mat.carrier = id;
x = struct('stage', {}, 'place', {}, 'load', {}, 'mean', {}, 'swing', {}, 'allowed', {}, 'safety', {}, 'least', {}, ...
    'bare', {}, 'cured', {}, 'fillet', {}, 'share', {}, 'ok', {});
for j = 1:numel(sets)
    s = sets(j).values;
    c = cell2struct({plan(j).params.value}, matlab.lang.makeValidName({plan(j).params.name}), 2);
    for name = {'post_w', 'post_t', 'post_fillet'}
        if ~isfield(c, name{1})
            c.(name{1}) = 0;
        end
    end
    stage = strtok({sets(j).label_tr, sets(j).label_en}, ':');
    a = c.pin_circle_d / 2;
    d = c.d_pin;
    L = c.plate_gap;
    F0 = 1000 * s.T_Nm / (s.Np * a);
    F = s.KA * s.Kgam * F0;
    low = (2 - s.KA) * (2 - s.Kgam) / (s.KA * s.Kgam);          % the smallest load as a share of the largest
    t = gbd.cad.plan.carrierPlate(gbd.cad.plan.plates(struct('s', struct('b', s.b_mm, 'dp', 0)), in).s);

    % ---- the bore
    g = struct('d_pin', d, 'd_bore', s.dbore_mm, 'b', s.b_mm, 'gap', (L - s.b_mm) / 2, 'post_w', c.post_w, ...
        'post_t', c.post_t, 'F', F, 'E', E_STEEL, 'nu', 0.3);
    pin = gbd.calc.carrierfea.carrierBeams(g);
    g.E = E;
    post = gbd.calc.carrierfea.carrierBeams(g);
    u = F / 2 / (pin.k_pin + post.k_post);
    V = 1.1 * (F / 2 + pin.k_pin * u);
    M = 0.8 * (F * L / 8 * (1 - (s.b_mm / L)^2 / 3) + pin.k_pin * u * L / 2);
    side = min(c.plate_d / 2 - a, a - max(c.d_sun_bore, c.d_hub) / 2);
    flow = s.Np * a * d / (2 * pi * (a - d / 2)^2);
    top = 5 * flow * V / (d * t) + max(0.8, 0.13 / (2 * side / d - 1)) * 6 * M / (d * t^2);
    [seat, spread, class] = deal(t, 4 / pi, 's6');
    flex = isfield(c, 'boss_d');
    if flex
        [seat, spread, side] = deal(c.pin_seat_L, 2 / pi, c.boss_d / 2);
        class = extractAfter(P.layout.mount.flex.fit, '/');
        [V, M] = deal(F, F * (L + seat) / 2);
        top = 5 * flow * V / (d * c.plate_b_t) + max(0.8, 0.13 / (2 * side / d - 1)) * 6 * M / (d * seat^2);
    end
    [fit, p_max] = gbd.calc.carrierfea.pinFit(d, 2 * side, s.dbore_mm, seat, E, E_STEEL, rate * d, class);
    Q = d / (2 * side);
    hoop = p_max * (1 + Q^2) / (1 - Q^2);
    bare = {start('fretting'), v('fretting')};
    cured = {max(start('fretting'), v('fretting_cured')), v('fretting_cured')};
    x(end + 1) = judge('bore', top, hoop, k, @(q, m) haigh(q, back(q), m), bare, cured); %#ok<AGROW>

    % ---- the pin on the edge of its hole
    [g.N, g.a, g.t_A, g.t_B, g.R_c, g.r_in] = deal(s.Np, a, t, t, c.plate_d / 2, max(c.d_sun_bore, c.d_hub) / 2);
    g.E_pin = E_STEEL;
    if ~flex
        firm = gbd.calc.carrierfea.carrierFrame(g, []);
        [V, M] = deal(firm.V_pin, firm.M_fit);
    end
    edge = max(spread / d * (V / seat + 6 * M / seat^2));
    x(end + 1) = judge('fit', edge, p_max, 1, @(~, ~) Inf, {0, 0}, []); %#ok<AGROW>

    % ---- the foot of a post
    if flex || c.post_w == 0
        continue
    end
    frame = gbd.calc.carrierfea.carrierFrame(g, fit);
    top = filletFactor(c.post_w, c.post_fillet) * frame.foot;
    plain = {[start('fatigue'), few * start('fatigue')], [v('fatigue'), 0]};
    x(end + 1) = judge('post', top, 0, k * in.ka, @(q, m) haigh(q(1), q(2), m), plain, []); %#ok<AGROW>
    x(end).share = frame.share;
end

    function y = judge(place, top, more, k, line, tests, better)
        % The worse one of the two loads: a start and the ripple.
        y = struct('stage', {stage}, 'place', place, 'load', '', 'mean', NaN, 'swing', NaN, 'allowed', NaN, 'safety', Inf, ...
            'least', in.nf_min, 'bare', Inf, 'cured', NaN, 'fillet', c.post_fillet, 'share', NaN, 'ok', false);
        if ~isempty(better)
            y.cured = Inf;
        end
        names = {'start', 'ripple'};
        range = [0, low];
        for q = 1:2
            swing = top * (1 - range(q)) / 2;
            m = top * (1 + range(q)) / 2 + more;
            safe = @(test) max(0, min(k * line(test, m), yield - m, 'includenan'), 'includenan') / swing;
            one = safe(tests{q});
            y.bare = min(y.bare, one, 'includenan');
            if ~isempty(better)
                two = safe(better{q});
                y.cured = min(y.cured, two, 'includenan');
                one = max(one, two);
            end
            if isnan(one) || one < y.safety
                [y.load, y.mean, y.swing, y.allowed, y.safety] = deal(names{q}, m, swing, one * swing, one);
            end
            if isnan(one)
                break
            end
        end
        if ~strcmp(place, 'bore')
            y.bare = NaN;
        end
        if ~strcmp(place, 'post')
            y.fillet = NaN;
        end
        y.ok = y.safety >= y.least;
    end
end

function K = filletFactor(w, r)
% K_t of a flat bar of the width w that stands on a wide plate with fillets r, in bending, on
% 6 M/(t w^2), NaN without a fillet: Pilkey, Peterson's Stress Concentration Factors, stepped bar with shoulder fillets, as the
% calculator of amesweb.info gives it, for h/r from 0.1 to 20.
K = NaN;
if r <= 0
    return
end
D = min(3 * w, w + 40 * r);                           % a wider plate does not change it any more
h = (D - w) / 2;
s = sqrt(h / r);
q = h / r;
if q <= 2
    C = [1.006 + 0.967 * s + 0.013 * q, -0.270 - 2.372 * s + 0.708 * q, 0.662 + 1.157 * s - 0.908 * q, ...
        -0.405 + 0.249 * s - 0.200 * q];
else
    C = [1.058 + 1.002 * s - 0.038 * q, -3.652 + 1.639 * s - 0.436 * q, 6.170 - 5.687 * s + 1.175 * q, ...
        -2.558 + 3.046 * s - 0.701 * q];
end
K = C * (2 * h / D).^(0:3).';
end
