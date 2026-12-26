function c = plateSlope(N, a, h, r, r_hold, t, E)
%PLATESLOPE How far the front plate of a planet carrier gives way under its pins.
%   c = gbd.calc.housingfea.plateSlope(N, a, h, r, r_hold, t, E): N pins on the radius a, each
%   with a boss of the radius h, press the plate over with the same moment; r = [inner outer] radius
%   of the plate, r_hold the radius of the circle on which it is held along the axis (the hub or the rim of
%   the coupling), [] for a plate that nothing holds, t its thickness [mm], E [MPa]. c is the slope of a
%   boss per moment [rad/(N mm)].
%
%   The moment of a pin is a load along the circle a that grows evenly from one side of the boss to
%   the other. It is taken apart into waves sin(nθ), n = N, 2N, 3N, ... and for each one the plate has
%   the closed solution w = A r^n + B r^-n + C r^(n+2) + F r^(2-n) between two circles (Timoshenko, Theory of Plates
%   and Shells). Inner and outer edge are free; on the circle r_hold the plate cannot move but can
%   turn. The hub is stiffer than that, so the slope is an upper bound. The slope of the boss is the one that
%   goes with the work of the moment.

nu = 0.3;
D = E * t^3 / (12 * (1 - nu^2));
beta = min(h / a, 0.9 * pi / N);
q1 = 3 / (2 * a^2 * beta^3);                         % load per length and angle for the moment 1
if isempty(r_hold)
    R = unique([r(1), a, r(2)]) / a;                 % the circles, as parts of a
    hold = 0;
else
    r_hold = min(max(r_hold, r(1)), r(2));
    R = unique([r(1), r_hold, a, r(2)]) / a;
    hold = find(abs(R - r_hold / a) < 1e-12);
end
m = numel(R) - 1;
load_ = find(abs(R - 1) < 1e-12);
c = 0;
for n = N * (1:12)
    b = N / pi * q1 * 2 * (sin(n * beta) / n^2 - beta * cos(n * beta) / n);
    A = zeros(4 * m);
    y = zeros(4 * m, 1);
    k = 0;
    for i = 1:m + 1
        left = zeros(4, 4 * m);
        right = left;
        if i > 1
            left(:, 4 * i - 7:4 * i - 4) = states(R(i), n, nu, R([i, i - 1]));
        end
        if i <= m
            right(:, 4 * i - 3:4 * i) = states(R(i), n, nu, R([i + 1, i]));
        end
        held = i == hold;
        if i > 1 && i <= m
            rows = right - left;
            if held
                rows(4, :) = left(1, :);                 % its force is whatever keeps it in place
            elseif i == load_
                y(k + 4) = b * a^3 / D;                  % the jump of the force
            end
        else
            rows = left(3:4, :) + right(3:4, :);
            if held
                rows(2, :) = left(1, :) + right(1, :);
            end
        end
        A(k + (1:size(rows, 1)), :) = rows;
        k = k + size(rows, 1);
    end
    size_ = max(abs(A), [], 2);                          % the powers of r run over many decades
    x = (A ./ size_) \ (y ./ size_);
    i = min(load_, m);
    w = states(1, n, nu, R([i + 1, i])) * x(4 * i - 3:4 * i);
    c = c + abs(w(1)) * q1 * a * 2 * (sin(n * beta) / n^2 - beta * cos(n * beta) / n);
end
end

function S = states(r, n, nu, ends)
% w, w', M and V (these two over D) at the radius r of the four solutions, w = f(r) sin(nθ), each 1 at the end
% of the ring, ends = [outer inner], where it is largest.
e = [n, -n, n + 2, 2 - n];
f = (r ./ ends([1 2 1 2])).^e;
d1 = e .* f / r;
d2 = e .* (e - 1) .* f / r^2;
lap1 = (e.^2 - n^2) .* (e - 2) .* f / r^3;           % the derivative of f'' + f'/r - n² f/r²
S = [f; d1; -(d2 + nu * (d1 / r - n^2 * f / r^2)); ...
    -(lap1 - (1 - nu) * n^2 * (d1 / r - f / r^2) / r)];
end
