function s = seconds(S)
%SECONDS How much work the search for a goal may take, in seconds of a usual computer.
%   The search counts what its steps take there (gbd.goal.work) and does not look at the clock, so
%   every computer finds the same design: a fast one sooner, a slow one later.
%   s = gbd.goal.seconds()    120, what gbd.goal.search takes unless its option budget says otherwise
%   s = gbd.goal.seconds(S)   what the user allows for it: the input goal_minutes of the parameter values S.
%                             S without it (a project or script of an earlier version) has the 120 s too

s = 120;
if nargin > 0 && isfield(S, 'goal_minutes') && isscalar(S.goal_minutes) && ~isnan(S.goal_minutes)
    s = 60 * S.goal_minutes;
end
end
