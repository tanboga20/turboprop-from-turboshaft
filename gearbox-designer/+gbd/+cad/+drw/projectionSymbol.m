function [p, w] = projectionSymbol(x, y, h)
%PROJECTIONSYMBOL The sign of the first angle projection: a cut cone in two views.
%   [p, w] = gbd.cad.drw.projectionSymbol(x, y, h): (x, y) is the lower left corner of the
%   sign, h its height and w its width [mm], centre lines included. p are elements of
%   gbd.cad.drw.prim on the layer 'title'.
%
%   In the first angle projection the view from the left stands on the right (ISO
%   5456-2:1996, 5.1, as its public preview at iTeh Standards shows it,
%   cdn.standards.iteh.ai/samples/11502). Both circles are seen from the narrow end, so
%   this end is on the left and the wide end beside the circles (GD&T Basics, How does 1st
%   angle projection work); both read 2026-12-22. The proportions are assumptions of the
%   app: the cone is as long as its wide end, 0.8 h, and the narrow end half as wide.

D = 0.8 * h;
over = 0.1 * h;                                     % the centre lines beyond the outline
c = [x + over, y + h / 2];                          % the middle of the narrow end
o = c + [D + 5 * over + D / 2, 0];                  % the middle of the circles
wide = {'layer', 'title', 'lw', h / 20};
fine = {'layer', 'title', 'lw', h / 40};
prim = @gbd.cad.drw.prim;
p = [prim('line', c + D * [0 -0.25; 1 -0.5; 1 0.5; 0 0.25; 0 -0.25], wide{:}), ...
    prim('circle', o, D / 2, wide{:}), prim('circle', o, D / 4, wide{:}), ...
    centreLine(c + [-over 0], c + [D + over, 0]), ...
    centreLine(o - [D / 2 + over, 0], o + [D / 2 + over, 0]), ...
    centreLine(o - [0, D / 2 + over], o + [0, D / 2 + over])];
w = o(1) + D / 2 + over - x;

    function q = centreLine(a, b)
        % a long dash, a dot and a long dash from a to b
        q = prim();
        for t = [0 0.48 0.58; 0.42 0.52 1]
            q = [q, prim('line', a + t * (b - a), fine{:})]; %#ok<AGROW>
        end
    end
end
