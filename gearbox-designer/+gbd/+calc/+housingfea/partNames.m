function names = partNames(ids)
%PARTNAMES The parts of a flexible pin or a coupling with diaphragms in words.
%   names = gbd.calc.housingfea.partNames(ids): ids the ids of checks (gbd.calc.housingfea.flexPin and
%   .discChecks) in a cell array. {tr, en}, the names in a row with commas, each once.

ids = unique(regexprep(cellstr(ids), {'_yield$', '^join$'}, {'', 'seat'}), 'stable');
names = {'', ''};
for k = 1:2
    lang = {'tr', 'en'};
    names{k} = strjoin(cellfun(@(id) gbd.ui.str(['ladder_part_' id], lang{k}), ids, 'UniformOutput', false), ', ');
end
end
