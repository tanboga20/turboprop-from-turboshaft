function [m, defs] = metals(in)
%METALS The metals of the parts that fit into each other, for the pages of the temperatures.
%   m = gbd.calc.thermal.metals(in) for the inputs in of gbd.calc.thermal.spec or
%   gbd.calc.special.spec: a struct with gear, ring, shaft, carrier and housing, each as
%   gbd.mat.physics gives it, from the inputs mat_gear, mat_ring, mat_shaft, mat_carrier and
%   mat_housing. Their words are those of the inputs of materials (gbd.mat.inputs) without 'auto'.
%   An input that in does not have, or [] for in, is the material a part has without a choice.
%   v = gbd.calc.thermal.metals('names') is the 1x5 cellstr of these inputs.
%   [~, defs] = gbd.calc.thermal.metals([]) has for each of them its id, its choices and its default
%   as a row of a cell array, for the spec of a page.

parts = {'gear', 'ring', 'shaft', 'carrier', 'housing'};
if ischar(in)
    m = strcat('mat_', parts);
    return
end
word = @(id) strrep(id, '-', '_');
m = struct();
defs = cell(numel(parts), 3);
P = gbd.mat.inputs();
for k = 1:numel(parts)
    id = gbd.mat.today(parts{k});
    name = ['mat_' parts{k}];
    p = P(strcmp({P.id}, name));
    defs(k, :) = {name, p.values(2:end), word(id)};
    if isfield(in, name) && ~isempty(in.(name))
        id = p.grades{strcmp(p.values(2:end), char(in.(name)))};
    end
    m.(parts{k}) = gbd.mat.physics(struct('mat', struct(parts{k}, id)), parts{k});
end
end
