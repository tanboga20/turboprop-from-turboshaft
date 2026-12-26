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
%   Volume: the turned part less what the holes take away, found along lines through them
%   (gbd.cad.oil.drill). The groove can be narrower than the drilling: then the last millimetre
%   of 'Radial' cuts the steel on both sides of it too.
%   Surfaces: oil_gap (the side of the carrier), groove, foot (flange_face, on the wall).

z0 = min(S.profile(:, 2));
rz = S.profile - [0 z0];
seg = turned(rz);
d = S.d_axial;
zg = S.z_groove - z0;
zw = S.z_wall - z0;
[rb, ro] = deal(S.r_groove(1), S.r_groove(2));
from = zw;
if ~isempty(S.face)                                        % the drilling starts at the bottom of the groove in the foot
    from = zw + S.face(3);
end
p = oilPart(id, 'sleeve', 'carb_steel', 'cad_part_oil_sleeve');
stage = regexp(p.id, '\d$', 'match', 'once');
if ~isempty(stage)
    p.name_tr = [p.name_tr ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'tr'), str2double(stage))];
    p.name_en = [p.name_en ' ' sprintf(gbd.ui.str('cad_stage_suffix', 'en'), str2double(stage))];
end
p.profile = seg;
holes = struct('name', {'Axial', 'Radial'}, 'from', {[S.r_axial 0 from], [S.r_axial 0 zg]}, ...
    'to', {[S.r_axial 0 zg], [rb + sign(ro - rb), 0, zg]}, 'd', d);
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
p = made(p, {'d_run', 2 * ro, 'mm', 'rule:sleeve_gap'; 'd_out', 2 * max(rz(:, 1)), 'mm', 'layout'; ...
    'length', max(rz(:, 2)), 'mm', 'layout'; 'groove_w', S.w_groove, 'mm', 'layout'; ...
    'groove_depth', abs(ro - rb), 'mm', 'rule:groove_depth'; 'd_drill', d, 'mm', 'calc:gbd.cad.oil.routes'}, ...
    {'oil_gap', 'oil_seal', 2 * ro, 0, max(rz(:, 2)), [0 0]; 'groove', 'oil_groove', 2 * rb, ...
    zg - S.w_groove / 2, zg + S.w_groove / 2, [0 0]; 'foot', 'flange_face', NaN, zw, zw, [0 0]}, ...
    {'Body', 'Shaft', struct('profile', seg)}, turnedVolume(seg));
p = gbd.cad.oil.drill(p, [], holes);
p.instances = struct('name', [p.id '.1'], 'R', frameOf([0 0 1], [e 0]), 't', [0 0 z0], 'explode', [0 0 0], 'phase', 0);
end
