function [t, id] = advice(ch, label, hot, low, flash)
%ADVICE What to change so that the teeth do not scuff, in a sentence.
%   [t, id] = gbd.calc.film.advice(ch, label, hot, low, flash) for the changes ch of gbd.calc.film.changes is the
%   text {tr, en} for the first change that is enough alone, else for those taken together, else
%   for a gearbox oil that resists scuffing better, else that they are not enough; and id, the id
%   of that change, 'none' for the last case. Where nothing is enough and the tooth alone, hot [°C] in
%   the worst case, is above the limit low [°C], the text says to cool the tooth, and to which
%   temperature with the rise flash [K]; id is then 'teeth'. label is a struct with the names {tr, en} of the
%   inputs the sentences speak of: tip_relief, Ra_um, mn_mm, b_mm, Tb_C and film_oil. The
%   temperatures in the sentences are the best estimates. Texts: data/strings/film.csv.

INPUT = struct('relief', 'tip_relief', 'finish', 'Ra_um', 'module', 'mn_mm', 'width', 'b_mm', 'oil', 'Tb_C', ...
    'together', 'Ra_um', 'ep', 'film_oil', 'all', 'film_oil');
near = @(x) {gbd.ui.fmt(round(x), 'tr'), gbd.ui.fmt(round(x), 'en')};
k = find([ch.enough], 1);
if isempty(k)
    id = 'none';
    t = gbd.calc.shared.say('film_act_none', near(min([ch.T])));
    if hot > low
        id = 'teeth';
        t = gbd.calc.shared.say('film_act_teeth', near(hot), near(floor(low - flash)));
    end
    return
end
id = ch(k).id;
value = {'', ''};
if ~isnan(ch(k).value)
    value = gbd.calc.shared.short(ch(k).value);
end
t = gbd.calc.shared.say(['film_act_' id], label.(INPUT.(id)), value, near(ch(k).T));
end
