function [tr, en] = noDesign(F)
%NODESIGN Why no design keeps the conditions of a goal, in Turkish and English.
%   [tr, en] = gbd.goal.noDesign(F) for the result F of a gbd.goal.search without a design:
%   that none was found and how heavy the lightest one is; the condition no design of the
%   space can keep, with the best that is possible (F.floor), else the design that came
%   nearest to a condition; and what to do about it. The rows goal_none* of
%   data/strings/goal.csv.

tr = textIn(F, 'tr');
en = textIn(F, 'en');
end

function s = textIn(F, lang)
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
s = sprintf(gbd.ui.str('goal_none', lang), n(F.reference.mass));
units = struct('mass', 'kg', 'D_max', 'mm', 'L_max', 'mm', 'eta_min', '%', 'life_min', 'h');
said = false;
for id = {'D_max', 'L_max', 'eta_min'}      % a condition no design of the space can keep
    [x, limit] = deal(F.floor.(id{1}), F.q.(id{1}));
    if ~isnan(limit) && (strcmp(id{1}, 'eta_min') && x < limit || ~strcmp(id{1}, 'eta_min') && x > limit)
        s = [s ' ' sprintf(gbd.ui.str('goal_none_floor', lang), gbd.ui.str(['goal_cause_' id{1}], lang), ...
            gbd.ui.withUnit(n(x), units.(id{1}), lang), gbd.ui.withUnit(n(limit), units.(id{1}), lang))]; %#ok<AGROW>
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
        gbd.ui.withUnit(n(near.value), unit, lang), gbd.ui.withUnit(n(near.limit), unit, lang))];
end
s = [s ' ' gbd.ui.str('goal_none_advice', lang)];
end
