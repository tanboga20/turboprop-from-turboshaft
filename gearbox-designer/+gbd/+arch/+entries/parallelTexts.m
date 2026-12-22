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
%                the notes and the formula name the gears k with them
%     torque     (optional) the torque of the pinion as the notes write it, 'T_design' by
%                default ('T_path' for the torque of one of two power paths); the formula
%                writes its index in braces (T_{path})
%     name_tr, name_en   the name of the stage that begins the title, e.g. 'Birinci
%                kademe (kaçık helisel)' and 'First stage (offset helical)'
%     drive_tr, drive_en   the sentence of the notes on how the pinion is driven ('' for
%                none)
%     tail_tr, tail_en   the sentences that end the notes, each starting with a space
%                ('' for none): the pitch line speed limit of the stage and what its tooth
%                type changes
%   The notes define the gears k, the module chosen, the static check, the pitch diameter
%   and the forces with the files and lines of the legacy functions, and say that
%   gear_steel chooses both limits of its grade (gbd.arch.gearSteels); the builder adds
%   the sentences every stage entry ends with (gbd.arch.entries.parallelStage). The
%   reference is gbd.arch.entries.gearReference. txt is the struct of
%   gbd.arch.entries.texts. gbd.arch.m0.run, gbd.arch.m1.run and gbd.arch.m3.run word
%   their parallel stages with it.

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
F = ['F_t' st];  Fr = ['F_r' st];  Fa = ['F_a' st];  B = ['β_' st];
note_tr = ['k = ' g{1} ' pinyon, k = ' g{2} ' çark. m_n, {m_n} listesindeki en küçük modüldür: anma torkunda ve statik ' ...
    'kontrolde S_H ≥ S_H,min ve S_F,k ≥ S_F,min (size_stage1.m:18-27). Statik kontrol ' ...
    '(LD-01): aynı formüller K_tr ' T ' torkuyla, Z_NT yerine Z_NT,st ve Y_NT yerine ' ...
    'Y_NT,st ile (size_stage1.m:15-17, 23). ' d1 ' = ' z1 ' m_n/cos ' B ' (gear_geometry.m:32-35); ' ...
    Fr ' = ' F ' tan α_t, ' Fa ' = ' F ' tan ' B ', tan α_t = tan α_n/cos ' B ' ' ...
    '(iso6336_lite.m:49-51, gear_geometry.m:31). Z_H, Z_ε, Z_β, Z_B, Z_D, K_Fβ, Y_ε, Y_β ' ...
    've Y_FS,k iso6336_lite çıktılarıdır (iso6336_lite.m:55-99). ' steelSentence('tr') ...
    sentence(opt.drive_tr) opt.tail_tr];
note_en = ['k = ' g{1} ' pinion, k = ' g{2} ' gear. m_n is the smallest module of the list {m_n} with S_H ≥ S_H,min ' ...
    'and S_F,k ≥ S_F,min at the rated torque and in the static check (size_stage1.m:18-27). ' ...
    'Static check (LD-01): the same formulas with the torque K_tr ' T ', Z_NT,st for ' ...
    'Z_NT and Y_NT,st for Y_NT (size_stage1.m:15-17, 23). ' d1 ' = ' z1 ' m_n/cos ' B ' ' ...
    '(gear_geometry.m:32-35); ' Fr ' = ' F ' tan α_t, ' Fa ' = ' F ' tan ' B ', tan α_t = ' ...
    'tan α_n/cos ' B ' (iso6336_lite.m:49-51, gear_geometry.m:31). Z_H, Z_ε, Z_β, Z_B, Z_D, ' ...
    'K_Fβ, Y_ε, Y_β and Y_FS,k are outputs of iso6336_lite (iso6336_lite.m:55-99). ' ...
    steelSentence('en') sentence(opt.drive_en) opt.tail_en];
txt = gbd.arch.entries.texts([opt.name_tr ': en küçük uygun modül, temas ve diş dibi emniyeti'], ...
    [opt.name_en ': smallest passing module, contact and root safety'], formula, ...
    gbd.arch.entries.gearReference('tr'), gbd.arch.entries.gearReference('en'), note_tr, note_en);
end

function s = sentence(x)
% A sentence of the notes after a space; '' for none.
s = '';
if ~isempty(x)
    s = [' ' x];
end
end

function s = steelSentence(lang)
% The sentence of the notes on the gear steel grade (gbd.arch.gearSteels).
if strcmp(lang, 'tr')
    s = ['Dişli çeliği girdisi, ISO 6336-5''in sementasyon çeliği kalite sınıfını seçer ve σ_Hlim ile ' ...
        'σ_Flim''i birlikte değiştirir (MQ sınıfı: σ_Hlim 1500 ve σ_Flim 500 MPa; ML sınıfı: 1300 ve ' ...
        '312 MPa).'];
else
    s = ['The gear steel input chooses the quality grade of case-carburised steel in ISO 6336-5 and ' ...
        'changes σ_Hlim and σ_Flim together (grade MQ: σ_Hlim 1500 and σ_Flim 500 MPa; grade ML: 1300 ' ...
        'and 312 MPa).'];
end
end
