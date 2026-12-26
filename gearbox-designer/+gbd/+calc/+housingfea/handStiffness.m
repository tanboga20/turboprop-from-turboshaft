function k = handStiffness(H, E, nu)
%HANDSTIFFNESS Radial stiffness of the bearing seats of a housing from closed relations.
%   k = gbd.calc.housingfea.handStiffness(H, E, nu), S x 2 for the seats of H
%   (gbd.calc.housingfea.designHousing): force over displacement of the seat along x and y
%   [N/mm], NaN for a hole or a ring seat. Springs in series on the way from the edge held at
%   z = 0 to the middle z of the seat:
%     - each tube on this way, the outline from z = 0 to L and the nose the seat stands in,
%       bends and shears from its near end z_a to its far end z_b:
%       1/k = ((z - z_a)³ - (z - z_b)³)/(3 E I) + (z_b - z_a)/(G A_s), with I = t ∮ s² ds
%       about the middle of its section and A_s = t ∮ (ds along the force)²/ds, half the
%       section for a circle (thin tube, Bredt's shear flow);
%     - the wall as a plate in its own plane, a ring between the boss, taken as rigid, and
%       a circle with the area of the tube round it, held: from the plane stress solution of
%       Kolosov and Muskhelishvili, with κ = (3 - ν)/(1 + ν),
%       k = 2π (1 + κ) G t/(κ ln(r_o/r_i) - (r_o² - r_i²)/(κ (r_o² + r_i²))).
%       A seat in a nose has two of them: its own wall, and the wall the nose stands on.
%   The estimate leaves out that the walls bend and the shell loses its round shape.

t = H.thick;
G = E / (2 * (1 + nu));
shell = tube(H.outline - [0 0 t.shell], t.shell);
if H.nose > 0 || H.back > 0
    nose = tube([0 0 H.nose_d + t.nose], t.nose);
end
kappa = (3 - nu) / (1 + nu);
S = numel(H.seats);
k = NaN(S, 2);
for i = 1:S
    s = H.seats(i);
    if ~strcmp(s.role, 'roller')
        continue
    end
    z = s.z0 + s.B / 2;
    r_i = s.D / 2 + t.hub;
    r_n = s.D / 2 + t.tip;
    ownAxis = hypot(s.x, s.y) < 1e-6;
    if ownAxis && H.nose > 0 && z > H.L
        give = bent(shell, 0, H.L, z) + plate(nose.r, shell.r, t.front) + bent(nose, H.L, z, z) + plate(r_n, nose.r, t.nose);
    elseif ownAxis && H.back > 0 && z < 0
        give = plate(nose.r, shell.r, t.rear) + bent(nose, 0, -z, -z) + plate(r_n, nose.r, t.nose);
    else
        z = max(z, 0);
        own = [t.rear, t.front, t.plate];
        [~, at] = min([z, abs(H.L - z), abs(H.joint + H.plate / 2 - z) / (H.plate > 0)]);
        give = bent(shell, 0, z, z) + plate(r_i, shell.r, own(at));
    end
    k(i, :) = 1 ./ give;
end

    function g = bent(q, a, b, z)
        % What a tube from a to b gives at z under a unit force there, along x and y.
        g = ((z - a)^3 - (z - b)^3) ./ (3 * E * q.I) + (b - a) ./ (G * q.As);
    end

    function g = plate(r_in, r_out, t)
        % What a wall t thick gives in its plane between the circles r_in and r_out.
        g = 0;
        if r_in < 0.98 * r_out
            g = (kappa * log(r_out / r_in) - (r_out^2 - r_in^2) / (kappa * (r_out^2 + r_in^2))) ...
                / (2 * pi * (1 + kappa) * G * t);
        end
    end
end

function q = tube(circles, t)
% The section of a tube with this middle line: I and A_s along x and y, r of the circle with
% its area.
p = gbd.calc.housingfea.outlinePoints(circles);
d = diff(p);
ds = hypot(d(:, 1), d(:, 2));
mid = (p(1:end - 1, :) + p(2:end, :)) / 2;
mid = mid - sum(mid .* ds) / sum(ds);
q = struct('I', t * sum(mid.^2 .* ds), 'As', t * sum(d.^2 ./ ds), 'r', sqrt(polyarea(p(:, 1), p(:, 2)) / pi));
end
