function p = faceLines(S, from, z)
%FACELINES The edges of a solid seen along its axis.
%   p = faceLines(S, from)      S of solidOf, seen from +Z (from 1) or from -Z (from -1)
%   p = faceLines(S, from, z)   the same with the part before the plane z taken away
%   p are elements of gbd.cad.drw.prim in the coordinates [x y] of S [mm]. An edge is seen
%   where the first surface on the line of sight lies at another height on its two sides.

NEAR = 1e-4;                               % mm beside an edge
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

% points along every curve and the way across it
[Q, N, owner] = deal(cell(1, 0));
[from0, step] = deal([]);
for k = 1:size(curves, 1)
    c = curves(k, :);
    n = max(8, min(180, 12 * ceil(c(5) / 360 * (2 + c(3) / 8))));
    a = c(4) + c(5) * ((1:n).' - 0.5) / n;
    N{end + 1} = [cosd(a), sind(a)]; %#ok<AGROW>
    Q{end + 1} = c(1:2) + c(3) * N{end}; %#ok<AGROW>
    owner{end + 1} = repmat(k, n, 1); %#ok<AGROW>
    from0(end + 1) = c(4); step(end + 1) = c(5) / n; %#ok<AGROW>
end
for k = 1:size(lines, 1)
    v = lines(k, 3:4) - lines(k, 1:2);
    t = ((1:24).' - 0.5) / 24;
    Q{end + 1} = lines(k, 1:2) + t * v; %#ok<AGROW>
    N{end + 1} = repmat([v(2), -v(1)] / hypot(v(1), v(2)), 24, 1); %#ok<AGROW>
    owner{end + 1} = repmat(size(curves, 1) + k, 24, 1); %#ok<AGROW>
end
p = gbd.cad.drw.prim();
if isempty(Q)
    return
end
[Q, N, owner] = deal(vertcat(Q{:}), vertcat(N{:}), vertcat(owner{:}));
on = heightAt(S, mid, Q + NEAR * N) ~= heightAt(S, mid, Q - NEAR * N);
for k = 1:max(owner)
    mine = on(owner == k);
    if k > size(curves, 1)
        q = lines(k - size(curves, 1), :);
        for run = runsOf(mine).'
            t = [run(1) - 1; run(2)] / 24;
            p = [p, gbd.cad.drw.prim('line', q(1:2) + t * (q(3:4) - q(1:2)))]; %#ok<AGROW>
        end
        continue
    end
    c = curves(k, :);
    if all(mine) && c(5) == 360
        p = [p, gbd.cad.drw.prim('circle', c(1:2), c(3))]; %#ok<AGROW>
        continue
    end
    for run = runsOf(mine).'
        p = [p, gbd.cad.drw.prim('arc', c(1:2), c(3), from0(k) + step(k) * (run(1) - 1), from0(k) + step(k) * run(2))]; %#ok<AGROW>
    end
end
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
