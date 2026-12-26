function F = discThrust(P_W, D_m, V_ms, rho)
%DISCTHRUST The thrust an ideal propeller gives at a shaft power: an upper bound [N].
%   F = gbd.phys.discThrust(P_W, D_m, V_ms, rho) with the shaft power P_W [W], the propeller
%   diameter D_m [m], the true airspeed V_ms [m/s] (0: standing aircraft) and the air
%   density rho [kg/m³]; scalars, or arrays of one size.
%   Actuator disc: P = F V' and F = 2 rho A V' (V' - V) with A = pi D²/4 and the speed V' at
%   the disc; at V = 0 F = (2 rho A P²)^(1/3). MIT 16.Unified notes, 11.7.3
%   (web.mit.edu/16.unified/www/SPRING/propulsion/notes/node86.html).
%   The power of the disc is the least a thrust needs (the notes: the real one is about 15 %
%   larger), so a propeller gives less than F. Published thrusts at the same power: F is
%   1.34 and 1.20 times that of the SR-7L propeller at take-off and in cruise (NASA
%   CR-174790, PDF p. 22) and at least 1.21 times that of the propeller of NACA TN 3228
%   standing (figure of merit 0.755, PDF p. 23).
%   NaN for an input that is not given (NaN), a negative one, or a diameter or density of 0.

A = pi * D_m.^2 / 4;
p = P_W ./ (2 * rho .* A);
u = V_ms + max(p, 0).^(1/3);                    % above the root of u²(u - V) = p
for k = 1:60                                    % Newton falls to it without passing it
    step = (u.^2 .* (u - V_ms) - p) ./ max(u .* (3 * u - 2 * V_ms), realmin);
    u = u - step;
    if ~any(abs(step(:)) > 2 * eps(u(:)))
        break
    end
end
F = 2 * rho .* A .* u .* (u - V_ms);
F(~(P_W >= 0 & V_ms >= 0 & D_m > 0 & rho > 0)) = NaN;
end
