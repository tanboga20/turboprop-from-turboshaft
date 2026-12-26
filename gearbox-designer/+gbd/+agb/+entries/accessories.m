function e = accessories(B, ~, ~)
%ACCESSORIES Step: what the accessories ask for, their speed, torque and power.
%   e = gbd.agb.entries.accessories(B, res, in) for the result B of gbd.agb.run and the inputs
%   of the design in (gbd.arch.baseInputs) is the trace entry agb.accessories. A starter gives
%   torque only while the engine starts, so its power is not in the sum. P is the maximum
%   continuous power of the engine (gbd.agb.losses).

A = B.duties;
P0 = B.losses.P_engine / 1000;
inputs = {'P', P0, 'kW', 'parametre: P_MC_kW'};
rows = cell(0, 3);
lines = {};
for k = 1:numel(A)
    a = A(k);
    o = B.acc(a.k).origin;
    n = sprintf('%d', k);
    inputs = [inputs; {['n_' n], a.n, 'rpm', source(o.n); ['T_' n], a.T, 'N·m', source(o.T)}]; %#ok<AGROW>
    rows(end + 1, :) = {['P_' n], a.T * a.n * pi / 30 / 1000, 'kW'}; %#ok<AGROW>
    lines{end + 1} = {['P_' n], ['T_' n '·n_' n '·π/30000'], ...
        @(v) v(['T_' n]) * v(['n_' n]) * pi / 30000}; %#ok<AGROW>
end
on = find(~[A.starter]);
P = sum([rows{on, 2}]);
rows = [rows; {'P_acc', P, 'kW'; 'p_acc', 100 * P / P0, '%'}];
sum_ = strjoin(arrayfun(@(k) sprintf('P_%d', k), on, 'UniformOutput', false), ' + ');
total = {'P_acc', sum_, @(v) sum(arrayfun(@(k) v(sprintf('P_%d', k)), on))};
share = {'p_acc', '100·P_acc/P', @(v) 100 * v('P_acc') / v('P')};
if isempty(on)
    total = {'P_acc', '0·P', @(v) 0};
end
e = step('accessories', 'P_k = T_k\,\frac{\pi\,n_k}{30},\quad P_{acc} = \sum_k P_k,\quad p_{acc} = 100\,\frac{P_{acc}}{P}', ...
    inputs, rows, gbd.trace.check('P_acc', P, '<', P0), ...
    {{'method_1', 'P_k = T_k·π·n_k/30'}, {'method_2', ''}}, {[{'design_1'}, lines], {'design_2', total, share}}, ...
    {gbd.calc.shared.say('agbstep_accessories_meaning', r3(P), r3(100 * P / P0))}, legend(B));
end

function s = source(origin)
s = gbd.ui.str(['srcnote_agb_' origin], 'tr');
end

function s = r3(x)
s = {gbd.ui.fmt(x, 'tr', 'Significant', 3), gbd.ui.fmt(x, 'en', 'Significant', 3)};
end
