function d = dataOf(A)
%DATAOF The numbers of the drawing of the warm housing for CSV.
%   d = dataOf(A) is a gbd.report.dataset of the solution A of gbd.calc.housingtherm.warmHousing:
%   place, temperature and displacement of every corner of the mesh. The filled shapes of
%   drawField hold no numbers the export could read. The table is large, so it is written only
%   when asked for.

say = @(key) gbd.calc.shared.say(['housingtherm_data_' key]);
n = A.mesh.n_corner;
U = reshape(A.u, [], 3);
T = array2table([A.mesh.X(:, 1:n).', A.T(1:n), 1000 * U(1:n, :)], 'VariableNames', {'x', 'y', 'z', 'T', 'ux', 'uy', 'uz'});
d = gbd.report.dataset('housingtherm_field', say('field'), say('field_note'), T, 'Origin', 'drawn', 'Full', true, ...
    'Units', {'mm', 'mm', 'mm', '°C', 'µm', 'µm', 'µm'}, 'Labels', ...
    {say('x'), say('y'), say('z'), say('T'), say('ux'), say('uy'), say('uz')});
end
