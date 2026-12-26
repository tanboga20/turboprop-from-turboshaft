function tf = complete(S)
%COMPLETE Whether the inputs ask for the complete proof of the lightest design.
%   tf = gbd.arch.select.complete(S): S are the inputs of a run (gbd.run).

tf = isfield(S, 'goal_proof') && strcmp(char(S.goal_proof), 'complete') && ~gbd.goal.asked(S);
end
