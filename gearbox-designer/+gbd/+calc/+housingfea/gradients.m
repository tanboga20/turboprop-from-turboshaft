function [G, V] = gradients(X, E)
%GRADIENTS Gradients of the volume coordinates of tetrahedra, and their volumes.
%   [G, V] = gbd.calc.housingfea.gradients(X, E): G Mx4x3, dL_i/dx_p of each element
%   [1/mm], V Mx1 [mm³], for the nodes X (3xN) and the elements E, whose first four rows
%   are the corners.

at = @(k) X(:, E(k, :)).';
a = at(2) - at(1);
b = at(3) - at(1);
c = at(4) - at(1);
n = cross(b, c, 2);
six = sum(a .* n, 2);
G = zeros(size(E, 2), 4, 3);
G(:, 2, :) = n ./ six;
G(:, 3, :) = cross(c, a, 2) ./ six;
G(:, 4, :) = cross(a, b, 2) ./ six;
G(:, 1, :) = -sum(G(:, 2:4, :), 2);
V = six / 6;
end
