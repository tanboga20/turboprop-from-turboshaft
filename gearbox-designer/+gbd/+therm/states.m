function S = states(res, in)
%STATES The temperatures of a design at its operating points, with their range.
%   S = gbd.therm.states(res)
%   S = gbd.therm.states(res, in)
%   for a gbd.run result with a design. S is a struct array, one element per operating point:
%     takeoff      the power the gearbox is designed for, held until all is warm
%     continuous   the maximum continuous power
%     cruise       the torque the mission holds longest; only where the mission is that of
%                  the engine itself (in.f_cruise, or the engine of the study)
%     idle         the ground idle
%     soak         everything at the temperature of a cold night, at rest
%     start        from there: the idle while the oil warms, then the take-off
%   Fields of in, every one optional:
%     plan         the part plan; gbd.cad.partPlan(res) when left out
%     lube         inputs of the lubrication calculator (gbd.therm.oilFlows)
%     T_feed, T_air, T_engine   [°C], as gbd.therm.designNetwork takes them
%     f_cruise     torque in cruise over the torque of the design [-]
%     idle_T       torque at the ground idle over the maximum continuous one [-], 0.10, and
%     idle_n       speed at the ground idle over that of the design [-], 0.60: assumptions of
%                  the app, for no engine of the library gives them. A propeller at low pitch
%                  takes little torque; a free turbine idles far below its rated speed
%     T_cold       the cold night [°C], -40: an assumption of the app
%     T_ok         the oil temperature that allows the take-off [°C], 10.6: an assumption of the
%                  app. In the oil circuit of the earlier T700 study the jets pass half their
%                  flow there (os_coldstart.m), with this oil; colder oil is too thick for them
%     t_warm       how long the oil at the inlet takes from T_cold to T_ok at the idle [s], 600:
%                  an assumption of the app, some ten minutes. The engine warms the oil too, so
%                  the gearbox alone does not tell
%     t_end        how long the start is followed [s], 3600
%     only         the operating points wanted, a cellstr; all when left out
%     range        false for the middle values only, which is much faster; true
%     K            coefficients in place of the middle ones (gbd.therm.coef), also for the
%                  start
%   Fields of S:
%     state, name_tr, name_en, note_tr, note_en   the operating point and what is assumed
%     op                     f_T, f_n, flow, T_feed and T_air
%     node                   the names of the nodes, a cellstr column; label_tr, label_en
%     mid, lo, hi            their temperatures [°C]: with the middle coefficients and the
%                            lowest and highest that uncertain coefficients give
%                            (gbd.therm.corner), with the losses of the middle solution. Of the
%                            start: at its end, and the lowest and highest on the way with the
%                            middle coefficients
%     flow                   from, to, W, kind (gbd.therm.solve), the middle values
%     balance_pct            the heat that is not accounted for [%]
%     converged              whether losses and oil temperature agree (designNetwork)
%     losses                 gbd.calc.efficiency.designLosses at this point
%     t, T                   of the start: the times [s] and a row of temperatures for each;
%                            t_takeoff, when the power is set, t_warm
%   The oil that flows: the pump turns with the gearbox, so at a lower speed it gives its margin
%   times the share of the speed of the flow needed, never more than that flow (assumption of
%   the app). In the cold less oil comes through the jets, as much less as the oil is thicker,
%   half of the flow at T_ok (assumption of the app). From the take-off on the tank warms with
%   the oil that comes back until it has the inlet temperature; from there the cooler holds
%   it. Losses are never taken at an oil temperature below T_ok: the relations are not made for
%   oil that thick. In the start the drag of the oil in a rolling bearing, P0 of designLosses,
%   follows the viscosity of the oil inside that bearing with the power 2/3 of Palmgren's
%   relation: thick oil warms itself there within seconds. It ends at the loss of the steady
%   take-off.
%   Errors: those of gbd.cad.partPlan and gbd.therm.oilFlows.

x = struct('plan', [], 'lube', [], 'T_feed', [], 'T_air', [], 'T_engine', [], 'f_cruise', [], 'idle_T', 0.10, ...
    'idle_n', 0.60, 'T_cold', -40, 'T_ok', 10.6, 't_warm', 600, 't_end', 3600, 'only', {{}}, 'range', true, 'K', struct());
if nargin < 2
    in = struct();
end
for f = reshape(fieldnames(in), 1, [])
    x.(f{1}) = in.(f{1});
end
if isempty(x.plan)
    x.plan = gbd.cad.partPlan(res);
end
B = gbd.therm.bodies(res, x.plan);
res = slim(res);
flows = gbd.therm.oilFlows(res, x.lube);
base = struct('flows', flows, 'T_feed', x.T_feed, 'T_air', x.T_air, 'T_engine', x.T_engine, ...
    'lossOf', keeper(@(q) gbd.calc.efficiency.designLosses(res, q)));
for f = {'T_feed', 'T_air'}
    if isempty(base.(f{1}))
        base.(f{1}) = flows.(f{1});
    end
end

% ---- the operating points
top = 1;                                    % the design power over the continuous one
if isfield(res.params, 'P_MC_kW') && isfinite(res.params.P_MC_kW)
    top = res.R.in.P / (1000 * res.params.P_MC_kW);
end
cruise = x.f_cruise;
if isempty(cruise) && isfield(res.params, 'engine_id') && strcmp(char(res.params.engine_id), 'study_t700')
    [~, k] = max(res.R.in.mission(:, 1));
    cruise = res.R.in.mission(k, 2);
end
slow = min(1, flows.margin * x.idle_n);
idle = struct('f_T', x.idle_T, 'f_n', x.idle_n, 'flow', slow);
points = {'takeoff', top, 1, 1; 'continuous', 1, 1, 1};
if ~isempty(cruise)
    points(end + 1, :) = {'cruise', top * cruise, 1, 1};
end
points(end + 1, :) = {'idle', idle.f_T, idle.f_n, idle.flow};
points = [points; {'soak', 0, 0, 0; 'start', top, 1, 1}];
if ~isempty(x.only)
    points = points(ismember(points(:, 1), x.only), :);
end
x.fixed = fieldnames(x.K).';
make = @(op, K) gbd.therm.designNetwork(res, B, op, K);

% what the note calls an assumption unless the caller has given it
assumed = {'idle', {'idle_T', 'idle_n'}; 'soak', {'T_cold'}; 'start', {'T_cold', 'T_ok', 't_warm', 'idle_T', 'idle_n'}};
S = [];
for k = 1:size(points, 1)
    [state, f_T, f_n, flow] = points{k, :};
    op = base;
    [op.f_T, op.f_n, op.flow] = deal(f_T, f_n, flow);
    switch state
        case 'soak'
            s = gbd.therm.operate('soak', make, op, x);
        case 'start'
            s = gbd.therm.operate('start', make, op, x, idle);
        otherwise
            s = gbd.therm.operate('steady', make, op, x);
    end
    name = gbd.calc.shared.say(['therm_state_' state]);
    values = {};
    if strcmp(state, 'idle')
        values = {100 * x.idle_T, 100 * x.idle_n};
    elseif strcmp(state, 'cruise')
        values = {100 * cruise};
    elseif strcmp(state, 'soak')
        values = {x.T_cold};
    elseif strcmp(state, 'start')
        values = {x.T_cold, x.t_warm / 60, x.T_ok};
    end
    note = gbd.calc.shared.say(['therm_note_' state], values{:});
    if any(strcmp(assumed(:, 1), state)) && ~all(isfield(in, assumed{strcmp(assumed(:, 1), state), 2}))
        note = strcat(note, {' '}, gbd.calc.shared.say('therm_note_assumed'));
    end
    [s.state, s.name_tr, s.name_en, s.note_tr, s.note_en] = deal(state, name{:}, note{:});
    s = rmfield(s, 'extra');
    S = [S, orderfields(s, {'state', 'name_tr', 'name_en', 'note_tr', 'note_en', 'op', 'node', 'label_tr', ...
        'label_en', 'mid', 'lo', 'hi', 'flow', 'balance_pct', 'converged', 'losses', 't', 'T', 't_takeoff'})]; %#ok<AGROW>
end
end

function g = keeper(f)
% f with its results kept by their input.
kept = containers.Map();
g = @ask;
    function D = ask(q)
        key = jsonencode(q);
        if ~isKey(kept, key)
            kept(key) = f(q);
        end
        D = kept(key);
    end
end
