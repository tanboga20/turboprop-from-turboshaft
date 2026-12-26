function [tr, en] = noDesign(F)
%NODESIGN Why no design keeps the conditions of a goal, in Turkish and English.
%   [tr, en] = gbd.goal.noDesign(F) for the result F of a gbd.goal.search without a design:
%   that none was found and how heavy the lightest one is; the mass of the design that keeps
%   them without the mass allowance, when there is one (F.beyond); the condition no design of the
%   space can keep, with the best that is possible (F.floor), else the design that came
%   nearest to a condition; how many designs a check stopped, with the check that stopped most of
%   them; that the search ended early and there may still be one; or that the goal could not be
%   calculated, with the reason; and what to do about it. The rows goal_none* of
%   data/strings/goal.csv.

tr = textIn(F, 'tr');
en = textIn(F, 'en');
end

function s = textIn(F, lang)
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
s = sprintf(gbd.ui.str('goal_none', lang), n(F.reference.mass));
if ~isempty(F.beyond) && F.beyond.better    % the mass allowance alone stands in the way
    s = [s ' ' F.beyond.(['text_' lang])];
    return
end
units = struct('mass', 'kg', 'D_max', 'mm', 'L_max', 'mm', 'eta_min', '%', 'life_min', 'h', 'dry_min', 'min');
said = false;
for id = {'D_max', 'L_max', 'eta_min'}      % a condition no design of the space can keep
    [x, limit] = deal(F.floor.(id{1}), F.q.(id{1}));
    if ~isnan(limit) && (strcmp(id{1}, 'eta_min') && x < limit || ~strcmp(id{1}, 'eta_min') && x > limit)
        s = [s ' ' sprintf(gbd.ui.str('goal_none_floor', lang), gbd.ui.str(['goal_cause_' id{1}], lang), ...
            amount(x, units.(id{1}), lang, 4), amount(limit, units.(id{1}), lang, 4))]; %#ok<AGROW>
        said = true;
    end
end
near = F.log;
if ~isempty(near)
    near = near(isfield(units, {near.cause}));
end
if ~said && ~isempty(near)                  % else the design that came nearest to a condition
    [~, k] = max([near.margin]);
    near = near(k);
    unit = units.(near.cause);
    s = [s ' ' sprintf(gbd.ui.str('goal_none_near', lang), gbd.ui.str(['goal_cause_' near.cause], lang), ...
        amount(near.value, unit, lang, 4), amount(near.limit, unit, lang, 4))];
end
if ~said && isempty(near) && any(strcmp({F.log.cause}, 'measure')) && isfield(F.reference.M, F.q.goal)
    s = sprintf(gbd.ui.str('goal_none_measure', lang), F.reference.M.(F.q.goal).(['note_' lang]));
    return
end
by = {};
if ~isempty(F.log)
    K = gbd.audit.criteria();
    by = {F.log.cause};
    by = by(ismember(by, [{'planet_life'}, {K.id}]));
end
if ~isempty(by)                             % what a check at the running temperatures stopped
    [names, ~, k] = unique(by);
    s = [s ' ' sprintf(gbd.ui.str('goal_none_checks', lang), n(numel(by)), gbd.goal.causeText(names{mode(k)}, lang))];
end
if ~said && ~F.proven                       % nobody looked at every design
    why = {'goal_none_time', 'goal_none_stopped'};
    s = [s ' ' gbd.ui.str(why{1 + F.stopped}, lang)];
end
s = [s ' ' gbd.ui.str('goal_none_advice', lang)];
end
