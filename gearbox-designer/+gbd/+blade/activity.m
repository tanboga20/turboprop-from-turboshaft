function AF = activity(B)
%ACTIVITY Activity factor of one blade: 100000/16 times the integral of (c/D) x³ from 0.2 to 1.
%   AF = gbd.blade.activity(B). It says how much power the blade can take for its diameter.
%   The outermost 0.5 % of the radius is taken with half the last chord.
x = B.r(:) / (B.D / 2);
AF = 1e5 / 16 * (trapz(x, B.c(:) / B.D .* x.^3) + B.c(end) / B.D / 2 * (1 - x(end)));
end
