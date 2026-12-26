function sets = designSets(res)
%DESIGNSETS The input set of the propeller blade calculator from a design.
%   sets = gbd.calc.blade.designSets(res) is one set, the whole design of a gbd.run result, with
%   the fields
%     label_tr, label_en   its label with the arrangement
%     values               the inputs of gbd.calc.blade.spec the design gives: the powers, the
%                          speed of the propeller, its diameter and blades, the flight points
%                          and the mass and span of the aircraft
%     entry                the trace entry of each value, by input id, where it has one
%   Climb takes the maximum continuous power, cruise the torque of the longest step of the
%   mission (gbd.calc.noise.point) at the speed of the propeller in cruise. What the design does
%   not know is emptied and not left at the value of the example: the climb speed, the loiter,
%   the span and the lift over drag. The time shares are those of the mission: steps with at
%   least 90 % of the greatest torque count as climb, the others as cruise (an assumption).
%   An empty result or a run without a design gives a 0x0 array with these fields.

sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(res) || ~isstruct(res) || ~isfield(res, 'ok') || ~isequal(res.ok, true) || ~isfield(res, 'R') ...
        || ~isstruct(res.R) || ~all(isfield(res.R, {'best', 'in'})) || isempty(res.R.best) ...
        || ~all(isfield(res.R.in, {'P', 'n_prop', 'mission'})) || ~isfield(res, 'params')
    return
end
in = res.R.in;
get = @(id, or) known(res.params, id, or);
P_TO = get('P_TO_kW', in.P / 1000);
P_MC = get('P_MC_kW', in.P / 1000);
op = gbd.calc.noise.point(in, 1000 * P_MC);
turn = get('n_cruise_pct', 100);
t = in.mission(:, 1);
high = in.mission(:, 2) >= 0.9 * max(in.mission(:, 2));
if all(high)
    high(:) = false;                                % one torque all the time: all of it cruise
end
v = struct('bl_blades', get('prop_blades', []), 'bl_D_m', get('D_prop_m', []), 'bl_n_rpm', in.n_prop, ...
    'bl_M_max', get('M_tip_max', 0.85), 'bl_to_h', get('h_TO_m', 0), 'bl_to_P', P_TO, ...
    'bl_up_V', get('V_climb_kmh', []), 'bl_up_P', P_MC, 'bl_up_t', 100 * sum(t(high)) / sum(t), ...
    'bl_cr_V', get('V_cruise_kmh', []), 'bl_cr_h', get('h_cruise_m', []), ...
    'bl_cr_P', op.cruise * in.P / 1000 * turn / 100, 'bl_cr_n', turn, 'bl_cr_t', 100 * sum(t(~high)) / sum(t), ...
    'bl_lo_V', [], 'bl_lo_P', [], 'bl_lo_t', 0, 'bl_m_kg', get('MTOW_kg', []), 'bl_LD', [], ...
    'bl_span_m', get('b_wing_m', []), 'bl_climb_ms', []);
label = gbd.calc.shared.say('blade_set_label', res.arch);
sets(1) = struct('label_tr', label{1}, 'label_en', label{2}, 'values', v, 'entry', struct( ...
    'bl_n_rpm', 'derived.torque', 'bl_to_P', 'derived.torque', 'bl_up_P', 'derived.torque', 'bl_cr_P', 'layout.bearings'));
end

function x = known(params, id, x)
% The value of an input of the design, x where it is not given.
if isfield(params, id) && isnumeric(params.(id)) && isscalar(params.(id)) && isfinite(params.(id))
    x = params.(id);
end
end
