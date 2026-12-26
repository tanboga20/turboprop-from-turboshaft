function e = reducer(B, ~, ~)
%REDUCER Step: what the accessory gearbox does to the reducer.
%   e = gbd.agb.entries.reducer(B, res, in) is the trace entry agb.reducer of the result B of
%   gbd.agb.run: the checks of gbd.agb.coupling and the power that is left for the propeller
%   (gbd.agb.losses).

C = B.coupling;
l = B.losses;
symbol = struct('power', 'T_0', 'S_F', 'S_F', 'S_H', 'S_H', 'S_F_mate', 'S_F,2', 'n_f', 'n_f', 'n_yield', 'n_y', ...
    'n_ult', 'n_u', 'end', 'n_end', 'bearing', 'C_req');
unit = struct('power', 'N·m', 'bearing', 'N');
design = gbd.ui.str('srcnote_agb_design', 'tr');
inputs = {'P', l.P_engine / 1000, 'kW', 'parametre: P_MC_kW'
    'P_use', l.P_acc / 1000, 'kW', 'iz: agb.speeds'};
rows = cell(0, 3);
checks = gbd.trace.noChecks();
for c = C.checks
    s = symbol.(c.code);
    u = '–';
    op = '>=';
    if isfield(unit, c.code)
        u = unit.(c.code);
        op = '<=';
    end
    if ~isnan(c.before)
        head = [s ',0'];
        inputs(end + 1, :) = {head, c.before, u, design}; %#ok<AGROW>
    end
    rows(end + 1, :) = {s, c.value, u}; %#ok<AGROW>
    checks(end + 1, 1) = gbd.trace.check(s, c.value, op, c.limit); %#ok<AGROW>
end
rows = [rows; {'P_L', l.P / 1000, 'kW'; 'P_0', l.P_takeoff / 1000, 'kW'; 'η_AGB', 100 * l.eta, '%'}];
lines = {{'P_0', 'P_use + P_L', @(v) v('P_use') + v('P_L')}, {'η_AGB', '100·P_use/P_0', @(v) 100 * v('P_use') / v('P_0')}};
if ~isnan(l.P_reducer)
    inputs(end + 1, :) = {'P_RGB', l.P_reducer / 1000, 'kW', design};
    rows(end + 1, :) = {'P_prop', l.P_prop / 1000, 'kW'};
    lines{end + 1} = {'P_prop', 'P - P_0 - P_RGB', @(v) v('P') - v('P_0') - v('P_RGB')};
end
key = 'agbstep_reducer_holds';
if ~C.ok
    key = 'agbstep_reducer_fails';
end
meaning = {gbd.calc.shared.say(key), gbd.calc.shared.say(['agbstep_reducer_' B.takeoff.drive])};
if C.flange_mm > 0
    meaning{end + 1} = gbd.calc.shared.say('agbstep_reducer_flange', round(C.flange_mm));
end
e = step('reducer', 'P_0 = P_{use} + P_L,\quad P_{prop} = P - P_0 - P_{RGB},\quad \eta_{AGB} = 100\,\frac{P_{use}}{P_0}', ...
    inputs, rows, checks, {{'method_1', ''}, {'method_2', ''}, {'method_3', 'P_prop = P - P_0 - P_RGB'}}, ...
    {[{'design_1'}, lines]}, meaning, []);
end
