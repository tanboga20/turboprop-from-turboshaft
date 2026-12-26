function u = spacing(n, first, last)
%SPACING n steps from 0 to 1, the first and the last of a given size.
%   u = gbd.flow.spacing(n, first, last): column of n + 1 values. Both ends given: the
%   tangent, hyperbolic or not, of M. Vinokur, "On One-Dimensional Stretching Functions for
%   Finite-Difference Calculations", J. Comput. Phys. 50 (1983). Only first given (or last = []):
%   every step longer than the one before by the same factor, and even steps where first is the
%   mean step or longer. first may be a row: then one column per entry.
if nargin > 2 && ~isempty(last)
    A = sqrt(last / first);
    B = 1 / (n * sqrt(first * last));
    x = linspace(0, 1, n + 1)';
    if abs(B - 1) < 1e-4
        u = x;
    elseif B > 1
        d = log(2 * B);
        if B < 2.8
            d = sqrt(6 * (B - 1));
        end
        for k = 1:60
            d = d - (sinh(d) / d - B) / ((d * cosh(d) - sinh(d)) / d^2);
        end
        u = 0.5 * (1 + tanh(d * (x - 0.5)) / tanh(d / 2));
    else                                            % long steps at the ends, short ones between
        lo = 0;
        hi = pi;
        for k = 1:60
            d = (lo + hi) / 2;
            if sin(d) / d > B
                lo = d;
            else
                hi = d;
            end
        end
        u = 0.5 * (1 + tan(d * (x - 0.5)) / tan(d / 2));
    end
    u = u ./ (A + (1 - A) * u);
    return
end
first = min(first(:)', 1 / n);
lo = ones(size(first)) + 1e-9;
hi = 10 * ones(size(first));
for k = 1:60
    q = (lo + hi) / 2;
    far = first .* (q.^n - 1) ./ (q - 1) > 1;
    hi(far) = q(far);
    lo(~far) = q(~far);
end
u = [zeros(size(q)); cumsum(first .* q.^((0:n - 1)'), 1)];
u = u ./ u(end, :);
end
