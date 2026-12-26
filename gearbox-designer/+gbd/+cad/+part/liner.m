function p = liner(id, s)
%LINER The steel liner of a bearing seat, with the shoulder the outer rings stand against.
%   p = gbd.cad.part.liner(id, s), a part of gbd.cad.newPart: s the seat of
%   gbd.cad.plan.linerSeat. Lengths in mm.
%
%   Frame: the axis is Z, z = 0 the rear end of the liner. A turned part: a tube with a bore
%   for each bearing and, where s has one, a shoulder inside. The outer rings touch it on the
%   rim outer_land wide; nearer to the axis it stands back by running_clearance, as cage and
%   inner ring turn there. Its own bore clears the shaft shoulder, d + shoulder_ratio (D - d),
%   by running_clearance, and a closed liner has none. Round the outside runs an oil groove at
%   the height of the oil drilling. The drillings themselves come with the oil system
%   (gbd.cad.oil.addTo).
%   The bore of a four-point bearing is wider than its ring, which stands free there
%   (gbd.cad.plan.ringGap): a surface of the type ring_gap, no seat.
%   Beside the shoulder a hole goes through the wall for each bearing. Its pin keeps the outer
%   ring from turning: it reaches into the retaining slot at the edge of the ring (Schaeffler,
%   "Locking pins engage in these retaining slots and locate the outer ring in the housing",
%   slots to ISO 20515, gbd.cad.plan.ringSlot). The holes lie 45° from X, along which the oil
%   drilling runs.
%   Features: 'Body' (Shaft, args.profile) and 'PinHole_<k>' (Drill), one for seat k.
%   Volume in closed form by Pappus, less the holes (gbd.cad.oil.drill).
%     surfaces  od (outer_seat), seat_1 and seat_2 (bearing_seat_housing or ring_gap) in the
%               order of z, shoulder_1 and shoulder_2 (gear_face), the rims
%     params    D_out, t, fit_lo (the least interference in the housing at 20 °C [µm]), L,
%               seat_d_<k>, seat_b_<k> and gap_<k>, the room round the ring; with a shoulder also
%               flange_z0, flange_z1, z_oil, d_i (its bore, 0 when closed), groove_w, groove_t,
%               and d_pin_<k>, L_pin_<k> and z_pin_<k>, the pin of seat k and the height of its hole
%   Group 4, material carb_steel, grade of its kind.

rule = @gbd.cad.rule;
c = rule('running_clearance');
z = @(x) x - s.z0;
[R, L] = deal(s.D_out / 2, s.z1 - s.z0);
b = s.bearings;
n = numel(b);
p = gbd.cad.newPart(id, 'liner');
p.group = 4;
p.make_buy = 'make';
p.material = 'carb_steel';
p.qty = 1;

rows = {
    'D_out', s.D_out, 'mm', 'calc:gbd.cad.plan.linerSize'
    't', s.size.t, 'mm', 'calc:gbd.cad.plan.linerSize'
    'fit_lo', s.size.fit(1), 'µm', 'calc:gbd.cad.plan.linerSize'
    'L', L, 'mm', 'layout'};
faces = {'od', 'outer_seat', s.D_out, 0, L, [0 0]};
for k = 1:n
    gap = (b(k).bore - b(k).D) / 2;
    type = 'bearing_seat_housing';
    if gap > 0
        type = 'ring_gap';
    end
    rows(end + 1, :) = {sprintf('seat_d_%d', k), b(k).bore, 'mm', 'layout'}; %#ok<AGROW>
    rows(end + 1, :) = {sprintf('gap_%d', k), gap, 'mm', 'calc:gbd.cad.plan.ringGap'}; %#ok<AGROW>
    rows(end + 1, :) = {sprintf('seat_b_%d', k), b(k).z1 - b(k).z0, 'mm', 'layout'}; %#ok<AGROW>
    faces(end + 1, :) = {sprintf('seat_%d', k), type, b(k).bore, z(b(k).z0), z(b(k).z1), [0 0]}; %#ok<AGROW>
end

holes = struct('name', {}, 'from', {}, 'to', {}, 'd', {});
if isempty(s.flange)
    rz = [b(1).bore / 2, 0; b(1).bore / 2, L; R, L; R, 0];
    if n == 2                              % two bores that meet without a shoulder
        m = z(b(1).z1);
        rz = [b(1).bore / 2, 0; b(1).bore / 2, m; b(2).bore / 2, m; b(2).bore / 2, L; R, L; R, 0];
    end
else
    f = z(s.flange);
    ri = s.ri;
    rim = [b.D] / 2 - rule('outer_land') * ([b.D] - [b.d]) / 2;
    behind = find([b.z1] <= s.flange(1) + 1e-9, 1);        % the bearing on each side of it
    ahead = find([b.z0] >= s.flange(2) - 1e-9, 1);
    rz = zeros(0, 2);
    if isempty(behind)
        rz = [ri, f(1)];
    else
        rz = [rz; b(behind).bore / 2, 0; b(behind).bore / 2, f(1); rim(behind), f(1); rim(behind), f(1) + c; ri, f(1) + c];
        faces(end + 1, :) = {sprintf('shoulder_%d', behind), 'gear_face', NaN, f(1), f(1), [0 0]};
    end
    if isempty(ahead)
        rz = [rz; ri, f(2)];
    else
        rz = [rz; ri, f(2) - c; rim(ahead), f(2) - c; rim(ahead), f(2); b(ahead).bore / 2, f(2); b(ahead).bore / 2, L];
        faces(end + 1, :) = {sprintf('shoulder_%d', ahead), 'gear_face', NaN, f(2), f(2), [0 0]};
    end
    [g, w] = deal(rule('liner_groove'), rule('liner_drill') + 2 * c);
    w = min(w, 2 * min(z(s.oil) - f(1), f(2) - z(s.oil)) - 3);     % 1.5 mm at least up to an open end
    m = z(s.oil);
    rz = [rz; R, L; R, m + w / 2; R - g, m + w / 2; R - g, m - w / 2; R, m - w / 2; R, 0];
    rows = [rows; {
        'flange_z0', f(1), 'mm', 'layout'
        'flange_z1', f(2), 'mm', 'layout'
        'z_oil', m, 'mm', 'layout'
        'd_i', 2 * ri, 'mm', 'rule:running_clearance'
        'groove_w', w, 'mm', 'layout'
        'groove_t', g, 'mm', 'rule:liner_groove'}];
    e = [1 1 0] / sqrt(2);
    for k = [behind, ahead]
        q = gbd.cad.plan.ringSlot(b(k).D, R - b(k).bore / 2, (b(k).bore - b(k).D) / 2);
        at = f(2) + q.at;
        if k == behind
            at = f(1) - q.at;
        end
        holes(end + 1) = struct('name', sprintf('PinHole_%d', k), 'from', (R + 1) * e + [0 0 at], ...
            'to', (b(k).D / 2 - 1) * e + [0 0 at], 'd', q.pin); %#ok<AGROW>
        rows = [rows; {sprintf('d_pin_%d', k), q.pin, 'mm', 'calc:gbd.cad.plan.ringSlot'
            sprintf('L_pin_%d', k), q.L, 'mm', 'calc:gbd.cad.plan.ringSlot'
            sprintf('z_pin_%d', k), at, 'mm', 'calc:gbd.cad.plan.ringSlot'}]; %#ok<AGROW>
    end
end
p.profile = linePath(rz);
p.params = cell2struct(rows, {'name', 'value', 'unit', 'source'}, 2).';
p.surfaces = cell2struct(faces, {'id', 'type', 'd', 'z0', 'z1', 'center'}, 2).';
p.refs = struct('name', {'AXIS_Z', 'REF_A'}, 'type', {'line', 'plane'}, 'z', {NaN, 0}, 'use', {'axis', 'axial'}, ...
    'center', {[0 0], [0 0]});
p.features = struct('name', 'Body', 'type', 'Shaft', 'body', 'PartBody', 'count', 1, 'args', struct('profile', p.profile));
[A, rc] = gbd.cad.profileArea(p.profile);
p.volume_mm3 = 2 * pi * rc * A;
p.mass_kg = p.volume_mm3 * gbd.cad.material(p.material).rho * p.fill;
if ~isempty(holes)
    p = gbd.cad.oil.drill(p, [], holes);
end
end

function seg = linePath(rz)
% The closed path through the rows [r z], without points that repeat the one before.
rz = rz(vecnorm(rz - circshift(rz, 1), 2, 2) > 1e-9, :);
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
