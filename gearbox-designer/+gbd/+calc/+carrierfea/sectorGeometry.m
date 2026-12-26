function s = sectorGeometry(c)
%SECTORGEOMETRY The solid of half a planet's share of a carrier, 1/(2N) of it (PDE Toolbox).
%   s = gbd.calc.carrierfea.sectorGeometry(c) for the carrier c of
%   gbd.calc.carrierfea.carrierFea [mm]. The plane section, a wedge from the middle of a pin
%   (y = 0) to the middle of a post (the angle π/N), holds the plates' rim and bores, the
%   pin with its bore and the post; it is extruded in three layers: plate A, the space
%   between the plates, plate B. Every layer therefore has every cell of the section, also
%   those without material. Flexible pins (c.boss above 0) stand in plate B only: plate A has a hole of the
%   diameter of the boss in place of the pin, and where the seat is longer than plate B is thick, a fourth layer
%   holds the boss. Without posts nothing holds plate A then, and it is left out.
%   The post has parallel sides post_w apart, a flat inner side at a − post_t/2 from the axis
%   and as its outer side an arc about the axis with the radius a + post_t/2, so that its
%   corners keep the clearance to the ring too. The arc is a chain of chords of 8° at most,
%   its points on the arc. A post so wide that the arc runs into the inner side ends just
%   before that.
%   s has the fields
%     geometry   the solid of the three layers (geometryFromEdges and extrude)
%     th         the angle π/N of the wedge [rad]
%     z          the heights of the four planes, five with a boss, from the outer face of plate A
%     r_A, r_B   the bore radii of the plates as modelled: so that no sliver is meshed, a bore
%                edge within 2 % of a of the inner side of the post is moved inwards to that
%                distance, and two bores as near to each other become one, that of plate B
%     solid      @(P) for points P (3xK) inside the cells, whether there is material there

th = pi / c.N;
tan1 = [cos(th); sin(th)];                      % along the post's middle plane
tan2 = [-sin(th); cos(th)];                     % across it
r1 = c.a - c.post_t / 2;
r2 = c.a + c.post_t / 2;
posts = c.post_w > 0 && c.post_t > 0;
half = min(c.post_w / 2, 0.95 * sqrt(r2^2 - r1^2));
near = 0.02 * c.a;
s.r_A = c.r_A;
s.r_B = c.r_B;
if posts && abs(s.r_A - r1) < near
    s.r_A = r1 - near;
end
if posts && abs(s.r_B - r1) < near
    s.r_B = r1 - near;
end
if abs(s.r_A - s.r_B) < near
    s.r_A = s.r_B;
end
R_c = c.R_c;
if posts && abs(R_c - r2) < near                % the plates' edge likewise, outwards
    R_c = r2 + near;
end

% the section: the wedge, the circles and, across the wedge's edge, the whole post
far = 3 * R_c;
shapes = {[2; 3; 0; far; far * cos(th); 0; 0; far * sin(th)], [1; 0; 0; R_c], ...
    [1; 0; 0; s.r_A], [1; 0; 0; s.r_B], [1; c.a; 0; c.d_pin / 2], [1; c.a; 0; c.d_bore / 2]};
names = {'W', 'O', 'A', 'B', 'Q', 'H'};
if s.r_A == s.r_B
    shapes(4) = [];
    names(4) = [];
end
[flex, r_boss] = deal(isfield(c, 'boss') && c.boss > 0, 0);
if flex
    r_boss = c.boss / 2;
    shapes{end + 1} = [1; c.a; 0; r_boss];
    names{end + 1} = 'G';
end
if posts
    phi = asin(half / r2);
    n = ceil(2 * phi / deg2rad(8));
    phi = linspace(-phi, phi, n + 1 + mod(n + 1, 2));       % the wedge's edge cuts a chord, no point
    p = tan1 * [r1, r2 * cos(phi), r1] + tan2 * [-half, r2 * sin(phi), half];
    shapes{end + 1} = [2; size(p, 2); p(1, :)'; p(2, :)'];
    names{end + 1} = 'S';
end
n = max(cellfun(@numel, shapes));
shapes = cellfun(@(v) [v; zeros(n - numel(v), 1)], shapes, 'UniformOutput', false);
inner = 'A';
if s.r_B < s.r_A
    inner = 'B';
end
edges = decsg([shapes{:}], ['W*(O-' inner ')-H'], char(names)');
heights = [c.t_A, c.b + 2 * c.gap, c.t_B];
if flex && c.seat - c.t_B > 0.5
    heights(4) = c.seat - c.t_B;
end
s.geometry = extrude(geometryFromEdges(createpde, edges), heights);
s.th = th;
s.z = cumsum([0, heights]);
s.solid = @solid;

    function tf = solid(P)
        r = hypot(P(1, :), P(2, :));
        layer = 1 + (P(3, :) > s.z(2)) + (P(3, :) > s.z(3)) + (P(3, :) > s.z(4));
        off = hypot(P(1, :) - c.a, P(2, :));
        pin = off < c.d_pin / 2;
        boss = off < r_boss;
        post = posts & tan1' * P(1:2, :) > r1 & r < r2 & abs(tan2' * P(1:2, :)) < half;
        tf = layer == 1 & r > s.r_A & ~boss & (posts | ~flex) | layer == 2 & (pin | post) ...
            | layer == 3 & r > s.r_B | layer == 4 & boss;
    end
end
