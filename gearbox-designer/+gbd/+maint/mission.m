function M = mission(res)
%MISSION The duty the bearing lives of a design were calculated for.
%   M = gbd.maint.mission(res) has the fields
%     duty        a table, one row per part of the flight: share_pct, its share of the time,
%                 and torque_pct, the torque over the rated one [%]
%     equal_pct   the constant torque that gives a roller bearing the same life [%],
%                 100 (Σ t τ^(10/3))^(3/10)
%     L10_req_h   the life the design asks of every bearing [h]
%     basis       'given', the duty of the engine's own aircraft or the user's, or
%                 'continuous', the largest continuous torque all the time, where no duty is
%                 known (gbd.arch.missionOf)
%     note_tr, note_en   what follows when the aircraft flies another duty, and for 'continuous'
%                 that the duty of the engine is not known
%   Without a design the table has no rows, the numbers are NaN and the notes ''.

M = struct('duty', table(zeros(0, 1), zeros(0, 1), 'VariableNames', {'share_pct', 'torque_pct'}), ...
    'equal_pct', NaN, 'L10_req_h', NaN, 'basis', 'given', 'note_tr', '', 'note_en', '');
P = gbd.arch.parts(res);
if isempty(P.arch)
    return
end
in = res.R.in;
t = in.mission(:, 1);
torque = in.mission(:, 2);
M.duty = table(100 * t, 100 * torque, 'VariableNames', M.duty.Properties.VariableNames);
M.equal_pct = 100 * sum(t .* torque .^ (10 / 3))^(3 / 10);
M.L10_req_h = in.L10_req;
note = gbd.calc.shared.say('maint_duty', round(M.equal_pct));
if isfield(res.params, 'mission_mode') && strcmp(char(res.params.mission_mode), 'continuous')
    M.basis = 'continuous';
    note = gbd.calc.shared.say('maint_duty_continuous', round(M.equal_pct));
end
[M.note_tr, M.note_en] = note{:};
end
