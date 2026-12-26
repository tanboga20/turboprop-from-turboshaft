function p = faceLines(S, from, z)
%FACELINES The edges of a solid seen along its axis.
%   p = faceLines(S, from)      S of solidOf, seen from +Z (from 1) or from -Z (from -1)
%   p = faceLines(S, from, z)   the same with the part before the plane z taken away
%   p are elements of gbd.cad.drw.prim in the coordinates [x y] of S [mm]. An edge is seen
%   where the first surface on the line of sight lies at another height on its two sides.

NEAR = 1e-4;                               % mm beside an edge
SHORT = 2e-3;                              % mm, a shorter piece of an edge is none
h = uniquetol(sort([S.z0, S.z1]), 1e-9);
if nargin > 2
    h = [z, h((z - h) * from > 1e-9)];
end
h = sort(h);
mid = (h(1:end - 1) + h(2:end)) / 2;
if from > 0
    mid = flip(mid);
end
seen = false(size(S));
for k = 1:numel(S)
    seen(k) = any(S(k).z0 < mid & S(k).z1 > mid);
end
S = S(seen);

curves = zeros(0, 5);                      % circles and arcs: centre, radius, from and sweep [deg]
lines = zeros(0, 4);
for s = S
    r = s.rings(s.rings > 1e-9);
    curves = [curves; zeros(numel(r), 2), r(:), zeros(numel(r), 1), repmat(360, numel(r), 1)]; %#ok<AGROW>
    if ~isempty(s.discs)
        m = size(s.discs, 1);
        curves = [curves; s.discs(:, 1:2), s.discs(:, 3) / 2, zeros(m, 1), repmat(360, m, 1)]; %#ok<AGROW>
    end
    for e = reshape(s.path, 1, [])
        if strcmp(e.type, 'line')
            lines(end + 1, :) = [e.p(1, :), e.p(2, :)]; %#ok<AGROW>
        else
            v = e.p - e.c;
            a = atan2d(v(:, 2), v(:, 1));
            if ~e.ccw
                a = flipud(a);
            end
            sweep = mod(a(2) - a(1), 360);
            curves(end + 1, :) = [e.c, hypot(v(1, 1), v(1, 2)), a(1), sweep + 360 * (sweep < 1e-7)]; %#ok<AGROW>
        end
    end
end
curves = uniquetol(curves, 1e-7, 'ByRows', true, 'DataScale', 1);
lines = uniquetol(lines, 1e-7, 'ByRows', true, 'DataScale', 1);

% Whether an edge is seen changes only where another one crosses it: each is parted there and
% looked at in the middle of every piece.
nc = size(curves, 1);
n = nc + size(lines, 1);
[Q, N, pieces] = deal(cell(n, 1));
for k = 1:nc
    c = curves(k, :);
    at = mod(crossings(c, curves([1:k - 1, k + 1:end], :), lines) - c(4), 360);
    least = SHORT / c(3) * 180 / pi;
    if c(5) == 360                         % a whole circle starts at one of them
        at = uniquetol([at; at + 360], least, 'DataScale', 1);
        if isempty(at)
            at = 0;
        end
        at = [at(at < at(1) + 360 - least); at(1) + 360];
    else
        at = uniquetol([0; at(at < c(5)); c(5)], least, 'DataScale', 1);
    end
    m = c(4) + (at(1:end - 1) + at(2:end)) / 2;
    N{k} = [cosd(m), sind(m)];
    Q{k} = c(1:2) + c(3) * N{k};
    pieces{k} = c(4) + at;
end
for k = 1:size(lines, 1)
    q = lines(k, :);
    v = q(3:4) - q(1:2);
    at = alongLine(q, curves, lines([1:k - 1, k + 1:end], :));
    at = uniquetol([0; at(at > 0 & at < 1); 1], SHORT / norm(v), 'DataScale', 1);
    m = (at(1:end - 1) + at(2:end)) / 2;
    N{nc + k} = repmat([v(2), -v(1)] / norm(v), numel(m), 1);
    Q{nc + k} = q(1:2) + m * v;
    pieces{nc + k} = at;
end
p = gbd.cad.drw.prim();
if n == 0
    return
end
owner = repelem((1:n).', cellfun(@(q) size(q, 1), Q));
[Q, N] = deal(vertcat(Q{:}), vertcat(N{:}));
on = heightAt(S, mid, Q + NEAR * N) ~= heightAt(S, mid, Q - NEAR * N);
for k = 1:n
    mine = on(owner == k);
    at = pieces{k};
    if k > nc
        q = lines(k - nc, :);
        for run = runsOf(mine).'
            t = at([run(1); run(2) + 1]);
            p = [p, gbd.cad.drw.prim('line', q(1:2) + t * (q(3:4) - q(1:2)))]; %#ok<AGROW>
        end
        continue
    end
    c = curves(k, :);
    if all(mine) && c(5) == 360
        p = [p, gbd.cad.drw.prim('circle', c(1:2), c(3))]; %#ok<AGROW>
        continue
    end
    if c(5) == 360 && mine(1) && mine(end) % begin behind a piece that is not seen
        first = find(~mine, 1);
        mine = mine([first:end, 1:first - 1]);
        at = [at(first:end - 1); at(1:first) + 360];
    end
    for run = runsOf(mine).'
        p = [p, gbd.cad.drw.prim('arc', c(1:2), c(3), at(run(1)), at(run(2) + 1))]; %#ok<AGROW>
    end
end
end

function a = crossings(c, curves, lines)
% The angles [deg] at which the circle c is crossed by the circles of the curves and by the lines.
v = curves(:, 1:2) - c(1:2);
d = hypot(v(:, 1), v(:, 2));
r = curves(:, 3);
hit = d > 1e-9 & d <= c(3) + r & d >= abs(c(3) - r);
half = acosd(max(-1, min(1, (c(3)^2 + d(hit).^2 - r(hit).^2) ./ (2 * c(3) * d(hit)))));
to = atan2d(v(hit, 2), v(hit, 1));
a = [to - half; to + half];
for q = lines.'
    e = [q(4) - q(2), q(1) - q(3)] / hypot(q(3) - q(1), q(4) - q(2));
    far = (q(1:2).' - c(1:2)) * e.';
    if abs(far) <= c(3)
        a = [a; atan2d(e(2), e(1)) + [-1; 1] * acosd(far / c(3))]; %#ok<AGROW>
    end
end
end

function t = alongLine(q, curves, lines)
% The places, as shares of its length, at which the line q is crossed by the circles and lines.
v = q(3:4) - q(1:2);
t = zeros(0, 1);
for c = curves.'
    w = q(1:2) - c(1:2).';
    s = roots([v * v.', 2 * (w * v.'), w * w.' - c(3)^2]);
    t = [t; s(abs(imag(s)) < 1e-12)]; %#ok<AGROW>
end
for o = lines.'
    e = [o(4) - o(2), o(1) - o(3)];
    if abs(v * e.') > 1e-9
        t(end + 1, 1) = ((o(1:2).' - q(1:2)) * e.') / (v * e.'); %#ok<AGROW>
    end
end
t = real(t);
end

function h = heightAt(S, mid, Q)
% The number of the first layer with material at each point, 0 where one sees through.
h = zeros(size(Q, 1), 1);
for k = 1:numel(mid)
    in = false(size(h));
    for s = S([S.z0] < mid(k) & [S.z1] > mid(k))
        [lo, hi] = spansAt(s, Q(:, 2));
        here = any(Q(:, 1) > lo & Q(:, 1) < hi, 2);
        if s.add
            in = in | here;
        else
            in = in & ~here;
        end
    end
    h(in & h == 0) = k;
end
end
