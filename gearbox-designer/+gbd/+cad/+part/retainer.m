function p = retainer(id, h)
%RETAINER The steel ring that is bolted to the housing before the end of a liner.
%   p = gbd.cad.part.retainer(id, h), a part of gbd.cad.newPart: h what
%   gbd.cad.plan.linerHold gives. Lengths in mm.
%
%   The ring keeps the liner of a four-point bearing from leaving the housing. Its bore is the
%   edge that holds the outer ring of the bearing beside it, so the shaft turns freely in it.
%   The screws are standard parts and are not modelled.
%   Beside the ring of a close shaft it has a straight edge.
%   Frame: the axis is Z, z = 0 the first face of the ring. The first straight edge lies towards
%   +x, so an instance is turned by the angle h.ring.flats(1). Features 'Body' (Shaft,
%   args.profile), 'ScrewHoles' (Pocket, args.circles) and 'Flat', 'Flat_2' ... (Pocket,
%   args.outline). Parameters bore, D_out, L, n_screws, n_places, d_hole, D_bc and
%   flat, flat_2 ..., the distance of an edge from the axis. Surfaces face_a and face_b (gear_face). Group 4, material carb_steel.

[r, s] = deal(h.ring, h.screw);
if ~(r.D_o > s.D_bc + s.hole && s.D_bc - s.hole > r.D_i && r.t > 0)
    error('gbd:cad:retainer', 'No retaining ring with the bore %.4g, the outside %.4g and the bolt circle %.4g mm.', ...
        r.D_i, r.D_o, s.D_bc);
end
p = gbd.cad.newPart(id, 'retainer');
p.group = 4;
p.make_buy = 'make';
p.material = 'carb_steel';
p.qty = 1;
turn = 0;
if ~isempty(r.flats)
    turn = r.flats(1, 1);
end
a = s.angles(:) - turn;
holes = [s.D_bc / 2 * cosd(a), s.D_bc / 2 * sind(a), repmat(s.hole, s.n, 1)];
rz = [r.D_i / 2 0; r.D_o / 2 0; r.D_o / 2 r.t; r.D_i / 2 r.t];
for k = 4:-1:1
    path(k) = struct('type', 'line', 'p', [rz(k, :); rz(mod(k, 4) + 1, :)], 'c', [], 'ccw', false);
end
p.profile = path;
p.features = struct('name', {'Body', 'ScrewHoles'}, 'type', {'Shaft', 'Pocket'}, 'body', 'PartBody', 'count', 1, ...
    'args', {struct('profile', path), struct('outline', [], 'circles', holes, 'z0', 0, 'z1', r.t)});
lost = 0;
names = {'bore', 'D_out', 'L', 'n_screws', 'n_places', 'd_hole', 'D_bc'};
for k = 1:size(r.flats, 1)
    [path, A] = gbd.cad.part.flatCut([0 0], r.D_o, r.flats(k, :) - [turn 0]);
    tail = sprintf('_%d', k);
    tail = tail(1:end * (k > 1));
    p.features(end + 1) = struct('name', ['Flat' tail], 'type', 'Pocket', 'body', 'PartBody', 'count', 1, ...
        'args', struct('outline', path, 'circles', [], 'z0', 0, 'z1', r.t));
    names{end + 1} = ['flat' tail]; %#ok<AGROW>
    lost = lost + A;
end
calc = 'calc:gbd.cad.plan.linerHold';
units = repmat({'mm'}, size(names));
units(4:5) = {'–'};
p.params = struct('name', names, 'value', num2cell([r.D_i, r.D_o, r.t, s.n, s.places, s.hole, s.D_bc, reshape(r.flats(:, 2), 1, [])]), ...
    'unit', units, 'source', [{'rule:outer_land'}, repmat({calc}, 1, numel(names) - 1)]);
p.surfaces = struct('id', {'face_a', 'face_b'}, 'type', 'gear_face', 'd', NaN, 'z0', {0, r.t}, 'z1', {0, r.t}, 'center', [0 0]);
p.refs = struct('name', {'AXIS_Z', 'REF_A'}, 'type', {'line', 'plane'}, 'z', {NaN, 0}, 'use', {'axis', 'axial'}, ...
    'center', {[0 0], [0 0]});
p.volume_mm3 = (pi / 4 * (r.D_o^2 - r.D_i^2 - s.n * s.hole^2) - lost) * r.t;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end
