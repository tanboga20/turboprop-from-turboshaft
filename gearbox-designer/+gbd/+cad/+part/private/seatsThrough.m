function S = seatsThrough(S, zw, tol)
%SEATSTHROUGH The seats of a wall, reaching from face to face of it on every axis.
%   S = seatsThrough(S, zw, tol): rows [x y D z0 z1 z] [mm], zw the two faces of the wall. On
%   an axis whose seats end short of a face the nearest one is made longer up to it, so that
%   the hole goes through.

for k = 1:size(S, 1)
    on = find(hypot(S(:, 1) - S(k, 1), S(:, 2) - S(k, 2)) < tol);
    [lo, i] = min(S(on, 4));
    [hi, j] = max(S(on, 5));
    if lo > zw(1) + tol
        S(on(i), 4) = zw(1);
    end
    if hi < zw(2) - tol
        S(on(j), 5) = zw(2);
    end
end
end
