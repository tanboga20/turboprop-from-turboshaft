function p = datumSymbol(letter, x, y, h, dir, stem)
%DATUMSYMBOL The sign of a datum feature: a filled triangle on it and a framed letter.
%   p = gbd.cad.drw.datumSymbol(letter, x, y, h, dir)
%   p = gbd.cad.drw.datumSymbol(letter, x, y, h, dir, stem): the base of the triangle lies on
%   the feature with its middle at (x, y); dir [deg] is the way from the feature to the
%   letter, anticlockwise from the x axis (90 up, 0 to the right). h is the height of the
%   letter; its square is 2h high and stands upright whatever dir is. stem [mm] is the length
%   of the line between triangle and square, 0.8 h when it is left out. p are elements of
%   gbd.cad.drw.prim on the layer 'note', so that they are drawn also where the tolerance
%   frames are objects of the CAD system.
%
%   Triangle 0.8 h wide and 0.7 h high, line of 0.8 h, square of 2h, lines h/10 wide:
%   ISO 7083:1983 as its public preview at iTeh Standards shows it
%   (cdn.standards.iteh.ai/samples/13655, read 2026-12-22). The triangle is filled with
%   lines h/20 apart, assumption of the app: a sheet has no filled areas.

d = h / 10;
prim = @(varargin) gbd.cad.drw.prim(varargin{:}, 'layer', 'note', 'lw', d);
R = [cosd(dir), sind(dir); -sind(dir), cosd(dir)];  % rows: along dir, across to the left
at = @(along, across) [x y] + [along(:), across(:)] * R;

if nargin < 6
    stem = 0.8 * h;
end
half = 0.4 * h;                                     % the triangle, its lines inside it
tall = 0.7 * h;
p = prim('line', at([0; 0; tall; 0], [-half; half; 0; -half]));
for z = d / 2:d / 2:tall - d
    p = [p, prim('line', at([z; z], half * (1 - z / tall) * [-1; 1]))]; %#ok<AGROW>
end
c = at(tall + stem + h / max(abs(R(1, :))), 0);  % the middle of the square
p = [p, prim('line', at([tall; tall + stem], [0; 0])), ...
    prim('line', c + h * [-1 -1; 1 -1; 1 1; -1 1; -1 -1]), prim('text', c, letter, h, 'cm')];
end
