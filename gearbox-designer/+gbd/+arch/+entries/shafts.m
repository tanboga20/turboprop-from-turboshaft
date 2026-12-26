function e = shafts(id, txt, lead, moments, sh, prop, in)
%SHAFTS Trace entry of the shafts: diameters, Goodman fatigue and limit-load safeties, and its guide.
%   e = gbd.arch.entries.shafts(id, txt, lead, moments, sh, prop, in)
%
%   id is the id of the entry and txt the texts the architecture gives
%   (gbd.arch.entries.texts: title_tr, title_en, formula_tex, reference_tr, reference_en,
%   note_tr, note_en and, optional, guide). lead holds the input rows of the
%   architecture's own shafts (nx4 cell: name, value, unit, source: the gear forces,
%   spans and torques), moments their bending moments as output rows (nx3 cell: name,
%   value, unit) and sh the shafts themselves, an nx2 cell of a name and the
%   size_shaft output of each ({'in', x.sh; 'mid', y.sh}). prop is the propeller shaft
%   (gbd.arch.layout.propShaft or a shaft with its fields) and in the sizing inputs.
%   A shaft whose diameters the app has set for another condition (in.sized, gbd.size.apply) says
%   so in the meaning.
%   Inputs after lead: the propeller shaft loads (torque, K_tr, propeller mass, g, load
%   factor, gyroscopic and 1P moments, thrust, overhang and span) and the shaft material,
%   notch and Marin factors, bore ratio, diameter steps and criteria. Outputs: moments,
%   the two moments of the propeller shaft, then for each shaft and the propeller shaft
%   ('prop') d_o, d_i, the stresses and S_e of shaft_check and the safeties n_f,
%   n_y and n_u. Checks: n_f >= nf_min, n_y >= 1 and n_u >= 1 for each; without a 1P
%   moment n_f,prop is not evaluated (gbd.arch.entries.openChecks), and the output M_1P,max
%   gives the 1P moment the propeller shaft still stands (gbd.arch.layout.shaftAllowance).
%   The guide (gbd.trace.guide) reads the step: the moments of the propeller shaft, the
%   stresses, endurance limit and safeties of each shaft with their numbers, the margins
%   and the diameter each search stops at, the steps the diameters feed and the fixed
%   assumptions. The architecture gives, in txt.guide, the relations of its own moments
%   (method and design) and, in txt.guide.shafts, the loads of each of its shafts: a
%   struct array with name (as in sh) and the pairs {expression, f} of its torque T,
%   moment M and axial force Fa in running and of the same at limit load (Tlim, Mlim,
%   Falim), the expression in the trace symbols of the rows ('T_design·u_1', 'M_mid'),
%   f a function of v, v(name) the value of a row (gbd.trace.guideCalc); an expression
%   that is one symbol and no row ('F_a,in' of a shaft without axial force) stands for
%   the value f gives, so the relations keep the symbol and substitute its number. The
%   propeller shaft's loads are those of the builder (T_prop,design, M_alt,prop and
%   F_thrust; at limit load K_tr T_prop,design, M_lim,prop and F_thrust). A propeller
%   shaft that carries a gear (prop.gear, gbd.arch.layout.gearPropShaft) adds the output
%   rows of the gear's share, M_gear,1 and M_gear,2 (its bending moments at its section in
%   the two planes at the rated torque) and F_a,gear (its axial force), before M_alt,prop;
%   the method and the relations of M_alt,prop and M_lim,prop are then those of that
%   block (the largest moment at the gear or at the outer bearing, the propeller's
%   moment added to the resultant of the gear's two planes by magnitude), its axial force
%   F_thrust + F_a,gear (at limit load F_thrust + K_tr·F_a,gear), and an assumption says
%   that this worst-direction sum is an upper bound independent of the plane, neither the
%   orientation of the gearbox nor the plane of the 1P moment being an input. The
%   relations of the gear's rows in its own
%   symbols are the architecture's (txt.guide.design). The margins of the checks carry
%   the units of their rows (gbd.trace.guideChecks).
%   The architecture gives in txt.guide.rims the rims of the gears of the design on its
%   shafts (the second output of gbd.arch.layout.gearFit): the method then states the
%   rule of a gear on its shaft (the dictionary row fit_rule: s_R = (d_f - d_o)/2, a
%   root circle inside the shaft not valid, a rim below the bound of Y_B = 1 of ISO
%   6336-3:2019, (68) an integral pinion), and the meaning names each integral pinion
%   with its numbers (fit_integral). Without the field neither is written.

steel = @(earlier) gbd.arch.entries.materialSource(in, 'shaft', earlier);
inputs = [lead; {
    'T_prop,design',  in.T_prop,                               'N·m',   ['iz: derived.torque (' gbd.ui.str('srcnote_14', 'tr') ')']
    'K_tr',           in.K_over,                               '–',     ['parametre: K_transient (' gbd.ui.str('srcnote_15', 'tr') ')']
    'm_p',            in.m_prop,                               'kg',    'parametre: prop_mass_kg'
    'g',              in.g,                                    'm/s²',  'varsayım: rgb_inputs.g'
    'n_z',            in.nz_gyro,                              '–',     'parametre: gyro_nz'
    'M_gyro',         in.M_gyro,                               'N·m',   'parametre: M_gyro_Nm'
    'M_1P',           in.M_1P,                                 'N·m',   'parametre: M_1P_Nm'
    'F_thrust',       in.thrust,                               'N',     'parametre: thrust_N'
    'a_p',            in.prop_overhang,                        'mm',    'parametre: overhang_mm'
    'L_p',            in.prop_span,                            'mm',    'parametre: span_prop_mm'
    'S_ut',           in.shaft_su,                             'MPa',   steel('varsayım: rgb_inputs.shaft_su (AISI 4340)')
    'S_y',            in.shaft_sy,                             'MPa',   steel('varsayım: rgb_inputs.shaft_sy (AISI 4340)')
    'K_f',            in.Kf,                                   '–',     'varsayım: rgb_inputs.Kf'
    'K_fs',           in.Kfs,                                  '–',     'varsayım: rgb_inputs.Kfs'
    'k_a',            in.ka,                                   '–',     steel(['varsayım: rgb_inputs.ka (' gbd.ui.str('srcnote_16', 'tr') ')'])
    'k_e',            in.ke,                                   '–',     ['varsayım: rgb_inputs.ke (' gbd.ui.str('srcnote_17', 'tr') ')']
    'd_i/d_o',        in.shaft_bore,                           '–',     'varsayım: rgb_inputs.shaft_bore'
    'd_o,0',          [in.shaft_d0_stage1, in.shaft_d0_prop],  'mm',    'varsayım: rgb_inputs.shaft_d0_stage1, shaft_d0_prop'
    'Δd_o',           in.shaft_step,                           'mm',    'varsayım: rgb_inputs.shaft_step'
    'd_o,max',        in.shaft_d_max,                          'mm',    'varsayım: rgb_inputs.shaft_d_max'
    'n_f,min',        in.nf_min,                               '–',     'varsayım: rgb_inputs.nf_min'
    'k_ult',          in.ult_factor,                           '–',     'varsayım: rgb_inputs.ult_factor'
    }];
if isfield(in, 'M_shaft')                   % the published design moment of the shaft
    at = find(strcmp(inputs(:, 1), 'M_1P'), 1);
    inputs = [inputs(1:at, :); {'M_shaft', in.M_shaft, 'N·m', 'parametre: M_shaft_Nm'}; inputs(at + 1:end, :)];
end
gear = isfield(prop, 'gear');               % a propeller shaft that carries a gear
rows = moments;
if gear
    rows = [rows; {
        'M_gear,1',    prop.gear.M1,  'N·m'
        'M_gear,2',    prop.gear.M2,  'N·m'
        'F_a,gear',    prop.gear.Fa,  'N'
        }];
end
rows = [rows; {
    'M_alt,prop',  prop.M_alt,  'N·m'
    'M_lim,prop',  prop.M_lim,  'N·m'
    }];
checks = gbd.trace.noChecks();
sh = [sh; {'prop', prop.sh}];
for j = 1:size(sh, 1)
    [x, c] = sh{j, :};
    rows = [rows; {    %#ok<AGROW>
        ['d_o,' x],    c.d_o,        'mm'
        ['d_i,' x],    c.d_i,        'mm'
        ['σ_a,' x],    c.sigma_a,    'MPa'
        ['σ_m,' x],    c.sigma_m,    'MPa'
        ['S_e,' x],    c.S_e,        'MPa'
        ['σ_lim,' x],  c.sigma_lim,  'MPa'
        ['n_f,' x],    c.n_f,        '–'
        ['n_y,' x],    c.n_yield,    '–'
        ['n_u,' x],    c.n_ult,      '–'
        }];
    checks = [checks; gbd.arch.entries.shaftChecks(x, c, in)]; %#ok<AGROW>
end
checks = gbd.arch.entries.openChecks(checks, in);
without1P = isfield(in, 'origin') && strcmp(in.origin.M_1P, 'left_out');
if without1P                                % the 1P moment this shaft still stands
    rows(end + 1, :) = {'M_1P,max', gbd.arch.layout.shaftAllowance(prop, in).M_1P_max, 'N·m'};
end
V = gbd.trace.guideValues(inputs, rows);
loads = struct('name', 'prop', 'T', {{'T_prop,design', @(v) v('T_prop,design')}}, ...
    'M', {{'M_alt,prop', @(v) v('M_alt,prop')}}, 'Fa', {{'F_thrust', @(v) v('F_thrust')}}, ...
    'Tlim', {{'K_tr·T_prop,design', @(v) v('K_tr') * v('T_prop,design')}}, ...
    'Mlim', {{'M_lim,prop', @(v) v('M_lim,prop')}}, 'Falim', {{'F_thrust', @(v) v('F_thrust')}});
if gear                                     % the thrust and the gear's axial force together
    loads.Fa = {'(F_thrust + F_a,gear)', @(v) v('F_thrust') + v('F_a,gear')};
    loads.Falim = {'(F_thrust + K_tr·F_a,gear)', @(v) v('F_thrust') + v('K_tr') * v('F_a,gear')};
end
if isfield(txt, 'guide') && isfield(txt.guide, 'shafts')
    loads = [arrayfun(@(x) orderfields(x, loads), reshape(txt.guide.shafts, 1, [])), loads];
end
zeroLoads(V, loads);
rims = [];                                  % the gears on the shafts, when the architecture gives them
if isfield(txt, 'guide') && isfield(txt.guide, 'rims')
    rims = txt.guide.rims;
end
G = cell(1, 2);
for k = 1:2
    lang = {'tr', 'en'};
    lang = lang{k};
    how = gbd.arch.entries.limitMoment(gbd.arch.entries.designMoment(reshape(method(gear, lang), 1, []), in, lang), in);
    base = struct('purpose', purpose(V, lang), 'method', {[how, fitRule(rims, lang)]}, 'design', {design(loads, V, in, gear)}, 'meaning', ...
        {gbd.arch.entries.limitMoment([reshape(meaning(V, checks, sh(:, 1), in, lang), 1, []), integralPinions(rims, lang)], in)}, ...
        'next', {next(in, lang)}, 'assumptions', {assumptions(V, gear, lang)});
    if isfield(in, 'M_shaft')
        base.assumptions = [{sprintf(gbd.ui.str('owndata_shafts_m_shaft', lang), ...
            gbd.ui.fmt(in.M_shaft, lang))}, base.assumptions];
    end
    base.assumptions = [{limitWords(in, lang)}, base.assumptions];
    if without1P
        base.assumptions = [{sprintf(gbd.ui.str('owndata_shafts_no_1p', lang), ...
            gbd.ui.fmt(V('M_1P,max').x, lang, 'Significant', 4, 'Round', 'down'))}, base.assumptions];
    end
    G{k} = guideOf(V, txt, base, lang);
end
txt.formula_tex = gbd.arch.entries.limitMoment(gbd.arch.entries.designMoment(txt.formula_tex, in, 'en'), in);
e = assemble(id, txt, inputs, rows, checks, G{:});
end

% ---------------------------------------------------------------- the guide

function zeroLoads(V, loads)
% A load an architecture names by a symbol that is no row (F_a,in of a shaft that carries
% no axial force): V holds its value, f(v), so its relations show the symbol and
% substitute the number.
units = struct('T', 'N·m', 'M', 'N·m', 'Fa', 'N', 'Tlim', 'N·m', 'Mlim', 'N·m', 'Falim', 'N');
v = @(name) V(name).x;
for s = reshape(loads, 1, [])
    for f = reshape(fieldnames(units), 1, [])
        pair = s.(f{1});
        name = pair{1};
        if ~isKey(V, name) && strcmp(regexp(name, gbd.trace.symbolPattern(), 'match', 'once'), name)
            V(name) = struct('x', pair{2}(v), 'u', units.(f{1}));
        end
    end
end
end

function c = purpose(V, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = sprintf(gbd.ui.byLang(lang, ['Bu adım her milin en küçük dış çapını bulur. Milleri dişli kuvvetleri ve ' ...
    'pervanenin yükleri eğer, tork burar. Uygulama çapı küçük bir değerden başlatır ve %s mm adımlarla büyütür. Üç ' ...
    'koşulu da sağlayan ilk çapı seçer: mil yorulmamalı, limit yükte akmamalı ve bu yükün %s katında kopmamalı. ' ...
    'Millerin içi boştur, iç çap dış çapın %s katıdır.'], ['This step finds the smallest outer diameter of each ' ...
    'shaft. The gear forces and the loads of the propeller bend the shafts. The torque twists them. The app starts ' ...
    'from a small diameter and increases it in steps of %s mm. It takes the first one that meets three conditions. ' ...
    'The shaft must not fail by fatigue, must not yield at limit load and must not break at %s times that load. The ' ...
    'shafts are hollow. Their inner diameter is %s times the outer one.']), n('Δd_o'), ...
    n('k_ult'), n('d_i/d_o'));
end

function c = method(gear, lang)
item = @gbd.trace.guideItem;
moments = 'M_alt,prop = M_1P + m_p·g·a_p/1000,  M_lim,prop = n_z·m_p·g·a_p/1000 + M_gyro';
modules = 'W_b = π·(d_o⁴ − d_i⁴)/(32·d_o),  W_t = 2·W_b,  A = π·(d_o² − d_i²)/4';
stresses = 'σ_a = 1000·K_f·M/W_b,  σ_m = √((F_a/A)² + 3·(1000·K_fs·T/W_t)²)';
fatigue = 'n_f = 1/(σ_a/S_e + σ_m/S_ut) ≥ n_f,min';
limit = ['σ_lim = √((1000·M_lim/W_b + F_a,lim/A)² + 3·(1000·K_tr·T/W_t)²),  n_y = S_y/σ_lim ≥ 1,  n_u = ' ...
    'S_ut/(k_ult·σ_lim) ≥ 1'];
if strcmp(lang, 'tr')
    c = {
        item(['Pervane milinin en çok zorlanan yeri dış rulmandır. Pervane oradan a_p kadar dışarı taşar. Yorulmada ' ...
            'mili iki moment eğer: 1P momenti (M_1P) ve pervanenin ağırlığının momenti. 1P momenti, hava pervaneye ' ...
            'eğik gelince doğar ve pervanenin her turunda bir kez tekrarlanır. Limit yükte ağırlık n_z katına çıkar ' ...
            've jiroskopik moment (M_gyro) eklenir. m_p pervanenin kütlesidir.'], moments)
        item(['Yükün yönü değişmez ama mil döner. Bu yüzden milin yüzeyindeki her nokta her turda önce çekmeye, ' ...
            'sonra basmaya uğrar (genlik σ_a). Tork ve eksenel kuvvet sabittir, ortalama gerilmeyi (σ_m) bunlar ' ...
            'verir (von Mises). Omuz ve kama yuvası gibi yerlerde gerilme yığılır. Çentik katsayıları (K_f ve K_fs) ' ...
            'bunu yalnız yorulma hesabında dikkate alır (Budynas ve Nisbett, Shigley''s Mechanical Engineering ' ...
            'Design, 11. baskı, bölüm 6). W_b eğilmede kesit modülü · W_t burulmada kesit modülü · A kesit alanı.'], modules, stresses)
        item(['Yorulma sınırı (S_e), milin sonsuz çevrimde dayanabildiği gerilmedir. Çekme dayanımının (S_ut) ' ...
            'yarısından başlar ve en çok 700 MPa olur. Sonra milin gerçek durumu için azaltılır (Shigley, bölüm 6). ' ...
            'k_a yüzey · k_b boyut · k_e güvenilirlik.'], ['S_e = min(0,5·S_ut; 700)·k_a·k_b·k_e,  k_b = ' ...
            '1,24·d_o^(−0,107) (d_o ≤ 51 mm), 1,51·d_o^(−0,157) (d_o > 51 mm)'])
        item(['Yorulma emniyet katsayısı (n_f), genliği ve ortalama gerilmeyi birlikte değerlendirir (Goodman ' ...
            'doğrusu). Mil sonsuz ömür için boyutlandırılır.'], fatigue)
        item(['Limit yükte tork ve dişlilerin bütün yükleri K_tr katına çıkar. Pervane milinde limit moment ' ...
            '(M_lim,prop) kullanılır, itki aynı kalır. Mil bu yükte akmamalıdır (n_y). Yükün k_ult katında da ' ...
            'kopmamalıdır (n_u). S_y akma dayanımı · S_ut çekme dayanımı.'], limit)
        ['Uygulama aramaya küçük bir çaptan (d_o,0) başlar ve çapı küçük adımlarla (Δd_o) büyütür. Üç ' ...
         'koşulu sağlayan ilk çap seçilir. Çap d_o,max değerine ulaşırsa arama durur.']};
else
    c = {
        item(['The propeller shaft is loaded most at its outer bearing. The propeller overhangs it by a_p. In ' ...
            'fatigue two moments bend the shaft: the 1P moment (M_1P) and the moment of the propeller weight. The ' ...
            '1P moment arises when the air meets the propeller at an angle. It repeats once per propeller turn. At ' ...
            'limit load the weight counts n_z times. The gyroscopic moment (M_gyro) is added to it. m_p is the mass ' ...
            'of the propeller.'], moments)
        item(['The direction of the load stays the same, but the shaft turns. Every point on its surface is ' ...
            'therefore pulled and pressed once in each turn (amplitude σ_a). The torque and the axial force are ' ...
            'steady and give the mean stress (σ_m, von Mises). Stress concentrates at shoulders and keyways. Notch ' ...
            'factors (K_f and K_fs) cover this, in fatigue only. The method is that of Budynas and Nisbett ' ...
            '(Shigley''s Mechanical Engineering Design, 11th edition, chapter 6). W_b section modulus in bending · ' ...
            'W_t section modulus in torsion · A area of the section.'], modules, stresses)
        item(['The fatigue limit (S_e) is the stress the shaft stands for an unlimited number of cycles. It ' ...
            'starts from half the tensile strength (S_ut) and is at most 700 MPa. It is then reduced for the real ' ...
            'state of the shaft (Shigley, chapter 6). k_a surface · k_b size · k_e reliability.'], ['S_e = ' ...
            'min(0.5·S_ut, 700)·k_a·k_b·k_e,  k_b = 1.24·d_o^(−0.107) (d_o ≤ 51 mm), 1.51·d_o^(−0.157) (d_o > 51 mm)'])
        item(['The fatigue safety factor (n_f) judges the amplitude and the mean stress together (the Goodman ' ...
            'line). The shaft is sized for infinite life.'], fatigue)
        item(['At limit load the torque and all loads of the gears rise to K_tr times their values. The propeller ' ...
            'shaft takes its limit moment (M_lim,prop), and the thrust stays the same. The shaft must not yield at ' ...
            'this load (n_y). At k_ult times the load it must not break (n_u). S_y yield strength · S_ut tensile ' ...
            'strength.'], limit)
        ['The app starts from a small diameter (d_o,0) and raises it in small steps (Δd_o). It takes the first ' ...
         'diameter that meets the three conditions. If the diameter reaches d_o,max, the search stops.']};
end
c = reshape(c, 1, []);
if gear
    c = [gearMethod(lang), c(2:end)];
end
end

function c = gearMethod(lang)
% The items of the moments and the axial force of a propeller shaft that carries a gear
% (gbd.arch.layout.gearPropShaft), in place of those of a carrier-driven shaft.
item = @gbd.trace.guideItem;
sep = gbd.ui.byLang(lang, '; ', ', ');
alt = ['M_alt,prop = max(√(M_gear,1² + M_gear,2²) + (m_p·g·a_p/1000 + M_1P)/2' sep 'm_p·g·a_p/1000 + M_1P)'];
lim = ['M_lim,prop = max(K_tr·√(M_gear,1² + M_gear,2²) + (n_z·m_p·g·a_p/1000 + ' ...
    'M_gyro)/2' sep 'n_z·m_p·g·a_p/1000 + M_gyro)'];
axial = 'F_a,prop = F_thrust + F_a,gear,  F_a,lim,prop = F_thrust + K_tr·F_a,gear';
if strcmp(lang, 'tr')
    c = {
        item(['Pervane mili çarkı iki rulmanının tam ortasında taşır. Pervane dış rulmandan a_p kadar dışarı taşar. ' ...
            'Çarkın kuvvetleri mili iki düzlemde eğer (M_gear,1 ve M_gear,2), çarkın momenti ikisinin bileşkesidir. ' ...
            'Pervanenin momenti dış rulmanda tamdır, çarkta yarısıdır, iç rulmanda sıfırdır. İki momentin yönü ' ...
            'bilinmez, bu yüzden büyüklükleri toplanır. Gerçek moment bu toplamdan büyük olamaz. En büyük moment ' ...
            'çarkta ya da dış rulmandadır. m_p pervanenin kütlesidir.'], alt)
        item(['Limit yükte çarkın kuvvetleri K_tr katına, pervanenin ağırlığı n_z katına çıkar. Buna jiroskopik ' ...
            'moment (M_gyro) eklenir.'], lim)
        item(['İtki ile çarkın eksenel kuvveti (F_a,gear) aynı yönde alınır. En kötü durum budur. Limit yükte ' ...
            'çarkın kuvveti K_tr katına çıkar.'], axial)};
else
    c = {
        item(['The propeller shaft carries the gear midway between its two bearings. The propeller overhangs the ' ...
            'outer bearing by a_p. The forces of the gear bend the shaft in two planes (M_gear,1 and M_gear,2). The ' ...
            'moment of the gear is their resultant. The moment of the propeller is whole at the outer bearing. It ' ...
            'is half at the gear and zero at the inner bearing. The directions of the two moments are not known, so ' ...
            'their sizes are added. The real moment cannot be larger than this sum. The largest moment lies at the ' ...
            'gear or at the outer bearing. m_p is the mass of the propeller.'], alt)
        item(['At limit load the forces of the gear count K_tr times, the weight of the propeller n_z times. The ' ...
            'gyroscopic moment (M_gyro) is added.'], lim)
        item(['The thrust and the axial force of the gear (F_a,gear) are taken in the same direction. This is the ' ...
            'worst case. At limit load the force of the gear counts K_tr times.'], axial)};
end
c = reshape(c, 1, []);
end

function s = limitWords(in, lang)
% Which rule of the limit load applies to this propeller, and why (gbd.arch.layout.limitMoment).
[~, rule] = gbd.arch.layout.limitMoment(in);
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
if strcmp(rule, 'sum') && isfield(in, 'category')
    s = sprintf(gbd.ui.str('owndata_shafts_limit_cs25', lang), n(in.M_gyro), n(in.M_1P));
elseif strcmp(rule, 'sum')
    s = sprintf(gbd.ui.str('owndata_shafts_limit_sum', lang), gbd.ui.fmtShort(in.D_prop, lang), n(in.M_gyro), n(in.M_1P));
else
    s = sprintf(gbd.ui.str(['owndata_shafts_limit_' lower(rule)], lang), n(in.M_gyro), n(in.M_1P));
end
end

function d = design(loads, V, in, gear)
% The relations of the propeller shaft moments and of each shaft with its numbers.
own = {'M_1P + m_p·g·a_p/1000', @(v) v('M_1P') + v('m_p') * v('g') * v('a_p') / 1000};
half = '(m_p·g·a_p/1000 + M_1P)/2';
if gear
    own{1} = 'm_p·g·a_p/1000 + M_1P';
end
if isKey(V, 'M_shaft')                      % the shaft's published design moment, when it is larger
    own = {['max(' own{1} ', M_shaft)'], @(v) max(own{2}(v), v('M_shaft'))};
    half = [own{1} '/2'];
end
top = {'M_gyro', @(v) v('M_gyro')};         % the moment at limit load
[~, rule] = gbd.arch.layout.limitMoment(in);
if strcmp(rule, '1P')
    top = {'M_1P', @(v) v('M_1P')};
elseif strcmp(rule, 'sum')
    top = {'M_gyro + M_1P', @(v) v('M_gyro') + v('M_1P')};
end
d = {{'Pervane milinin momentleri.', 'Moments of the propeller shaft.', ...
    {'M_alt,prop', own{1}, own{2}}, ...
    {'M_lim,prop', ['n_z·m_p·g·a_p/1000 + ' top{1}], @(v) v('n_z') * v('m_p') * v('g') * v('a_p') / 1000 + top{2}(v)}}};
if gear
    d = {{'Pervane milinin momentleri: çarkta ya da dış rulmanda.', ...
        'Moments of the propeller shaft: at the gear or at the outer bearing.', ...
        {'M_alt,prop', ['max(√(M_gear,1² + M_gear,2²) + ' half ', ' own{1} ')'], @(v) gearMoment(v, 1, own{2}(v))}, ...
        {'M_lim,prop', ['max(K_tr·√(M_gear,1² + M_gear,2²) + (n_z·m_p·g·a_p/1000 + ' top{1} ')/2, ' ...
         'n_z·m_p·g·a_p/1000 + ' top{1} ')'], ...
         @(v) gearMoment(v, v('K_tr'), v('n_z') * v('m_p') * v('g') * v('a_p') / 1000 + top{2}(v))}}};
end
names = struct('in', {{'Giriş mili (in).', 'Input shaft (in).'}}, ...
    'mid', {{'Ara mil (mid).', 'Intermediate shaft (mid).'}}, ...
    'prop', {{'Pervane mili (prop).', 'Propeller shaft (prop).'}});
for s = loads
    x = s.name;
    if ~isKey(V, ['d_o,' x])
        continue
    end
    label = {[x '.'], [x '.']};
    if isfield(names, x)
        label = names.(x);
    end
    Wb = ['W_b,' x];  Wt = ['W_t,' x];  A = ['A_' x];  o = ['d_o,' x];  i = ['d_i,' x];
    if V(o).x <= 51
        kb = {['k_b,' x], ['1.24·' o '^(−0.107)'], @(v) 1.24 * v(o)^-0.107, '–'};
    else
        kb = {['k_b,' x], ['1.51·' o '^(−0.157)'], @(v) 1.51 * v(o)^-0.157, '–'};
    end
    [T, M, Fa, Tl, Ml, Fl] = deal(s.T, s.M, s.Fa, s.Tlim, s.Mlim, s.Falim);
    d{end + 1} = [label, { %#ok<AGROW>
        {Wb, ['π·(' o '⁴ − ' i '⁴)/(32·' o ')'], @(v) pi / 32 * (v(o)^4 - v(i)^4) / v(o), 'mm³'}, ...
        {Wt, ['2·' Wb], @(v) 2 * v(Wb), 'mm³'}, ...
        {A, ['π·(' o '² − ' i '²)/4'], @(v) pi / 4 * (v(o)^2 - v(i)^2), 'mm²'}, ...
        {['σ_a,' x], ['1000·K_f·' M{1} '/' Wb], @(v) 1000 * v('K_f') * M{2}(v) / v(Wb)}, ...
        {['σ_m,' x], ['√((' Fa{1} '/' A ')² + 3·(1000·K_fs·' T{1} '/' Wt ')²)'], ...
         @(v) sqrt((Fa{2}(v) / v(A))^2 + 3 * (1000 * v('K_fs') * T{2}(v) / v(Wt))^2)}, ...
        kb, ...
        {['S_e,' x], ['min(0.5·S_ut, 700)·k_a·k_b,' x '·k_e'], ...
         @(v) min(0.5 * v('S_ut'), 700) * v('k_a') * v(['k_b,' x]) * v('k_e')}, ...
        {['n_f,' x], ['1/(σ_a,' x '/S_e,' x ' + σ_m,' x '/S_ut)'], ...
         @(v) 1 / (v(['σ_a,' x]) / v(['S_e,' x]) + v(['σ_m,' x]) / v('S_ut'))}, ...
        {['σ_lim,' x], ['√((1000·' Ml{1} '/' Wb ' + ' Fl{1} '/' A ')² + 3·(1000·' Tl{1} '/' Wt ')²)'], ...
         @(v) sqrt((1000 * Ml{2}(v) / v(Wb) + Fl{2}(v) / v(A))^2 + 3 * (1000 * Tl{2}(v) / v(Wt))^2)}, ...
        {['n_y,' x], ['S_y/σ_lim,' x], @(v) v('S_y') / v(['σ_lim,' x])}, ...
        {['n_u,' x], ['S_ut/(k_ult·σ_lim,' x ')'], @(v) v('S_ut') / (v('k_ult') * v(['σ_lim,' x]))}}];
end
end

function c = meaning(V, checks, names, in, lang)
n = @(x) gbd.ui.fmt(x, lang);
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if startsWith(q, 'n_f')
        how = gbd.ui.byLang(lang, ['Bu, yorulma emniyet katsayısıdır. Gerilmeler yaklaşık çapın küpüyle azalır, bu ' ...
            'yüzden bir adım kalın bir mil katsayıyı belirgin büyütür. Daha küçük bir çentik katsayısı (K_f) ve ' ...
            'daha küçük bir moment de onu büyütür.'], ['This is the fatigue safety factor. The stresses fall ' ...
            'roughly with the cube of the diameter, so a shaft one step thicker raises the factor clearly. A ' ...
            'smaller notch factor (K_f) and a smaller moment raise it too.']);
    else
        how = gbd.ui.byLang(lang, ['Bu, limit yükteki emniyet katsayısıdır. Daha kalın bir mil onu büyütür. Daha ' ...
            'küçük limit yükler de büyütür (K_tr ve M_gyro).'], ['This is the safety factor at limit load. A ' ...
            'thicker shaft raises it. Smaller limit loads raise it too (K_tr and M_gyro).']);
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, 'Sınırına en yakın kontrol %s (pay %%%s). %s', ...
        'The check closest to its limit is %s (margin %s %%). %s'), q, pct, how);
end
d0 = V('d_o,0').x;
step = V('Δd_o').x;
names = reshape(names, 1, []);
for j = 1:numel(names)
    x = names{j};
    if ~isKey(V, ['d_o,' x])
        continue
    end
    d = V(['d_o,' x]).x;
    start = d0(min(1 + strcmp(x, 'prop'), numel(d0)));
    if ownSize(x, in)                       % made larger for another condition (gbd.size.shafts)
        c{end + 1} = sprintf(gbd.ui.str('size_shaft_step', lang), shaftName(x, lang), n(d), n(V(['d_i,' x]).x), ['d_o,' x], ['d_i,' x]); %#ok<AGROW>
    elseif d <= start
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s %s mm çapındadır (d_o,%s). Bu, aramanın başladığı en küçük ' ...
            'çaptır ve mil bu çapta bile yeterlidir. Yani çapı dayanımı değil, aramanın başlangıcı belirler.'], ['%s ' ...
            'has a diameter of %s mm (d_o,%s). This is the smallest diameter, where the search starts, and the ' ...
            'shaft is sufficient even with it. So the start of the search sets the diameter, not the strength.']), ...
            shaftName(x, lang), n(d), x); %#ok<AGROW>
    else
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s %s mm çapındadır (d_o,%s). Bir adım küçüğü (%s mm) ' ...
            'koşullardan en az birini sağlamaz.'], ['%s has a diameter of %s mm (d_o,%s). The next smaller step (%s ' ...
            'mm) fails at least one condition.']), shaftName(x, lang), n(d), x, n(d - step)); %#ok<AGROW>
    end
end
end

function tf = ownSize(x, in)
% Whether the app has given the shaft of the tag x its diameters itself (in.sized).
keys = struct('in', {{'inp', 'quill'}}, 'mid', {{'mid', 'idler', 'inter'}}, 'prop', {{'prop'}});
tf = isfield(in, 'sized') && isfield(keys, x) && any(isfield(in.sized, keys.(x)));
end

function c = next(in, lang)
c = gbd.ui.byLang(lang, {
    'layout.bearings (Rulmanlar): ana rulmanların deliği milin dış çapıdır (d_o). DN değeri de bu çaptan bulunur.'
    'layout.critical (Kritik devirler): çaplar (d_o ve d_i) millerin rijitliğini ve kütlesini belirler.'
    'mass (Kütle dökümü): millerin, pervane flanşının ve ana rulmanların kütlesi bu çaplardan bulunur.'}, {
    ['layout.bearings (Bearings): the bore of the main bearings is the outer diameter of the shaft (d_o). Their DN ' ...
        'value also follows from it.']
    'layout.critical (Critical speeds): the diameters (d_o and d_i) set the stiffness and the mass of the shafts.'
    ['mass (Mass breakdown): the masses of the shafts, the propeller flange and the main bearings follow from ' ...
    'these diameters.']});
c = reshape(c, 1, []);
if isfield(in, 'size_step') && in.size_step     % the app has looked beyond the strength (gbd.size.entry)
    c = [c(1:2), {['layout.sizes (' gbd.ui.str('size_title', lang) '): ' gbd.ui.str('size_from_strength', lang)]}, c(3)];
end
end

function c = fitRule(rims, lang)
% The rule of a gear on its shaft (gbd.arch.layout.gearFit), when the architecture gives
% the rims of its gears; none otherwise.
c = cell(1, 0);
if ~isempty(rims)
    c = {gbd.ui.str('fit_rule', lang)};
end
end

function c = integralPinions(rims, lang)
% One text for each gear of rims that fits only as an integral pinion (gbd.arch.layout.
% gearFit: 0 <= s_R < 1.2 h_t), with its rim, its bound, its root circle and its shaft.
c = cell(1, 0);
n = @(x) gbd.ui.fmt(x, lang);
for r = reshape(rims, 1, [])
    if r.integral
        c{end + 1} = sprintf(gbd.ui.str('fit_integral', lang), ['s_R,' r.name], n(r.s_R), n(r.s_min), ...
            ['d_f,' r.name], n(r.d_f), ['d_o,' r.shaft], n(r.d_o)); %#ok<AGROW>
    end
end
end

function M = gearMoment(v, k, Mp)
% The largest moment of a propeller shaft that carries a gear: at the gear, k times the
% resultant of the gear's moments with half the propeller's moment Mp at the outer
% bearing added by magnitude (the worst direction); or Mp there.
M = max(k * hypot(v('M_gear,1'), v('M_gear,2')) + Mp / 2, Mp);
end

function c = assumptions(V, gear, lang)
n = @(name) gbd.ui.fmt(V(name).x, lang);
c = {
    gbd.ui.byLang(lang, ['Yorulma, Goodman doğrusuyla ve Marin katsayılarıyla hesaplanır. Bu yöntem DIN 743 ' ...
        'yönteminden belirgin biçimde daha kalın mil verir.'], ['Fatigue is calculated with the Goodman line and ' ...
        'the Marin factors. This method gives clearly thicker shafts than that of DIN 743.'])
    gbd.ui.byLang(lang, ['Çaplar bu adımda yalnız dayanıma göre bulunur. Milin eğimi, sehimi ve yörünge dönmesi ' ...
        '(whirl) burada kontrol edilmez. O delikte bir rulmanın yükü taşıyıp taşımadığına da bakılmaz.'], ['In this ' ...
        'step the diameters follow from strength alone. The slope, the deflection and the whirl of the shaft are ' ...
        'not checked here. Nor is it checked whether a bearing of that bore carries the load.'])
    gbd.ui.byLang(lang, ['Tork sabit alınır, titreşen bir burulma yükü yoktur. Mil dönerken yalnız eğilme gerilmesi ' ...
        'yön değiştirir.'], ['The torque is taken as steady, there is no alternating torsion. As the shaft turns, ' ...
        'only the bending stress reverses.'])
    sprintf(gbd.ui.byLang(lang, ['Her kesit için aynı çentik katsayıları kullanılır (K_f = %s ve K_fs = %s). ' ...
        'Eksenel kuvvetin gerilmesi çentik katsayısıyla çarpılmaz. Omuzlar, kama yuvaları, kamalı bölümler ve sıkı ' ...
        'geçmeler bu adımda ayrı ayrı kontrol edilmez.'], ['The same notch factors are used for every section (K_f ' ...
        '= %s and K_fs = %s). The stress of the axial force is not multiplied by a notch factor. Shoulders, ' ...
        'keyways, splines and interference fits are not checked one by one in this step.']), n('K_f'), n('K_fs'))
    sprintf(gbd.ui.byLang(lang, ['Rulmanlar ve gövde rijit alınır. Pervane milinde rulmanlar arası mesafe L_p = %s ' ...
        'mm, konsol boyu a_p = %s mm. Konsol boyu, milin son rulmandan dışarı taşan boyudur. İkisi de isteğe bağlı ' ...
        'girdidir. Boş bırakılan değer, tasarımın kendi rulman ve flanş ölçülerinden hesaplanır.'], ['The bearings ' ...
        'and the housing are taken as rigid. On the propeller shaft the bearing span is L_p = %s mm, the overhang ' ...
        'a_p = %s mm. The overhang is the length of the shaft beyond its last bearing. Both are optional inputs. A ' ...
        'value left empty follows from the bearing and flange sizes of the design itself.']), n('L_p'), n('a_p'))
    gbd.trace.guideItem(sprintf(gbd.ui.byLang(lang, ['Uçak dönerken pervane mile bir jiroskopik moment uygular: ' ...
        'M_gyro = %s N·m. Hesabı AMC 23.371 verir (EASA CS-23, Amendment 4). Üç ve daha çok palli pervanede ' ...
        'aşağıdaki değer kullanılır. İki palli pervanede moment en çok bunun iki katıdır (2·I_p·ω·Ω). I_p ' ...
        'pervanenin kutupsal atalet momenti · ω pervanenin açısal hızı · Ω uçağın dönme hızı. CS 23.371(a)(2), ' ...
        'uçağın aynı anda 2,5 rad/s ile saptığını ve 1,0 rad/s ile yunusladığını varsayar.'], ...
        ['When the aircraft turns, the propeller puts a gyroscopic moment on its shaft: M_gyro = %s N·m. AMC 23.371 ' ...
            'gives the calculation (EASA CS-23, Amendment 4). For a propeller of three or more blades the value ' ...
            'below is used. For a two-bladed one the moment is at most twice that (2·I_p·ω·Ω). I_p polar moment of ' ...
            'inertia of the propeller · ω its angular speed · Ω turning rate of the aircraft. CS 23.371(a)(2) ' ...
            'assumes that the aircraft yaws at 2.5 rad/s and pitches at 1.0 rad/s at the same time.']), ...
        n('M_gyro')), gbd.ui.byLang(lang, 'M_gyro = I_p·ω·Ω,  Ω = √(2,5² + 1,0²) rad/s', ['M_gyro = I_p·ω·Ω,  Ω = ' ...
            '√(2.5² + 1.0²) rad/s']))};
c = reshape(c, 1, []);
if gear
    c{end + 1} = gbd.ui.byLang(lang, ['Pinyonun pervane ekseninin üstünde mi, altında mı, yanında mı durduğu girdi ' ...
        'değildir. 1P momentinin yönü de girdi değildir. Bu yüzden pervanenin ve çarkın yükleri her kesitte ' ...
        'büyüklükleriyle toplanır. Bu, yönden bağımsız bir üst sınırdır. Gerçek yönler bilinseydi toplam daha küçük ' ...
        'çıkabilirdi. Helisin yönü de bilinmez, bu yüzden çarkın eksenel kuvvetinin momenti radyal kuvvetinkine hep ' ...
        'eklenir.'], ['Whether the pinion stands above, below or beside the propeller axis is not an input. Nor is ' ...
        'the direction of the 1P moment. The loads of the propeller and of the gear are therefore added by size at ' ...
        'every section. This is an upper bound that does not depend on the direction. With the real directions the ' ...
        'sum could be smaller. The hand of the helix is not known either. The moment of the axial force of the gear ' ...
        'is therefore always added to that of the radial force.']);
end
end

function s = shaftName(x, lang)
% The shaft x of the rows in words, at the start of a sentence.
switch x
    case 'in'
        s = gbd.ui.byLang(lang, 'Giriş mili', 'The input shaft');
    case 'mid'
        s = gbd.ui.byLang(lang, 'Ara mil', 'The intermediate shaft');
    case 'prop'
        s = gbd.ui.byLang(lang, 'Pervane mili', 'The propeller shaft');
    otherwise
        s = sprintf(gbd.ui.byLang(lang, 'Mil %s', 'Shaft %s'), x);
end
end
