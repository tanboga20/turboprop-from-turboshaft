function A = housingArea(outline, discs)
%HOUSINGAREA Area that an outline and a set of discs cover together, in closed form.
%   A = housingArea(outline, discs) [mm²]: outline a path of gbd.cad.hullOutline or [] for
%   none, discs Kx3 with the rows [x y D] (0x3 for none). Regions may overlap in any way;
%   what two of them share counts once. Used for the sections of the housing and of the
%   plates of the carrier.
%
%   By Green's theorem the area is the integral of (x dy - y dx)/2 along the pieces of the
%   boundaries that lie in no other region. Every edge is cut where it meets the curves of
%   the other regions; the middle of a piece tells whether the piece counts. Of two arcs
%   that coincide only the first counts.
%   The sections of a housing come back with every bolt and every bearing tried: the areas
%   found are kept.

persistent known
E = zeros(0, 9);       % region, 1 for an arc; line: x1 y1 x2 y2; arc: cx cy R a0 a1 (a1 > a0)
for s = reshape(outline, 1, [])
    if strcmp(s.type, 'line')
        E(end + 1, :) = [1, 0, s.p(1, :), s.p(2, :), 0, 0, 0]; %#ok<AGROW>
    else
        v = s.p - s.c;
        a = atan2(v(:, 2), v(:, 1));
        E(end + 1, :) = [1, 1, s.c, hypot(v(1, 1), v(1, 2)), a(1), ...
            a(2) + 2 * pi * (a(2) <= a(1)), 0, 0]; %#ok<AGROW>
    end
end
for k = 1:size(discs, 1)
    E(end + 1, :) = [1 + k, 1, discs(k, 1:2), discs(k, 3) / 2, 0, 2 * pi, 0, 0]; %#ok<AGROW>
end
A = 0;
if isempty(E)
    return
end
key = char(typecast(reshape(E, 1, []), 'uint16'));
if isempty(known) || known.Count > 5000
    known = containers.Map('KeyType', 'char', 'ValueType', 'double');
elseif isKey(known, key)
    A = known(key);
    return
end
tol = 1e-9 * max(1, max(abs(E(:))));
for k = 1:size(E, 1)
    e = E(k, :);
    others = E(E(:, 1) ~= e(1), :);
    others = others(~apart(e, others, 1e3 * tol), :);
    at = [0, 1];
    for q = others.'
        at = [at, cuts(e, q.')]; %#ok<AGROW>
    end
    at = unique(at(at >= 0 & at <= 1));
    for j = 1:numel(at) - 1
        if at(j + 1) - at(j) > 1e-14 && counts(e, others, (at(j) + at(j + 1)) / 2, tol)
            A = A + greenPart(e, at(j), at(j + 1));
        end
    end
end
known(key) = A;
end

function tf = apart(e, others, more)
% The discs that neither cut the edge e nor hold a point of it, by more than the room more: a disc
% beside its line, or beside or within its circle. The pieces of e are the same without them.
if e(2)
    d = hypot(others(:, 3) - e(3), others(:, 4) - e(4));
    tf = d > e(5) + others(:, 5) + more | d < e(5) - others(:, 5) - more;
else
    v = e(5:6) - e(3:4);
    d = abs((others(:, 3) - e(3)) * v(2) - (others(:, 4) - e(4)) * v(1)) / hypot(v(1), v(2));
    tf = d > others(:, 5) + more;
end
tf = tf & others(:, 1) > 1;
end

function xy = pointAt(e, t)
% The point of an edge at the share t of its length.
if e(2)
    a = e(6) + t * (e(7) - e(6));
    xy = e(3:4) + e(5) * [cos(a), sin(a)];
else
    xy = (1 - t) * e(3:4) + t * e(5:6);
end
end

function I = greenPart(e, t1, t2)
% The integral of (x dy - y dx)/2 along an edge from t1 to t2.
if e(2)
    a = e(6) + [t1 t2] * (e(7) - e(6));
    I = e(5) / 2 * (e(5) * diff(a) + e(3) * diff(sin(a)) - e(4) * diff(cos(a)));
else
    p = pointAt(e, t1);
    q = pointAt(e, t2);
    I = (p(1) * q(2) - q(1) * p(2)) / 2;
end
end

function t = cuts(e, f)
% Where on the edge e the curve of the edge f (its whole circle or line) crosses it; two
% lines belong to one outline and are not asked for.
t = [];
if ~e(2) && ~f(2)
    return
elseif ~e(2)                               % a line e and the circle of f
    v = e(5:6) - e(3:4);
    w = e(3:4) - f(3:4);
    t = roots2(v * v.', 2 * (w * v.'), w * w.' - f(5)^2);
    return
end
if f(2)                                    % two circles: their common chord
    v = f(3:4) - e(3:4);
    d = hypot(v(1), v(2));
    if d == 0
        return
    end
    x = (d^2 + e(5)^2 - f(5)^2) / (2 * d);
    psi = atan2(v(2), v(1));
else                                       % an arc e and the line of f
    v = f(5:6) - f(3:4);
    n = [-v(2), v(1)] / hypot(v(1), v(2));
    x = (f(3:4) - e(3:4)) * n.';
    psi = atan2(n(2), n(1));
end
if abs(x) < e(5)
    a = psi + acos(x / e(5)) * [1, -1];
    t = mod(a - e(6), 2 * pi) / (e(7) - e(6));
end
end

function r = roots2(a, b, c)
% The real roots of a r² + b r + c, none for a double root (a tangent).
r = [];
D = b^2 - 4 * a * c;
if D > 0
    r = (-b + [1, -1] * sqrt(D)) / (2 * a);
end
end

function tf = counts(e, others, t, tol)
% Whether the piece of e about t is a boundary of the union: in no other region, and not on
% an arc of an earlier one.
m = pointAt(e, t);
tf = false;
for r = unique(others(:, 1)).'
    F = others(others(:, 1) == r, :);
    arcs = F(F(:, 2) == 1, :);
    if e(2)
        same = arcs(all(abs(arcs(:, 3:5) - e(3:5)) <= tol, 2), :);
        a = atan2(m(2) - e(4), m(1) - e(3));
        if any(mod(a - same(:, 6), 2 * pi) <= same(:, 7) - same(:, 6))
            if r < e(1)
                return
            end
            continue
        end
    end
    corners = zeros(0, 2);
    if any(F(:, 2) == 0)                   % the lines of an outline join its arcs
        corners = reshape(F(F(:, 2) == 0, 3:6).', 2, []).';
    end
    if any(hypot(m(1) - arcs(:, 3), m(2) - arcs(:, 4)) < arcs(:, 5)) ...
            || (~isempty(corners) && inpolygon(m(1), m(2), corners(:, 1), corners(:, 2)))
        return
    end
end
tf = true;
end
