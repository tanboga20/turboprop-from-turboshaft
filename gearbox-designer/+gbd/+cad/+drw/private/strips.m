function m = strips(p)
%STRIPS Boxes in 24 rows that together cover a view along the axis: its corners stay free.

N = 24;
q = zeros(0, 2);
for e = p(strcmp({p.style}, 'visible'))
    switch e.type
        case 'line'
            q = [q; e.p(1, :) + linspace(0, 1, 100).' * diff(e.p)]; %#ok<AGROW>
        case 'circle'
            q = [q; e.p + e.r * [cosd(0:359); sind(0:359)].']; %#ok<AGROW>
        case 'arc'
            a = linspace(e.a0, e.a1, 180);
            q = [q; e.p + e.r * [cosd(a); sind(a)].']; %#ok<AGROW>
    end
end
y = linspace(min(q(:, 2)), max(q(:, 2)), N + 1);
m = zeros(0, 4);
for k = 1:N
    in = q(q(:, 2) >= y(k) - 1e-9 & q(:, 2) <= y(k + 1) + 1e-9, 1);
    if ~isempty(in)
        m(end + 1, :) = [min(in), y(k), max(in), y(k + 1)]; %#ok<AGROW>
    end
end
end

