function b = beyond(steps, q, goal)
%BEYOND What lies beyond the mass allowance of a goal: a better design, or none.
%   b = gbd.goal.beyond(steps, q, goal)
%
%   steps are the mass steps of gbd.goal.search, q what is asked for (gbd.goal.spec) and goal
%   the row of gbd.goal.catalog. The allowance never cuts in silence: b says in whole sentences
%   what the search without it found. b is [] without an allowance, for the lightest design as
%   the goal (more mass cannot make it lighter) and without the step without a limit. Fields:
%     better   true when a design beyond the allowance is better for the goal by more than the
%              three digits shown can hide, or when only designs beyond it keep the conditions
%     value, mass, design, proven   those of the step without a limit
%     text_tr, text_en   the sentences: its mass and what it gains; that its value reads the
%              same; that there is none; or that none was found in the time. The rows
%              goal_beyond* of data/strings/goal.csv

b = [];
free = steps(isinf([steps.pct]));
now = steps([steps.pct] == q.mass_pct);
if isinf(q.mass_pct) || strcmp(q.goal, 'mass') || isempty(free) || isempty(now)
    return
end
gain = goal.sense * (now.value - free.value);
better = now.searched && ~isnan(free.value) && (isnan(now.value) || gain > 1e-9 * abs(now.value));
same = better && strcmp(amount(free.value, goal.unit, 'en'), amount(now.value, goal.unit, 'en'));
better = better && ~same;
b = struct('better', better, 'value', free.value, 'mass', free.mass, 'design', free.design, 'proven', free.proven, ...
    'text_tr', '', 'text_en', '');
for lang = {'tr', 'en'}
    T = gbd.ui.str(lang{1});
    kg = gbd.ui.fmt(free.mass, lang{1}, 'Significant', 3);
    if better && isnan(now.value)
        s = sprintf(T.goal_beyond_only, kg);
    elseif better
        s = sprintf(T.goal_beyond, kg, T.(['goal_measure_' q.goal]), amount(free.value, goal.unit, lang{1}), ...
            amount(now.value, goal.unit, lang{1}));
        if strcmp(q.goal, 'quiet') && gain < gbd.calc.noise.resolution()
            s = [s ' ' sprintf(T.goal_beyond_unheard, amount(gbd.calc.noise.resolution(), goal.unit, lang{1}))]; %#ok<AGROW>
        end
    elseif same
        s = sprintf(T.goal_beyond_same, kg, amount(free.value, goal.unit, lang{1}));
    elseif ~free.searched
        s = T.goal_beyond_unsearched;
    elseif free.proven
        s = T.goal_beyond_none;
    else
        s = T.goal_beyond_open;
    end
    b.(['text_' lang{1}]) = s;
end
end
