function D = ownData(G, kerf)
%OWNDATA The cutting plan of every bar as a data set: the numbers behind its drawings.
%   D = ownData(G, kerf) for the groups G of gbd.calc.cutplan.compute (a bar diameter each,
%   lengths in hundredths of a millimetre) and the kerf in the same unit: a row per blank
%   with the bars it is cut from, its place on them and its length. The texts:
%   data/strings/storycutplan.csv.

rows = zeros(0, 6);
for g = G
    for c = g.cuts
        at = cumsum([0, c.l + kerf]);
        n = numel(c.l);
        rows = [rows; repmat([c.from, c.to, g.D / 100], n, 1), (1:n).', at(1:n).' / 100, c.l(:) / 100]; %#ok<AGROW>
    end
end
D = gbd.report.dataset('cutplan_data_cuts', say('data_cuts'), say('data_cuts_note'), array2table(rows), 'Labels', ...
    cellfun(@(c) say(['col_' c]), {'from', 'to', 'diameter', 'piece', 'start', 'length'}, 'UniformOutput', false), ...
    'Units', {'', '', 'mm', '', 'mm', 'mm'});
end

function t = say(key)
t = gbd.calc.shared.say(['storycutplan_' key]);
end
