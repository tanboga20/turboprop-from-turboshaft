function e = mount(B, ~, ~)
%MOUNT Step: the bolts that hold the box to the reducer.
%   e = gbd.agb.entries.mount(B, res, in) is the trace entry agb.mount of the result B of
%   gbd.agb.run (gbd.cad.agb.mount, B.mount). The largest bolt force comes from the places of the
%   bolts on the box and is taken over from there.

r = gbd.agb.rules();
M = B.mount;
rule = gbd.ui.str('srcnote_agb_rules', 'tr');
place = gbd.ui.str('srcnote_agb_layout', 'tr');
from = M.load.cast.from;
inputs = {'m_t', M.m_kg, 'kg', 'iz: agb.mass'
    'l_c', M.arm_mm, 'mm', place
    'a_v', r.g_vertical, '–', gbd.ui.str('srcnote_agb_crash', 'tr')
    'g', 9.80665, 'm/s²', 'ISO 80000-3'
    'F_1', M.F, 'N', place
    'd', M.d, 'mm', 'ISO 4014'
    'A_s', M.As, 'mm²', 'ISO 898-1'
    'R_e', M.Rp02, 'MPa', 'ISO 898-1'
    'R_m', M.Rm, 'MPa', 'ISO 898-1'
    'P', M.P, 'mm', 'ISO 261'
    'l_e', M.insert, 'mm', 'DIN 8140'
    'R_g', M.load.cast.yield, 'MPa', from
    'S_min', M.S_min, '–', rule};
f = struct('M_b', @(v) v('m_t') * v('g') * v('a_v') * v('l_c') / 1000, ...
    'S', @(v) v('R_e') * v('A_s') / v('F_1'), ...
    'D_g', @(v) v('d') + 1.299 * v('P'), ...
    'F_g', @(v) pi * v('D_g') * v('l_e') * 7 / 8 * v('R_g') / sqrt(3), ...
    'S_g', @(v) v('F_g') / (v('R_m') * v('A_s')));
rows = {'M_b', M.m_kg * 9.80665 * r.g_vertical * M.arm_mm / 1000, 'N·m'
    'S', M.S, '–'
    'D_g', M.bore, 'mm'
    'F_g', M.S_boss * M.Rm * M.As, 'N'
    'S_g', M.S_boss, '–'
    'N', numel(M.kind), '–'
    'm_c', M.bolts_kg, 'kg'};
lines = {{'M_b', 'm_t·g·a_v·l_c/1000', f.M_b}, {'S', 'R_e·A_s/F_1', f.S}, ...
    {'D_g', 'd + 1.299·P', f.D_g}, {'F_g', 'π·D_g·l_e·7/8·R_g/√3', f.F_g}, {'S_g', 'F_g/(R_m·A_s)', f.S_g}};
checks = [gbd.trace.check('S', M.S, '>=', M.S_min); gbd.trace.check('S_g', M.S_boss, '>=', 1)];
name = [M.thread ' - ' strrep(M.class(2:end), '_', '.')];
e = step('mount', 'S = \frac{R_e A_s}{F_1},\quad D_g = d + 1.299\,P,\quad F_g = \pi\,D_g\,l_e\,\frac{7}{8}\,\frac{R_g}{\sqrt{3}},\quad S_g = \frac{F_g}{R_m A_s}', ...
    inputs, rows, checks, {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}, {'method_4', ''}}, ...
    {[{'design_1'}, lines]}, {gbd.calc.shared.say('agbstep_mount_meaning', numel(M.kind), name)}, []);
end
