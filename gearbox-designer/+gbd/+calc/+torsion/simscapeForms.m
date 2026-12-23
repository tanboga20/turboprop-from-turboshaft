function [F, rows] = simscapeForms(links)
%SIMSCAPEFORMS The forms of drive train that have a Simscape Driveline model of their own.
%   F = gbd.calc.torsion.simscapeForms() is a struct array with a form per architecture (M0
%   to M4, gbd.calc.torsion.designChain) and one for the drive train of the earlier project
%   (M1 with an accessory branch), the default of the page. Its fields:
%     name     the name of its model: data/simscape/<name>.slx, and of the program built from
%              it for the compiled app (make_simscape_models)
%     links    a table with the columns kind, i, j and carrier of the links of
%              gbd.calc.torsion.assemble: what follows what. Everything else (inertias,
%              stiffnesses, radii, loads) is given to the model when it runs.
%   [F, rows] = gbd.calc.torsion.simscapeForms(links) is the one form a drive train with the
%   table links has, without elements when it has none, and the rows of links in the order
%   of F.links ([] without a form).

shaft = @(i, j) {'shaft', i, j, 0};
outer = @(i, j) {'external', i, j, 0};
stage = @(s) {'sun', s, s + 1, s + 2; 'ring', s + 1, 0, s + 2};     % sun, planets, carrier
line = [shaft(1, 2); shaft(2, 3)];                                  % turbine, coupling, first gear
list = {
    'torsion_M0', [line; outer(3, 4); shaft(4, 5)]
    'torsion_M1', [line; outer(3, 4); shaft(4, 5); stage(5); shaft(7, 8)]
    'torsion_M2', [line; stage(3); shaft(5, 6); stage(6); shaft(8, 9)]
    'torsion_M3', [line; outer(3, 4); shaft(4, 5); outer(5, 6); shaft(6, 7)]
    'torsion_M4', [line; stage(3); shaft(5, 6)]
    'torsion_M1_accessory', [line; shaft(3, 4); outer(4, 5); outer(5, 6); shaft(6, 7); shaft(5, 8); ...
        stage(8); shaft(10, 11)]};
F = struct('name', list(:, 1)', 'links', cellfun(@(c) cell2table(c, 'VariableNames', ...
    {'kind', 'i', 'j', 'carrier'}), list(:, 2)', 'UniformOutput', false));
if nargin > 0
    key = @(L) strcat(L.kind(:), compose('_%d', L.i(:)), compose('_%d', L.j(:)), compose('_%d', L.carrier(:)));
    F = F(arrayfun(@(f) isequal(sort(key(f.links)), sort(key(links))), F));
    rows = [];
    if ~isempty(F)
        [~, rows] = ismember(key(F.links), key(links));
    end
end
end
