function [S, V, d] = dieSection(part, A, draft, hole)
%DIESECTION The half section of a gear forged in a die that opens along its axis.
%   [S, V, d] = dieSection(part, A, draft, hole)
%     part    a gbd.cad.newPart with a profile
%     A       the allowances radial_mm, axial_mm and bore_mm
%     draft   the lean of the side faces of the die [degrees]
%     hole    a bore is pierced when it stays this wide [mm]
%   S are the corners [z r] of the half section, V its volume of revolution [mm³], d the
%   narrowest diameter of the pierced bore, 0 without one.
%
%   Each half of the die can only form what it reaches along the axis, so at a radius the
%   blank is as thick as the part is there from its lowest to its highest z: pockets beside
%   the web are formed, an undercut is filled. That thickness grows by axial_mm at each side
%   and by radial_mm (bore_mm towards the axis) along the radius. From there a face may rise
%   along the radius no steeper than the draft allows, which rounds the pockets, leaves a
%   ridge at the middle of the rim and one in the bore, where the two halves meet.

STEP = 0.1;                                % of the radius [mm]
k = 1 / tand(draft);
P = zeros(0, 4);                           % the edges r1 z1 r2 z2 of the profile
for s = reshape(part.profile, 1, [])
    p = s.p;
    if strcmp(s.type, 'arc')
        p = along(s);
    end
    P = [P; p(1:end - 1, :), p(2:end, :)]; %#ok<AGROW>
end
R = [min(P(:, [1 3]), [], 'all'), max(P(:, [1 3]), [], 'all')];
r = (0:STEP:R(2) + A.radial_mm + diff([min(P(:, [2 4]), [], 'all'), max(P(:, [2 4]), [], 'all')]) / k + 2 * STEP).';
[top, low] = deal(-inf(size(r)), inf(size(r)));
for e = P.'                                % the reach of the part along the axis at each radius
    [a, b] = deal(min(e([1 3])), max(e([1 3])));
    on = r >= a - STEP / 2 & r <= b + STEP / 2;
    if b - a < 1e-9
        z = [min(e([2 4])), max(e([2 4]))];
        top(on) = max(top(on), z(2));
        low(on) = min(low(on), z(1));
    else
        z = e(2) + (min(max(r(on), a), b) - e(1)) / (e(3) - e(1)) * (e(4) - e(2));
        top(on) = max(top(on), z);
        low(on) = min(low(on), z);
    end
end
[open, topOpen] = form(top, low);
i = find(open < topOpen, 1);
d = 2 * r(i);
if d < hole                                % the bore stays solid, its ends flat
    d = 0;
    inside = r < R(1);
    at = find(~inside, 1);
    top(inside) = top(at);
    low(inside) = low(at);
    [open, topOpen] = form(top, low);
end
on = open < topOpen;
[r, open, topOpen] = deal(r(on), open(on), topOpen(on));
V = 2 * pi * trapz(r, r .* (topOpen - open));
S = [open, r; flipud([topOpen, r])];
keep = true(size(S, 1), 1);                % corners only: points on a straight line go
for i = 2:size(S, 1) - 1
    j = find(keep(1:i - 1), 1, 'last');
    u = S(i, :) - S(j, :);
    v = S(i + 1, :) - S(i, :);
    keep(i) = abs(u(1) * v(2) - u(2) * v(1)) > 1e-6 * norm(u) * norm(v);
end
S = S(keep, :);

    function [lo, hi] = form(hi, lo)
        % The two faces with the allowances and the draft.
        n = round([A.radial_mm, A.bore_mm] / STEP);       % metal reaches n(1) outwards, n(2) inwards
        hi = movmax(hi, n) + A.axial_mm;
        lo = movmin(lo, n) - A.axial_mm;
        hi = max(cummax(hi + k * r) - k * r, cummax(hi - k * r, 'reverse') + k * r);
        lo = min(cummin(lo - k * r) + k * r, cummin(lo + k * r, 'reverse') - k * r);
    end
end

function p = along(s)
% Points of an arc.
v = s.p - s.c;
a = atan2(v(:, 2), v(:, 1));
if s.ccw
    a(2) = a(1) + mod(a(2) - a(1), 2 * pi);
else
    a(2) = a(1) - mod(a(1) - a(2), 2 * pi);
end
q = linspace(a(1), a(2), 9).';
p = s.c + norm(v(1, :)) * [cos(q), sin(q)];
end
