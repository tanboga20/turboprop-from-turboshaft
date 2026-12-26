function e = slip(B, ~, ~)
%SLIP Step: whether friction keeps the box in its place on the reducer.
%   e = gbd.agb.entries.slip(B, res, in) is the trace entry agb.slip of the result B of
%   gbd.agb.run (gbd.agb.slip, B.mount.slip). Where the two dowel pins carry the load across the joint
%   (gbd.agb.entries.pins), it has no checks. The ways of the forces from the middle of the bolts
%   come from the places of the bolts on the box and are taken over from there.

r = gbd.agb.rules();
M = B.mount;
s = M.slip;
D = M.load;
place = gbd.ui.str('srcnote_agb_layout', 'tr');
jam = gbd.ui.str('srcnote_agb_jam', 'tr');
bolt = gbd.ui.str('srcnote_agb_bolt', 'tr');
book = 'Springer Handbook of Mechanical Engineering (2021), 15.2.3';
nasa = 'NASA-STD-5020B';
inputs = {'F_M', s.F_M, 'N', bolt
    'α_A', s.alphaA, '–', bolt
    'f_Z', r.joint_settling, 'µm', [book ', 15.18']
    'δ_S', s.dS * 1e6, 'mm/MN', [book ', (15.24)']
    'δ_P', s.dP * 1e6, 'mm/MN', [book ', (15.37)']
    'm_t', M.m_kg, 'kg', 'iz: agb.mass'
    'n_f', r.g_flight, '–', 'CS 25.337(b)'
    'a_v', r.g_vertical, '–', gbd.ui.str('srcnote_agb_crash', 'tr')
    'g', 9.80665, 'm/s²', 'ISO 80000-3'
    'F_R', D.F_R, 'N', jam
    'T_R', D.T, 'N·m', jam
    'e_R', s.e_R, 'mm', place
    'e_m', s.e_m, 'mm', place
    'a_R', D.a_R, 'mm', place
    'N', s.n, '–', 'iz: agb.mount'
    'r_c', s.r_max, 'mm', place
    'I_c', s.sum_r2, 'mm²', place
    'c_b', s.c_b * 1000, '1/m', place
    'F_1', M.F, 'N', 'iz: agb.mount'
    'μ', s.mu, '–', [nasa ', 4.4.6']
    'R_e', M.Rp02, 'MPa', 'ISO 898-1'
    'A_s', M.As, 'mm²', 'ISO 898-1'
    'S_H', s.S_min, '–', book};
f = struct('F_Z', @(v) v('f_Z') * 1000 / (v('δ_S') + v('δ_P')), ...
    'F_0', @(v) v('F_M') / v('α_A') - v('F_Z'), ...
    'W', @(v) v('m_t') * v('g') * v('n_f'), ...
    'M_z', @(v) v('T_R') + (v('F_R') * v('e_R') + v('W') * v('e_m')) / 1000, ...
    'Q', @(v) (v('F_R') + v('W')) / v('N') + 1000 * v('M_z') * v('r_c') / v('I_c'), ...
    'F_A', @(v) v('F_1') * v('n_f') / v('a_v') + v('F_R') * v('a_R') * v('c_b') / 1000, ...
    'S_R', @(v) v('μ') * v('F_0') / (v('Q') + v('μ') * v('F_A')), ...
    'Q_c', @(v) v('m_t') * v('g') * v('a_v') * (1 / v('N') + v('e_m') * v('r_c') / v('I_c')), ...
    'S_v', @(v) v('R_e') * v('A_s') / sqrt(v('F_1')^2 + 3 * v('Q_c')^2));
rows = {'F_Z', s.F_Z, 'N'
    'F_0', s.F_0, 'N'
    'W', s.W, 'N'
    'M_z', s.M_z, 'N·m'
    'Q', s.Q, 'N'
    'F_A', s.F_A, 'N'
    'S_R', s.S, '–'
    'Q_c', s.Qc, 'N'
    'S_v', s.S_cut, '–'};
clamp = {{'F_Z', 'f_Z/(δ_S + δ_P)', f.F_Z}, {'F_0', 'F_M/α_A - F_Z', f.F_0}};
across = {{'W', 'm_t·g·n_f', f.W}, {'M_z', 'T_R + (F_R·e_R + W·e_m)/1000', f.M_z}, ...
    {'Q', '(F_R + W)/N + 1000·M_z·r_c/I_c', f.Q}, {'F_A', 'F_1·n_f/a_v + F_R·a_R·c_b/1000', f.F_A}};
safe = {{'S_R', 'μ·F_0/(Q + μ·F_A)', f.S_R}};
crash = {{'Q_c', 'm_t·g·a_v·(1/N + e_m·r_c/I_c)', f.Q_c}, {'S_v', 'R_e·A_s/√(F_1² + 3·Q_c²)', f.S_v}};
checks = [gbd.trace.check('S_R', s.S, '>=', s.S_min); gbd.trace.check('S_v', s.S_cut, '>=', s.S_cut_min)];
key = 'agbstep_slip_meaning_1';
if strcmp(M.pins.state, 'carry')            % the pins carry the load: the next step
    key = 'agbstep_slip_meaning_0';
    checks = checks([]);
elseif s.S < s.S_min || s.S_cut < s.S_cut_min
    key = 'agbstep_slip_meaning_2';
end
e = step('slip', ['F_0 = \frac{F_M}{\alpha_A} - \frac{f_Z}{\delta_S + \delta_P},\quad ' ...
    'S_R = \frac{\mu\,F_0}{Q + \mu\,F_A},\quad S_v = \frac{R_e A_s}{\sqrt{F_1^2 + 3 Q_c^2}}'], ...
    inputs, rows, checks, {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}, {'method_4', ''}}, ...
    {[{'design_1'}, clamp], [{'design_2'}, across], [{'design_3'}, safe], [{'design_4'}, crash]}, ...
    {gbd.calc.shared.say(key)}, []);
end
