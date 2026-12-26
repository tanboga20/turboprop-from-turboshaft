function [type, geom, msg] = shape(kind, p, varargin)
%SHAPE The entity a drawing tool makes from the points given to it.
%   [type, geom, msg] = gbd.sketch.shape(kind, p, ...), p the points [x y] one to a row:
%     'rectangle'  two opposite corners: a closed polyline
%     'polygon'    centre and a corner, then the number of sides, 3 to 200: a closed polyline
%     'circle'     centre and a point of the circle
%     'circle3'    three points of the circle
%     'arc'        centre, start and a point in the direction of the end; anticlockwise
%     'arc3'       start, a point between and end
%     'curve'      two or more points a smooth curve goes through, then the number of
%                  straight pieces between two of them (16): a polyline on the cubic spline
%                  over the lengths of the chords
%   type and geom go to gbd.sketch.entity. msg (gbd.sketch.refusal) says why the points make
%   no such shape; geom is empty then.

type = 'polyline';
geom = struct([]);
msg = gbd.sketch.refusal();
need = struct('rectangle', 2, 'polygon', 2, 'circle', 2, 'circle3', 3, 'arc', 3, 'arc3', 3, 'curve', 2);
if ~isfield(need, kind)
    error('gbd:sketch:type', 'Unknown shape: %s.', char(kind));
end
if ~isnumeric(p) || size(p, 2) ~= 2 || size(p, 1) < need.(kind) || ~all(isfinite(p(:)))
    msg = gbd.sketch.refusal('number');
    return
end
p = double(p);
switch kind
    case 'rectangle'
        if any(abs(p(2, :) - p(1, :)) <= 1e-9)
            msg = gbd.sketch.refusal('length');
            return
        end
        geom = struct('p', [p(1, :); p(2, 1), p(1, 2); p(2, :); p(1, 1), p(2, 2)], 'b', zeros(4, 1), 'closed', true);
    case 'polygon'
        n = 6;
        if nargin > 2
            n = varargin{1};
        end
        if ~(isnumeric(n) && isscalar(n) && n >= 3 && n <= 200 && n == round(n))
            msg = gbd.sketch.refusal('sides', 3, 200);
            return
        end
        d = p(2, :) - p(1, :);
        if norm(d) <= 1e-9
            msg = gbd.sketch.refusal('length');
            return
        end
        a = 360 / n * (0:n - 1).';
        geom = struct('p', p(1, :) + [cosd(a) * d(1) - sind(a) * d(2), sind(a) * d(1) + cosd(a) * d(2)], ...
            'b', zeros(n, 1), 'closed', true);
    case 'circle'
        type = 'circle';
        geom = struct('p', p(1, :), 'r', norm(p(2, :) - p(1, :)));
    case 'arc'
        type = 'arc';
        d = p(2:3, :) - p(1, :);
        if any(vecnorm(d, 2, 2) <= 1e-9)
            msg = gbd.sketch.refusal('length');
            return
        end
        a = mod(atan2d(d(:, 2), d(:, 1)), 360);
        geom = struct('p', p(1, :), 'r', norm(d(1, :)), 'a0', a(1), 'a1', a(2));
    case {'arc3', 'circle3'}
        type = kind(1:end - 1);
        a = p(2, :) - p(1, :);
        b = p(3, :) - p(1, :);
        det = 2 * (a(1) * b(2) - a(2) * b(1));
        if abs(det) <= 2e-9 * norm(a) * norm(b) || norm(a - b) <= 1e-9
            msg = gbd.sketch.refusal('collinear');
            return
        end
        c = [b(2) * (a * a.') - a(2) * (b * b.'), a(1) * (b * b.') - b(1) * (a * a.')] / det;
        geom = struct('p', p(1, :) + c, 'r', norm(c));
        if strcmp(type, 'arc')
            q = p([1 3], :) - geom.p;
            ends = mod(atan2d(q(:, 2), q(:, 1)), 360);
            if det < 0                              % clockwise through the three points
                ends = ends([2 1]);
            end
            geom.a0 = ends(1);
            geom.a1 = ends(2);
        end
    case 'curve'
        n = 16;
        if nargin > 2
            n = varargin{1};
        end
        t = [0; cumsum(vecnorm(diff(p), 2, 2))];
        if any(diff(t) <= 1e-9)
            msg = gbd.sketch.refusal('length');
            return
        end
        fine = interp1(0:numel(t) - 1, t, linspace(0, numel(t) - 1, n * (numel(t) - 1) + 1)).';
        q = [spline(t, p(:, 1), fine), spline(t, p(:, 2), fine)];
        q(1:n:end, :) = p;
        geom = struct('p', q, 'b', zeros(size(q, 1), 1), 'closed', false);
end
end
