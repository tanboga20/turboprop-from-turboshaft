function row = rowOf(part)
%ROWOF The row of the table of the steps a part belongs to.
%   row = gbd.status.rowOf(part): part a part of the plan (gbd.cad.partPlan, fields id and group), or the
%   English name of a part as the full check writes it. row is an id of gbd.status.steps, 'whole' for a
%   part of no other row.

if isstruct(part)
    if part.group == 5
        row = 'oil';
        return
    elseif part.group == 6
        row = 'agb';
        return
    end
    id = char(part.id);
    rules = {'^(brg_planet|planet_rollers)', 'planets'; '^brg_', 'bearings'; '^(planet_pin|carrier)', 'carrier'; ...
        '^(housing|liner|retainer|cover|seal)', 'housing'; '^(pinion|gear|sun|planet|ring|idler_gear|idler_pinion)', 'gears'; ...
        '^(mid_shaft|quill|inter|prop_shaft|coupling|idler_shaft|shaft|spacer)', 'shafts'};
else
    id = lower(char(part));
    rules = {'gear of', 'gears'; 'spacer|ring between', 'shafts'; '(liner|housing|retaining|cover)', 'housing'; ...
        '^oil|sleeve|filter|breather|clamp', 'oil'; 'planet.*(bearing|roller)', 'planets'; ...
        'bearing', 'bearings'; 'planet pin|carrier', 'carrier'; '(coupling|flange|sun shaft|shaft)', 'shafts'; ...
        '(gear|pinion|sun|planet|ring|wheel)', 'gears'};
end
row = 'whole';
for k = 1:size(rules, 1)
    if ~isempty(regexp(id, rules{k, 1}, 'once'))
        row = rules{k, 2};
        return
    end
end
end
