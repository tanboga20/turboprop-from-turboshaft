function seg = turned(rz)
%TURNED The closed profile (gbd.cad.profileArea) through the rows [r z] of a turned part.
%   Rows that repeat the one before are left out.

keep = vecnorm(rz - circshift(rz, 1), 2, 2) > 1e-9;
rz = rz(keep, :);
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
