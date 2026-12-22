function e = mass(B, ~, ~)
%MASS Step: the mass of the accessory gearbox and of both gearboxes together.
%   e = gbd.agb.entries.mass(B, res, in) is the trace entry agb.mass of the result B of
%   gbd.agb.run (gbd.agb.mass).

m = B.mass;
inputs = {'m_g', m.gears, 'kg', 'iz: agb.gears'
    'm_s', m.shafts, 'kg', 'iz: agb.shafts'
    'm_b', m.bearings, 'kg', 'iz: agb.shafts'
    'm_q', m.quills, 'kg', 'iz: agb.necks'
    'm_h', m.housing, 'kg', 'iz: agb.pads'
    'm_p', m.pads, 'kg', 'iz: agb.pads'
    'k_m', m.misc / (m.total - m.misc), '–', gbd.ui.str('srcnote_agb_design', 'tr')
    'm_RGB', m.reducer, 'kg', gbd.ui.str('srcnote_agb_design', 'tr')
    'm_0', m.allowance, 'kg', gbd.ui.str('srcnote_agb_design', 'tr')};
rows = {'m_misc', m.misc, 'kg'; 'm_AGB', m.total, 'kg'; 'm_both', m.both, 'kg'};
parts = 'm_g + m_s + m_b + m_q + m_h + m_p';
f = @(v) v('m_g') + v('m_s') + v('m_b') + v('m_q') + v('m_h') + v('m_p');
lines = {{'m_misc', ['k_m·(' parts ')'], @(v) v('k_m') * f(v)}, {'m_AGB', [parts ' + m_misc'], @(v) f(v) + v('m_misc')}};
together = {'m_both', 'm_RGB - m_0 + m_AGB', @(v) v('m_RGB') - v('m_0') + v('m_AGB')};
allowance = 'agbstep_mass_no_allowance';
if m.allowance > 0
    allowance = 'agbstep_mass_allowance';
end
e = step('mass', 'm_{AGB} = (1 + k_m)(m_g + m_s + m_b + m_q + m_h + m_p),\quad m_{both} = m_{RGB} - m_0 + m_{AGB}', ...
    inputs, rows, gbd.trace.noChecks(), {{'method_1', ''}, {'method_2', ''}}, ...
    {[{'design_1'}, lines], {'design_2', together}}, ...
    {gbd.calc.shared.say(allowance), gbd.calc.shared.say('agbstep_mass_apart', m.accessories, m.n_unknown)}, []);
end
