function p = outlinePoints(circles)
%OUTLINEPOINTS Points close together on the outline around circles, first and last alike.
%   p = gbd.calc.housingfea.outlinePoints(circles), circles rows [x y D] (gbd.cad.hullOutline):
%   Kx2 [mm], anticlockwise, a point about every half degree of an arc.

p = zeros(0, 2);
for s = gbd.cad.hullOutline(circles)
    if strcmp(s.type, 'line')
        q = s.p(1, :) + linspace(0, 1, 100).' * diff(s.p);
    else
        v = s.p - s.c;
        a = atan2(v(:, 2), v(:, 1));
        a = linspace(a(1), a(2) + 2 * pi * (a(2) <= a(1)), 721).';
        q = s.c + norm(v(1, :)) * [cos(a), sin(a)];
    end
    p = [p; q]; %#ok<AGROW>
end
p = p([true; any(abs(diff(p)) > 1e-9, 2)], :);
end
