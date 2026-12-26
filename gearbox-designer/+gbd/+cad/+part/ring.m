function p = ring(id, G, D_out, opts)
%RING An internal gear (ring gear) of the part plan.
%   p = gbd.cad.part.ring(id, G, D_out)
%   p = gbd.cad.part.ring(id, G, D_out, opts)
%
%   G as gbd.cad.part.gear takes it; its da is the tip diameter of a ring cut shorter than
%   the full addendum (stage.dar). D_out [mm] is the outer diameter. opts: group, qty and
%   src of gbd.cad.part.gear; pins, a struct with d and at: grooves of the diameter d [mm] over
%   the width of the ring, their middles on its outside at the angles at [deg from X], for
%   the pins that keep it from turning.
%
%   The part (gbd.cad.newPart) turns about Z, its teeth run from z = 0 to b and one tooth
%   space is centred on +Y at the first face. The blank is a tube from the tip circle to
%   D_out, the spaces are cut outwards. Volume: pi/4 (D_out² - da²) b less z times the area
%   of a tooth space times b.
%   Features and their args as those of gbd.cad.part.gear, and 'PinGrooves' ('Pocket',
%   args.circles). Surfaces: outer (outer_seat),
%   teeth (d the tip diameter), face_a (z = 0), face_b. References: AXIS_Z, and REF_A at
%   face_a.
%   Error gbd:cad:gear for an outer diameter inside the root circle.

if nargin < 4
    opts = struct();
end
[G, g] = gearInput(G, true);
if ~(isscalar(D_out) && D_out / 2 > g.rf)
    error('gbd:cad:gear', 'The outer diameter of a ring (%.4g mm) lies inside its root circle (%.4g mm).', ...
        D_out, 2 * g.rf);
end
p = gearStart(id, 'ring', 'nitr_steel', opts);
[p, V] = gearTeeth(p, opts, G, g, 0, [Inf Inf]);
p = gearParam(p, opts, 'D_out', D_out, 'mm');
p.surfaces = [gearSurface('outer', 'outer_seat', D_out, 0, G.b), p.surfaces];
ro = D_out / 2;
if isfield(opts, 'pins')
    [d, at] = deal(opts.pins.d, reshape(opts.pins.at, [], 1));
    if d / 2 >= ro - g.rf
        error('gbd:cad:gear', 'A pin groove of %.4g mm cuts through the rim of the ring.', d);
    end
    p = gearParam(p, opts, 'pin_groove_n', numel(at), '–', 'calc:gbd.cad.plan.ringHold');
    p = gearParam(p, opts, 'pin_groove_d', d, 'mm', 'calc:gbd.cad.plan.ringHold');
    p.features(end + 1) = struct('name', 'PinGrooves', 'type', 'Pocket', 'body', 'PartBody', 'count', 1, ...
        'args', struct('outline', [], 'circles', [ro * cosd(at), ro * sind(at), repmat(d, numel(at), 1)], ...
        'z0', 0, 'z1', G.b));
    inside = pi * ro^2 + pi / 4 * d^2 - housingArea([], [0 0 D_out; ro 0 d]);
    V = V + numel(at) * inside * G.b;
end
p = gearBody(p, 'Blank', gearPath([g.ra 0; ro 0; ro G.b; g.ra G.b]), V);
end
