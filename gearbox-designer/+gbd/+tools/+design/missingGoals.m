function [ids, why] = missingGoals(lang)
%MISSINGGOALS The goals this version of the app cannot search for, and the sentence that says so.
%   [ids, why] = gbd.tools.design.missingGoals(lang): values of the input objective whose
%   calculation is missing (gbd.goal.catalog, available), for the cards of the goals.

g = gbd.goal.catalog();
g = g(~[g.available]);
ids = {g.id};
why = repmat({gbd.ui.str('goalpage_not_available', lang)}, 1, numel(ids));
end
