function g = unitStep(w, zeta, t)
%UNITSTEP The response of g'' + 2 zeta w g' + w² g = w² H(t), at rest before t = 0.
%   g = unitStep(w, zeta, t) has a row per frequency of the column w [rad/s] and a column
%   per time of the row t [s].

on = max(t, 0);
wd = w * sqrt(1 - zeta^2);
g = 1 - exp(-zeta * w * on) .* (cos(wd * on) + zeta / sqrt(1 - zeta^2) * sin(wd * on));
end
