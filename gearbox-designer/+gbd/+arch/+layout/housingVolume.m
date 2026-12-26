function [V, bolts, U] = housingVolume(H, J, r)
%HOUSINGVOLUME The volumes of the cast housing and of the bolts of its joint [mm^3].
%   [V, bolts, U] = gbd.arch.layout.housingVolume(H, J, r): H as gbd.arch.layout.frame gives it,
%   its fields numbers or arrays that expand against each other, J one of the joints and r all
%   of gbd.arch.layout.drawnRules. The outline is the belt about two circles of the diameter
%   D_z whose middles lie a apart; H.outline, where it is given, holds another one: its area A,
%   its perimeter U and reach, the distances from the propeller axis to it at the ribs. V is
%   the shell with its end walls, its nose, the walls and the middle plate, the seats of the
%   liners with what holds them (H.cast), the flanges of the joint and the ribs. Not in it are the seats of ring gears
%   (gbd.arch.layout.ringSeat). bolts has the bolts, nuts and washers of the joint and its
%   dowels. U is the perimeter of the outline.

[w, c4] = deal(r.housing_wall, pi / 4);
circle = @(D) c4 * D.^2;
own = isfield(H, 'outline') && ~isempty(H.outline);
if own
    [A, U] = deal(H.outline.A, H.outline.U);
else
    [A, U] = deal(circle(H.D_z) + H.a .* H.D_z, pi * H.D_z + 2 * H.a);
end
inside = A - U * w + pi * w^2;
[D, open] = deal(H.D_nose, H.D_nose - 2 * w);
V = (A - inside) .* (H.step - H.plate * r.housing_plate_t) + (2 + H.walls) * w * inside;    % the shell and its walls
V = V + circle(D) .* H.L_nose - circle(open) .* (H.L_nose - w);
V = V + (H.L_rear > 0) .* (circle(D) .* H.L_rear - circle(open) .* H.L_rear);
for k = 1:numel(H.passes)
    V = V - w * circle(H.passes{k});
end
for k = 1:size(H.seats, 1)
    [d, L, place] = H.seats{k, :};
    boss = d + 2 * w;
    boss = boss - (place == 2) .* max(boss - open, 0);
    t = w + (place == 1) * (r.housing_plate_t - w);
    V = V - circle(d) .* t + (circle(boss) - circle(d)) .* max(L - t, 0);
end
V = V + H.cast;                                 % what holds the liners
rim = U * J.width + pi * J.width^2;            % the flange about the outline
n = ceil((U + pi * J.width) / r.housing_bolt_pitch);
grip = 2 * r.housing_flange_t + H.plate * r.housing_plate_t;
V = V + rim * grip - n * circle(J.hole) * grip - 2 * circle(r.housing_dowel_d) * grip;
if H.plate
    V = V + A * r.housing_plate_t;
    for k = 1:numel(H.plate_passes)
        V = V - circle(H.plate_passes{k}) * r.housing_plate_t;
    end
end
[arms, under] = deal(0);                       % the ribs between the nose and the outline
pad = max(H.D_pad - D, 0) / 2;                 % the collar for the screws at the end of the nose
long = max(H.L_nose, 1e-9);
L_pad = min(H.L_pad, long);
for k = 1:r.rib_n
    if own
        reach = H.outline.reach(k);
    else
        reach = reachOf(H.D_z / 2, H.a, pi / 2 + (k - 1) * 2 * pi / r.rib_n);
    end
    arm = reach - w / 2 - D / 2;
    arm = arm .* (arm >= r.rib_t_ratio * w / 2);
    arms = arms + arm;
    low = min(L_pad, pad .* long ./ max(arm, 1e-9));   % so far from the end the rib lies in the collar
    under = under + arm .* low.^2 ./ (2 * long) + min(pad, arm) .* (L_pad - low);
end
V = V + r.rib_t_ratio * w * (arms / 2 .* (H.L_nose + H.L_rear) - under);
bolts = n * J.set(1 + H.plate) + 2 * circle(r.housing_dowel_d) * grip;
end

function x = reachOf(R, a, at)
% The distance from the propeller axis to the outline at the angle at: to the circle about the
% axis, to the straight side, or to the circle about the second axis, a above it.
[s, c] = deal(sin(at), abs(cos(at)));
x = R;
if s > 1e-9
    side = R ./ max(c, 1e-9);
    x = a * s + sqrt(max(R.^2 - (a * c).^2, 0));
    flat = side * s <= a;
    x = flat .* side + ~flat .* x;
end
end
