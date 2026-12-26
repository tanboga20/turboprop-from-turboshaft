function r = diaphragm(T, c, a, L)
%DIAPHRAGM A thin contoured disc that passes torque on and lets its shaft tilt.
%   r = gbd.calc.housingfea.diaphragm(T, c, a, L): T the largest torque [N m], c the radius at
%   the hub and a the radius at the rim [mm], L a struct with the limits tau, the shear stress
%   allowed at T [MPa], and t_min, the least thickness that can be made [mm].
%   The disc thins outwards with 1/r², so that the shear stress of the torque,
%   T/(2 π r² t), is the same everywhere. It stands between a rigid hub and a rigid rim.
%   Fields of r:
%     t      thickness at the hub and at the rim [mm]
%     tau    the shear stress of the torque at the hub [MPa]
%     k      stiffness against the tilt of the hub [N m/rad]
%     bend   the largest bending stress per tilt [MPa/rad]: it turns round once a revolution
%     k_ax   stiffness along the axis [N/mm]
%     mass   without hub and rim [kg]
%     R, tau_R, bend_R, axial_R   the stresses from the hub to the rim: the radius [mm], the shear stress of T [MPa], the
%            bending stress per tilt [MPa/rad] and per shift along the axis [MPa/mm]
%   Bending of a circular plate with w = w(r) cos φ (Timoshenko, Theory of Plates and Shells):
%   ring by ring w = A r + B/r + C r³ + F r ln r, with w, w', M_r and V_r steady from one ring
%   to the next; along the axis w = A + B ln r + C r² + F r² ln r in the same way. For an even thickness this is the known k = 4 π D/(ln(a/c) - (a² - c²)/(a² + c²)).

[E, nu, rho] = deal(206000, 0.3, 7.85e-6);
t0 = max(T * 1000 / (2 * pi * c^2 * L.tau), L.t_min);
n = 80;
R = linspace(c, a, n + 1);
mid = (R(1:n) + R(2:end)) / 2;
t = max(t0 * (c ./ mid).^2, L.t_min);
[k, bend] = plate([c; 1]);
k = pi * c * abs(c * k(2) - k(1));
[q, axial] = plate([1; 0]);
shear = T * 1000 ./ (2 * pi * R.^2 .* min([t(1), t], [t, t(end)]));
r = struct('t', [t(1), t(end)], 'tau', T * 1000 / (2 * pi * c^2 * t(1)), 'k', k / 1000, 'bend', max(bend), ...
    'k_ax', 2 * pi * c * abs(q(2)), 'mass', rho * sum(2 * pi * mid .* diff(R) .* t), ...
    'R', R, 'tau_R', shear, 'bend_R', bend, 'axial_R', axial);

    function [q, stress] = plate(hub)
        % M_r and V_r at the hub that moves with w and w' = hub, and the bending stress along r;
        % the rim is held. A shift of the hub has w' = 0, a tilt w = c.
        states = @tilted;
        if hub(2) == 0
            states = @shifted;
        end
        Y = eye(4);
        for i = 1:n
            D = E * t(i)^3 / (12 * (1 - nu^2));
            Y = states(R(i + 1), D, nu) / states(R(i), D, nu) * Y;
        end
        q = -Y(1:2, 3:4) \ (Y(1:2, 1:2) * hub);
        y = [hub; q];
        stress = zeros(1, n + 1);
        for i = 1:n
            D = E * t(i)^3 / (12 * (1 - nu^2));
            stress(i) = max(stress(i), 6 * abs(y(3)) / t(i)^2);
            y = states(R(i + 1), D, nu) / states(R(i), D, nu) * y;
            stress(i + 1) = 6 * abs(y(3)) / t(i)^2;
        end
    end
end

function S = shifted(r, D, nu)
% w, w', M_r and V_r at the radius r of the four solutions that are the same all round.
f = [1, log(r), r^2, r^2 * log(r)];
d1 = [0, 1 / r, 2 * r, r * (2 * log(r) + 1)];
d2 = [0, -1 / r^2, 2, 2 * log(r) + 3];
S = [f; d1; -D * (d2 + nu * d1 / r); -D * [0, 0, 0, 4 / r]];
end

function S = tilted(r, D, nu)
% w, w', M_r and V_r at the radius r of the four solutions, for w = f(r) cos φ.
f = [r, 1 / r, r^3, r * log(r)];
d1 = [1, -1 / r^2, 3 * r^2, log(r) + 1];
d2 = [0, 2 / r^3, 6 * r, 1 / r];
lap1 = [0, 0, 8, -2 / r^2];                          % the derivative of f'' + f'/r - f/r²
S = [f; d1; -D * (d2 + nu * (d1 / r - f / r^2)); -D * lap1 + (1 - nu) * D * (d1 / r - f / r^2) / r];
end
