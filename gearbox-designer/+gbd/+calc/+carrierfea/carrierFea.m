function r = carrierFea(c, H)
%CARRIERFEA Pin tilt and wind-up of a planet carrier by finite elements (PDE Toolbox).
%   r = gbd.calc.carrierfea.carrierFea(c, H) with the largest element H [mm], 0.6 H on the
%   pin. The carrier c [mm, N, MPa] has two plates, N pins of one piece with them and N posts
%   between them:
%     N, a            planets and the radius of their centres
%     d_pin, d_bore   pin diameter and its bore
%     t_A, t_B        thickness of plate A, on the side of the sun's shaft, free, and of plate
%                     B, on the shaft the carrier drives, held on its bore
%     gap, b          space between plate and planet face, face width
%     R_c, r_A, r_B   outer radius and the bore radii of the plates
%     post_w, post_t  tangential and radial size of the posts at the radius a, their outer
%                     side an arc about the axis; post_w 0: no posts
%     F               the planet force on each pin, tangential, even over the pin's length
%                     between the plates [N]
%     E, nu           elastic constants
%     boss, seat      for flexible pins: the diameter of the boss and the length of the seat, d_pin then
%                     being the diameter of the seat; 0 for pins held in both plates. The pin stands in
%                     plate B alone. It carries F even over its length between the plates, whose middle
%                     is that of the teeth, so that the plate feels the force and its moment. How the slender core and
%                     the sleeve bend is not in the model
%     hold            [r0 r1] when a ring on the outer face of plate B carries it (a coupling with
%                     thin discs): held in the tangential direction only; [] for the bore, held in all three
%   All pins carry the same tangential force, so the displacement is antisymmetric to the
%   middle planes of the pins and of the posts: 1/(2N) of the carrier is modelled
%   (gbd.calc.carrierfea.sectorGeometry), on both planes the radial and the axial
%   displacement are zero and the tangential one is free. Quadratic tetrahedra. The cells
%   without material get 1e-12 of the stiffness and their own nodes are held. The nodal
%   forces are scaled to the force F/2 exactly (the facets of the mesh lose up to 1 %).
%
%   r has the fields
%     tilt_um        slope of the pin axis times b: the tangential displacement of the bore
%                    line, a least squares line over the face width, for a flexible pin over its seat [µm]
%     windup_deg     mean rotation of the pins about the carrier's axis [°]
%     nodes          nodes with material
%     torque, reaction   the torque of the modelled load and that of the held bore of
%                    plate B [N·mm]; they are equal and opposite
%     z_mm, ut_um    the pin axis over the face width, for a flexible pin over its seat, from the
%                    end towards plate A: position and tangential displacement
%     surface        the outside of the sector for a drawing: X and U (3xK, points [mm]
%                    and displacements [mm]), ut_um (1xK, tangential) and tri (3xM)

s = gbd.calc.carrierfea.sectorGeometry(c);
m = createpde('structural', 'static-solid');
m.Geometry = s.geometry;
% the pin with its bore, two faces of each in every layer (at 45 and 135 degrees), takes
% smaller elements: its bending decides the tilt, and flat facets make it thinner
on = @(d, k) reshape(nearestFace(m.Geometry, [c.a + d / 2 * cosd([45; 135]), d / 2 * sind([45; 135]), ...
    mean(s.z(k:k + 1)) * [1; 1]]), 1, []);
flex = isfield(c, 'boss') && c.boss > 0;
layers = 1 + flex:numel(s.z) - 1;
pin = [arrayfun(@(k) on(c.d_pin, k), layers, 'UniformOutput', false), arrayfun(@(k) on(c.d_bore, k), layers, 'UniformOutput', false)];
pin = [pin{:}];
msh = generateMesh(m, 'Hmax', H, 'Hmin', H / 10, 'Hface', {pin, 0.6 * H}, 'GeometricOrder', 'quadratic');
X = msh.Nodes;
n = size(X, 2);
tol = 1e-6 * c.R_c;

% the cells with material: most of their elements' centres say it (a facet may cut a curve)
used = false(1, size(msh.Elements, 2));
for k = 1:s.geometry.NumCells
    e = findElements(msh, 'region', 'Cell', k);
    P = squeeze(mean(reshape(X(:, msh.Elements(1:4, e)), 3, 4, []), 2));
    is = mean(s.solid(reshape(P, 3, []))) > 0.5;
    used(e) = is;
    structuralProperties(m, 'Cell', k, 'YoungsModulus', c.E * (is + ~is * 1e-12), 'PoissonsRatio', c.nu);
end
solid = marked(msh.Elements(:, used), n);

% the load on the pin's half cylinder between the plates
structuralBoundaryLoad(m, 'Face', on(c.d_pin, 2), ...
    'SurfaceTraction', [0; c.F / (pi * c.d_pin * (s.z(3) - s.z(2))); 0]);
M = assembleFEMatrices(m, 'KG');
F = full(M.G);
F = F * (c.F / 2 / sum(F(n + 1:2 * n)));

% on the plane of the posts the axes are turned: radial, tangential, axial
i = find(abs(cos(s.th) * X(2, :) - sin(s.th) * X(1, :)) < tol);
ring = [];
if isfield(c, 'hold') && ~isempty(c.hold)            % nodes on the outer face of plate B, their own axes too
    far = hypot(X(1, :), X(2, :));
    ring = find(solid & abs(X(3, :) - s.z(4)) < tol & far > c.hold(1) - 1e-3 & far < c.hold(2) + 1e-3);
end
turn = zeros(1, n);
turn(ring) = atan2(X(2, ring), X(1, ring));
turn(i) = s.th;
j = unique([i, ring]);
T = spdiags(ones(3 * n, 1), 0, 3 * n, 3 * n) + sparse([j, j, j + n, j + n], [j, j + n, j, j + n], ...
    [cos(turn(j)) - 1, -sin(turn(j)), sin(turn(j)), cos(turn(j)) - 1], 3 * n, 3 * n);
held = false(n, 3);
held([i, find(abs(X(2, :)) < tol)], [1 3]) = true;
% the bore of plate B: its nodes at the bore radius or, on a facet, just inside it
if isempty(ring)
    high = all(reshape(X(3, msh.Elements), size(msh.Elements)) > s.z(3) - tol, 1);
    bore = marked(msh.Elements(:, used & high), n) & hypot(X(1, :), X(2, :)) < s.r_B + 1e-3;
    held(bore, :) = true;
else
    bore = marked(ring, n);
    held(bore, 2) = true;
end
held(~solid, :) = true;
free = ~held(:);
K = T' * M.K * T;
Kff = K(free, free);
u = zeros(3 * n, 1);
u(free) = ((Kff + Kff') / 2) \ (T(:, free)' * F);
u = T * u;

R = M.K * u - F;
moment = @(V, j) X(1, j) * V(n + j) - X(2, j) * V(j);
r.torque = moment(F, 1:n);
r.reaction = moment(R, find(bore));
U = reshape(u, n, 3)';
ut = 1000 * (U(2, :) .* X(1, :) - U(1, :) .* X(2, :)) ./ hypot(X(1, :), X(2, :));

% the pin axis: the mean of the two lines of the bore on the plane y = 0
[from, L] = deal(s.z(2) + c.gap, c.b);
if flex
    [from, L] = deal(s.z(3), s.z(end) - s.z(3));
end
z = linspace(0, L, 101);
line = zeros(2, numel(z));
for k = 1:2
    x = c.a + (2 * k - 3) * c.d_bore / 2;
    j = find(solid & abs(X(2, :)) < tol & abs(X(1, :) - x) < 1e-3);
    [h, order] = sort(X(3, j));
    line(k, :) = interp1(h, U(2, j(order)), from + z, 'pchip');
end
r.z_mm = z;
r.ut_um = 1000 * mean(line, 1);
p = polyfit(z - L / 2, r.ut_um, 1);
r.tilt_um = abs(p(1)) * c.b;
r.windup_deg = rad2deg(abs(p(2)) / 1000 / c.a);
r.nodes = nnz(solid);
r.surface = outside(X, U, ut, msh.Elements(1:4, used));
r = orderfields(r, {'tilt_um', 'windup_deg', 'nodes', 'torque', 'reaction', 'z_mm', 'ut_um', 'surface'});
end

function tf = marked(nodes, n)
% Which of n nodes are among nodes.
tf = false(1, n);
tf(nodes) = true;
end

function s = outside(X, U, ut, E)
% The faces of the tetrahedra E that belong to one of them only, with their points.
F = [E([1 2 3], :), E([1 2 4], :), E([1 3 4], :), E([2 3 4], :)];
[~, ~, k] = unique(sort(F, 1)', 'rows');
count = accumarray(k, 1);
F = F(:, count(k) == 1);
[j, ~, k] = unique(F(:));
s = struct('X', X(:, j), 'U', U(:, j), 'ut_um', ut(j), 'tri', reshape(k, 3, []));
end
