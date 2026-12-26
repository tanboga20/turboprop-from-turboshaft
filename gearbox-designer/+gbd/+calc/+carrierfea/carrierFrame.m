function r = carrierFrame(c, fit)
%CARRIERFRAME How the pins and the posts of a planet carrier share the load: a frame with pins pressed into plates that bend.
%   r = gbd.calc.carrierfea.carrierFrame(c, fit) for one pin and one post of the carrier c [mm, N, MPa]:
%     N, a, d_pin, d_bore, b, gap, post_w, post_t, F, E, nu   as for gbd.calc.carrierfea.carrierBeams
%     t_A, t_B      thickness of plate A, free, and of plate B, on the shaft the carrier drives
%     R_c, r_in     outer radius of the plates and the radius of their bore
%     E_pin         modulus of the pins
%   fit: the pins in their holes, a struct with p, the pressure of the press fit [MPa], and mu, the friction
%   in it. [] for pins of one piece with the plates.
%
%   Half of the load F, that of the far end of the pin, comes to plate A. Plate A hands it to plate B through
%   the posts and through the pins, side by side: both have to follow the same shift u between the plates.
%     Pin and post   beams with shear between the faces of the plates.
%     Plate          a beam along the circle, from the edge of a pin to the edge of a post, WIDE of the plate
%                    wide. Pin and post turn it, and its thickness is a rigid lever at their ends.
%     Fit            the pin leans in its hole on springs along the thickness t: K_f t for the shift and
%                    K_f t^3/12 for the turn, K_f = BETA/(1/E + 1/E_pin). With BETA 1 this is the bearing
%                    deflection of a bolt and its plate, load/(t E) for each, of Tate and Rosenfeld, NACA
%                    TN 1051 (1946), eq. (A14). Before the pin leans at all, its surface has to slip along the
%                    axis. That takes the moment mu p d^2 t, with an even pressure all round.
%   A soft fit moves load from the pins to the posts.
%   BETA and WIDE are assumptions of the app, set by finite elements with contact and friction between pin and
%   hole, for the carriers of the T700, the CT7-9 and the T56. A pressed pin touches its hole all round, and so
%   it stands BETA = 6 times as stiff as the bolt that rests on one side of its hole. With the loosest fit the
%   moment of a post is 2 to 22 % above the finite elements for these three, and 33 to 34 % above them for the
%   two carriers of the PT6A, which had no part in the choice.
%
%   Plate A turns about the axis, so the outer edge of a post goes 1 + t/(2a) times as far as its middle, t along
%   the radius. A slim post follows that. A wide post turns the plate instead, and the stress is even along its foot.
%   Between the two the app takes 1 + t/(2a) (1 - (w/t_plate)^2), and 1 from w = t_plate on. The same finite elements
%   gave 1.35 for the T56 (w/t_plate = 0.49), 1.0 for the CT7-9 (1.14) and the T700 (1.75), and as a check 1.03 and
%   1.08 for the two carriers of the PT6A (1.50 and 1.34).
%
%   r has the fields
%     share         what the posts carry of F/2
%     V_post        the force on a post [N], M_post its moments at plate A and B [N·mm]
%     V_pin, M_pin  force and moment of the pin at plate A and B
%     M_fit         the moment that the pin gives the plates, about the middle of their thickness [N·mm]
%     shift_mm      u, along the circle at the radius a
%     lean, slips   how far the pin leans in its hole in plate A and B [rad], and whether friction gives way there
%     foot          the largest bending stress at the foot of a post, at its outer edge, without its fillet [MPa]

BETA = 6;
WIDE = 0.7;
L = c.b + 2 * c.gap;
t = [c.t_A, c.t_B];
I = pi / 64 * (c.d_pin^4 - c.d_bore^4);
A = pi / 4 * (c.d_pin^2 - c.d_bore^2);
G = @(E) E / (2 * (1 + c.nu));
pin = beam(c.E_pin * I, shearFactor(c.d_bore / c.d_pin, c.nu) * G(c.E_pin) * A, L);
post = beam(c.E * c.post_t * c.post_w^3 / 12, 5 / 6 * G(c.E) * c.post_t * c.post_w, L);

% the unknowns: u; the turn of plate A at pin and post, and of plate B; shift and turn of the pin in plate A, and in B
at = @(rows) full(sparse(rows(:, 1), rows(:, 2), rows(:, 3), 4, 9));
ends = at([1 6 1; 1 7 t(1) / 2; 2 7 1; 3 8 1; 3 9 -t(2) / 2; 4 9 1]);
foot = at([1 1 1; 1 3 t(1) / 2; 2 3 1; 3 5 -t(2) / 2; 4 5 1]);
even = c.F * L / 8 * (1 - (c.b / L)^2 / 3);            % the end moment of the load on the pin between held ends
load = [c.F / 2; even; c.F / 2; -even];
K = ends' * pin * ends + foot' * post * foot;
wide = WIDE * (c.R_c - c.r_in);
long = max(pi * c.a / c.N - (c.d_pin + c.post_w) / 2, 0.15 * pi * c.a / c.N);
lean = zeros(2, 9);
for k = 1:2
    plate = beam(c.E * wide * t(k)^3 / 12 / (1 - c.nu^2), 5 / 6 * G(c.E) * wide * t(k), long);
    turn = at([1 2 * k c.d_pin / 2; 2 2 * k 1; 3 2 * k + 1 -c.post_w / 2; 4 2 * k + 1 1]);
    K = K + 2 * (turn' * plate * turn);                 % one on each side of the pin
    lean(k, [2 * k, 5 + 2 * k]) = [-1, 1];
end
shift = [-1 0 0 0 0 1 0 0 0; 0 0 0 0 0 0 0 1 0];
Kf = BETA / (1 / c.E + 1 / c.E_pin);
RIGID = 1e6;

way = [0 0];                                            % where the pin leans and which way, 0 where it does not
q = solved(way == 0, [0 0]);
if ~isempty(fit)
    grip = fit.mu * fit.p * c.d_pin^2 * t;
    least = Inf;
    for one = -1:1                                      % each hole holds or slips one way or the other: only one
        for two = -1:1                                  % of these states agrees with its own forces
            state = [one, two];
            x = solved(state == 0, grip .* state);
            M = Kf * t.^3 / 12 .* (lean * x)';          % from the spring of the hole
            off = -M .* state;                          % it would lean against its friction
            off(state == 0) = RIGID * abs(M(state == 0)) - grip(state == 0);        % friction could not hold it
            if max(off) < least
                [least, way, q] = deal(max(off), state, x);
            end
        end
    end
end
P = post * foot * q;
Q = pin * ends * q - load;
inner = ends' * Q;                                      % the same about the middle of the plates
r = struct('share', abs(P(1)) / (c.F / 2), 'V_post', abs(P(1)), 'M_post', abs(P([2 4]))', 'V_pin', abs(Q([1 3]))', ...
    'M_pin', abs(Q([2 4]))', 'M_fit', abs(inner([7 9]))', 'shift_mm', q(1), 'lean', (lean * q)', 'slips', way ~= 0, 'foot', 0);
if c.post_w > 0 && c.post_t > 0
    outer = 1 + c.post_t / (2 * c.a) * max(0, 1 - (c.post_w ./ t).^2);
    r.foot = 6 * max(r.M_post .* outer) / (c.post_t * c.post_w^2);
end

    function q = solved(held, grip)
        S = K;
        g = ends' * load;
        for i = 1:2
            stiff = Kf * t(i) * [1, t(i)^2 / 12] .* RIGID .^ [isempty(fit), held(i)];
            S = S + stiff(1) * (shift(i, :)' * shift(i, :)) + stiff(2) * (lean(i, :)' * lean(i, :));
            g = g - lean(i, :)' * grip(i) * ~held(i);
        end
        q = S \ g;
    end
end

function k = beam(EI, GA, L)
% The stiffness of a beam with shear for the shift and the turn of its two ends.
phi = 12 * EI / (GA * L^2);
if EI == 0
    phi = 0;
end
k = EI / (L^3 * (1 + phi)) * [12, 6 * L, -12, 6 * L; 6 * L, (4 + phi) * L^2, -6 * L, (2 - phi) * L^2; ...
    -12, -6 * L, 12, -6 * L; 6 * L, (2 - phi) * L^2, -6 * L, (4 + phi) * L^2];
end
