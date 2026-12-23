function r = tiltThrough(J, G)
%TILTTHROUGH How much of the tilt of a shaft a crowned spline passes on to its gears.
%   r = gbd.calc.housingfea.tiltThrough(J, G) for the float, the carrier or the gear that the
%   crowned splines let tilt. Angles are pairs [about the plane x-z, about y-z] in rad, the slope
%   of an axis along z; lengths in mm.
%     J   the joints: T, the torque [N m]; mu, the coefficient of friction; shaft, the slope of
%         the shaft; and for a coupling with two joints arm, the distance between them, reach,
%         from the middle of the teeth of the float to its joint, and side, the displacement of
%         the shaft across the axis at the other joint. The slopes and side are those relative to
%         the part the float meshes with. arm is NaN for one joint in the middle of the teeth
%     G   struct array of the meshes of the float: w [N/mm], c [N/(mm µm)], width, n, how many
%         such meshes stand round it, dir [deg], the direction of the tooth force, NaN for the n
%         planets of a carrier, and slope, that of the mating part relative to the same one
%   The teeth of a loaded spline slide along the axis when the shaft tilts. Friction holds
%   against it with μ F_n on every tooth, whatever the angle (Rivin, Power Transmission
%   Engineering, October 2008, (1): the force does not depend on the misalignment). Over the
%   round this adds up to the moment M = (2/π) μ T/cos 30° on the float. The teeth of the gears
%   hold against the tilt φ of the float with their stiffness; where a tooth lifts off at one
%   end only the rest counts. The float takes the tilt of least energy, that of the teeth and
%   the work of friction in the joints. Little friction leaves it straight. Much friction makes
%   one joint of a coupling stick, so that the float turns with the coupling, or all of them, so
%   that it follows the shaft as if it were fixed on it.
%   r has the fields tilt (φ), M [N m], stuck (the joints do not slide), and joint, the largest
%   angle [rad] a joint has to take when the float stands straight.
%   Upper bound: friction works against the way at every tooth at once, as after a slow turn.

M = 2 / pi * J.mu * J.T * 1000 / cosd(30);           % N mm
s = reshape(J.shaft, 2, 1);
if isfinite(J.arm)                                   % the coupling tilts by q = (side - reach p)/arm
    side = reshape(J.side, 2, 1) / J.arm;
    lever = J.reach / J.arm;
    slip = @(p) [(1 + lever) * p - side, side - lever * p - s];
    gain = [1 + lever, -lever];
    away = [side, s - side];
    free = max(norm(side), norm(s - side));
else
    slip = @(p) p - s;
    gain = 1;
    away = s;
    free = norm(s);
end

% The energy is convex. Each step replaces it by the quadratic that touches it from above at
% the last tilt: the friction with M/|slip|, the teeth with their couple over their tilt.
scale = max([norm(s), free, vecnorm(reshape([G.slope], 2, [])), 1e-9]);
tilt = s;
for k = 1:5000
    old = tilt;
    v = max(vecnorm(slip(tilt)), 1e-9 * scale);
    A = sum(M ./ v .* gain.^2) * eye(2) + 1e-9 * eye(2);
    b = away * (M ./ v .* gain).';
    for g = G
        K = stiffness(g, tilt - reshape(g.slope, 2, 1));
        A = A + K;
        b = b + K * reshape(g.slope, 2, 1);
    end
    tilt = A \ b;
    if norm(tilt - old) < 1e-9 * scale
        break
    end
end
r = struct('tilt', tilt.', 'M', M / 1000, 'stuck', max(vecnorm(slip(tilt))) < 1e-3 * scale, 'joint', free);
end

function K = stiffness(g, d)
% The couple of the meshes g over their tilt d, a 2x2 matrix [N mm/rad]. A tooth of the width
% b under the line load w holds with c t b^3/12 while its whole width carries, then with
% w b (b/2 - a/3), where a = sqrt(2 w b/(c t)) is the width that still carries.
if isnan(g.dir)
    a = (0:11) * 30;                                 % planets stand all round: the mean
else
    a = g.dir;
end
u = [cosd(a); sind(a)];
t = max(abs(d.' * u), realmin);
[w, c, b] = deal(g.w, 1000 * g.c, g.width);
k = repmat(c * b^3 / 12, size(t));
open = t > 2 * w / (c * b);
k(open) = w * b * (b / 2 - sqrt(2 * w * b ./ (c * t(open))) / 3) ./ t(open);
K = g.n * (k .* u) * u.' / numel(a);
end
