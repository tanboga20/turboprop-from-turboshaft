function parts = sleeve(id, S, e, dir)
%SLEEVE The standing sleeve that passes the oil into a turning planet carrier.
%   parts = gbd.cad.oil.sleeve(id, S, e, dir), a part of gbd.cad.newPart with its one instance in place:
%   S the sleeve of a branch (gbd.cad.oil.routes, field sleeve), e [x y] the side on which its
%   drilling lies, dir [x y] the direction of the weight. Lengths in mm.
%
%   Frame of the part: Z the axis of the carrier, z = 0 the end of the sleeve nearer to the
%   rear of the gearbox, X towards the drilling. A turned part with an annular groove on the
%   side of the carrier, a drilling 'Axial' from the face on the wall to the plane of the
%   groove (under a shaft that leaves no room for it in the wall it starts in a groove of the
%   foot), and 'Radial' from there one millimetre into the groove. The oil that gathers inside a
%   sleeve ahead of the carrier leaves it through 'Drain', at its lowest place, or beside the
%   drilling where that lies there. Screws and piston rings are not modelled.
%   Volume: the turned part less what the holes take away, found along lines through them
%   (gbd.cad.oil.drill). The groove can be narrower than the drilling: then the last millimetre
%   of 'Radial' cuts the steel on both sides of it too.
%   Surfaces: oil_gap (the side of the carrier), groove, foot (flange_face, on the wall).
%   A sleeve of aluminium (S.ring, private/transfer) is two parts: this one, with the surface ring_seat
%   in place of oil_gap and groove, and behind it in the row the ring of steel shrunk into it. The ring
%   has the groove, the end of 'Radial' and the two surfaces of the groove. Its id is that of the sleeve
%   with _ring before the digit of the stage. Its parameters fit_least and fit_most are the
%   interference in the sleeve at 20 °C.

z0 = min(S.profile(:, 2));
rz = S.profile - [0 z0];
seg = turned(rz);
d = S.d_axial;
zg = S.z_groove - z0;
zw = S.z_wall - z0;
[rb, ro] = deal(S.r_groove(1), S.r_groove(2));
lined = ~isempty(S.ring);
from = zw;
if ~isempty(S.face)                                        % the drilling starts at the bottom of the groove in the foot
    from = zw + S.face(3);
end
in = 'carb_steel';
bore = rb;                                                 % where 'Radial' leaves this part
if lined
    in = 'al6061';
    bore = ro + S.ring.t;
end
p = named(id, in, 'cad_part_oil_sleeve');
if lined
    p.grade = '6061';                                      % its kind is of steel (gbd.mat.today)
end
p.profile = seg;
holes = struct('name', {'Axial', 'Radial'}, 'from', {[S.r_axial 0 from], [S.r_axial 0 zg]}, ...
    'to', {[S.r_axial 0 zg], [bore + sign(ro - rb), 0, zg]}, 'd', d);
if ~isempty(S.drain)
    [zd, dd] = deal(S.drain(1) - z0, S.drain(2));
    on = S.profile(:, 2) >= S.z_wall - 1e-6;               % the section beside the wall, from the inside to the outside
    [ri, out] = deal(min(S.profile(on, 1)), max(S.profile(on, 1)));
    beside = 2 * asin(min((d + dd + 4) / 2 / (S.r_axial - d / 2), 1));       % 2 mm of steel between the two holes
    low = atan2(e(1) * dir(2) - e(2) * dir(1), e * reshape(dir, 2, 1));
    if abs(low) < beside
        low = beside * (1 - 2 * (low < 0));
    end
    u = [cos(low), sin(low)];
    holes(end + 1) = struct('name', 'Drain', 'from', [(ri - 1) * u, zd], 'to', [(out + 1) * u, zd], 'd', dd);
end
own = {'d_out', 2 * max(rz(:, 1)), 'mm', 'layout'; 'length', max(rz(:, 2)), 'mm', 'layout'; ...
    'd_drill', d, 'mm', 'calc:gbd.cad.oil.routes'};
foot = {'foot', 'flange_face', NaN, zw, zw, [0 0]};
if lined
    own = [{'d_ring', 2 * bore, 'mm', 'layout'}; own];
    faces = [{'ring_seat', 'oil_ring_seat', 2 * bore, S.ring.z(1) - z0, S.ring.z(2) - z0, [0 0]}; foot];
else
    [run, faces] = groove(S, z0, max(rz(:, 2)));
    own = [run; own];
    faces = [faces; foot];
end
p = made(p, own, faces, {'Body', 'Shaft', struct('profile', seg)}, turnedVolume(seg));
p = gbd.cad.oil.drill(p, [], holes);
turn = frameOf([0 0 1], [e 0]);
p.instances = struct('name', [p.id '.1'], 'R', turn, 't', [0 0 z0], 'explode', [0 0 0], 'phase', 0);
parts = p;
if ~lined
    return
end

% ---- the ring of steel
z0 = S.ring.z(1);
seg = turned(S.ring.profile - [0 z0]);
stage = regexp(id, '\d*$', 'match', 'once');
q = named([id(1:end - numel(stage)) '_ring' stage], 'carb_steel', 'cad_part_oil_sleeve_ring');
q.profile = seg;
[run, faces] = groove(S, z0, diff(S.ring.z));
fit = S.ring.seat.fit;
q = made(q, [run; {'d_out', 2 * bore, 'mm', 'layout'; 'length', diff(S.ring.z), 'mm', 'layout'; ...
    'fit_least', fit(1), 'µm', 'calc:gbd.cad.plan.linerSize'; 'fit_most', fit(2), 'µm', 'calc:gbd.cad.plan.linerSize'}], ...
    [faces; {'outside', 'oil_ring_seat', 2 * bore, 0, diff(S.ring.z), [0 0]}], ...
    {'Body', 'Shaft', struct('profile', seg)}, turnedVolume(seg));
q = gbd.cad.oil.drill(q, [], struct('name', 'Radial', 'from', [bore - sign(ro - rb), 0, S.z_groove - z0], ...
    'to', [rb + sign(ro - rb), 0, S.z_groove - z0], 'd', d));
q.instances = struct('name', [q.id '.1'], 'R', turn, 't', [0 0 z0], 'explode', [0 0 0], 'phase', 0);
parts = [p, q];
end

function p = named(id, material, name)
% The part without its shape, with the stage in its name where the id ends with a digit.
p = oilPart(id, 'sleeve', material, name);
stage = regexp(p.id, '\d$', 'match', 'once');
if ~isempty(stage)
    p.name_tr = [p.name_tr ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'tr'), str2double(stage))];
    p.name_en = [p.name_en ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'en'), str2double(stage))];
end
end

function [run, faces] = groove(S, z0, L)
% The parameters and the surfaces of the side of the carrier, in a part of the length L that begins at z0.
[rb, ro] = deal(S.r_groove(1), S.r_groove(2));
run = {'d_run', 2 * ro, 'mm', 'rule:sleeve_gap'; 'groove_w', S.w_groove, 'mm', 'layout'; ...
    'groove_depth', abs(ro - rb), 'mm', 'rule:groove_depth'};
faces = {'oil_gap', 'oil_seal', 2 * ro, 0, L, [0 0]; ...
    'groove', 'oil_groove', 2 * rb, S.z_groove - z0 - S.w_groove / 2, S.z_groove - z0 + S.w_groove / 2, [0 0]};
end
