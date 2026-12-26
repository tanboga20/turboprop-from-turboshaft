function O = obstacles(Y, t, opt)
%OBSTACLES What the accessory gearbox on the take-off t of the reducer Y has to keep clear of.
%   O = obstacles(Y, t, opt) for Y = gbd.agb.site(res) and t one of its take-offs has
%     sides   the faces an accessory may stand on, +1 facing to the rear, -1 to the front. The
%             first one is preferred: away from the reducer. A box in front of the reducer has
%             its accessories beside the nose, since the propeller turns in front of it
%     forced  the other side, that only an accessory asked for on it takes; [] for none
%     inner   circles [x y R] no gear, shaft or bearing of the box may enter: what the engine
%             shaft needs, unless it is the take-off, and the bearing bosses of the reducer
%             that stand out further than that of the take-off, these with room for the joint
%             flange of the box
%     tunnel  circles [x y R] beside which the whole box has to stay, with its joint flange: the
%             engine shaft, unless it is the take-off. A box round a shaft it is not driven from
%             would need a tunnel of its own through both halves
%     flange  how far the joint flange of the box stands out of its outline [mm]
%     rear, front   circles [x y R] no accessory facing that way may enter
%     ribs    [s0 s1 dR]: the ribs of the nose make the circle of rear grow by dR between the
%             depths s0 and s1 behind the front face (rearOf); [] for none
%     nose    radius of the nose the box is bolted to, 0 on the rear face
%     hull    [x1 y1 x2 y2 R]: the outline of the reducer with its joint flange about the line
%             between its axes, for the accessories on the side of the reducer; [] for none
%     free    how far the reducer itself reaches from the propeller axis, with its flange [mm]
%     R_max   largest radius of the accessories about the propeller axis [mm], Inf without
%   opt.R_max_mm is that radius, [] for none.

rear = strcmp(t.side, 'rear');
C = Y.outline;
flange = gbd.cad.rule('housing_flange_width');
O = struct('sides', [1 -1], 'forced', [], 'inner', zeros(0, 3), 'tunnel', zeros(0, 3), 'flange', flange, ...
    'rear', zeros(0, 3), 'front', zeros(0, 3), 'ribs', [], 'nose', 0, 'hull', [], ...
    'free', max(vecnorm(C(:, 1:2), 2, 2) + C(:, 3) / 2) + Y.flange, 'R_max', Inf);
if isfield(opt, 'R_max_mm') && ~isempty(opt.R_max_mm)
    O.R_max = opt.R_max_mm;
end
for c = Y.keep
    O.(c.side)(end + 1, :) = [c.xy, c.r];
end
if rear
    engine = O.rear;
    away = vecnorm(engine(:, 1:2) - t.xy, 2, 2) > 1e-6;
    deep = Y.bosses(:, 4) < t.z - 10 & vecnorm(Y.bosses(:, 1:2) - t.xy, 2, 2) > 1e-6;
    O.tunnel = engine(away, :);
    O.inner = [O.tunnel; [Y.bosses(deep, 1:2), Y.bosses(deep, 3) / 2 + flange]];
    O.hull = [C(1, 1:2), C(end, 1:2), C(1, 3) / 2 + Y.flange];
    O.front = zeros(0, 3);
else
    O.sides = 1;
    O.forced = -1;
    O.rear = [t.xy, Y.nose.D / 2];
    O.nose = Y.nose.D / 2;
    if Y.nose.ribs > 0
        O.ribs = [Y.nose.length - Y.nose.ribs, Y.nose.length, max(C(:, 3)) / 2 - Y.nose.D / 2];
    end
end
end
