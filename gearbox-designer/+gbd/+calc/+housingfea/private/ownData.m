function D = ownData(m, A, names)
%OWNDATA The numbers behind the drawings of the deformed housing, as data sets.
%   D = ownData(m, A, names) for the mesh m of the half housing, the response A of
%   gbd.calc.housingfea.compute and the names {tr, en} of its seats:
%     - a row per bearing seat: stiffness, displacement and tilt under the load;
%     - a row per natural frequency with the part of the mass that moves in x, y and z;
%     - every corner node of the surface with its displacement and stress under the load and
%       its shape in the first natural frequency; only when the whole mesh is asked for.
%   The texts: data/strings/storyhousingfea.csv.

D = set_('seats', table(reshape(names, [], 1), A.k(:) / 1000, 1000 * A.u(:), 1000 * A.tilt(:)), ...
    {'seat', 'stiffness', 'moved', 'tilt'}, {'', 'N/µm', 'µm', 'mrad'}, false);
share = 100 * A.share.';
D(end + 1) = set_('modes', table((1:numel(A.f)).', A.f(:), share(:, 1), share(:, 2), share(:, 3)), ...
    {'mode', 'frequency', 'massx', 'massy', 'massz'}, {'', 'Hz', '%', '%', '%'}, false);
n = m.n_corner;
used = unique([reshape(m.F(1:3, :), [], 1); reshape(m.cut(1:3, :), [], 1)]);
U = reshape(double(A.U{A.worst}), [], 3);
S = reshape(double(A.shape), [], 3);
S = S / max(vecnorm(S(1:n, :), 2, 2));
stress = A.stress{A.worst};
D(end + 1) = set_('surface', array2table([double(used), m.X(:, used).', 1000 * U(used, :), stress(used), S(used, :)]), ...
    {'node', 'x', 'y', 'z', 'ux', 'uy', 'uz', 'stress', 'sx', 'sy', 'sz'}, ...
    {'', 'mm', 'mm', 'mm', 'µm', 'µm', 'µm', 'MPa', '', '', ''}, true);
end

function d = set_(id, T, columns, units, full)
d = gbd.report.dataset(['housingfea_data_' id], say(['data_' id]), say(['data_' id '_note']), T, 'Labels', ...
    cellfun(@(c) say(['col_' c]), columns, 'UniformOutput', false), 'Units', units, 'Origin', 'fea', 'Full', full);
end

function t = say(key)
t = gbd.calc.shared.say(['storyhousingfea_' key]);
end
