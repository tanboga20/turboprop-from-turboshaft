function g = unitRamp(w, zeta, t)
%UNITRAMP The response of g'' + 2 zeta w g' + w² g = w² t H(t), at rest before t = 0 [s].
%   g = unitRamp(w, zeta, t) has a row per frequency of the column w [rad/s] and a column
%   per time of the row t [s].

on = max(t, 0);
wd = w * sqrt(1 - zeta^2);
g = on - 2 * zeta ./ w + exp(-zeta * w * on) .* (2 * zeta ./ w .* cos(wd * on) ...
    + (2 * zeta^2 - 1) ./ wd .* sin(wd * on));
end
