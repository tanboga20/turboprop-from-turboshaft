function D = ownData(R, levels, sigma)
%OWNDATA The numbers behind the stress drawing of the tooth, as data sets.
%   D = ownData(R, levels, sigma) for the results R of the meshes with levels elements on a
%   length of the fillet radius (gbd.calc.toothfea.rootFea) and the stress sigma [MPa] that
%   belongs to the value 1:
%     - the stress along the root fillet of the loaded side, point by point;
%     - each mesh with its nodes, its largest stress and the change to the one before;
%     - every node of the finest mesh with its stress, and its elements; both only when the
%       whole mesh is asked for.
%   The texts: data/strings/storytoothfea.csv.

r = R(end);
p = r.outline;
P = p.P(:, p.kind == 2).';
near = zeros(size(P, 1), 1);
for k = 1:size(P, 1)
    [~, near(k)] = min(sum((r.mesh.nodes.' - P(k, :)).^2, 2));
end
along = [0; cumsum(vecnorm(diff(P), 2, 2))];
D = set_('root', table(along, P(:, 1), P(:, 2), p.tangent(p.kind == 2).', sigma * r.s1(near)), ...
    {'along', 'x', 'y', 'angle', 'stress'}, {'mm', 'mm', 'mm', '°', 'MPa'}, false);
Y = [R.Y].';
D(end + 1) = set_('meshes', table(levels(:), [R.nodes].', sigma * Y, [NaN; 100 * (Y(2:end) ./ Y(1:end - 1) - 1)]), ...
    {'level', 'nodes', 'stress', 'change'}, {'', '', 'MPa', '%'}, false);
N = r.mesh.nodes.';
D(end + 1) = set_('nodes', table((1:size(N, 1)).', N(:, 1), N(:, 2), sigma * r.s1), {'node', 'x', 'y', 'stress'}, ...
    {'', 'mm', 'mm', 'MPa'}, true);
E = num2cell(double(r.mesh.elements.'), 1);
D(end + 1) = set_('elements', table((1:size(r.mesh.elements, 2)).', E{:}), ...
    [{'element'}, arrayfun(@(k) sprintf('n%d', k), 1:6, 'UniformOutput', false)], repmat({''}, 1, 7), true);
end

function d = set_(id, T, columns, units, full)
d = gbd.report.dataset(['toothfea_data_' id], say(['data_' id]), say(['data_' id '_note']), T, 'Labels', ...
    cellfun(@(c) say(['col_' c]), columns, 'UniformOutput', false), 'Units', units, 'Origin', 'fea', 'Full', full);
end

function t = say(key)
t = gbd.calc.shared.say(['storytoothfea_' key]);
end
