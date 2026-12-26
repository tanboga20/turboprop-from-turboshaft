function f = cruiseTorque(res)
%CRUISETORQUE The torque in cruise of a design, from its own mission.
%   f = gbd.arch.cruiseTorque(res) gives the torque of the longest step of the mission in
%   res (gbd.run) as the mission has it, a fraction of the design torque [-]. f is [] when the design has no steps of its own to choose from:
%     - a continuous mission (mission_mode 'continuous') has one torque for the whole life,
%       which is no cruise;
%     - a run of a version without mission_mode took the mission of the T700 example for
%       every engine, so it counts there only for the engine of that example.
f = [];
m = res.R.in.mission;
if isfield(res.params, 'mission_mode')
    own = strcmp(char(res.params.mission_mode), 'given');
else
    own = isfield(res.params, 'engine_id') && strcmp(char(res.params.engine_id), 'study_t700');
end
if ~own || size(m, 1) < 2
    return
end
[~, k] = max(m(:, 1));
f = m(k, 2);
end
