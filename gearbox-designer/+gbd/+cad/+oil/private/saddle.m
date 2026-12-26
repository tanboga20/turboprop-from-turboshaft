function V = saddle(r, R)
%SADDLE The volume [mm³] of a round bar of the radius r from the axis of a cylinder of the
%   radius R, which it meets at a right angle, to the surface of that cylinder.
%   V = integral over x from -r to r of 2 sqrt(r² - x²) sqrt(R² - x²), for r <= R; 8/3 R³
%   for r = R, half the body two equal cylinders share. With x = r sin(t) the integrand is
%   smooth, and the integral is found to 1e-12 of its value.

V = integral(@(t) 2 * r^2 * cos(t).^2 .* sqrt(R^2 - r^2 * sin(t).^2), -pi / 2, pi / 2, 'RelTol', 1e-12, 'AbsTol', 0);
end
