function e = pads(B, ~, in)
%PADS Step: the pads with their studs and seals, and the housing around the train.
%   e = gbd.agb.entries.pads(B, res, in) is the trace entry agb.pads of the result B of
%   gbd.agb.run (gbd.agb.padLoads, B.housing). A stud force that cannot be found, since the size
%   of the pad or the moment is not known, is left out and said.

A = B.duties;
r = gbd.agb.rules();
rule = gbd.ui.str('srcnote_agb_rules', 'tr');
inputs = {'a_v', r.g_vertical, '–', gbd.ui.str('srcnote_agb_crash', 'tr')
    'S_min', r.stud_safety, '–', rule
    't_w', in.housing_wall, 'mm', rule
    'H', B.depth, 'mm', 'iz: agb.shafts'};
rows = cell(0, 3);
checks = gbd.trace.noChecks();
lines = {};
missing = {{}, {}};
for k = 1:numel(A)
    p = B.pads(k);
    s = sprintf('%d', k);
    inputs(end + 1, :) = {['n_' s], B.W.shafts(find([B.W.shafts.acc] == k, 1)).n, 'rpm', 'iz: agb.speeds'}; %#ok<AGROW>
    rows(end + 1, :) = {['v_' s], p.v_seal, 'm/s'}; %#ok<AGROW>
    if isnan(p.S)
        missing{1}{end + 1} = A(k).name_tr;
        missing{2}{end + 1} = A(k).name_en;
        continue
    end
    inputs = [inputs; {['M_' s], p.M, 'N·m', 'iz: agb.accessories'; ['N_' s], A(k).pad.studs, '–', gbd.ui.str('srcnote_agb_pad', 'tr'); ...
        ['D_' s], A(k).pad.bolt_circle_mm, 'mm', gbd.ui.str('srcnote_agb_pad', 'tr')}]; %#ok<AGROW>
    rows = [rows; {['F_1,' s], p.F_1g, 'N'; ['S_' s], p.S, '–'}]; %#ok<AGROW>
    lines{end + 1} = {['F_1,' s], ['4000·M_' s '/(N_' s '·D_' s ')'], ...
        @(v) 4000 * v(['M_' s]) / (v(['N_' s]) * v(['D_' s]))}; %#ok<AGROW>
    checks(end + 1, 1) = gbd.trace.check(['S_' s], p.S, '>=', r.stud_safety); %#ok<AGROW>
end
h = B.housing;
rows = [rows; {'A', h.area / 100, 'cm²'; 'U', h.length, 'mm'; 'm_h', B.mass.housing, 'kg'}];
meaning = {gbd.calc.shared.say('agbstep_pads_meaning')};
if ~isempty(missing{1})
    meaning{end + 1} = gbd.calc.shared.say('agbstep_pads_missing', {strjoin(missing{1}, ', '), strjoin(missing{2}, ', ')});
end
fast = B.seals([B.seals.v] > r.seal_speed);
if isempty(fast)
    meaning{end + 1} = gbd.calc.shared.say('agbstep_pads_seal_0', r.seal_speed);
else
    meaning{end + 1} = gbd.calc.shared.say('agbstep_pads_seal_1', r.seal_speed, {strjoin({fast.name_tr}, ', '), strjoin({fast.name_en}, ', ')});
end
if isempty(lines)
    lines = {{'t_w', 't_w', @(v) v('t_w')}};
end
e = step('pads', 'F_1 = \frac{4000\,M}{N\,D},\quad S = \frac{R_e\,A_s}{a_v F_1},\quad m_h = \rho\,t_w\,k_h (2A + U H)', ...
    inputs, rows, checks, {{'method_1', 'F_1 = 4000·M/(N·D)'}, {'method_2', ''}, {'method_3', ''}}, ...
    {[{'design_1'}, lines]}, meaning, legend(B));
end
