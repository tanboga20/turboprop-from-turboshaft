function r = carrierStress(c, k, f, share)
%CARRIERSTRESS The stresses of a planet carrier: its pins, its posts and its plates.
%   r = gbd.calc.special.carrierStress(c, k, f)
%   r = gbd.calc.special.carrierStress(c, k, f, share)
%     c      the carrier: N planets on the radius a [mm]; T [N·m] its torque and Kg, the uneven
%            sharing of it between the planets; d_pin, d_bore [mm]; L, the length of the pins
%            between the plates, and b, the width of the planets [mm]; post_w along the
%            circumference and post_t along the radius [mm], 0 for a carrier without posts; t, the
%            thickness of a plate, and R_o, R_i, its outer and inner radius [mm]; m, the mass of a
%            planet with its bearing [kg]; n [rpm]
%     k      the torque as a multiple of T; f the speed as a multiple of n
%     share  the load of a planet over that of an even stage with the factor Kg, 1 when left out
%            (more when another planet carries nothing)
%   r has the fields, in MPa,
%     pin, post   the largest von Mises stress of a pin and of a post, at their ends in the plates
%     plate       the larger of two: the von Mises stress of the plate that carries the hub, and the
%                 pressure of a pin in its hole
%     F, F_c      load on a pin from the teeth and from its planet's mass [N]
%   Pins and posts are beams clamped in two rigid plates, as in gbd.calc.carrierfea.carrierBeams.
%   The planets load the pins evenly over their width b in the middle of the span L, half of that
%   load enters each plate. The plate without the hub passes its half on through pins and posts,
%   which bend like the legs of a table:
%     M_pin = F e + k_pin u L/2,  M_post = k_post u L/2,  u = (F/2)/(k_pin + k_post)
%     e = L/8 (1 - b^2/(3 L^2))
%   Plates that bend and pins that lean in their holes leave more of that half to the posts. So a post is judged
%   with the larger of its moment above and that of gbd.calc.carrierfea.carrierFrame, with a fit that has no
%   friction left. That one also counts the outer edge of a slim post, which goes further than its middle.
%   F e is the moment at the end of a clamped beam: L/8 for a load on one point, L/12 for one along
%   the whole span. The centrifugal force stands across F: M_c = F_c e. The shear at the end is
%   that of a round section with a bore, V/A times 2 (thin wall) at most, and 1.5 V/A in the post.
%   Plate: a ring that turns, rho (omega R_o)^2 (gbd.calc.special.ringStress); the pull of the
%   planets as a hoop, N F_c/(2 pi) over the section of both plates that the pins leave; and the
%   shear of the whole torque where the hub of radius R_i meets it, T/(2 pi R_i^2 t). The pin
%   presses on its hole with V/(d_pin t), V = F/2 + k_pin u, and this may reach the yield strength.
%   The plates bend in truth, and the holes of the oil and the notch at a shoulder are not here: a
%   finite element calculation has them (gbd.calc.carrierfea). All are assumptions of the app.

if nargin < 4
    share = 1;
end
E = 206000;
nu = 0.3;
w = c.n * f * 2 * pi / 60;
r = struct('pin', NaN, 'post', 0, 'plate', NaN, 'F', 1000 * c.T * k * c.Kg * share / (c.N * c.a), ...
    'F_c', c.m * c.a / 1000 * w^2);
b = gbd.calc.carrierfea.carrierBeams(struct('b', c.b, 'gap', (c.L - c.b) / 2, 'd_pin', c.d_pin, 'd_bore', c.d_bore, ...
    'post_w', c.post_w, 'post_t', c.post_t, 'F', r.F, 'E', E, 'nu', nu));
u = b.u_A_um / 1000;
V = r.F / 2 + b.k_pin * u;
e = c.L / 8 * (1 - (c.b / c.L)^2 / 3);
M = hypot(r.F * e + b.k_pin * u * c.L / 2, r.F_c * e);
I = pi / 64 * (c.d_pin^4 - c.d_bore^4);
A = pi / 4 * (c.d_pin^2 - c.d_bore^2);
r.pin = hypot(M * c.d_pin / 2 / I, sqrt(3) * 2 * hypot(V, r.F_c / 2) / A);
if c.post_w > 0 && c.post_t > 0
    P = b.k_post * u;
    q = gbd.calc.carrierfea.carrierFrame(struct('N', c.N, 'a', c.a, 'd_pin', c.d_pin, 'd_bore', c.d_bore, 'b', c.b, ...
        'gap', (c.L - c.b) / 2, 'post_w', c.post_w, 'post_t', c.post_t, 'F', r.F, 'E', E, 'nu', nu, 't_A', c.t, 't_B', c.t, ...
        'R_c', c.R_o, 'r_in', c.R_i, 'E_pin', E), struct('p', 0, 'mu', 0));
    P = max(P, q.V_post);
    r.post = hypot(max(P * c.L / 2 * 6 / (c.post_t * c.post_w^2), q.foot), sqrt(3) * 1.5 * P / (c.post_t * c.post_w));
end
net = 2 * c.t * (c.R_o - c.R_i - c.d_pin);
tau = 0;
if c.R_i > 0
    tau = 1000 * c.T * k / (2 * pi * c.R_i^2 * c.t);
end
ring = gbd.calc.special.ringStress(c.R_o, c.n * f) + c.N * r.F_c / (2 * pi) / max(net, eps);
r.plate = max(hypot(ring, sqrt(3) * tau), hypot(V, r.F_c / 2) / (c.d_pin * c.t));
end
