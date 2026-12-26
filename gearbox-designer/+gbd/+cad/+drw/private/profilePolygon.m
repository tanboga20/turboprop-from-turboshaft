function rz = profilePolygon(seg)
%PROFILEPOLYGON The corners [r z] of a profile, its arcs in steps of 15°.

rz = zeros(0, 2);
for e = seg
    rz(end + 1, :) = e.p(1, :); %#ok<AGROW>
    if strcmp(e.type, 'arc')
        v = e.p - reshape(e.c, 1, []);
        a = atan2d(v(:, 2), v(:, 1));
        sweep = mod(a(2) - a(1), 360);
        if ~e.ccw
            sweep = sweep - 360;
        end
        n = ceil(abs(sweep) / 15);
        t = a(1) + sweep * (1:n - 1).' / n;
        rz = [rz; reshape(e.c, 1, []) + hypot(v(1, 1), v(1, 2)) * [cosd(t), sind(t)]]; %#ok<AGROW>
    end
end
end

