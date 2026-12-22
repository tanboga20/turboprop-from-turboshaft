function c = gearAssumptions(V, in, lang, kind, names)
%GEARASSUMPTIONS The fixed assumptions of the rating of a gear stage, as its guide states them.
%   c = gearAssumptions(V, in, lang, kind, names) is a cell row of texts in lang ('tr' or
%   'en'), the numbers in its format, for a stage of kind 'parallel' or 'planetary' whose
%   rows V holds (gbd.trace.guideValues) and which was rated with the legacy-form inputs
%   in. names names the stage's rows: v its pitch line speed (v_1, v_sp), m its module
%   (m_n, m) and, for a parallel stage, n the speed of its pinion and z1, z2 its tooth
%   counts (n_out, z_1, z_2), from which the load cycles of an event follow. In turn:
%     - K_v and K_Hα fixed: about accuracy grade 4 of ISO 1328-1 with designed tip relief;
%       the resonance ratio not computed;
%     - K_Hβ fixed: a verified contact pattern, or crowning with a helix correction (a
%       parallel stage); a helix correction for the torsion of the sun, a near-ideal
%       contact pattern and a pin tilt of a few µm (a planetary stage); its limit K_Hβ,lim
%       of each mesh;
%     - f_ZCa (a parallel stage): modifications designed with a 3-D load analysis
%       (ISO 6336-2:2019, Table 3, first row);
%     - K_A on T_design for the loads outside the mission, K_γ of level 3 (a floating sun
%       and a flexible ring rim), the gears rated for 10^10 cycles;
%     - Z_L·Z_v·Z_R lumped; the selection is sensitive to it;
%     - the root model: DIN 3990-3 method C type, ISO 53 A basic rack, x = 0, no notch;
%       Z_W = 1 (both flanks surface-hardened) and Z_X = 1 (ISO 6336-2:2019, clause 14);
%       Y_δrelT = Y_RrelT = Y_X = 1, valid for a root roughness of about Rz 10 µm and a
%       module up to 5 mm (above it Y_X < 1, ISO 6336-3:2019, Table 5: about 3 %
%       optimistic at 8 mm);
%       the specific sliding at the root not limited (ζ > 3 accepted); the material
%       conditions of the grade (gbd.arch.gearSteels); the ring as a rack with a rim of at
%       least 3.5 modules and Z_B = 1 of the planet in the internal mesh;
%     - Y_NT,st (and the ring's Y_NT,st,ring) hold up to 10^3 cycles, Z_NT,st up to
%       10^5, while one LD-01 event (20 s) gives each gear of this stage its load cycles:
%       n·20/60 for the pinion and n·z_1/z_2·20/60 for the gear; N·(n_s − n_c)·20/60
%       for the sun, n_p,rel·20/60 for the planet and N·n_c·20/60 for the ring; above
%       10^3 cycles the static root check is optimistic, Z_NT,st still holds. A planetary
%       stage's cycles read its own rows N, n_s, n_c and n_p,rel: one it does not find (a
%       renamed or tagged row) is error gbd:arch:cycles; a parallel stage's read the rows
%       n, z1 and z2 of names, which its architecture gives as lead rows, and without them
%       the sentence of the cycles is left out;
%     - scuffing, micropitting and flank fracture not rated, the pitch line speed limit
%       not a lubrication check, the torques lossless;
%     - a planetary stage: the ring cut with a full addendum, its tip below the root
%       form circle of the planet, the planet's start of active profile not checked;
%       the post gap g_post,min a rule of the earlier project, not of a standard: the
%       sizing skips each module with a smaller gap (legacy size_stage2), so more or
%       larger planets need a larger, heavier module, and a set no module passes is
%       removed;
%     - the grade of the gear steel and the limits it gives.

tr = strcmp(lang, 'tr');
n = @(x) gbd.ui.fmt(x, lang);
x = @(name) V(name).x;
planetary = strcmp(kind, 'planetary');
grade = steelGrade(in);
c = cell(1, 0);

% K_v, K_Hα
if tr
    tail = 'kademenin rezonans oranı hesaplanmaz.';
    if planetary
        tail = 'planet kademesinin rezonans oranı denetlenmez.';
    end
    c{end + 1} = sprintf(['K_v = %s ve K_Hα = %s sabit değerlerdir: dişlilerin yaklaşık ISO 1328-1 ' ...
        '4. hassasiyet sınıfında, tasarlanmış diş başı düzeltmesiyle (tip relief) üretildiği varsayılır (ISO ' ...
        '6336-1 yöntem B bu değerleri ancak böyle bir dişlide verir); %s'], n(in.f.Kv), n(in.f.KHa), tail);
else
    tail = 'the resonance ratio of the stage is not computed.';
    if planetary
        tail = 'the resonance ratio of the planetary stage is not checked.';
    end
    c{end + 1} = sprintf(['K_v = %s and K_Hα = %s are fixed values: the gears are assumed to be made ' ...
        'to about accuracy grade 4 of ISO 1328-1 with designed tip relief (ISO 6336-1 method B ' ...
        'gives these values only for such gears); %s'], n(in.f.Kv), n(in.f.KHa), tail);
end

% K_Hβ and its limit
if planetary
    lim = {'K_Hβ,lim,sp', 'K_Hβ,lim,pr'};
else
    lim = {'K_Hβ,lim'};
end
lim = lim(cellfun(@(k) isKey(V, k), lim));
vals = strjoin(cellfun(@(k) n(x(k)), lim, 'UniformOutput', false), gbd.ui.byLang(lang, ' ve ', ' and '));
if planetary && tr
    s = sprintf(['K_Hβ = %s sabit bir değerdir: güneşin burulmasına göre tasarlanmış bir helis (diş ' ...
        'yönü) düzeltmesi, ideale yakın bir temas izi ve birkaç µm''lik pim eğikliği varsayar.'], n(in.f.KHb));
elseif planetary
    s = sprintf(['K_Hβ = %s is a fixed value: it assumes a helix (lead) correction designed for the ' ...
        'torsion of the sun, a near-ideal contact pattern and a pin tilt of a few µm.'], n(in.f.KHb));
elseif tr
    s = sprintf(['K_Hβ = %s sabit bir değerdir: doğrulanmış bir temas izi ya da bombe ile helis ' ...
        '(diş yönü) düzeltmesi varsayar.'], n(in.f.KHb));
else
    s = sprintf(['K_Hβ = %s is a fixed value: it assumes a verified contact pattern, or crowning ' ...
        'with a helix (lead) correction.'], n(in.f.KHb));
end
if isscalar(lim) && tr
    s = sprintf(['%s S_H''yi tam S_H,min''e indiren K_Hβ değeri %s satırındadır (%s); gerçek K_Hβ ' ...
        'bunun altında kalmalıdır.'], s, lim{1}, vals);
elseif isscalar(lim)
    s = sprintf(['%s The K_Hβ that brings S_H down to S_H,min is the row %s (%s); the real K_Hβ must ' ...
        'stay below it.'], s, lim{1}, vals);
elseif ~isempty(lim) && tr
    s = sprintf(['%s Her kavramada S_H''yi tam S_H,min''e indiren K_Hβ değerleri %s satırlarındadır (%s); ' ...
        'gerçek K_Hβ bunların altında kalmalıdır.'], s, strjoin(lim, ' ve '), vals);
elseif ~isempty(lim)
    s = sprintf(['%s The K_Hβ values that bring S_H of each mesh down to S_H,min are the rows %s (%s); ' ...
        'the real K_Hβ must stay below them.'], s, strjoin(lim, ' and '), vals);
end
c{end + 1} = s;

% f_ZCa
if ~planetary && isKey(V, 'f_ZCa')
    if tr
        s = sprintf(['f_ZCa = %s: kademenin profil ve diş yönü düzeltmelerinin 3B yük dağılımı ' ...
            'hesabıyla tasarlandığı varsayılır (ISO 6336-2:2019 Tablo 3, ilk satır).'], n(x('f_ZCa')));
    else
        s = sprintf(['f_ZCa = %s: the profile and lead modifications of the stage are assumed to be ' ...
            'designed with a 3-D load distribution analysis (ISO 6336-2:2019, Table 3, first row).'], ...
            n(x('f_ZCa')));
    end
    if isKey(V, 'ε_β') && x('ε_β') == 0
        s = [s gbd.ui.byLang(lang, ' Düz dişlide (ε_β = 0) etkisizdir: Z_B ve Z_D tek çift temas noktalarından gelir.', ...
            ' It has no effect on a spur stage (ε_β = 0): Z_B and Z_D come from the points of single pair contact.')];
    end
    c{end + 1} = s;
end

% K_A, K_γ, life
if tr
    s = sprintf(['K_A = %s tasarım torku T_design''a uygulanır: görev profili dışındaki yükler için bir ' ...
        'paydır (dişlilere görev profili uygulanmaz). Dişliler 10¹⁰ çevrime göre hesaplanır: Z_NT = ' ...
        '%s; Y_NT = %s.'], n(in.f.KA), n(in.f.ZNT), n(in.f.YNT));
else
    s = sprintf(['K_A = %s is applied to the design torque T_design: a margin for the loads outside the ' ...
        'mission (the mission profile is not applied to the gears). The gears are rated for 10¹⁰ ' ...
        'cycles: Z_NT = %s, Y_NT = %s.'], n(in.f.KA), n(in.f.ZNT), n(in.f.YNT));
end
if planetary && isKey(V, 'K_γ')
    s = [s sprintf(gbd.ui.byLang(lang, ' K_γ = %s (AGMA 6123-C16 Tablo 7, seviye 3) yüzer bir güneş ve esnek bir çember jantı ister.', ...
        ' K_γ = %s (AGMA 6123-C16 Table 7, level 3) requires a floating sun and a flexible ring rim.'), n(x('K_γ')))];
end
c{end + 1} = s;

% Z_L Z_v Z_R
c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Z_L·Z_v·Z_R = Z_LvR = %s toplu bir kabuldür: yağdan, çevre hızından ve ' ...
    'yanak pürüzlülüğünden hesaplanmaz; seçilen tasarım bu değere duyarlıdır.'], ...
    ['Z_L·Z_v·Z_R = Z_LvR = %s is one lumped assumption: it is not computed from the oil, the pitch ' ...
    'line speed and the flank roughness; the selected design is sensitive to it.']), n(in.f.ZLvR));

% the root model and the material
m = names.m;
module = '';
if isKey(V, m)
    module = sprintf(gbd.ui.byLang(lang, '; bu kademede %s = %s mm', '; %s = %s mm in this stage'), m, n(x(m)));
end
core = '';
if strcmp(grade, 'MQ')
    core = gbd.ui.byLang(lang, ' (çekirdek sertliği en az 30 HRC)', ' (a core hardness of at least 30 HRC)');
end
if tr
    s = sprintf(['Diş dibi modeli DIN 3990-3 yöntem C türünden, yükün diş ucuna geldiği bir modeldir ' ...
        '(Y_FS·Y_ε): ISO 53 A temel kremayeri (h_aP = 1·%s; h_fP = 1,25·%s; ρ_fP = 0,38·%s), profil ' ...
        'kaydırması yok (x = 0), taşlama çentiği yok. Z_W = 1 (iki yanak da yüzeyi sertleştirilmiş, iş ' ...
        'sertleşmesi yok) ve Z_X = 1 (ISO 6336-2:2019, madde 14) alınır. Y_δrelT = Y_RrelT = Y_X = 1, ' ...
        'diş dibi pürüzlülüğü yaklaşık Rz 10 µm ve modül en çok 5 mm iken geçerlidir: 5 mm''nin üstünde ' ...
        'Y_X 1''in altına düşer (8 mm''de 0,97; ISO 6336-3:2019, Tablo 5) ve diş dibi hesabı yaklaşık %%3 ' ...
        'iyimser kalır%s. Diş ' ...
        'dibindeki özgül kayma ζ sınırlanmaz: ζ > 3 olan tasarımlar da kabul edilir. Malzeme koşulları ' ...
        'ISO 6336-5''in sementasyon çeliği (Eh) %s sınıfınınkidir%s.'], m, m, m, module, grade, core);
    if planetary
        s = [s ' Çember kremayere yakın bir dişli olarak (z = 400) ve en az 3,5 modüllük bir jantla ' ...
            'hesaplanır; iç kavramada planetin Z_B''si 1 alınır.'];
    end
else
    s = sprintf(['The root model is of the DIN 3990-3 method C type, with the load at the tooth tip ' ...
        '(Y_FS·Y_ε): the ISO 53 A basic rack (h_aP = 1·%s, h_fP = 1.25·%s, ρ_fP = 0.38·%s), no ' ...
        'profile shift (x = 0), no grinding notch. Z_W = 1 (both flanks surface-hardened, no work ' ...
        'hardening) and Z_X = 1 (ISO 6336-2:2019, clause 14) are taken. Y_δrelT = Y_RrelT = Y_X = 1 hold ' ...
        'for a root roughness of about Rz 10 µm and a module up to 5 mm: above 5 mm Y_X falls below 1 ' ...
        '(0.97 at 8 mm, ISO 6336-3:2019, Table 5) and the root rating is optimistic by about 3 %%%s. The specific ' ...
        'sliding at the root ζ is not limited: designs with ζ > 3 are accepted. The material ' ...
        'conditions are those of grade %s of case-carburised steel (Eh) in ISO 6336-5%s.'], m, m, m, ...
        module, grade, core);
    if planetary
        s = [s ' The ring is taken as a gear close to a rack (z = 400) with a rim of at least 3.5 ' ...
            'modules; the planet takes Z_B = 1 in the internal mesh.'];
    end
end
c{end + 1} = s;

% the static check against the cycles of one LD-01 event
[cyc, rule, most] = eventCycles(V, kind, names, lang);
ring = '';
if planetary
    ring = sprintf(gbd.ui.byLang(lang, ' (ve çemberin Y_NT,st,ring = %s)', ' (and the ring''s Y_NT,st,ring = %s)'), ...
        n(in.ring_YNT_static));
end
static = sprintf(gbd.ui.byLang(lang, ['Statik kontroldeki Y_NT,st = %s%s en çok 10³ çevrimde geçerlidir, ' ...
    'Z_NT,st = %s ise 10⁵ çevrime kadar.'], ['The static check''s Y_NT,st = %s%s holds up to 10³ cycles, ' ...
    'Z_NT,st = %s up to 10⁵.']), n(in.YNT_static), ring, n(in.ZNT_static));
if ~isempty(cyc)
    static = [static sprintf(gbd.ui.byLang(lang, ' Bir LD-01 olayı (20 s) bu kademede %s çevrimdir (%s).', ...
        ' One LD-01 event (20 s) is %s in this stage (%s).'), cyc, rule)];
    if most > 1e3
        static = [static gbd.ui.byLang(lang, [' Statik diş dibi kontrolü Y_NT,st değerini geçerli olduğu çevrimlerin ' ...
            'ötesinde kullanır, yani iyimserdir; Z_NT,st ise bu çevrimlerde geçerlidir.'], [' So the static ' ...
            'root check uses Y_NT,st beyond the cycles it holds for and is optimistic; Z_NT,st holds for these ' ...
            'cycles.'])];
    end
end
c{end + 1} = static;

% what is not rated
v = '';
if isKey(V, names.v)
    v = sprintf(gbd.ui.byLang(lang, '; bu kademede %s = %s m/s', '; %s = %s m/s in this stage'), names.v, n(x(names.v)));
end
c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Yenme (scuffing), mikro çukurlaşma ve yanak kırılması hesaplanmaz. ' ...
    'Çevre hızı yüksek olduğunda (74–94 m/s mertebesinde%s) yenme belirleyici olabilir; çevre hızı ' ...
    'sınırı bir yağlama denetimi değildir. Torklar kayıpsızdır (verim 1).'], ...
    ['Scuffing, micropitting and flank fracture are not rated. At a high pitch line speed (of the ' ...
    'order of 74–94 m/s%s) scuffing can govern; the pitch line speed limit is not a lubrication check. ' ...
    'The torques are lossless (efficiency 1).']), v);

% the ring addendum and the post gap
if planetary
    c{end + 1} = gbd.ui.byLang(lang, ['Çember tam diş başı yüksekliğiyle (diş başı çapı d_r − 2·m) kesilir; ' ...
        'diş başı planetin diş dibi form dairesinin altına, diş dibi yuvarlatmasına iner ve planetin aktif ' ...
        'profil başlangıcı denetlenmez; ayrıntılı tasarım çember diş başını kısaltır (önceki projede 0,1·m).'], ...
        ['The ring is cut with a full addendum (tip diameter d_r − 2·m); its tip reaches below the root ' ...
        'form circle of the planet, into its fillet, and the planet''s start of active profile is not ' ...
        'checked; the detail design shortens the ring addendum (by 0.1·m in the earlier project).']);
    if isKey(V, 'g_post,min')
        c{end + 1} = sprintf(gbd.ui.byLang(lang, ['En küçük direk boşluğu g_post,min = %s mm önceki projenin ' ...
            'kendi kuralıdır, bir standarttan gelmez: komşu planetlerin diş başları arasında taşıyıcı ' ...
            'direğine yer bırakır. N büyüdükçe sin(π/N) küçülür ve modül cinsinden boşluk daralır; ' ...
            'boyutlandırma, boşluğun bu değerin altında kaldığı her modülü atlar. Bu yüzden daha çok ya da ' ...
            'daha büyük planetli bir takım daha büyük, daha ağır bir modül ister ve listenin hiçbir modülü ' ...
            'geçmezse elenir; seçilen tasarım ona duyarlıdır.'], ...
            ['The smallest post gap g_post,min = %s mm is a rule of the earlier project, not of a ' ...
            'standard: it leaves room for the carrier post between the tips of neighbouring planets. As N ' ...
            'grows, sin(π/N) falls and the gap in modules shrinks; the sizing skips every module at which the ' ...
            'gap is below this value. So a set with more or larger planets needs a larger, heavier module and ' ...
            'is removed when no module of the list passes; the selected design is sensitive to it.']), ...
            n(x('g_post,min')));
    end
end

% the gear steel
if ~isempty(grade)
    if planetary
        who = gbd.ui.byLang(lang, 'güneş ve planetler bu değerleri alır; nitrürlenmiş çember kendi değerlerini (σ_Hlim,ring, σ_Flim,ring) korur', ...
            'the sun and the planets take these values; the nitrided ring keeps its own (σ_Hlim,ring, σ_Flim,ring)');
    else
        who = gbd.ui.byLang(lang, 'kademenin iki dişlisi bu değerleri alır', 'both gears of the stage take these values');
    end
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Dişli çeliği seçimi malzemenin kalite sınıfını belirler: σ_Hlim = %s ve ' ...
        'σ_Flim = %s MPa (sementasyon çeliği, ISO 6336-5:2016, %s sınıfı); %s.'], ...
        ['The gear steel choice sets the quality grade of the material: σ_Hlim = %s and σ_Flim = %s MPa ' ...
        '(case-carburised steel, ISO 6336-5:2016, grade %s); %s.']), n(in.f.sHlim1), n(in.f.sFlim1), grade, who);
end
end

function [s, rule, most] = eventCycles(V, kind, names, lang)
% The load cycles of each gear of the stage in one LD-01 event of 20 s, as a text, the
% relation of each gear that gives them, and the most of them. A planetary stage's own
% row it does not find is error gbd:arch:cycles; a parallel stage without the lead rows
% of its speed and teeth gives '' (and 0).
s = '';
rule = '';
most = 0;
x = @(name) V(name).x;
n = @(c) gbd.ui.fmt(round(c), lang);
t = 20 / 60;                                % minutes of one event
if strcmp(kind, 'planetary')
    needRows(V, {'N', 'n_s', 'n_c', 'n_p,rel'});
    N = x('N');
    c = [N * (x('n_s') - x('n_c')), x('n_p,rel'), N * x('n_c')] * t;
    s = sprintf(gbd.ui.byLang(lang, 'güneşte %s, planette %s, çemberde %s', ...
        '%s load cycles of the sun, %s of the planet and %s of the ring'), n(c(1)), n(c(2)), n(c(3)));
    rule = gbd.ui.byLang(lang, 'güneşte N·(n_s − n_c)·20/60, planette n_p,rel·20/60, çemberde N·n_c·20/60', ...
        'the sun N·(n_s − n_c)·20/60, the planet n_p,rel·20/60, the ring N·n_c·20/60');
    most = max(c);
else
    if ~all(isfield(names, {'n', 'z1', 'z2'})) || ~all(isKey(V, {names.n, names.z1, names.z2}))
        return                              % the architecture gives no speed or tooth rows
    end
    c = x(names.n) * [1, x(names.z1) / x(names.z2)] * t;
    most = max(c);
    s = sprintf(gbd.ui.byLang(lang, 'pinyonda %s, çarkta %s', '%s load cycles of the pinion and %s of the gear'), ...
        n(c(1)), n(c(2)));
    rule = sprintf(gbd.ui.byLang(lang, 'pinyonda %s·20/60, çarkta %s·%s/%s·20/60', ...
        'the pinion %s·20/60, the gear %s·%s/%s·20/60'), names.n, names.n, names.z1, names.z2);
end
end

function needRows(V, rows)
% Error gbd:arch:cycles naming the rows of rows V does not hold.
missing = rows(~isKey(V, rows));
if ~isempty(missing)
    error('gbd:arch:cycles', 'The load cycles of the stage need the rows %s.', strjoin(missing, ', '));
end
end
