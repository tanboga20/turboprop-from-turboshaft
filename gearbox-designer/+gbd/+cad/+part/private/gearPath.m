function seg = gearPath(rz)
%GEARPATH The closed profile of straight edges through points.
%   seg = gearPath(rz): the path of gbd.cad.profileArea through the rows [r z] of rz and
%   back to the first; a point equal to the one before it is left out, so that no edge has
%   length 0.

rz = rz(any(rz ~= circshift(rz, 1), 2), :);
next = circshift(rz, -1);
for k = size(rz, 1):-1:1
    seg(k) = struct('type', 'line', 'p', [rz(k, :); next(k, :)], 'c', [], 'ccw', false);
end
end
