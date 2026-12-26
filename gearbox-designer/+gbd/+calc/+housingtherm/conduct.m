function r = conduct(m, k, films, heats, K)
%CONDUCT The steady temperature field of a cast part, by finite elements.
%   r = gbd.calc.housingtherm.conduct(m, k, films, heats)
%     m       the mesh of the half x >= 0 (gbd.calc.housingfea.solidMesh), lengths in mm. The plane
%             x = 0 passes no heat, by symmetry
%     k       thermal conductivity [W/(m·K)]
%     films   struct array: faces, numbers of columns of m.F, h [W/(m²·K)] and T [°C] of the oil
%             or air there
%     heats   struct array: faces and Q [W], the heat that enters these faces evenly
%   r = conduct(m, k, films, heats, K) takes the conduction matrix K [W/K] of another method
%   (gbd.calc.housingtherm.conduction) in place of its own.
%   r has the fields
%     T       temperature of every node [°C]
%     Q       the heat each film takes away [W]
%     balance the heat that enters less what the films take, over the heat that moves [-]
%   Quadratic tetrahedra, exact integrals but on the films (quadrature of degree 4, exact for
%   straight edges). Error gbd:calc:housingtherm:film without a film: the temperatures would
%   have no level.

if isempty(films) || ~any([films.h] > 0)
    error('gbd:calc:housingtherm:film', 'A part without a film has no temperature.');
end
n = size(m.X, 2);
if nargin < 5
    K = gbd.calc.housingtherm.conduction(m, k);
end
f = zeros(n, 1);
W = cell(1, numel(films));
total = K;
for i = 1:numel(films)
    [M, w] = surface(m, films(i).faces);
    W{i} = films(i).h * 1e-6 * w;                        % W/K at each node
    total = total + films(i).h * 1e-6 * M;
    f = f + W{i} * films(i).T;
end
for q = heats
    [~, w] = surface(m, q.faces);
    f = f + w * (q.Q / sum(w));
end
T = total \ f;
Q = zeros(1, numel(films));
for i = 1:numel(films)
    Q(i) = W{i}.' * (T - films(i).T);
end
in = sum([heats.Q]);
r = struct('T', T, 'Q', Q, 'balance', (in - sum(Q)) / max([abs([heats.Q]), abs(Q), realmin]));
end

function [M, w] = surface(m, faces)
% The integrals of N_a N_b [mm²] and of N_a over faces of the mesh.
a = [0.445948490915965, 0.091576213509771];
g = [0.223381589678011, 0.109951743655322];
L = zeros(3, 6);
for i = 1:2
    L(:, 3 * i - 2:3 * i) = a(i) + (1 - 3 * a(i)) * eye(3);
end
g = repelem(g, 3);
N = [L .* (2 * L - 1); 4 * L([1 2 3], :) .* L([2 3 1], :)];
F = double(m.F(:, faces));
p = @(j) m.X(:, F(j, :));
area = vecnorm(cross(p(2) - p(1), p(3) - p(1))) / 2;
n = size(m.X, 2);
one = (N .* g) * N.';
[b, a] = meshgrid(1:6);
M = sparse(reshape(F(a(:), :), [], 1), reshape(F(b(:), :), [], 1), reshape(one(:) * area, [], 1), n, n);
w = accumarray(F(:), reshape((N * g.') * area, [], 1), [n, 1]);
end
