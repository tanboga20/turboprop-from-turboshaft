function p = symbol(characteristic, x, y, s)
%SYMBOL The symbol of a geometric characteristic, drawn with lines, arcs and circles.
%   p = gbd.cad.drw.symbol(characteristic, x, y, s): characteristic is a name of
%   gbd.calc.gdt.rules ('position') or its symbol as a character ('⌖'); the symbol fills
%   the box with the lower left corner (x, y) and the side s [mm], the width of its lines,
%   s/14, included. p are elements of gbd.cad.drw.prim on the layer 'gdt'. In a tolerance
%   frame s is 1.4 times the height of the letters, so that symbol and letters have lines
%   of the same width, a tenth of that height.
%   Error gbd:drw:symbol for an unknown characteristic.
%
%   The proportions (a box of 14 line widths, small circles of 7, slanted lines of 13 up
%   on 5 across) are those of ISO 7083:1983 as its public preview at iTeh Standards shows
%   them (cdn.standards.iteh.ai/samples/13655, read 2026-12-22); the shape of the arrow
%   heads, 6 long and open by 30°, is an assumption of the app: they look the same.

R = gbd.calc.gdt.rules();
k = find(R.characteristic == string(characteristic) | R.symbol == string(characteristic));
if ~isscalar(k)
    error('gbd:drw:symbol', 'Unknown geometric characteristic: %s.', char(characteristic));
end

u = s / 14;                                         % one line width
p = gbd.cad.drw.prim();
lo = 0.5;                                           % the lines run inside the box
hi = 13.5;
switch char(R.characteristic(k))
    case 'straightness'
        line([lo 7; hi 7]);
    case 'flatness'
        line([lo 2.5; 10 2.5; hi 11.5; 4 11.5; lo 2.5]);
    case 'circularity'
        circle(6.5);
    case 'cylindricity'
        circle(3.5);
        d = 3.5 * hypot(5, 13) / 13;                % both lines touch the circle
        line([7 - d - 2.5, lo; 7 - d + 2.5, hi]);
        line([7 + d - 2.5, lo; 7 + d + 2.5, hi]);
    case 'profile_line'
        arc();
    case 'profile_surface'
        arc();
        line([lo 3.75; hi 3.75]);
    case 'parallelism'
        line([1.5 lo; 6.5 hi]);
        line([7.5 lo; 12.5 hi]);
    case 'perpendicularity'
        line([lo lo; hi lo]);
        line([7 lo; 7 hi]);
    case 'angularity'
        line([hi lo; lo lo; hi hi]);
    case 'position'
        circle(3.5);
        line([lo 7; hi 7]);
        line([7 lo; 7 hi]);
    case 'coaxiality'
        circle(6.5);
        circle(3.5);
    case 'symmetry'
        line([3.5 11; 10.5 11]);
        line([lo 7; hi 7]);
        line([3.5 3; 10.5 3]);
    case 'circular_runout'
        arrow(4.5);
    case 'total_runout'
        arrow(lo);
        arrow(8.5);
        line([lo lo; 8.5 lo]);
end

    function line(xy)
        p = [p, gbd.cad.drw.prim('line', [x y] + u * xy, 'layer', 'gdt', 'lw', u)];
    end

    function circle(r)
        p = [p, gbd.cad.drw.prim('circle', [x y] + 7 * u, r * u, 'layer', 'gdt', 'lw', u)];
    end

    function arc()
        p = [p, gbd.cad.drw.prim('arc', [x y] + u * [7 3.75], 6.5 * u, 0, 180, 'layer', 'gdt', 'lw', u)];
    end

    function arrow(x0)
        % an arrow rising to the right from (x0, lo)
        tip = [x0 + 5, hi];
        a = atan2d(13, 5) + 180 + [-15; 15];
        head = tip + 6 * [cosd(a), sind(a)];
        line([x0 lo; tip]);
        line([head(1, :); tip; head(2, :)]);
    end
end
