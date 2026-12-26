function x1 = balancedShift(z1, z2, mn, beta, alpha_n, X, aw)
%BALANCEDSHIFT The profile shift of gear 1 that balances the sliding of an external pair.
%   x1 = balancedShift(z1, z2, mn, beta, alpha_n, X, aw) splits the shift sum X between
%   the gears, x2 = X - x1, so that the specific sliding at the root end of the contact is
%   the same on both gears:
%     1 - rho_2A/(u rho_1A) = 1 - u rho_1E/rho_2E,  u = z2/z1,
%   rho the distances of the first and last contact point from the two base tangent
%   points on the line of action, of length aw sin(alpha_wt). mn and aw (the working centre
%   distance) in mm, angles in degrees; tips of the addendum mn (1 + x). Solved by bisection
%   within -1 and 1, where the difference falls with x1.

alpha_t = atan(tand(alpha_n) / cosd(beta));
r = [z1, z2] * mn / (2 * cosd(beta));
rb = r * cos(alpha_t);
line = sqrt(aw^2 - sum(rb)^2);
u2 = (z2 / z1)^2;
lo = -1;
hi = 1;
for k = 1:30
    x1 = (lo + hi) / 2;
    e1 = sqrt(max((r(1) + mn * (1 + x1))^2 - rb(1)^2, 0));
    e2 = sqrt(max((r(2) + mn * (1 + X - x1))^2 - rb(2)^2, 0));
    if e2 * (line - e1) > u2 * e1 * (line - e2)
        lo = x1;
    else
        hi = x1;
    end
end
end
