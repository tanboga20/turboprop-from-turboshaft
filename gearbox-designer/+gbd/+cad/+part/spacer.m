function p = spacer(id, a, b)
%SPACER The ring between the inner rings of two bearings on a shaft.
%   p = gbd.cad.part.spacer(id, a, b), a part of gbd.cad.newPart: a and b two neighbours of
%   gbd.cad.plan.bearingRow, a behind b. Lengths in mm.
%
%   The shoulder of a liner keeps the outer rings of the two apart; this ring keeps the inner
%   ones apart by the same width, so that a nut on the shaft clamps them as one stack. Its
%   outside is the shoulder diameter d + shoulder_ratio (D - d) of the smaller bearing, below
%   the outside of the inner rings.
%   Frame: the axis is Z, z = 0 the face towards a. Feature 'Ring' (Shaft). Parameters bore,
%   D_out and W, surfaces face_a and face_b (gear_face). Group 3, material carb_steel.

[d, W] = deal(a.d, b.z - a.z - a.B);
D = min([a.d + gbd.cad.rule('shoulder_ratio') * (a.D - a.d), b.d + gbd.cad.rule('shoulder_ratio') * (b.D - b.d)]);
if ~(D > d && W > 0)
    error('gbd:cad:spacer', 'No spacer with the bore %.4g, the outside %.4g and the width %.4g mm.', d, D, W);
end
p = gbd.cad.newPart(id, 'spacer');
p.group = 3;
p.make_buy = 'make';
p.material = 'carb_steel';
p.qty = 1;
rz = [d / 2, 0; D / 2, 0; D / 2, W; d / 2, W];
next = circshift(rz, -1);
for k = 4:-1:1
    p.profile(k).type = 'line';
    p.profile(k).p = [rz(k, :); next(k, :)];
    p.profile(k).c = [];
    p.profile(k).ccw = false;
end
p.params = struct('name', {'bore', 'D_out', 'W'}, 'value', {d, D, W}, 'unit', 'mm', ...
    'source', {'layout', 'rule:shoulder_ratio', 'layout'});
p.surfaces = struct('id', {'face_a', 'face_b'}, 'type', 'gear_face', 'd', NaN, 'z0', {0, W}, 'z1', {0, W}, 'center', [0 0]);
p.refs = struct('name', {'AXIS_Z', 'REF_A'}, 'type', {'line', 'plane'}, 'z', {NaN, 0}, 'use', {'axis', 'axial'}, ...
    'center', {[0 0], [0 0]});
p.features = struct('name', 'Ring', 'type', 'Shaft', 'body', 'PartBody', 'count', 1, 'args', struct('profile', p.profile));
p.volume_mm3 = pi / 4 * (D^2 - d^2) * W;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
end
