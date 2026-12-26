function R = wall(shape, varargin)
%WALL The thermal resistance of a simple body or surface [K/W].
%   R = gbd.therm.wall('cylinder', k, r1, r2, L)   radially through a tube, ln(r2/r1)/(2 pi k L)
%   R = gbd.therm.wall('bar', k, L, A)             along a bar or through a plate, L/(k A)
%   R = gbd.therm.wall('film', h, A)               from a surface to the oil or air, 1/(h A)
%   Lengths and radii in mm, areas in mm², k in W/(m·K), h in W/(m²·K). A resistance through
%   nothing (r1 = r2, L = 0) is 0, one through no area or no film Inf.
%   Error gbd:therm:wall for an unknown shape or a radius or length below zero.

switch shape
    case 'cylinder'
        [k, r1, r2, L] = varargin{:};
        if ~(r1 > 0 && r2 > 0 && L >= 0)
            error('gbd:therm:wall', 'A tube needs radii above zero and a length of zero or more.');
        end
        R = abs(log(r2 / r1)) / (2 * pi * k * L * 1e-3);
    case 'bar'
        [k, L, A] = varargin{:};
        if ~(L >= 0 && A >= 0)
            error('gbd:therm:wall', 'A bar needs a length and an area of zero or more.');
        end
        R = L * 1e-3 / (k * A * 1e-6);
    case 'film'
        [h, A] = varargin{:};
        R = 1 / (h * A * 1e-6);
    otherwise
        error('gbd:therm:wall', 'Unknown shape of a resistance: %s.', char(shape));
end
if isnan(R)                                 % through nothing, whatever its area
    R = 0;
end
end
