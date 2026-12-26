function [tilt, r] = windUp(c)
%WINDUP How far the torque of a design's carrier tilts its planet pins, quickly.
%   [tilt, r] = gbd.calc.carrierfea.windUp(c) for a planetary stage c with the fields N, zs, zp,
%   m, b, d_pin [mm] and F, the load of one pin [N]. tilt is the angle of the pin against the
%   axis in the plane of its load [rad], r the output of gbd.calc.carrierfea.carrierBeams.
%   The carrier is that of the planet carrier page (gbd.calc.carrierfea.designSets): the pin
%   with a bore of half its diameter, no gap to the plates, posts that take the room between
%   the planets, none where they would be thinner than 5 mm (gbd.calc.carrierfea.compute).
%   c.E and c.nu are the stiffness of a carrier that is not of steel [MPa, -]; its pins are taken as
%   soft as its posts. Without them it is that of steel.
%   Beams between rigid plates are the stiff side of the answer. The tilt grows with F.

persistent own
if isempty(own)
    own = gbd.calc.defaults(gbd.calc.carrierfea.spec());
end
m = struct('E', own.E_MPa, 'nu', own.nu);
if isfield(c, 'E')
    m = struct('E', c.E, 'nu', c.nu);
end
a = c.m * (c.zs + c.zp) / 2;
w = 2 * a * sin(pi / c.N) - c.m * (c.zp + 2) - 2 * own.clear_mm;
t = c.m * (c.zp - 2) - 2 * own.clear_mm;
if min(w, t) < 5
    [w, t] = deal(0);
else
    w = min(w, sqrt(8 * a * t));
end
r = gbd.calc.carrierfea.carrierBeams(struct('b', c.b, 'gap', 0, 'E', m.E, 'nu', m.nu, ...
    'd_pin', c.d_pin, 'd_bore', 0.5 * c.d_pin, 'post_w', w, 'post_t', t, 'F', c.F));
tilt = r.tilt_um / 1000 / c.b;
end
