function p = flexPin(id, f, opts)
%FLEXPIN The flexible pin of a planet: core, seat and head with the sleeve welded round the head.
%   p = gbd.cad.part.flexPin(id, f)
%   p = gbd.cad.part.flexPin(id, f, opts)
%
%   f: the sizes of gbd.calc.housingfea.flexPin. opts, every field optional: group, qty and src
%   of gbd.cad.part.gear.
%
%   The part (gbd.cad.newPart) turns about Z. z = 0 is the rear face of its head, which lies in
%   the outer face of the rear plate of the carrier; the seat in the front plate ends at z = L.
%   The sleeve ends planet_side_clearance before the front plate. The outer edges have a chamfer of
%   rule('shaft_edge_chamfer') x 45°. A hole of a fifth of the core for the oil runs through its axis: it
%   takes 0.2 % of the stiffness. The fillets at both ends of the core are a note of the drawing,
%   a fifth of the core or what the gap leaves.
%   Pin and sleeve are turned apart, joined by the seam round the head and finished together:
%   one part. The volume is closed form, the feature 'Body' (Shaft, args.profile).
%   Surfaces: race (raceway, the sleeve, on which the rollers run), seat_b (pin_seat, without its
%   chamfer), and core (free, between head and seat). References: AXIS_Z, and REF_A at z = 0.

if nargin < 3
    opts = struct();
end
c = gbd.cad.rule('shaft_edge_chamfer');
side = gbd.cad.rule('planet_side_clearance');
z = [f.head, f.head + f.l, f.head + f.l + f.s_seat];  % the ends of the core and of the seat
open = z(2) - side;
bore = f.bore;
calc = 'calc:gbd.calc.housingfea.flexPin';
p = gearStart(id, 'pin', 'carb_steel', opts);
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
rows = {'d', f.race, 'mm'; 'L', z(3), 'mm'; 'bore', bore, 'mm'; 'b', 2 * f.a, 'mm'
    'd_core', f.d, 'mm'; 'L_core', f.l, 'mm'; 'd_seat', f.d_seat, 'mm'; 'L_seat', f.s_seat, 'mm'
    'd_sleeve', f.sleeve, 'mm'; 'L_sleeve', open, 'mm'; 'head_t', f.head, 'mm'
    'fillet', min(0.2 * f.d, f.gap), 'mm'; 'chamfer', c, 'mm'; 'seat_dev', f.dev, 'µm'};
for k = 1:size(rows, 1)
    p = gearParam(p, opts, rows{k, :}, calc);
end
p.surfaces = [gearSurface('race', 'raceway', f.race, c, open), ...
    gearSurface('seat_b', 'pin_seat', f.d_seat, z(2), z(3) - c)];
[r, ri, rc, rs] = deal(f.race / 2, f.sleeve / 2, f.d / 2, f.d_seat / 2);
p = gearBody(p, 'Body', gearPath([bore / 2, 0; r - c, 0; r, c; r, open; ri, open; ri, z(1); rc, z(1); ...
    rc, z(2); rs, z(2); rs, z(3) - c; rs - c, z(3); bore / 2, z(3)]), 0);
end
