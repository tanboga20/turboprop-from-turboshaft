function e = gears(B, ~, in)
%GEARS Step: the width of every gear mesh and its safeties.
%   e = gbd.agb.entries.gears(B, res, in) is the trace entry agb.gears of the result B of
%   gbd.agb.run. Mesh j is that of the j-th element of B.meshes; its gears are named by their
%   shafts in the note. S_15 and S_st are the smallest safeties of all meshes under 1.5 times
%   the torque without end and under the static torque of a jammed accessory.

M = B.meshes;
r = gbd.agb.rules();
inputs = {'n_0', B.takeoff.n, 'rpm', 'iz: agb.takeoff'
    'S_H,min', in.SH_min, '–', 'parametre: SH_min'
    'S_F,min', in.SF_min, '–', 'parametre: SF_min'};
rows = cell(0, 3);
checks = gbd.trace.noChecks();
lines = {};
words = {{}, {}};
G = B.W.gears;
for j = 1:numel(M)
    x = M(j);
    s = sprintf('%d', j);
    a = B.W.shafts(x.shafts(1));
    c = B.W.shafts(x.shafts(2));
    inputs = [inputs; {['z_a' s], G(x.parent).z, '–', 'iz: agb.speeds'; ['z_b' s], G(x.gear).z, '–', 'iz: agb.speeds'; ...
        ['m_' s], G(x.gear).mn, 'mm', 'iz: agb.speeds'; ['T_' s], x.s.T(1), 'N·m', 'iz: agb.accessories'}]; %#ok<AGROW>
    S_F = min(x.s.r.S_F1, x.s.r.S_F2);
    rows = [rows; {['F_t' s], x.s.r.Ft, 'N'; ['b_' s], x.s.b, 'mm'; ['v_' s], x.v, 'm/s'; ...
        ['S_H,' s], x.s.r.S_H, '–'; ['S_F,' s], S_F, '–'}]; %#ok<AGROW>
    lines{end + 1} = {['F_t' s], ['2000·T_' s '/(m_' s '·z_a' s ')'], ...
        @(v) 2000 * v(['T_' s]) / (v(['m_' s]) * v(['z_a' s]))}; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['S_H,' s], x.s.r.S_H, '>=', in.SH_min); ...
        gbd.trace.check(['S_F,' s], S_F, '>=', in.SF_min)]; %#ok<AGROW>
    [na, nc] = deal(nameOf(B, a), nameOf(B, c));
    words{1}{end + 1} = sprintf('%d: %s – %s', j, na{1}, nc{1});
    words{2}{end + 1} = sprintf('%d: %s – %s', j, na{2}, nc{2});
end
if ~isempty(M)
    S15 = min(arrayfun(@(x) min([x.s.rf.S_H, x.s.rf.S_F1, x.s.rf.S_F2]), M));
    Sst = min(arrayfun(@(x) min([x.s.rs.S_H, x.s.rs.S_F1, x.s.rs.S_F2]), M));
    v = max([M.v]);
    rows = [rows; {'S_15', S15, '–'; 'S_st', Sst, '–'; 'v_max', v, 'm/s'}];
    checks = [checks; gbd.trace.check('S_15', S15, '>=', 1); gbd.trace.check('S_st', Sst, '>=', 1); ...
        gbd.trace.check('v_max', v, '<=', 100)];
end
e = step('gears', ['F_{t,j} = \frac{2000\,T_j}{m\,z_a},\quad S_{H,j} \ge S_{H,min},\quad S_{F,j} \ge S_{F,min},\quad ' ...
    'S_{15} \ge 1,\quad S_{st} \ge 1'], inputs, rows, checks, ...
    {{'method_1', 'F_tj = 2000·T_j/(m_j·z_aj)'}, {'method_2', ''}, {'method_3', ''}}, {[{'design_1'}, lines]}, ...
    {gbd.calc.shared.say('agbstep_gears_meaning', r.width_min)}, ...
    {[strjoin(words{1}, '. ') '.'], [strjoin(words{2}, '. ') '.']});
end

function t = nameOf(B, w)
% A shaft in words.
if strcmp(w.name, 'drive')
    t = gbd.calc.shared.say('agbstep_drive');
elseif w.acc > 0
    t = {B.duties(w.acc).name_tr, B.duties(w.acc).name_en};
else
    t = gbd.calc.shared.say('agbstep_idler');
    k = extractAfter(w.name, 'idler_');
    t = {[t{1} ' ' k], [t{2} ' ' k]};
end
end
