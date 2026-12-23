function r = energy(m, T_b, oil, c)
%ENERGY The friction energy a tooth flank takes up in one pass, against measured scuffing.
%   r = gbd.calc.film.energy(m, T_b, oil)
%   r = gbd.calc.film.energy(m, T_b, oil, c)
%     m     the mesh, as gbd.calc.film.path takes it, and Ra [µm], the mean arithmetic
%           roughness of its flanks
%     T_b   temperature of the teeth before they meet [°C]: the mean one of the oil
%     oil   id of the oil (gbd.calc.shared.oil), 'mil23699' or 'mil7808'; or a struct with eta
%           [mPa·s] and T_scuff [°C], its mean scuffing temperature
%     c     the contact, gbd.calc.film.path(m), to save the time
%   r has the fields
%     ok      false for a pair without a path of contact or without speed
%     mu      coefficient of friction of a rolling tooth contact with an oil film,
%             0.048 ((F_bt/b)/(v_sum rho))^0.2 eta^-0.05 Ra^0.25 at the pitch point, the one of
%             the mesh losses (gbd.calc.efficiency.meshLoss)
%     E       the highest energy on a square millimetre of either flank [mJ/mm²]
%     k       its place on the path of contact; path the energy at every place
%     limit   the lowest E at which gears scuffed in the tests below at this speed, brought to
%             this oil and temperature [mJ/mm²]
%     hi      the highest speed of the tests [m/s]; above it limit is NaN
%   Relation: a point of flank i passes the contact at the rolling speed v_i, while the other
%   flank slides over it at |v1 - v2|. The friction heat of the load w on it is
%     E_i = e_i mu w |v1 - v2|/v_i,  e_i = sqrt(v_i)/(sqrt(v1) + sqrt(v2))
%   e_i is the share of the heat that goes into flank i, for two flanks of the same steel
%   (Blok). A derivation of the app, simpler than the simulation of the paper: its values lie
%   1.2 to 2.3 times above the paper's. So the limit is not the paper's 1.7 mJ/mm². It is this
%   relation applied to the loads at which the test gears scuffed (gbd.calc.film.scuffed).
%   Limit in the tests, the lower edge of their points: 2.0 mJ/mm² from 32 to 100 m/s, 3.2 at 20 and
%   12 at 8 m/s, straight lines of the logarithms between them, 12 below 8 m/s.
%   Other oil and temperature: the tests ran at 90 °C with a mineral oil without additives, whose
%   scuffing temperature is 202 °C (146 + 59 ln 68 °F, R. Errichello, Gear Technology, May/June
%   1991). The rise the contact may take is what lies between the teeth and that temperature, and
%   the energy goes with the rise, so
%     limit = limit_test (T_scuff - T_b)/(202 - 90)
%   with 218 °C for MIL-PRF-23699 and 204 °C for MIL-PRF-7808 (the same source). That it can be
%   carried over like this is an assumption of the app.
%   Why: the index of gbd.calc.film.index grows with the speed without end, while the load at
%   which gears scuff stops falling at about 30 m/s and rises again above 60 m/s.
%   The tests: two pairs of ground case-hardened gears (Ra 0.3 µm, module 4.5 and 5.5 mm) without
%   tip relief, 8 to 100 m/s, ISO VG 68.
%   Source: J. Vorgerd, P. Tenberge, M. Joop, Scuffing of cylindrical gears with pitch line
%   velocities up to 100 m/s, Forsch. Ingenieurwes. 86 (2022) 513-520,
%   https://doi.org/10.1007/s10010-021-00527-1 (open access).

if nargin < 4
    c = gbd.calc.film.path(m);
end
if isstruct(oil)
    [eta, T_scuff] = deal(oil.eta, oil.T_scuff);
else
    eta = gbd.calc.shared.oil(oil, T_b).eta;
    T_scuff = gbd.therm.oilLimits(oil).T_scuff;
end
SPEED = [8 20 32 100];
LEAST = [12 3.2 2 2];
TEST = [90, (146 + 59 * log(68) - 32) / 1.8];
r = struct('ok', false, 'mu', NaN, 'E', NaN, 'k', NaN, 'path', [], 'limit', NaN, 'hi', SPEED(end));
if ~c.ok || m.n1 == 0 || ~(eta > 0)
    return
end
G = c.G;
r1 = G.db1 / 2 * tan(G.alpha_wt);           % at the pitch point
r2 = G.db2 / 2 * tan(G.alpha_wt);
rho = r1 * r2 / (r2 + (1 - 2 * double(m.internal)) * r1) / cos(G.beta_b);
v_sum = 2 * abs(m.n1) * pi / 30 * r1 / 1000;
F_bt = c.Ft / cos(G.alpha_wt);
r.mu = 0.048 * (F_bt / m.b / (v_sum * rho))^0.2 * eta^-0.05 * m.Ra^0.25;
heat = r.mu * c.wn .* abs(c.v1 - c.v2);
part = sqrt(c.v1) ./ (sqrt(c.v1) + sqrt(c.v2));
r.path = max(part .* heat ./ c.v1, (1 - part) .* heat ./ c.v2);
[r.E, r.k] = max(r.path);
r.ok = isfinite(r.E);
if c.v <= r.hi
    r.limit = exp(interp1(log(SPEED), log(LEAST), log(max(c.v, SPEED(1))))) * max(T_scuff - T_b, 0) / diff(TEST);
end
end
