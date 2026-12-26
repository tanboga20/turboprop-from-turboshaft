function tf = asked(S)
%ASKED Whether the inputs ask for more than the lightest design.
%   tf = gbd.goal.asked(S): true when the parameter values S name another goal than the least mass
%   or a condition (gbd.goal.spec). gbd.run then searches for that goal.

q = gbd.goal.spec(S);
tf = ~strcmp(q.goal, 'mass') || ~all(isnan([q.eta_min, q.life_min, q.D_max, q.L_max, q.dry_min]));
end
