function s = overallState(checks)
%OVERALLSTATE The state of a result from the states of its checks.
%   s = gbd.calc.shared.overallState(checks) is 'finding' when a check of checks (a
%   gbd.calc.check list) is in state 'finding'; else 'not_evaluated' when one is not
%   evaluated; else 'pass'. A result without checks has no state to show: an empty list
%   ([], {} or gbd.calc.check()) gives 'not_evaluated'.

if isempty(checks)
    s = 'not_evaluated';
    return
end
states = {checks.state};
if any(strcmp(states, 'finding'))
    s = 'finding';
elseif any(strcmp(states, 'not_evaluated'))
    s = 'not_evaluated';
else
    s = 'pass';
end
end
