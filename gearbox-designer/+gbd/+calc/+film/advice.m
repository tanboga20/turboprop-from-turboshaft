function [t, id] = advice(ch, label)
%ADVICE What to change for a scoring index within its limit, in a sentence.
%   [t, id] = gbd.calc.film.advice(ch, label) for the changes ch of gbd.calc.film.changes is the
%   text {tr, en} for the first change that is enough alone, else for those taken together, else
%   that they are not enough; and id, the id of that change, 'none' for the last case. label is a
%   struct with the names {tr, en} of the inputs the sentences speak of: tip_relief, Ra_um, mn_mm,
%   b_mm and Tb_C. Texts: data/strings/film.csv.

INPUT = struct('relief', 'tip_relief', 'finish', 'Ra_um', 'module', 'mn_mm', 'width', 'b_mm', 'oil', 'Tb_C', ...
    'together', 'Ra_um');
near = @(x) {gbd.ui.fmt(round(x), 'tr'), gbd.ui.fmt(round(x), 'en')};
k = find([ch.enough], 1);
if isempty(k)
    id = 'none';
    t = gbd.calc.shared.say('film_act_none', near(min([ch.T])));
    return
end
id = ch(k).id;
value = {'', ''};
if ~isnan(ch(k).value)
    value = gbd.calc.shared.short(ch(k).value);
end
t = gbd.calc.shared.say(['film_act_' id], label.(INPUT.(id)), value, near(ch(k).T));
end
