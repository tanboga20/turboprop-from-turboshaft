function e = takeoff(B, res, ~)
%TAKEOFF Step: which shaft of the reducer drives the box.
%   e = gbd.agb.entries.takeoff(B, res, in) is the trace entry agb.takeoff of the result B of
%   gbd.agb.run: the speed and the torque of every shaft that was looked at, the mass of the
%   box driven from it, and the torque the accessories take from the one chosen.

Y = gbd.agb.site(res);
on = ~[B.duties.starter];
P0 = sum([B.duties(on).T] .* [B.duties(on).n]) * pi / 30000;
inputs = {'P_acc', P0, 'kW', 'iz: agb.accessories'};
rows = cell(0, 3);
for t = Y.takeoffs
    s = name(t.id);
    inputs = [inputs; {['n_' s], t.n, 'rpm', gbd.ui.str('srcnote_agb_design', 'tr'); ...
        ['T_' s], t.T, 'N·m', gbd.ui.str('srcnote_agb_design', 'tr')}]; %#ok<AGROW>
    c = B.candidates(strcmp({B.candidates.id}, t.id));
    if ~isnan(c.mass_kg)
        rows(end + 1, :) = {['m_' s], c.mass_kg, 'kg'}; %#ok<AGROW>
    end
end
s = name(B.takeoff.id);
T = B.W.shafts(1).T;
rows = [rows; {'T_acc', P0 * 30000 / (pi * B.takeoff.n), 'N·m'; 'T_0', T, 'N·m'}];
own = B.candidates(strcmp({B.candidates.id}, B.takeoff.id));
how = gbd.calc.shared.say(['agbstep_takeoff_' B.takeoff.drive]);
meaning = {how};
for c = B.candidates(~strcmp({B.candidates.id}, B.takeoff.id))
    meaning{end + 1} = {[c.name_tr ': ' c.reason_tr], [c.name_en ': ' c.reason_en]}; %#ok<AGROW>
end
meaning{end + 1} = gbd.calc.shared.say('agbstep_takeoff_largest');
if ~isempty(B.published_tr)
    meaning{end + 1} = {B.published_tr, B.published_en};
end
e = step('takeoff', 'T_{acc} = \frac{30\,P_{acc}}{\pi\,n}', inputs, rows, ...
    gbd.trace.check('T_0', T, '<=', B.takeoff.T), ...
    {{'method_1', ''}, {'method_2', ''}, {'method_3', 'T_acc = 30000·P_acc/(π·n)'}}, ...
    {{'design_1', {'T_acc', ['30000·P_acc/(π·n_' s ')'], @(v) 30000 * v('P_acc') / (pi * v(['n_' s]))}}}, ...
    [{{[own.name_tr ': ' own.reason_tr], [own.name_en ': ' own.reason_en]}}, meaning], []);
end

function s = name(id)
s = strrep(strrep(id, 'idler_a', 'ia'), 'idler_b', 'ib');
end
