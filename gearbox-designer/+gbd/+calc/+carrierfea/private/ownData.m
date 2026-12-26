function D = ownData(R)
%OWNDATA The numbers behind the drawing of the deformed carrier, as data sets.
%   D = ownData(R) for the solutions R of gbd.calc.carrierfea.compute: the pin axis of the
%   fine and of the coarse mesh over the face width, and, only when the whole mesh is asked
%   for, every point of the outside of the modelled part with its displacement. The texts:
%   data/strings/storycarrierfea.csv.

[f, c] = deal(R.fine, R.coarse);
D = set_('axis', table(f.z_mm(:), f.ut_um(:), interp1(c.z_mm(:), c.ut_um(:), f.z_mm(:), 'linear', 'extrap')), ...
    {'z', 'fine', 'coarse'}, {'mm', 'µm', 'µm'}, false);
s = f.surface;
D(end + 1) = set_('surface', array2table([s.X; 1000 * s.U; reshape(s.ut_um, 1, [])].'), ...
    {'x', 'y', 'zaxis', 'ux', 'uy', 'uz', 'ut'}, {'mm', 'mm', 'mm', 'µm', 'µm', 'µm', 'µm'}, true);
end

function d = set_(id, T, columns, units, full)
d = gbd.report.dataset(['carrierfea_data_' id], say(['data_' id]), say(['data_' id '_note']), T, 'Labels', ...
    cellfun(@(c) say(['col_' c]), columns, 'UniformOutput', false), 'Units', units, 'Origin', 'fea', 'Full', full);
end

function t = say(key)
t = gbd.calc.shared.say(['storycarrierfea_' key]);
end
