function W = weights(id)
%WEIGHTS The ready sets of weights of a combined goal, with their sources.
%   W = gbd.goal.weights()     a 1xn struct array
%   W = gbd.goal.weights(id)   one of them
%   Fields: id (the values of the input goal_mix but 'own'), name_tr, name_en, w (a struct with
%   one weight per goal), source_tr, source_en.
%     operating   what a change of the gearbox does to the operating cost of an aircraft: 10 %
%                 less mass, maintenance cost, price or power loss lower it by 0.25 to 0.50,
%                 0.15 to 0.25, 0.18 to 0.24 and 0 to 0.02 %. The weights are the middles of
%                 these ranges, read from Figure 4.6-17 of NASA CR-168113, p. 191 (PDF p. 178):
%                 a study of a propfan aircraft of 1985. The maintenance cost goes with the
%                 number of overhauls per hour, the price with the cost of making the gearbox:
%                 assumptions of the app
%     rotorcraft  0.5, 0.3 and 0.2 for mass, noise and life, with which NASA CR-191057, p. 17,
%                 chose the arrangement of a helicopter transmission

W = struct('id', {'operating', 'rotorcraft'}, ...
    'name_tr', {gbd.ui.str('goal_mix_operating', 'tr'), gbd.ui.str('goal_mix_rotorcraft', 'tr')}, ...
    'name_en', {gbd.ui.str('goal_mix_operating', 'en'), gbd.ui.str('goal_mix_rotorcraft', 'en')}, ...
    'w', {struct('mass', 0.375, 'cost', 0.21, 'overhaul', 0.20, 'efficiency', 0.01), ...
          struct('mass', 0.5, 'quiet', 0.3, 'overhaul', 0.2)}, ...
    'source_tr', {gbd.ui.str('goal_mix_operating_source', 'tr'), gbd.ui.str('goal_mix_rotorcraft_source', 'tr')}, ...
    'source_en', {gbd.ui.str('goal_mix_operating_source', 'en'), gbd.ui.str('goal_mix_rotorcraft_source', 'en')});
if nargin > 0
    W = W(strcmp({W.id}, char(id)));
end
end
