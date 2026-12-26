function ch = held(res, reg)
%HELD The design a run was chosen for, to be kept while its inputs are changed.
%   ch = gbd.goal.held(res)
%   ch = gbd.goal.held(res, reg)
%
%   res is a result of gbd.run. ch is [] when it shows the design of an ordinary run, which
%   every other run finds again by itself. When its design was chosen, by the user or by the
%   search for a goal (gbd.goal.search), or stayed the lightest because that search found nothing
%   better, ch is that choice (gbd.arch.choice), with the inputs
%   of the registry reg when given: gbd.run(reg, 'Choice', ch) then builds the same tooth
%   counts, modules and face widths with those inputs, in the time of one design. Without it
%   each run for a goal would be a whole search.

ch = [];
has = @(f) isfield(res, f) && ~isempty(res.(f));
if ~res.ok || ~has('choice') && ~has('goal') && ~(has('params') && gbd.goal.asked(res.params))
    return
end
if has('choice')
    ch = res.choice;
elseif has('goal')                          % the lightest design came out best for the goal
    ch = gbd.arch.choice(res, res.R.best, res.goal.goal.id);
else                                        % and was built again from its record (gbd.size.rebuild)
    q = gbd.goal.spec(res.params);
    ch = gbd.arch.choice(res, res.R.best, q.goal);
end
if nargin > 1
    ch.inputs = gbd.arch.inputTexts(reg.toStruct());
end
end
