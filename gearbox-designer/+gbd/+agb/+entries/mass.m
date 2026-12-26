function e = mass(B, ~, ~)
%MASS Step: the mass of the accessory gearbox and of both gearboxes together.
%   e = gbd.agb.entries.mass(B, res, in) is the trace entry agb.mass of the result B of
%   gbd.agb.run: the estimate every train was chosen by (gbd.agb.mass), m_AGB, and the mass of
%   the drawn parts of the chosen box (gbd.agb.drawn), m_box, which counts from here on.

m = B.mass;
D = B.drawn;
inputs = {'m_g', m.gears, 'kg', 'iz: agb.gears'
    'm_s', m.shafts, 'kg', 'iz: agb.shafts'
    'm_b', m.bearings, 'kg', 'iz: agb.shafts'
    'm_q', m.quills, 'kg', 'iz: agb.necks'
    'm_h', m.housing, 'kg', 'iz: agb.pads'
    'm_p', m.pads, 'kg', 'iz: agb.pads'
    'k_m', m.misc / (m.total - m.misc), '–', gbd.ui.str('srcnote_agb_design', 'tr')
    'm_RGB', m.reducer, 'kg', gbd.ui.str('srcnote_agb_design', 'tr')
    'm_0', m.allowance, 'kg', gbd.ui.str('srcnote_agb_design', 'tr')};
rows = {'m_misc', m.misc, 'kg'; 'm_AGB', m.total, 'kg'};
if D.known
    place = gbd.ui.str('srcnote_agb_drawn', 'tr');
    inputs = [inputs; {'m_c', D.box_kg, 'kg', place; 'm_l', D.longer_kg, 'kg', place}];
    rows = [rows; {'m_box', D.total, 'kg'; 'Δm', D.delta, 'kg'}];
end
rows(end + 1, :) = {'m_both', D.both, 'kg'};
parts = 'm_g + m_s + m_b + m_q + m_h + m_p';
f = @(v) v('m_g') + v('m_s') + v('m_b') + v('m_q') + v('m_h') + v('m_p');
lines = {{'m_misc', ['k_m·(' parts ')'], @(v) v('k_m') * f(v)}, {'m_AGB', [parts ' + m_misc'], @(v) f(v) + v('m_misc')}};
method = {{'method_1', ''}, {'method_2', ''}};
design = {[{'design_1'}, lines]};
[tex, counts] = deal('', 'm_AGB');
if D.known
    method = {{'method_1', ''}, {'method_3', ''}, {'method_2', ''}};
    design{2} = {'design_3', {'m_box', 'm_c + m_l', @(v) v('m_c') + v('m_l')}, {'Δm', 'm_box - m_AGB', @(v) v('m_box') - v('m_AGB')}};
    [tex, counts] = deal('m_{box} = m_c + m_l,\quad ', 'm_box');
end
design{end + 1} = {'design_2', {'m_both', ['m_RGB - m_0 + ' counts], @(v) v('m_RGB') - v('m_0') + v(counts)}};
shown = {round(m.total, 2)};
if D.known
    shown = {round(D.total, 2), round(m.total, 2)};
end
meaning = {gbd.calc.shared.say(['agbstep_mass_drawn_' char('0' + D.known)], shown{:})};
allowance = 'agbstep_mass_no_allowance';
if m.allowance > 0
    allowance = 'agbstep_mass_allowance';
end
e = step('mass', ['m_{AGB} = (1 + k_m)(m_g + m_s + m_b + m_q + m_h + m_p),\quad ' tex ...
    'm_{both} = m_{RGB} - m_0 + ' strrep(counts, 'm_', 'm_{') '}'], ...
    inputs, rows, gbd.trace.noChecks(), method, design, ...
    [meaning, {gbd.calc.shared.say(allowance), gbd.calc.shared.say('agbstep_mass_apart', m.accessories, m.n_unknown)}], []);
end
