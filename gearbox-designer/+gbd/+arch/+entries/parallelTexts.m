function txt = parallelTexts(opt)
%PARALLELTEXTS The texts of the trace entry of a parallel stage: title, formula, reference and notes.
%   txt = gbd.arch.entries.parallelTexts(opt)
%
%   The words of the entry that gbd.arch.entries.parallelStage builds the tables of, for
%   an external stage sized by legacy size_stage1 (gbd.arch.stage.parallelSize) and rated
%   by the simplified ISO 6336 of the earlier project, its pinion driven at the design
%   torque T_design or at the torque opt.torque names. opt names what differs from one
%   stage to another:
%     stage      its index in the names of its quantities, e.g. '1' (F_t1, b_1, psi_1)
%     gear       (optional) the indices of its pinion and gear, {'1', '2'} by default:
%                the formula names the gears k with them
%     torque     (optional) the torque of the pinion, 'T_design' by default ('T_path' for
%                the torque of one of two power paths); the formula writes its index in
%                braces (T_{path})
%     name_tr, name_en   the name of the stage that begins the title, e.g. 'Birinci
%                kademe (kaçık helisel)' and 'First stage (offset helical)'
%     drive_tr, drive_en   the sentence of the notes on how the pinion is driven ('' for
%                none)
%     tail_tr, tail_en   the sentences that end the notes, each starting with a space
%                ('' for none): the pitch line speed limit of the stage and what its tooth
%                type changes
%   The notes hold these sentences alone: the guide of the builder says what the module,
%   the static check, the forces and the factors are, and that gear_steel chooses both
%   limits of its grade (gbd.arch.gearSteels); the builder adds the sentences every stage
%   entry ends with (gbd.arch.entries.parallelStage). The relations are those of the
%   earlier project: the module and the static check size_stage1.m:15-27, the diameters
%   and tan α_t gear_geometry.m:31-35, the forces iso6336_lite.m:49-51, the factors and
%   stresses iso6336_lite.m:55-99. The reference is gbd.arch.entries.gearReference. txt is
%   the struct of gbd.arch.entries.texts. gbd.arch.m0.run, gbd.arch.m1.run and
%   gbd.arch.m3.run word their parallel stages with it.

st = opt.stage;
g = {'1', '2'};
if isfield(opt, 'gear') && ~isempty(opt.gear)
    g = opt.gear;
end
T = 'T_design';
if isfield(opt, 'torque') && ~isempty(opt.torque)
    T = opt.torque;
end
Ttex = regexprep(T, '^(\w)_(\w+)$', '$1_{$2}');
d1 = ['d_' g{1}];  z1 = ['z_' g{1}];  z2 = ['z_' g{2}];
formula = ['F_{t' st '} = \frac{2000\,' Ttex '}{' d1 '},\quad b_' st ' = \lceil \psi_' st ' ' d1 ' \rceil,\quad ' ...
    '\sigma_H = Z_H Z_E Z_\varepsilon Z_\beta \sqrt{\frac{F_{t' st '}}{' d1 ' b_' st '}\,\frac{' z1 ' + ' z2 '}{' z2 '}\,' ...
    'K_A K_\gamma K_v K_{H\beta} K_{H\alpha}},\quad S_H = \min\left(\frac{\sigma_{Hlim} Z_{NT} ' ...
    'Z_{LvR}}{Z_B\,\sigma_H},\ \frac{\sigma_{Hlim} Z_{NT} Z_{LvR}}{Z_D\,\sigma_H}\right),\quad ' ...
    '\sigma_{F,k} = \frac{F_{t' st '}}{b_' st ' m_n}\,Y_{FS,k} Y_\varepsilon Y_\beta\,K_A K_\gamma K_v ' ...
    'K_{F\beta} K_{H\alpha},\quad S_{F,k} = \frac{2\,\sigma_{Flim} Y_{NT} Y_M}{\sigma_{F,k}},\quad k = ' g{1} ', ' g{2}];
txt = gbd.arch.entries.texts([opt.name_tr ': modül, diş genişliği ve emniyet katsayıları'], ...
    [opt.name_en ': module, face width and safety factors'], formula, ...
    gbd.arch.entries.gearReference('tr'), gbd.arch.entries.gearReference('en'), ...
    strtrim([opt.drive_tr opt.tail_tr]), strtrim([opt.drive_en opt.tail_en]));
end
