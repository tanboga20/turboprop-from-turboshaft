function r = rootFea(G, k, n)
%ROOTFEA The tooth root stress of an external gear by plane strain finite elements.
%   r = gbd.calc.toothfea.rootFea(G, k, n) loads the virtual spur tooth of gear k
%   (gbd.calc.toothfea.toothOutline, G as there) with n elements on a length of its fillet
%   radius rho_F and solves it with the Partial Differential Equation Toolbox. r has the fields
%     why        '' or what stopped the model: 'tool', 'cut' or 'tip' (toothOutline), 'load'
%                (the load point lies less than 0.1 m_n above the fillet, or above the tip),
%                'geometry' or 'mesh' (that step failed)
%     message    the toolbox's message for 'geometry' and 'mesh', '' otherwise
%     Y          the largest first principal stress of the loaded side's fillet over
%                F_t/(b m_n) [-]: what Y_F Y_S of ISO 6336-3 estimates, f_eps left out
%     angle_deg  the angle of the profile's tangent to the centre line there [deg]
%     at         that point [mm], in the axes of toothOutline
%     load       the point of the load [mm]
%     toward     the unit vector of the load
%     nodes      the number of nodes
%     mesh       struct with nodes (2xN) [mm] and elements (6xM), the loaded tooth on +y
%     s1         Nx1 first principal stress at the nodes, over F_t/(b m_n) [-]
%     outline    the profile (toothOutline)
%   Y is NaN and mesh empty unless why is ''. r = rootFea(G, k, []) stops before the first
%   call of the toolbox: it says whether the tooth can be modelled.
%
%   Model: three teeth on a rim of 4 m_n (its inner radius at least a quarter of the root's),
%   the two side cuts and the inner arc fixed, quadratic triangles, nu = 0.3 (with E alone
%   the stress does not change). The load is that of Method B: F_t/(b cos(alpha_n)) at the
%   outer point of single pair contact in the direction alpha_Fen (rootFormB), spread over
%   at most 0.1 m_n of the flank so that it is no point load. The same set-up, plane strain, three
%   teeth, fixed cuts and this load: Gregov, Marunić, Glažar, Engineering Review 30-1 (2010),
%   Section 4 (https://hrcak.srce.hr/file/85202).
%   The stress over F_t/(b m_n) depends on the shape alone: the results are kept for the
%   MATLAB session by shape and n.

persistent kept
p = gbd.calc.toothfea.toothOutline(G, k);
r = struct('why', p.why, 'message', '', 'Y', NaN, 'angle_deg', NaN, 'at', [NaN; NaN], ...
    'load', [NaN; NaN], 'toward', [NaN; NaN], 'nodes', 0, ...
    'mesh', struct('nodes', zeros(2, 0), 'elements', zeros(6, 0)), 's1', zeros(0, 1), 'outline', p);
if ~isempty(p.why)
    return
end
mn = G.mn;
B = gbd.calc.gearpair.rootFormB(G, k);
al = acos(2 * p.r_b / (mn * p.z_n));
[from, to, re] = loadPatch(p, B.alpha_Fen, mn);
if isnan(from)
    r.why = 'load';
    return
end
half = p.s0 - (tan(acos(p.r_b / mn / re)) - acos(p.r_b / mn / re));
r.load = mn * re * [sin(half); cos(half)];
r.toward = -[cos(B.alpha_Fen); sin(B.alpha_Fen)];
if isempty(n)
    return
end

if isempty(kept) || kept.Count > 60
    kept = containers.Map('KeyType', 'char', 'ValueType', 'any');
end
key = sprintf('%.10g ', p.z_n, al, G.(sprintf('x%d', k)), p.r_tip / mn, G.hfP, G.rhofP, re, n);
if ~isKey(kept, key)
    s = solveTooth(p, mn, B, from, to, n, r.toward / cos(al));
    if ~isempty(s.why)
        r.why = s.why;
        r.message = s.message;
        return
    end
    kept(key) = s;
end
s = kept(key);
r.Y = s.Y;
r.angle_deg = s.angle_deg;
r.at = mn * s.at;
r.nodes = size(s.nodes, 2);
r.mesh = struct('nodes', mn * s.nodes, 'elements', s.elements);
r.s1 = s.s1;
end

function [from, to, re] = loadPatch(p, alpha_Fen, mn)
% The radii between which the load is spread and that of its middle, in modules: on the
% circle d_en of ISO 6336-3:2019, (22), from alpha_Fen = tan(alpha_en) - s0 (24), (25). NaN
% when it does not lie on the involute, at least 0.1 m_n above the fillet: closer to it the
% stress under the load would count as root stress. Near the tip the load is spread less,
% over 0.02 m_n or more, and up to the tip itself when less than 0.04 m_n is left.
WIDTH = 0.1;
LEAST = 0.01;
SLIVER = 0.04;
[from, to] = deal(NaN);
re = p.r_b / mn * hypot(1, alpha_Fen + p.s0);
top = p.r_tip / mn;
low = p.r_form / mn;
if ~(re >= low + WIDTH && re <= top + 1e-9)
    return
end
h = max(min(WIDTH / 2, top - re), LEAST);
to = min(re + h, top);
from = to - 2 * h;
if top - to < SLIVER
    to = top;
end
end

function s = solveTooth(p, mn, B, from, to, n, force)
% The model in modules at F_t/(b m_n) = 1: force is F_bn/b.
s = struct('why', '', 'message', '', 'Y', NaN, 'angle_deg', NaN, 'at', [NaN; NaN], 'nodes', [], ...
    'elements', [], 's1', []);
[E, id] = edges(p, mn, from, to);
len = cellfun(@(q) sum(vecnorm(diff(q, 1, 2))), E);
rho_F = B.rho_F / mn;
if isnan(rho_F)
    rho_F = p.rho_max;
end
middle = cellfun(@(q, L) alongLine(q, L / 2), E, num2cell(len), 'UniformOutput', false);
try
    shape = fegeometry(@(varargin) boundary(E, len, varargin{:}));
    model = femodel(AnalysisType = "structuralStatic", Geometry = shape);
    e = reshape(nearestEdge(shape, [middle{:}].'), 1, []);
    if numel(unique(e)) ~= numel(E)
        error('gbd:calc:toothfea:edges', 'The edges of the outline cannot be told apart.');
    end
catch err
    s.why = 'geometry';
    s.message = err.message;
    return
end
model.PlanarType = "planeStrain";
model.MaterialProperties = materialProperties(YoungsModulus = 206e3, PoissonsRatio = 0.3);
sound = false;
for h = [1 0.93 0.87 0.8 0.75 0.7]
    % where the three corners of an element lie on one curved edge, the mesher draws the middle
    % of its inner side onto the curve too and folds it: then a slightly finer mesh
    try
        model = generateMesh(model, Hmax = 0.5 * h * max(1, 6 / n), Hgrad = 1.3, ...
            Hedge = {e(id.fillet), h * rho_F / n, e(id.back), h * rho_F / min(n, 6), ...
            e(id.other), h * rho_F / 3, e(id.flank), 0.1 * h, e(id.load), h * (to - from) / 4});
        sound = isSound(model.Geometry.Mesh);
    catch err
        s.why = 'mesh';
        s.message = err.message;
        return
    end
    if sound
        break
    end
end
if ~sound
    s.why = 'mesh';
    s.message = 'folded elements';
    return
end
model.EdgeBC(e(id.fixed)) = edgeBC(Constraint = "fixed");
model.EdgeLoad(e(id.load)) = edgeLoad(SurfaceTraction = force.' / len(id.load));
S = solve(model);

T = S.Stress;
s.s1 = (T.sxx + T.syy) / 2 + hypot((T.sxx - T.syy) / 2, T.sxy);
s.nodes = S.Mesh.Nodes;
s.elements = S.Mesh.Elements;
on = findNodes(S.Mesh, 'region', 'Edge', e(id.fillet));
[s.Y, j] = max(s.s1(on));
s.at = s.nodes(:, on(j));
[~, j] = min(vecnorm(p.P / mn - s.at) + 1e6 * isnan(p.tangent));
s.angle_deg = p.tangent(j);
end

function [E, id] = edges(p, mn, from, to)
% The boundary of the three teeth, clockwise, as polylines in modules, and which of them are
% the loaded side's fillet (id.fillet), the fillet behind it (id.back), those of the other
% teeth (id.other), the loaded part of the flank (id.load), the parts beside it (id.flank)
% and the fixed edges (id.fixed).
P = p.P / mn;
part = @(a, b) P(:, find(p.kind == a, 1) - (a > 1):find(p.kind == b, 1, 'last') + (b == 1));
land = part(1, 1);
fillet = P(:, p.kind == 2);
if sum(vecnorm(diff(land, 1, 2))) < 0.01        % a tool with a full rounding: no root land
    fillet = [land(:, 1:end - 1), fillet];
    land = zeros(2, 0);
end
flank = part(3, 3);
crown = part(4, 4);
mirror = @(q) [-q(1, :); q(2, :)];
crown = [mirror(crown), crown(:, end - 1:-1:1)];
left = {mirror(land), mirror(fillet), mirror(flank), crown};

R = vecnorm(flank);
cut = @(a, b) flank(:, R > a + 1e-6 & R < b - 1e-6);
on = @(a) interp1(R, flank.', min(max(a, R(1)), R(end))).';
above = [on(to), cut(to, R(end)), flank(:, end)];
below = [flank(:, 1), cut(R(1), from), on(from)];
load = [on(from), on(to)];                      % straight: a tenth of a module of the involute
if R(end) - to < 1e-6                           % loaded up to the tip
    load(:, end) = flank(:, end);
    above = zeros(2, 0);
end
plain = [left, cellfun(@fliplr, {flank, fillet, land}, 'UniformOutput', false)];
loaded = [left, cellfun(@fliplr, {above, load, below, fillet, land}, 'UniformOutput', false)];
turn = @(a, q) [cos(a), sin(a); -sin(a), cos(a)] * q;
pitch = 2 * pi / p.z_n;
E = [cellfun(@(q) turn(-pitch, q), plain, 'UniformOutput', false), loaded, ...
    cellfun(@(q) turn(pitch, q), plain, 'UniformOutput', false)];
far = {'', 'other', '', '', '', 'other', ''};
role = [far, {'', 'back', '', '', 'flank', 'load', 'flank', 'fillet', ''}, far];
r_f = p.r_root / mn;
r_in = max(r_f - 4, r_f / 4);
t = linspace(1.5 * pitch, -1.5 * pitch, 60);
arc = @(R, t) R * [sin(t); cos(t)];
E = [E, {[arc(r_f, t(1)), arc(r_in, t(1))], arc(r_in, t), [arc(r_in, t(end)), arc(r_f, t(end))]}];
role = [role, repmat({'fixed'}, 1, 3)];
keep = ~cellfun(@isempty, E);
E = E(keep);
role = role(keep);
for i = 1:numel(E)                              % each edge starts where the last one ends
    E{i}(:, 1) = E{mod(i - 2, numel(E)) + 1}(:, end);
end
id = struct();
for name = {'fillet', 'back', 'other', 'load', 'flank', 'fixed'}
    id.(name{1}) = find(strcmp(role, name{1}));
end
end

function tf = isSound(mesh)
% Whether no quadratic triangle of the mesh is folded: the determinant of its Jacobian at its
% six nodes, the middle ones drawn onto a curved edge included, stays above a tenth of the
% largest of them.
r = [0 1 0 0.5 0.5 0].';
s = [0 0 1 0 0.5 0.5].';
o = zeros(6, 1);
Dr = [4 * r + 4 * s - 3, 4 * r - 1, o, 4 - 8 * r - 4 * s, 4 * s, -4 * s];
Ds = [4 * r + 4 * s - 3, o, 4 * s - 1, -4 * r, 4 * r, 4 - 4 * r - 8 * s];
x = reshape(mesh.Nodes(1, mesh.Elements), 6, []);
y = reshape(mesh.Nodes(2, mesh.Elements), 6, []);
J = (Dr * x) .* (Ds * y) - (Ds * x) .* (Dr * y);
tf = all(min(J) > 0.1 * max(J));
end

function varargout = boundary(E, len, edge, s)
% The boundary E as a geometry function of the toolbox: the number of edges, their parameter
% ranges (the arc length) with the regions on their left (0, outside) and right (1), or the
% points at the arc lengths s.
if nargin == 2
    varargout = {numel(E)};
elseif nargin == 3
    one = ones(1, numel(edge));
    varargout = {[0 * one; len(edge); 0 * one; one]};
else
    if isscalar(edge)
        edge = repmat(edge, size(s));
    end
    [x, y] = deal(zeros(size(s)));
    for i = reshape(unique(edge), 1, [])
        at = edge == i;
        q = alongLine(E{i}, reshape(s(at), 1, []));
        x(at) = q(1, :);
        y(at) = q(2, :);
    end
    varargout = {x, y};
end
end

function q = alongLine(P, s)
% The points of the polyline P at the arc lengths s.
t = [0, cumsum(vecnorm(diff(P, 1, 2)))];
q = interp1(t, P.', min(max(s, 0), t(end))).';
end
