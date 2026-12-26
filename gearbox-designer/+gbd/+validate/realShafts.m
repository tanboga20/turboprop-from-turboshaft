function x = realShafts(L, in)
%REALSHAFTS What an M1 design would weigh with its propeller shaft carried as in the real T56.
%   x = gbd.validate.realShafts(L, in): L the design of an M1 run (res.R.best), in the inputs of
%   its calculation (res.R.in).
%
%   The app carries the propeller shaft of M1 on two roller bearings in a nose before the planets,
%   prop_span apart, and a crowned coupling joins it to the carrier. In the reduction gearbox of the
%   T56/501 (NASA TM-87014, PDF p. 19, Table I, and p. 21, Fig. 1) the shaft and the carrier are one
%   part. Only one roller stands in the nose, beside the ball bearing for the thrust. The other one,
%   the carrier support bearing, stands behind the planets around the shaft of the sun. The nose of
%   the real housing is short for that reason (SAE 690666, Fig. 1 and 3).
%
%   The function keeps every gear, shaft diameter and bearing of the design and moves only that
%   bearing. It weighs with the rules of the drawings (gbd.arch.layout.drawnMass):
%     nose      [kg] what the shorter nose saves: the housing, the shaft and its sleeve over the
%               length that falls away, from two weighings of the design with other spans
%     coupling  [kg] the coupling and the housing around it, which both fall away
%     rear      [kg] what comes instead: the tube on the rear plate of the carrier that holds the
%               bearing, the longer housing and sun shaft, and what a larger bearing weighs more
%     saved     [kg] nose + coupling - rear, negative where the box would get heavier
%     cut       [mm] by how much the nose gets shorter
%     bore      [mm] of the bearing behind the planets
%     span      [mm] between the two roller bearings then; span_app [mm] the span of the design
%   With a longer span both bearings carry less, F (1 + a/L) + M/L and F a/L + M/L, so those of the
%   design are strong enough. The wall of the tube is that of the propeller shaft, a choice of the
%   app. Left out: the natural frequency of the shaft on its longer span, and the web of the gear
%   that makes room for the bearing in the real box. The housing here is longer than there.

r = gbd.arch.layout.drawnRules(in);
P = gbd.arch.layout.propEnd(L.prop.sh.d_o, in, r, L.prop.sh.d_i);
[q, c, d, d_i] = deal(P.lined{1}, r.running_clearance, P.d, P.d_i);
shaft = gbd.mat.rho(in, 'shaft');                       % [kg/mm^3], as in.rho_al and in.rho_steel

% the outer roller starts this far before the inner wall of the nose
pair = c * (P.step > 0) + P.step + P.B_qj + q.two;      % right before the four-point bearing
now = max(in.prop_span, P.B + q.one + pair);            % with the other roller behind it
[far, near] = deal(in);
[far.prop_span, near.prop_span] = deal(now + 200, now + 100);
perLength = (total(L, far) - total(L, near)) / 100;     % [kg/mm]
x.cut = now - pair;
x.nose = perLength * x.cut;

shell = in.rho_al * ((pi * L.env.D_z + 2 * L.s1.g.a) * r.housing_wall - pi * r.housing_wall^2);   % [kg/mm]
tc = gbd.arch.layout.plateOf(L.s2.b, in, r);
K = max(P.K, tc + r.coupling_hub_min);                  % the plate of the carrier and its hub
arm = K + 2 * c + (r.coupling_outer_ratio - 1) * d / 2; % the coupling before the hub
x.coupling = gbd.arch.layout.drawnMass('M1', L, in).coupling + shell * arm;

sun = L.mid.sh.d_o + 2 * c;                             % the tube turns round the shaft of the sun
x.bore = max(d, sun + d - d_i);
D = @(d) r.bearing_D_slope * d + r.bearing_D_offset;
B = @(d) r.bearing_B_ratio * D(d);
steel = @(d) in.rho_steel * r.bearing_fill * ring(D(d), d) * B(d);
long = c + B(x.bore);
x.rear = long * (gbd.mat.rho(in, 'carrier') * ring(x.bore, sun) + shell ...
    + shaft * ring(L.mid.sh.d_o, L.mid.sh.d_i)) + steel(x.bore) - steel(d);

x.saved = x.nose + x.coupling - x.rear;
x.span_app = in.prop_span;
x.span = B(x.bore) / 2 + c + tc + 2 * r.planet_side_clearance + L.s2.b + K + c + pair + P.B / 2;
end

function m = total(L, in)
m = gbd.arch.layout.drawnMass('M1', L, in).total;
end

function A = ring(D, d)
A = pi / 4 * (D^2 - d^2);
end
