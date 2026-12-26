function x = propShaft(L, in, stations, b)
%PROPSHAFT The propeller shaft of a design, as gbd.cad.plan.shaftPart takes it.
%   x = gbd.cad.plan.propShaft(L, in, stations, b): stations what the shaft carries behind
%   its outer bearings b (gbd.cad.plan.bearingRow). The last of b ends at the front face of the
%   housing. How far the flange stands in front of it, its size and its bolt holes are those
%   of in.prop_flange (gbd.cad.plan.propFlange). The shoulder that holds the last bearing
%   (gbd.cad.part.shaft) stands in between. Where the heads of the propeller bolts would meet
%   it, the flange stands that much further ahead. The mass model is
%   gbd.arch.layout.propShaftMass.

F = in.prop_flange;
z = b(end).z + b(end).B + F.gap;
if ~isempty(b(end).seat) && ~isempty(b(end).seat.hold)
    h = b(end).seat.hold;                          % the ring and the heads of its screws lie before the front face
    out = h.ring.t + h.screw.head;
    if ~isempty(F.holes) && F.circle / 2 - gbd.cad.rule('prop_bolt_head') / 2 * F.d_bolt < h.ring.D_o / 2 + gbd.cad.rule('running_clearance')
        z = z + out;                               % the propeller bolts go in between the two
    else
        z = max(z, z - F.gap + out + gbd.cad.rule('running_clearance'));
    end
end
collar = gbd.cad.rule('shoulder_ratio') * (b(end).D - L.prop.sh.d_o) / 2;  % as high as it is wide
if ~isempty(F.holes) && F.circle / 2 - gbd.cad.rule('prop_bolt_head') / 2 * F.d_bolt ...
        < L.prop.sh.d_o / 2 + collar + gbd.cad.rule('running_clearance')
    z = z + collar;
end
x = struct('sh', L.prop.sh, 'stations', [stations, gbd.cad.plan.station(b)], ...
    'flange', z, 'xy', [0 0], 'src', 'L.prop.sh.', ...
    'mass', gbd.arch.layout.propShaftMass(L.prop.sh, in), 'pattern', F);
end
