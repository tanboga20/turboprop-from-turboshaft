function e = select(B, ~, ~)
%SELECT Step: which train was taken, and how sure it is that there is no lighter one.
%   e = gbd.agb.entries.select(B, res, in) is the trace entry agb.select of the result B of
%   gbd.agb.run. The smallest bound is a mass no train of the lists can fall below; the train
%   found is the lightest only when every plan with a smaller bound was placed. Where a flatter
%   box took its place the step says what that costs.

r = gbd.agb.rules();
S = B.search;
s = strrep(strrep(B.takeoff.id, 'idler_a', 'ia'), 'idler_b', 'ib');
inputs = {'n_plans', S.counted, '–', 'iz: agb.speeds'
    'n_carry', S.carried, '–', 'iz: agb.gears'
    'm_AGB', B.mass.total, 'kg', 'iz: agb.mass'
    'Δm_eq', r.select_band, '%', gbd.ui.str('srcnote_agb_rules', 'tr')};
rows = {'n_placed', S.placed, '–'; 'm_low', S.bound_kg, 'kg'; 'n_g', numel(B.W.gears), '–'
    'k_low', 100 * S.bound_kg / B.mass.total, '%'};
for c = B.candidates(~isnan([B.candidates.mass_kg]))
    rows(end + 1, :) = {['m_' strrep(strrep(c.id, 'idler_a', 'ia'), 'idler_b', 'ib')], c.mass_kg, 'kg'}; %#ok<AGROW>
end
proven = gbd.calc.shared.say(['agbstep_select_proven_' char('0' + S.proven)], round(S.bound_kg, 2), round(B.flat.light_kg, 2));
said = {proven};
if B.flat.taken
    said{2} = gbd.calc.shared.say('agbstep_select_flat', round(B.mass.total, 2), round(B.flat.dm_kg, 2), ...
        round(B.flat.light_reach), round(B.size.reach));
end
e = step('select', 'm_{low} \le m_{AGB},\quad k_{low} = 100\,\frac{m_{low}}{m_{AGB}}', inputs, rows, ...
    gbd.trace.check(['m_' s], B.mass.total, '>=', S.bound_kg), {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}}, ...
    {{'design_1', {'k_low', '100·m_low/m_AGB', @(v) 100 * v('m_low') / v('m_AGB')}}}, said, []);
end
