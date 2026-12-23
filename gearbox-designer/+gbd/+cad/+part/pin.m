function p = pin(id, d, L, bore, opts)
%PIN The pin of a planet: a tube held by both carrier plates.
%   p = gbd.cad.part.pin(id, d, L, bore)
%   p = gbd.cad.part.pin(id, d, L, bore, opts)
%
%   Lengths in mm: d the outer diameter, L the length over both plates, bore the diameter
%   of its hole, 0 for a solid pin. opts, every field optional: b, the length between the
%   plates (left out: that of the carrier of gbd.cad.part.carrier which L reaches through,
%   L = b_p (1 + 2 carrier_plate_ratio) + 2 c_s with the planets' width b_p and c_s =
%   planet_side_clearance, so b = b_p + 2 c_s); group, qty and src of gbd.cad.part.gear.
%
%   The part (gbd.cad.newPart) turns about Z, from z = 0 to L, with a chamfer of
%   rule('shaft_edge_chamfer') x 45° on the outer edges. The volume is closed form, the
%   feature 'Body' (Shaft, args.profile).
%   Surfaces: seat_a and seat_b (pin_seat, in the plates, without the chamfers), and race
%   (raceway, between the plates: the inner race of the rollers or, with a plain bearing,
%   the journal). The design gives a journal the diameter of the planet's bore; the
%   clearance between them, brg.plain.psi times it, is not modelled. References: AXIS_Z,
%   and REF_A at z = 0, the end that sits in the first plate.
%   Error gbd:cad:pin for sizes that make no pin.

if nargin < 5
    opts = struct();
end
c = gbd.cad.rule('shaft_edge_chamfer');
side = 2 * gbd.cad.rule('planet_side_clearance');
b = (L - side) / (1 + 2 * gbd.cad.rule('carrier_plate_ratio')) + side;
bSource = 'rule:carrier_plate_ratio';
if isfield(opts, 'b') && ~isempty(opts.b)
    b = opts.b;
    bSource = '';
end
boreSource = '';
if abs(bore - gbd.cad.rule('pin_bore_ratio') * d) < 1e-9 * d
    boreSource = 'rule:pin_bore_ratio';
end
t = (L - b) / 2;
if ~(bore >= 0 && (d - bore) / 2 > c && b > 0 && t > c)
    error('gbd:cad:pin', ['A pin of %.4g x %.4g mm with a bore of %.4g mm and %.4g mm between the ' ...
        'plates leaves no wall or no seat.'], d, L, bore, b);
end
p = gearStart(id, 'pin', 'carb_steel', opts);
p.refs(end + 1) = struct('name', 'REF_A', 'type', 'plane', 'z', 0, 'use', 'axial');
p = gearParam(p, opts, 'd', d, 'mm');
p = gearParam(p, opts, 'L', L, 'mm');
p = gearParam(p, opts, 'bore', bore, 'mm', boreSource);
p = gearParam(p, opts, 'b', b, 'mm', bSource);
p = gearParam(p, opts, 'chamfer', c, 'mm', 'rule:shaft_edge_chamfer');
p.surfaces = [gearSurface('seat_a', 'pin_seat', d, c, t), gearSurface('race', 'raceway', d, t, t + b), ...
    gearSurface('seat_b', 'pin_seat', d, t + b, L - c)];
r = d / 2;
p = gearBody(p, 'Body', gearPath([bore / 2, 0; r - c, 0; r, c; r, L - c; r - c, L; bore / 2, L]), 0);
end
