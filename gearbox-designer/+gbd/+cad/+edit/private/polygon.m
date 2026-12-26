function seg = polygon(rz)
%POLYGON The closed path of straight edges through the rows [r z] of rz.
%   seg = polygon(rz): a path of gbd.cad.profileArea; a point equal to the one before it is
%   left out, so that no edge has length 0.

rz = rz(any(abs(rz - circshift(rz, 1)) > 1e-12, 2), :);
next = circshift(rz, -1);
seg = struct('type', {}, 'p', {}, 'c', {}, 'ccw', {});
for k = 1:size(rz, 1)
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
