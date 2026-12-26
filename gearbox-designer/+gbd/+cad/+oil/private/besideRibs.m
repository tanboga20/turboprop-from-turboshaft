function ok = besideRibs(a, b, r, plates, gap)
%BESIDERIBS Whether a round post keeps clear of the ribs or grows into them.
%   ok = besideRibs(a, b, r, plates, gap): the post of the radius r from its top a to its foot b
%   [mm], plates the rows of plateGap. Beside a rib it keeps the distance gap, or its foot runs
%   into the rib: the two then open outwards like a wedge, as two ribs do that meet. A narrow slit
%   down to the foot is false, for no sand of a mould stands in it.
%   Taken at points 1 mm apart along the post, where the rib is as high as the point lies.

n = max(2, ceil(norm(b - a)) + 1);
X = a + linspace(0, 1, n).' * (b - a);
ok = true;
for q = plates.'
    u = X(:, 1) * cosd(q(1)) + X(:, 2) * sind(q(1));
    side = abs(X(:, 2) * cosd(q(1)) - X(:, 1) * sind(q(1))) - q(2) / 2 - r;
    edge = q(4) + (X(:, 3) - q(6)) / (q(7) - q(6)) * (q(5) - q(4));
    here = u >= q(3) & u <= edge & X(:, 3) >= min(q(6:7)) & X(:, 3) <= max(q(6:7));
    last = find(here, 1, 'last');
    ok = ok && (isempty(last) || all(side(here) >= gap) || side(last) <= 0);
end
end
