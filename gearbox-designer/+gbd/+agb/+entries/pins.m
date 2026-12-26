function e = pins(B, ~, ~)
%PINS Step: the two dowel pins between the box and the reducer, where they carry the load.
%   e = gbd.agb.entries.pins(B, res, in) is the trace entry agb.pins of the result B of
%   gbd.agb.run (gbd.agb.pins, B.mount.pins). Where friction keeps the box in its place, or where
%   there is no room for pins, there is no such step and e is [].

q = B.mount.pins;
if ~strcmp(q.state, 'carry')
    e = [];
    return
end
r = gbd.agb.rules();
D = B.mount.load;
p = q.load;
place = gbd.ui.str('srcnote_agb_layout', 'tr');
jam = gbd.ui.str('srcnote_agb_jam', 'tr');
mil = D.cast.from;
inputs = {'m_t', B.mount.m_kg, 'kg', 'iz: agb.mass'
    'n_f', r.g_flight, '–', 'CS 25.337(b)'
    'a_v', r.g_vertical, '–', gbd.ui.str('srcnote_agb_crash', 'tr')
    'g', 9.80665, 'm/s²', 'ISO 80000-3'
    'F_R', D.F_R, 'N', jam
    'T_R', abs(D.T), 'N·m', jam
    'e_R', p.e_R, 'mm', place
    'e_m', p.e_m, 'mm', place
    'a', p.a, 'mm', place
    'd', p.d, 'mm', 'ISO 8734'
    'l', p.l, 'mm', 'ISO 8734'
    'c', p.c, 'mm', 'ISO 8734'
    'R_e', p.Rp02, 'MPa', 'MIL-HDBK-5J'
    'R_b', p.R_b, 'MPa', mil
    'R_u', p.R_u, 'MPa', mil
    'S_H', p.S_min, '–', 'iz: agb.slip'};
f = struct('W', @(v) v('m_t') * v('g') * v('n_f'), ...
    'M_z', @(v) v('T_R') + (v('F_R') * v('e_R') + v('W') * v('e_m')) / 1000, ...
    'F_P', @(v) (v('F_R') + v('W')) / 2 + 1000 * v('M_z') / v('a'), ...
    't', @(v) 4 * v('F_P') / (pi * v('d')^2), ...
    'S_t', @(v) v('R_e') / (sqrt(3) * v('τ')), ...
    's', @(v) v('l') / 2 - v('c'), ...
    'p', @(v) 4 * v('F_P') / (v('d') * v('s')), ...
    'S_p', @(v) v('R_b') / v('p'), ...
    'F_c', @(v) v('m_t') * v('g') * v('a_v') * (1 / 2 + v('e_m') / v('a')));
rows = {'W', p.W, 'N'
    'M_z', p.M_z, 'N·m'
    'F_P', p.F, 'N'
    'τ', p.tau, 'MPa'
    'S_τ', p.S_shear, '–'
    's', p.s, 'mm'
    'p', p.press, 'MPa'
    'S_p', p.S_press, '–'
    'F_c', p.F_c, 'N'
    'S_ct', p.S_cs, '–'
    'S_cp', p.S_cp, '–'};
load_ = {{'W', 'm_t·g·n_f', f.W}, {'M_z', 'T_R + (F_R·e_R + W·e_m)/1000', f.M_z}, ...
    {'F_P', '(F_R + W)/2 + 1000·M_z/a', f.F_P}};
shear = {{'τ', '4·F_P/(π·d²)', f.t}, {'S_τ', 'R_e/(√3·τ)', f.S_t}};
press = {{'s', 'l/2 - c', f.s}, {'p', '4·F_P/(d·s)', f.p}, {'S_p', 'R_b/p', f.S_p}};
crash = {{'F_c', 'm_t·g·a_v·(1/2 + e_m/a)', f.F_c}, ...
    {'S_ct', 'S_τ·F_P/F_c', @(v) v('S_τ') * v('F_P') / v('F_c')}, ...
    {'S_cp', 'R_u·d·s/(4·F_c)', @(v) v('R_u') * v('d') * v('s') / (4 * v('F_c'))}};
checks = [gbd.trace.check('S_τ', p.S_shear, '>=', p.S_min); gbd.trace.check('S_p', p.S_press, '>=', p.S_min)
    gbd.trace.check('S_ct', p.S_cs, '>=', p.S_c_min); gbd.trace.check('S_cp', p.S_cp, '>=', p.S_c_min)];
e = step('pins', ['F_P = \frac{F_R + W}{2} + \frac{M_z}{a},\quad \tau = \frac{4 F_P}{\pi d^2},\quad ' ...
    'p = \frac{4 F_P}{d\,s}'], inputs, rows, checks, ...
    {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}, {'method_4', ''}}, ...
    {[{'design_1'}, load_], [{'design_2'}, shear], [{'design_3'}, press], [{'design_4'}, crash]}, ...
    {gbd.calc.shared.say('agbstep_pins_meaning', p.d, p.l)}, []);
end
