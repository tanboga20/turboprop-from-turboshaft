function D = departure(E, part)
%DEPARTURE How far an edited list departs from the design's part.
%   D = gbd.cad.edit.departure(E, part), for a list without an error:
%     changed      whether anything differs
%     mass_kg, design_kg, dmass_kg    the mass of the edited part, that of the design's part
%                  and their difference
%     rows         struct array, one per size that differs: item (id), name {tr, en}, field,
%                  design and edited [mm, °], NaN on the side where the item does not exist
%     text_tr, text_en   one sentence: the mass and the diameters that changed
%   Sizes that differ by less than 1e-9 are the same.

base = gbd.cad.edit.fromPart(part);
T = gbd.cad.edit.types(E.body);
rows = struct('item', {}, 'name', {}, 'field', {}, 'design', {}, 'edited', {});
ids = unique([{base.items.id}, {E.items.id}], 'stable');
for id = ids
    old = base.items(strcmp({base.items.id}, id{1}));
    new = E.items(strcmp({E.items.id}, id{1}));
    any_ = [old, new];
    t = T(strcmp({T.type}, any_(1).type));
    for f = t.fields
        v = [NaN NaN];
        if ~isempty(old)
            v(1) = old.(f{1});
        end
        if ~isempty(new)
            v(2) = new.(f{1});
        end
        if any(isnan(v)) || abs(diff(v)) > 1e-9
            rows(end + 1) = struct('item', id{1}, 'name', {gbd.cad.edit.itemName(any_(1))}, ...
                'field', f{1}, 'design', v(1), 'edited', v(2)); %#ok<AGROW>
        end
    end
end
order = @(items) {items(ismember({items.type}, {'step', 'teeth'})).id};
same = @(items) cellfun(@(s) strjoin(s, ' '), {{items.on}, {items.side}, {items.form}}, 'UniformOutput', false);
D.changed = ~isempty(rows) || ~isequal(order(base.items), order(E.items)) || ~isequal(same(base.items), same(E.items));
D.design_kg = part.mass_kg;
D.mass_kg = part.mass_kg;
if D.changed
    B = gbd.cad.edit.build(E, part);
    D.mass_kg = B.volume_mm3 * gbd.cad.material(part.material).rho * part.fill;
end
D.dmass_kg = D.mass_kg - D.design_kg;
D.rows = rows;

% the diameters: of steps, bore and hub
text = {{}, {}};
big = {'step', 'bore', 'hub'};
langs = {'tr', 'en'};
for r = rows(strcmp({rows.field}, 'd') & ismember(regexprep({rows.item}, '\d+$', ''), big))
    for j = 1:2
        ends = {gbd.ui.str('cadedit_none', langs{j}), gbd.ui.str('cadedit_none', langs{j})};
        v = [r.design, r.edited];
        for e = find(~isnan(v))
            ends{e} = ['Ø' gbd.ui.fmt(v(e), langs{j})];
        end
        text{j}{end + 1} = sprintf('%s %s → %s', r.name{j}, ends{:});
    end
end
list = {strjoin(text{1}, ', '), strjoin(text{2}, ', ')};
if isempty(text{1})
    list = {gbd.ui.str('cadedit_no_diameters', 'tr'), gbd.ui.str('cadedit_no_diameters', 'en')};
end
mass = cell(1, 2);
for j = 1:2
    mass{j} = gbd.ui.fmt(D.dmass_kg, langs{j}, 'Significant', 3);
    if D.dmass_kg > 0
        mass{j} = ['+' mass{j}];
    end
end
t = gbd.calc.shared.say('cadedit_departs', D.mass_kg, mass, D.design_kg, list);
[D.text_tr, D.text_en] = t{:};
end
