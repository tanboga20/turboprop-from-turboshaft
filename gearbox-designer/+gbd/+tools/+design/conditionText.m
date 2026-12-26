function s = conditionText(q, lang)
%CONDITIONTEXT The conditions of a goal in one line, with a capital letter and no full stop.
%   s = gbd.tools.design.conditionText(q, lang) for q of gbd.goal.spec: how much heavier than the
%   lightest design it may be (not said of the goal 'mass') and each condition that is given.

T = @(key) gbd.ui.str(key, lang);
n = @(x, unit) gbd.ui.amountText(x, unit, lang);
c = {};
if ~strcmp(q.goal, 'mass')
    c{1} = T('goalpage_cond_free');
    if isfinite(q.mass_pct)
        c{1} = sprintf(T('goalpage_cond_mass'), n(q.mass_pct, '%'));
    end
end
list = {'eta_min', 'eta', '%'; 'life_min', 'life', 'h'; 'D_max', 'D', 'mm'; 'L_max', 'L', 'mm'; 'dry_min', 'dry', ''};
none = true;
for k = 1:size(list, 1)
    if isfield(q, list{k, 1}) && ~isnan(q.(list{k, 1}))
        c{end + 1} = sprintf(T(['goalpage_cond_' list{k, 2}]), n(q.(list{k, 1}), list{k, 3})); %#ok<AGROW>
        none = false;
    end
end
if none
    c{end + 1} = T('goalpage_cond_none');
end
s = gbd.ui.upperFirst(strjoin(c, ', '), lang);
end
