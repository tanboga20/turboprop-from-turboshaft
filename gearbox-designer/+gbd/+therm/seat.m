function s = seat(d, D_out, fit, T, mats)
%SEAT A fit of two rings at temperature: the interference left, its pressure and stresses.
%   s = gbd.therm.seat(d, D_out, fit, T, mats)
%     d      [bore, joint] of the inner part [mm]: its bore (0 for a solid part) and the
%            diameter of the joint; one number is a solid part
%     D_out  outside diameter of the outer part [mm]
%     fit    [least, most] interference on the diameter at 20 °C [µm], negative for a
%            clearance: -[P20max, P20min] of gbd.calc.fits.fit
%     T      inner, outer: the temperatures of the two parts [°C], numbers or columns; optional
%            n: the speed both turn at [rpm], 0 when left out
%     mats   inner, outer: their materials, structs with alpha [1/K] (gbd.therm.material), E
%            [MPa] and nu [-] (gbd.therm.elastic); for parts that turn also rho [kg/m³]
%   s has a row per temperature. Where it has two columns, they are those of fit:
%     fit          the fit at 20 °C as given [µm]
%     change       what the temperatures add to it, 1000 d (alpha_i (T_i - 20) -
%                  alpha_o (T_o - 20)) [µm]
%     turn         what the rotation adds [µm]: the outer part widens more than the inner one
%                  (gbd.therm.spin), so that it is negative
%     I            the interference at temperature and speed [µm], negative: a clearance
%     gap          the largest clearance, 0 where the parts still touch all round [µm]
%     p            the pressure in the joint [MPa], 0 where there is a clearance
%     hoop_outer   hoop stress at the bore of the outer part [MPa]
%     hoop_inner   hoop stress at the bore of the inner part [MPa], negative: pressed
%     eq_outer     equivalent stress at the bore of the outer part by Tresca [MPa]
%     eq_turn      the part of it that comes from the rotation [MPa]
%     eq_per_um    what 1 µm of interference at 20 °C adds to it [MPa/µm]
%     per_um       what the same adds to I [µm/µm], 1: gbd.therm.play knows seats with less
%     dD_out       growth of the outside diameter of the outer part by the pressure [µm]
%     turn_out     growth of the same diameter by the rotation [µm]
%     dD_in        change of the bore of the inner part by the pressure [µm], negative
%   A seat that is loose carries no pressure and moves nothing.
%   Each part has one temperature and one expansion coefficient; the walls are thick
%   cylinders and stay elastic. The smoothing of rough surfaces is left out (NSK: about 2 %
%   of the interference for a ground shaft of 100 mm).
%   Sources: NSK, Technical Report CAT. No. E728h, 3.3 (change with temperature), 3.4,
%   Table 1 (pressure and stress), 4.3 and 4.4 (raceways). For two materials the pressure is
%   that of calc/tolerances/tl_lame.m of the earlier T700 study. Both parts turn together, also
%   a ring that is loose: it then runs a little slower, which is left out.
%   Error gbd:therm:seat when the diameters do not grow outwards.

d = double(d(:).');
if isscalar(d)
    d = [0 d];
end
if ~(numel(d) == 2 && d(1) >= 0 && d(1) < d(2) && d(2) < D_out)
    error('gbd:therm:seat', 'A seat needs 0 <= bore < joint < outside diameter, not %s.', mat2str([d D_out], 5));
end
if ~isfield(T, 'n')
    T.n = 0;
end
T = columnsOf(T, {'inner', 'outer', 'n'});
[in, out] = deal(mats.inner, mats.outer);
Qi = (d(1) / d(2))^2;
Qo = (d(2) / D_out)^2;
flex = 1000 * d(2) * (((1 + Qo) / (1 - Qo) + out.nu) / out.E + ((1 + Qi) / (1 - Qi) - in.nu) / in.E);  % µm/MPa

s = struct('fit', double(fit(:).'));
s.change = 1000 * d(2) * (in.alpha * (T.inner - 20) - out.alpha * (T.outer - 20));
[s.turn, s.eq_turn, s.turn_out, core] = deal(zeros(size(T.n)));
if any(T.n ~= 0)
    ring = gbd.therm.spin(d(2), D_out, out, T.n);
    shaft = gbd.therm.spin(d(1), d(2), in, T.n);
    [s.turn, s.eq_turn, s.turn_out, core] = deal(shaft.out - ring.bore, ring.hoop, ring.out, shaft.hoop);
end
s.I = s.fit + s.change + s.turn;
s.gap = max(0, -s.I(:, 1));
s.p = max(0, s.I) / flex;
s.gap(isnan(s.I(:, 1))) = NaN;              % max leaves a NaN out
s.p(isnan(s.I)) = NaN;
s.hoop_outer = s.p * (1 + Qo) / (1 - Qo) + s.eq_turn;
s.hoop_inner = -2 * s.p / (1 - Qi) + core;
if Qi == 0
    s.hoop_inner = -s.p + core;             % a solid part has the same stress everywhere
end
s.eq_outer = 2 * s.p / (1 - Qo) + s.eq_turn;
s.eq_per_um = 2 / (1 - Qo) / flex;
s.per_um = ones(size(s.change));
s.dD_out = 1000 * D_out * 2 * s.p * Qo / ((1 - Qo) * out.E);
s.dD_in = -1000 * d(1) * 2 * s.p / ((1 - Qi) * in.E);
end
