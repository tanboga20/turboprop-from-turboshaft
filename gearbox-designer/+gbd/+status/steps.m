function [rows, columns] = steps()
%STEPS The parts and the steps of the table that says how far a design is.
%   [rows, columns] = gbd.status.steps() are struct arrays with the fields id, name_tr and name_en.
%     rows      gears, planets (the planet bearings), carrier, shafts, bearings, housing, oil, agb (the
%               accessory gearbox) and whole: the conditions of the full check that belong to no single
%               part, so that none of them is left out
%     columns   size, strength, fea, material, drawing (tolerances and drawing) and catia
%   The texts are statuspage_part_<id> and statuspage_step_<id>.

rows = named('part', {'gears', 'planets', 'carrier', 'shafts', 'bearings', 'housing', 'oil', 'agb', 'whole'});
columns = named('step', {'size', 'strength', 'fea', 'material', 'drawing', 'catia'});
end

function s = named(kind, ids)
s = struct('id', ids, 'name_tr', '', 'name_en', '');
for k = 1:numel(ids)
    t = gbd.calc.shared.say(['statuspage_' kind '_' ids{k}]);
    [s(k).name_tr, s(k).name_en] = deal(t{:});
end
end
