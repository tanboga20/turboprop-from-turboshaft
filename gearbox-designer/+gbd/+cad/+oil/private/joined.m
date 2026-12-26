function [route, outer] = joined(outer, inner)
%JOINED One tube from the manifold to its end, of the way outside the housing and the way inside.
%   [route, outer] = joined(outer, inner): outer the corners [x y z] from the manifold to the boss
%   on the housing, inner those behind it, none for a tube that ends at the boss. The boss itself
%   is no corner of route, as the tube goes straight through it.
%
%   A tube that goes on at a slant has its last corner outside on the same straight line: the
%   piece before it runs along the axis and gets as much longer or shorter. Where that piece runs
%   round the housing, the tube has a small bend at the boss.

if isempty(inner)
    route = outer;
    return
end
[at, b] = deal(outer(end, :), inner(1, :));
if abs(at(3) - b(3)) > 1e-9
    if size(outer, 1) < 3 || norm(outer(end - 2, 1:2) - outer(end - 1, 1:2)) > 1e-6
        route = [outer; inner];
        return
    end
    outer(end - 1, 3) = at(3) + (at(3) - b(3)) * norm(outer(end - 1, 1:2) - at(1:2)) / norm(at(1:2) - b(1:2));
end
route = [outer(1:end - 1, :); inner];
end
