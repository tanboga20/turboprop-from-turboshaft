function [P, closed] = pieces(type, g)
%PIECES A line, polyline, circle or arc as a path of straight and circular pieces.
%   [P, closed] = gbd.sketch.geom.pieces(type, geom), geom as in gbd.sketch.entity, has one
%   row per piece, in the order of the path:
%     [x0 y0 x1 y1 cx cy r a0 sw]   start, end, centre and radius of an arc [mm], the angle
%                                   of its start and its sweep [deg], anticlockwise above 0;
%                                   the last five are 0 for a straight piece
%   closed is true when the end of the path is its start (a circle, a closed polyline, an
%   arc of 360°). A place on a path is its length from the start [mm]. Other types of
%   entity have no pieces: P is 0x9.

closed = false;
switch type
    case 'line'
        P = [g.p(1, :), g.p(2, :), 0 0 0 0 0];
    case 'circle'
        P = arc(g.p, g.r, 0, 360);
        closed = true;
    case 'arc'
        sweep = mod(g.a1 - g.a0, 360);
        closed = sweep == 0;
        P = arc(g.p, g.r, g.a0, sweep + 360 * closed);
    case 'polyline'
        closed = g.closed;
        from = g.p;
        to = circshift(from, -1, 1);
        b = g.b;
        if ~closed
            from(end, :) = [];
            to(end, :) = [];
            b(end) = [];
        end
        P = [from, to, zeros(numel(b), 5)];
        k = find(b ~= 0);
        if ~isempty(k)
            d = to(k, :) - from(k, :);
            b = b(k);
            c = (from(k, :) + to(k, :)) / 2 + [-d(:, 2), d(:, 1)] .* (1 - b .^ 2) ./ (4 * b);
            r = hypot(d(:, 1), d(:, 2)) .* (1 + b .^ 2) ./ (4 * abs(b));
            P(k, 5:9) = [c, r, atan2d(from(k, 2) - c(:, 2), from(k, 1) - c(:, 1)), 4 * atand(b)];
        end
    otherwise
        P = zeros(0, 9);
end
end

function P = arc(c, r, a0, sw)
P = [c + r * [cosd(a0), sind(a0)], c + r * [cosd(a0 + sw), sind(a0 + sw)], c, r, a0, sw];
end
