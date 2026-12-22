function S = toothSpace(g, z, n)
%TOOTHSPACE One tooth space of a gear in the transverse plane, and its cutter.
%   S = gbd.cad.toothSpace(g, z)      flanks of rule('involute_points') steps
%   S = gbd.cad.toothSpace(g, z, n)   flanks of n steps
%
%   g is a gbd.cad.gearData output, z its number of teeth. The space is centred on the +Y
%   axis of the gear; the other z - 1 are its turns by 360/z degrees. That of a ring lies
%   outside its tip circle and has the shape of the planet's tooth that fills it.
%   Fields of S, lengths in mm, points as rows [x y]:
%     flank      the right flank (x > 0), n + 1 points of the involute at even steps of
%                the radius, from the root (or the base circle, the larger) to the tip
%     tool       the outline of the cutter, anticlockwise from the root end (ring: the
%                inner end) of the right flank, the first point not repeated: the space
%                carried on past the tip circle by rule('tool_overrun') modules, where the
%                flanks stay involutes, so that no edge of it lies on the blank
%     toolEdges  the curves of the tool for a sketch: struct array with type ('line',
%                'spline' through the points, 'arc' about the origin) and i0, i1, the
%                first and last row of tool; the last edge ends in row 1
%     space      the outline of the space inside the body, between rf and ra, anticlockwise,
%                with 200 steps per flank and per arc whatever n is
%     area       the area of the space in closed form [mm²]
%
%   Half-angle of the space at the radius r: phi(r) = eta - s inv(alpha_t) + s inv(alpha_r),
%   cos(alpha_r) = rb/r, s = 1 for an external gear and -1 for a ring. Below the base
%   circle the flank is a radial line; the root is the arc of rf without a fillet. Area:
%   the integral of 2 phi(r) r over r, with the integral of inv(alpha_r) r from rb equal to
%   rb² (t³/3 - ((1 + t²) atan(t) - t)/2), t = tan(alpha_r).
%   Error gbd:cad:toothSpace where the flanks of a space or of a tooth meet between the
%   root and the tip circle.
%   Construction: SpaceProfile of catlib.vbs of the earlier T700 study.

if nargin < 3
    n = gbd.cad.rule('involute_points');
end
s = 1 - 2 * g.internal;
c = g.eta - s * involute(g.alpha_t);
half = @(r) c + s * involute(acos(min(g.rb ./ r, 1)));
r1 = min(g.ra, g.rf);
r2 = max(g.ra, g.rf);
h = half([r1 r2]);
if any(h <= 0 | h >= pi / z)
    error('gbd:cad:toothSpace', ...
        'The flanks of a gear of %d teeth meet between its root and tip circles (radii %.4g and %.4g mm).', ...
        z, g.rf, g.ra);
end

r = linspace(max(g.rf, g.rb), max(g.ra, g.rb), n + 1).';
S.flank = r .* [sin(half(r)), cos(half(r))];
over = gbd.cad.rule('tool_overrun') * g.mn;
if g.internal
    [S.tool, S.toolEdges] = outline(half, g.rb, g.ra - over, g.rf, n, 16);
else
    [S.tool, S.toolEdges] = outline(half, g.rb, g.rf, g.ra + over, n, 16);
end
S.space = outline(half, g.rb, r1, r2, 200, 200);
S.area = c * (r2^2 - r1^2) + 2 * s * (moment(r2, g.rb) - moment(r1, g.rb));
end

function [xy, edges] = outline(half, rb, r1, r2, n, nArc)
% The closed outline between the radii r1 < r2 in n steps per flank and nArc steps per end
% arc about the origin.
r = linspace(max(r1, rb), r2, n + 1).';
line = r1 < rb;
if line
    r = [r1; r];
end
phi = half(r);                             % constant below the base circle
right = r .* [sin(phi), cos(phi)];
a = linspace(1, -1, nArc + 1).';
a = a(2:end - 1);
outer = r2 * [sin(a * phi(end)), cos(a * phi(end))];
inner = r1 * [sin(-a * phi(1)), cos(-a * phi(1))];
xy = [right; outer; flipud(right) .* [-1 1]; inner];

m = numel(r);
k = m + nArc - 1;                          % rows before the left flank
types = {'line', 'spline', 'arc', 'spline', 'line', 'arc'};
i0 = [1, 1 + line, m, k + 1, k + m - line, k + m];
i1 = [1 + line, m, k + 1, k + m - line, k + m, 1];
keep = [line, true, true, true, line, true];
edges = struct('type', types(keep), 'i0', num2cell(i0(keep)), 'i1', num2cell(i1(keep)));
end

function v = involute(a)
v = tan(a) - a;
end

function v = moment(r, rb)
% The integral of inv(alpha_r) r dr from the base circle to r; 0 inside it.
t = sqrt(max((r / rb)^2 - 1, 0));
v = rb^2 * (t^3 / 3 - ((1 + t^2) * atan(t) - t) / 2);
end
