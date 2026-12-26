function [x, y, G] = outline(family, tc, cld)
%OUTLINE The outline of a blade section with the chord 1.
%   [x, y, G] = gbd.blade.outline(family, tc, cld): a closed line from the trailing edge over
%   the upper side to the nose and back along the lower side; x along the chord from the nose,
%   y up. Family 'clarky': the ordinates of NACA TR 650, table II, PDF p. 37, times the
%   thickness, over the flat lower face. Family 'naca16': NACA TN 1546, p. 3 and 4 (PDF p. 5
%   and 6), thickness laid off square to the camber line of the design lift cld.
%   G: .A area, .xc .yc its centroid, .I second moment about the axis along the chord, .i the
%   one about the axis across it, .top and .bottom the distances of the outermost fibres
%   from the first axis; all for the chord 1.

s = (1 - cos(linspace(0, pi, 61)')) / 2;            % nose to tail, close together at both
if strcmp(family, 'clarky')
    T = gbd.blade.data().ordinates;
    % square root of x near the nose, so that the nose is round
    up = tc * interp1(sqrt(T.x), T.clarky_up, sqrt(s), 'pchip');
    low = tc * interp1(sqrt(T.x), T.clarky_low, sqrt(s), 'pchip');
    xu = s; xl = s;
else
    y = zeros(size(s));
    a = s <= 0.5;
    y(a) = 0.989665 * sqrt(s(a)) - 0.239290 * s(a) - 0.041 * s(a).^2 - 0.5594 * s(a).^3;
    b = 1 - s(~a);
    y(~a) = 0.01 + 2.325 * b - 3.42 * b.^2 + 1.46 * b.^3;
    y = tc * y;
    in = min(max(s, 1e-9), 1 - 1e-9);
    yc = -0.079577 * cld * (in .* log(in) + (1 - in) .* log(1 - in));
    m = min(max(s, 0.005), 0.995);                  % the slope is endless at both ends
    th = atan(-0.079577 * cld * (log(m) - log(1 - m)));
    xu = s - y .* sin(th); up = yc + y .* cos(th);
    xl = s + y .* sin(th); low = yc - y .* cos(th);
end
x = [flipud(xu); xl(2:end)];
y = [flipud(up); low(2:end)];
if nargout > 2
    G = area(x, y);
end
end

function G = area(x, y)
x2 = [x(2:end); x(1)];
y2 = [y(2:end); y(1)];
k = x .* y2 - x2 .* y;
A = sum(k) / 2;
G.xc = sum((x + x2) .* k) / (6 * A);
G.yc = sum((y + y2) .* k) / (6 * A);
G.I = abs(sum((y.^2 + y .* y2 + y2.^2) .* k) / 12) - abs(A) * G.yc^2;
G.i = abs(sum((x.^2 + x .* x2 + x2.^2) .* k) / 12) - abs(A) * G.xc^2;
G.A = abs(A);
G.top = max(y) - G.yc;
G.bottom = G.yc - min(y);
end
