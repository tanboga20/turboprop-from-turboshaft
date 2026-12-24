function p = sleeve(id, S, e, dir)
%SLEEVE The standing sleeve that passes the oil into a turning planet carrier.
%   p = gbd.cad.oil.sleeve(id, S, e, dir), a part of gbd.cad.newPart with its one instance in place:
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
%   Volume in closed form but for one integral: the turned part less the drilling along the
%   axis, less the one across from its axis to the bottom of the groove, plus the quarter
%   (4/3) r³ of the body two equal cylinders share, which both take away, less the drain.
%   Surfaces: oil_gap (the side of the carrier), groove, foot (flange_face, on the wall).

z0 = min(S.profile(:, 2));
rz = S.profile - [0 z0];
seg = turned(rz);
d = S.d_axial;
rho = d / 2;
zg = S.z_groove - z0;
zw = S.z_wall - z0;
[rb, ro] = deal(S.r_groove(1), S.r_groove(2));
from = zw;
if ~isempty(S.face)                                        % the drilling starts at the bottom of the groove in the foot
    from = zw + S.face(3);
end
along = pi * rho^2 * abs(zg - from);
across = abs(saddle(rho, rb) - S.r_axial * pi * rho^2);
p = oilPart(id, 'sleeve', 'carb_steel', 'cad_part_oil_sleeve');
stage = regexp(p.id, '\d$', 'match', 'once');
if ~isempty(stage)
    p.name_tr = [p.name_tr ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'tr'), str2double(stage))];
    p.name_en = [p.name_en ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'en'), str2double(stage))];
end
p.profile = seg;
features = {'Body', 'Shaft', struct('profile', seg)
    'Axial', 'Drill', struct('from', [S.r_axial 0 from], 'to', [S.r_axial 0 zg], 'd', d)
    'Radial', 'Drill', struct('from', [S.r_axial 0 zg], 'to', [rb + sign(ro - rb), 0, zg], 'd', d)};
drained = 0;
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
    features(end + 1, :) = {'Drain', 'Drill', struct('from', [(ri - 1) * u, zd], 'to', [(out + 1) * u, zd], 'd', dd)};
    drained = saddle(dd / 2, out) - saddle(dd / 2, ri);
end
p = made(p, {'d_run', 2 * ro, 'mm', 'rule:sleeve_gap'; 'd_out', 2 * max(rz(:, 1)), 'mm', 'layout'; ...
    'length', max(rz(:, 2)), 'mm', 'layout'; 'groove_w', S.w_groove, 'mm', 'layout'; ...
    'groove_depth', abs(ro - rb), 'mm', 'rule:groove_depth'; 'd_drill', d, 'mm', 'calc:gbd.cad.oil.routes'}, ...
    {'oil_gap', 'oil_seal', 2 * ro, 0, max(rz(:, 2)), [0 0]; 'groove', 'oil_groove', 2 * rb, ...
    zg - S.w_groove / 2, zg + S.w_groove / 2, [0 0]; 'foot', 'flange_face', NaN, zw, zw, [0 0]}, ...
    features, turnedVolume(seg) - along - across + 4 / 3 * rho^3 - drained);
p.instances = struct('name', [p.id '.1'], 'R', frameOf([0 0 1], [e 0]), 't', [0 0 z0], 'explode', [0 0 0], 'phase', 0);
end
