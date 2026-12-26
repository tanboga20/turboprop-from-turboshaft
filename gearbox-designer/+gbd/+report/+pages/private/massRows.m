function [b, d] = massRows(res)
%MASSROWS The masses of the parts of a design, as a table and as a data set; [] without them.
[b, d] = deal([]);
e = res.trace(strcmp({res.trace.id}, 'mass'));
if isempty(e)
    return
end
T = e(1).outputs;
C = cell(0, 3);
words = {gbd.ui.str('tr'), gbd.ui.str('en')};
for k = 1:height(T)
    id = T.name{k};
    if ~strcmp(T.unit{k}, 'kg') || any(strcmp(id, gbd.arch.entries.massShares()))
        continue                                    % no mass, or a share of a part listed
    end
    name = {id, id};
    if strcmp(id, 'm_total')
        name = say('mass_total');
    end
    for key = {['part_' strtok(id, ',')], ['part_' res.arch '_' strrep(id, ',', '_')]}  % its own name last
        if isvarname(key{1}) && isfield(words{1}, key{1})
            name = {words{1}.(key{1}), words{2}.(key{1})};
        end
    end
    C(end + 1, :) = {name, id, double(T.value{k})}; %#ok<AGROW>
end
[m, weighed] = gbd.arch.massOf(res.R.best);
if ~isempty(C) && weighed
    C(end + 1, :) = {say('mass_drawn'), 'm_drawn', m};
end
if ~isempty(C)
    [b, d] = listed('design_mass', say('mass_title'), say('mass_note'), {say('col_part'), say('col_symbol'), say('col_mass')}, ...
        C, 'Units', {'', '', 'kg'}, 'Widths', [60 18 22]);
end
end
