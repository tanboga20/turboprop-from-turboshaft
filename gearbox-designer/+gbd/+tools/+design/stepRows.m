function [heads, rows, picks, text] = stepRows(F, lang)
%STEPROWS What more mass buys: the best design at each mass step, as the rows of a table.
%   [heads, rows, picks, text] = gbd.tools.design.stepRows(F, lang) for the result F of
%   gbd.goal.search: the headings, the cells (how heavy it may be, its mass, its value for the
%   goal, the change against the lightest design), the lightest design first; picks(k) the
%   number of the design in F.designs a row can choose, 0 for none (the row repeats the one above
%   or found nothing); text the gain of the first step that brings one, in a sentence.

T = @(key) gbd.ui.str(key, lang);
measure = T('goalpage_doc_col_measure');
row = ['goal_measure_' F.goal.id];
if isfield(gbd.ui.str(lang), row)
    measure = T(row);
end
heads = {T('goalpage_col_step'), T('goalpage_col_mass'), measure, T('goalpage_col_change')};
ref = F.reference;
kg = @(m) gbd.ui.fmt(m, lang, 'Decimals', 1);
rows = {T('goalpage_step_lightest'), kg(ref.mass), gbd.ui.amountText(ref.value, F.goal.unit, lang, 3), ''};
picks = 0;
text = T('goalpage_steps_nothing');
last = [ref.mass, ref.value];
told = false;
for s = reshape(F.steps, 1, [])
    name = T('goalpage_step_free');
    if ~isinf(s.pct)
        name = sprintf(T('goalpage_step'), gbd.ui.amountText(s.pct, '%', lang), kg((1 + s.pct / 100) * ref.mass));
    end
    if isnan(s.value)
        rows(end + 1, :) = {name, '—', '—', T('goalpage_step_none')}; %#ok<AGROW>
        picks(end + 1) = 0; %#ok<AGROW>
        continue
    end
    change = changeText(s.value, ref.value, F.goal, lang);
    pick = s.design;
    if isequal([s.mass, s.value], last)
        [change, pick] = deal(T('goalpage_step_same'), 0);
    elseif ~told && s.mass > ref.mass
        told = true;
        text = sprintf(T('goalpage_steps_gain'), kg(s.mass - ref.mass), [measure ' ' change]);
    end
    last = [s.mass, s.value];
    rows(end + 1, :) = {name, kg(s.mass), gbd.ui.amountText(s.value, F.goal.unit, lang, 3), change}; %#ok<AGROW>
    picks(end + 1) = pick; %#ok<AGROW>
end
end

function s = changeText(v, r, goal, lang)
% How much less or more a value is than that of the lightest design: in percent, a noise index
% and a combined score as the difference itself.
[x, unit] = deal(100 * (v / r - 1), '%');
if any(strcmp(goal.id, {'quiet', 'mix'})) || r == 0
    [x, unit] = deal(v - r, goal.unit);
end
if abs(x) < 0.05
    s = gbd.ui.str('goalpage_equal', lang);
    return
end
key = 'goalpage_more';
if x < 0
    key = 'goalpage_less';
end
s = sprintf(gbd.ui.str(key, lang), gbd.ui.amountText(abs(x), unit, lang, 3));
end
