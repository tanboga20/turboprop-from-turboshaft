function c = gearAssumptions(V, in, lang, kind, names, life)
%GEARASSUMPTIONS The fixed assumptions of the rating of a gear stage, as its guide states them.
%   c = gearAssumptions(V, in, lang, kind, names, life) is a cell row of texts in lang ('tr' or
%   'en'), the numbers in its format, for a stage of kind 'parallel' or 'planetary' whose
%   rows V holds (gbd.trace.guideValues) and which was rated with the legacy-form inputs
%   in and the life factors life (gbd.arch.stage.gearLife). names names the stage's rows: v its
%   pitch line speed (v_1, v_sp), m its module
%   (m_n, m) and, for a parallel stage, n the speed of its pinion and z1, z2 its tooth
%   counts (n_out, z_1, z_2), from which the load cycles of an event follow. In turn:
%     - K_v and K_Hα fixed: about accuracy grade 4 of ISO 1328-1 with designed tip relief;
%       the resonance ratio not computed;
%     - K_Hβ fixed: a verified contact pattern, or crowning with a helix correction (a
%       parallel stage); a helix correction for the torsion of the sun, a near-ideal
%       contact pattern and a small pin tilt (a planetary stage); its limit K_Hβ,lim
%       of each mesh;
%     - f_ZCa (a parallel stage): modifications designed with a 3-D load analysis
%       (ISO 6336-2:2019, Table 3, first row);
%     - K_A on T_design for the loads outside the mission, which holds nominal torques; the
%       gears rated over the mission, K_v and K_Hβ the same in all its steps, with the
%       share of the damage its step of the highest torque does, or without a mission for
%       10^10 cycles of T_design; K_γ, an assumption of the app for three planets, of level
%       3 of the table for more (a floating sun and a flexible ring rim);
%     - Z_L·Z_v·Z_R lumped; the selection is sensitive to it;
%     - the tooth: ISO 53 A basic rack, x = 0, no notch; the ring as a rack with a rim of
%       at least 3.5 modules and Z_B = 1 of the planet in the internal mesh;
%     - Z_W = 1 (both flanks surface-hardened) and Z_X = 1 (ISO 6336-2:2019, clause 14);
%       Y_δrelT = Y_RrelT = Y_X = 1, valid for a root roughness of about Rz 10 µm and a
%       module up to 5 mm (above it Y_X < 1, ISO 6336-3:2019, Table 5: about 3 %
%       optimistic at 8 mm); the specific sliding at the root not limited (ζ > 3 accepted);
%     - Y_NT,st (and the ring's Y_NT,st,ring) hold up to 10^3 cycles, Z_NT,st up to
%       10^5, while one event of short-time torque (20 s, LD-01) gives each gear of this
%       stage its load cycles:
%       n·20/60 for the pinion and n·z_1/z_2·20/60 for the gear; N·(n_s − n_c)·20/60
%       for the sun, n_p,rel·20/60 for the planet and N·n_c·20/60 for the ring; above
%       10^3 cycles the static root check is optimistic, Z_NT,st still holds. A planetary
%       stage's cycles read its own rows N, n_s, n_c and n_p,rel: one it does not find (a
%       renamed or tagged row) is error gbd:arch:cycles; a parallel stage's read the rows
%       n, z1 and z2 of names, which its architecture gives as lead rows, and without them
%       the sentence of the cycles is left out;
%     - scuffing, micropitting and flank fracture not rated in the step, the pitch line
%       speed limit not a lubrication check, the torques lossless;
%     - a planetary stage: the ring sized with a full addendum, whose tip can reach the
%       root fillet of the planet; the ring that is made has a shorter tip
%       (gbd.calc.planetary.ringTip, gbd.cad.plan.planetaryParts);
%       the post gap g_post,min a rule of the app, not of a standard: the
%       sizing skips each module with a smaller gap (legacy size_stage2), so more or
%       larger planets need a larger, heavier module, and a set no module passes is
%       removed;
%     - the grade of the gear steel (gbd.arch.gearSteels), its material conditions and the
%       limits it gives.

n = @(x) gbd.ui.fmt(x, lang);
x = @(name) V(name).x;
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
planetary = strcmp(kind, 'planetary');
grade = steelGrade(in);
c = cell(1, 0);

% K_v, K_Hα
c{end + 1} = sprintf(say(['Titreşim katsayısı K_v = %s ve dişler arası yük dağılımı katsayısı K_Hα = %s sabit ' ...
    'alınır. Bu değerler ancak çok hassas dişlilerde doğrudur (ISO 6336-1, yöntem B). Uygulama bu yüzden yaklaşık ' ...
    '4. hassasiyet sınıfı (ISO 1328-1:2013) ve tasarlanmış bir diş başı düzeltmesi varsayar. Kademenin rezonans ' ...
    'oranı bu adımda hesaplanmaz.'], ['The vibration factor K_v = %s and the load distribution factor between teeth ' ...
    'K_Hα = %s are fixed. These values are right only for very accurate gears (ISO 6336-1, method B). The app ' ...
    'therefore assumes about accuracy grade 4 (ISO 1328-1:2013) and a designed tip relief. The resonance ratio of the ' ...
    'stage is not calculated in this step.']), n(in.f.Kv), n(in.f.KHa));

% K_Hβ and its limit
if planetary
    lim = {'K_Hβ,lim,sp', 'K_Hβ,lim,pr'};
    s = say(['Genişlik boyunca yük dağılımı katsayısı K_Hβ = %s sabit alınır. Bu değer iyi bir temas varsayar. ' ...
        'Güneş dişlinin burulması, diş boyunca verilen bir helis düzeltmesiyle karşılanır. Temas izi ideale ' ...
        'yakındır. Pimin eğikliği de küçük sayılır.'], ...
        ['The load distribution factor across the width is fixed at K_Hβ = %s. This value assumes good contact. A ' ...
        'helix correction along the teeth makes up for the torsion of the sun. The contact pattern is near-ideal, ' ...
        'and the tilt of the pin is taken as small.']);
else
    lim = {'K_Hβ,lim'};
    s = say(['Genişlik boyunca yük dağılımı katsayısı K_Hβ = %s sabit alınır. Bu değer, temas izinin doğrulandığını ' ...
        'ya da dişlere bombe ve helis düzeltmesi verildiğini varsayar.'], ['The load distribution factor across the ' ...
        'width is fixed at K_Hβ = %s. This value assumes a verified contact pattern, or crowning with a helix ' ...
        'correction.']);
end
if in.f.KHb ~= rgb_inputs().f.KHb           % the factor of a chosen design
    s = gbd.ui.str('goal_stage_KHb', lang);
end
s = sprintf(s, n(in.f.KHb));
lim = lim(cellfun(@(k) isKey(V, k), lim));
vals = cellfun(@(k) sprintf('%s = %s', k, n(x(k))), lim, 'UniformOutput', false);
if ~isempty(lim)
    s = [s ' ' sprintf(say('Gerçek değer şu sınırın altında kalmalıdır: %s.', ['The real value must stay below this ' ...
        'limit: %s.']), ...
        strjoin(vals, say(' ve ', ' and ')))];
end
c{end + 1} = s;

% f_ZCa
if ~planetary && isKey(V, 'f_ZCa')
    s = sprintf(say(['Düzeltme katsayısı f_ZCa = %s alınır. Bu, dişlerin profil ve helis düzeltmelerinin üç boyutlu ' ...
        'bir yük dağılımı hesabıyla tasarlandığını varsayar (ISO 6336-2:2019, Tablo 3, ilk satır).'], ['The ' ...
        'modification factor is f_ZCa = %s. This assumes that the profile and helix modifications of the teeth are ' ...
        'designed with a three-dimensional load distribution analysis (ISO 6336-2:2019, Table 3, first row).']), n(x('f_ZCa')));
    if isKey(V, 'ε_β') && x('ε_β') == 0
        s = [s say([' Düz dişlide (ε_β = 0) bu katsayının etkisi yoktur. Z_B ve Z_D, tek diş çiftinin temas ' ...
            'noktalarından bulunur.'], [' For a spur gear (ε_β = 0) this factor has no effect. Z_B and Z_D come ' ...
            'from the points of single pair contact.'])];
    end
    c{end + 1} = s;
end

% K_A, the life and what the steps of a mission leave out, K_γ
if strcmp(life.basis, 'mission')
    c{end + 1} = sprintf(gbd.ui.str('gearlife_ka_mission', lang), n(in.f.KA), n(life.hours));
    c{end + 1} = sprintf(gbd.ui.str('gearlife_steps', lang), share(life, in, 'flank', lang), share(life, in, 'root', lang));
else
    c{end + 1} = sprintf(gbd.ui.str('gearlife_ka_full', lang), n(in.f.KA), n(in.f.ZNT), n(in.f.YNT));
end
if planetary && isKey(V, 'K_γ')
    if isKey(V, 'N') && x('N') == 3
        c{end + 1} = sprintf(gbd.ui.str('gearlife_sharing_3', lang), n(x('K_γ')));
    else
        c{end + 1} = sprintf(say(['Yük paylaşımı katsayısı K_γ = %s, yüzer bir güneş dişli ve esnek bir halka jantı ' ...
            'gerektirir (AGMA 6123-C16, Tablo 7, seviye 3).'], ['The load sharing factor K_γ = %s requires a floating ' ...
            'sun and a flexible ring rim (AGMA 6123-C16, Table 7, level 3).']), n(x('K_γ')));
    end
end

% Z_L Z_v Z_R
c{end + 1} = sprintf(say(['Yağ, hız ve pürüzlülük katsayısı Z_LvR = %s tek bir varsayımdır (Z_L·Z_v·Z_R). Yağdan, ' ...
    'çevre hızından ve yüzey pürüzlülüğünden hesaplanmaz. Seçilen tasarım bu değere duyarlıdır.'], ['The lubricant, ' ...
    'speed and roughness factor Z_LvR = %s is one single assumption (Z_L·Z_v·Z_R). It is not calculated from the ' ...
    'oil, the pitch line speed and the surface roughness. The selected design is sensitive to this value.']), n(in.f.ZLvR));

% the tooth
m = names.m;
s = sprintf(say(['Dişlerin biçimi ISO 53 A temel kremayerinden gelir (h_aP = 1·%s, h_fP = 1,25·%s ve ρ_fP = ' ...
    '0,38·%s). Profil kaydırması (x = 0) ve taşlama çentiği yoktur.'], ['The tooth shape is that of the ISO 53 A ' ...
    'basic rack (h_aP = 1·%s, h_fP = 1.25·%s, ρ_fP = 0.38·%s). There is no profile shift (x = 0) and no grinding ' ...
    'notch.']), m, m, m);
if planetary
    s = [s say([' Halka, kremayere yakın bir dişli gibi (z = 400) ve en az 3,5 modül kalınlığında bir jantla ' ...
        'hesaplanır. İçten kavramada planetin Z_B katsayısı 1 alınır.'], [' The ring is rated as a gear close to a ' ...
        'rack (z = 400) with a rim of at least 3.5 modules. In the internal mesh the planet takes Z_B = 1.'])];
end
c{end + 1} = s;

% Z_W, Z_X, the relative factors of the root
s = say(['Temas hesabında sertlik ve boyut katsayıları 1 alınır (Z_W ve Z_X; ISO 6336-2:2019, madde 14). İki ' ...
    'dişlinin yanakları da sertleştirilmiştir. Diş dibinde çentik duyarlılığı, yüzey ve boyut katsayıları da 1 ' ...
    'alınır (Y_δrelT, Y_RrelT ve Y_X). Bu, diş dibi pürüzlülüğü yaklaşık Rz 10 µm ve modül en çok 5 mm iken ' ...
    'doğrudur. Daha büyük modülde Y_X küçülür, 8 mm modülde 0,97 olur (ISO 6336-3:2019, Tablo 5). Diş dibi hesabı o ' ...
    'zaman yaklaşık %3 iyimserdir.'], ['The hardness and size factors of the contact rating are 1 (Z_W and Z_X; ISO ' ...
    '6336-2:2019, clause 14). Both flanks are surface-hardened. At the root the notch sensitivity, surface and size ' ...
    'factors are 1 too (Y_δrelT, Y_RrelT and Y_X). This holds for a root roughness of about Rz 10 µm and a module ' ...
    'up to 5 mm. With a larger module Y_X falls, to 0.97 at 8 mm (ISO 6336-3:2019, Table 5). The root rating is ' ...
    'then optimistic by about 3 %.']);
if isKey(V, m)
    s = [s sprintf(say(' Bu kademenin modülü %s mm.', ' The module of this stage is %s mm.'), n(x(m)))];
end
c{end + 1} = [s say(' Diş dibindeki özgül kayma sınırlanmaz, büyüklüğü 3 değerini aşan tasarımlara da izin verilir (|ζ| > 3).', ...
    ' The specific sliding at the root is not limited, designs in which its size exceeds 3 are allowed too (|ζ| > 3).')];

% the static check against the cycles of one event of short-time torque
[cyc, rule, most] = eventCycles(V, kind, names, lang);
ring = '';
if planetary
    ring = sprintf(say(' (halkada Y_NT,st,ring = %s)', ' (for the ring Y_NT,st,ring = %s)'), n(in.ring_YNT_static));
end
static = sprintf(say(['Statik kontrolün ömür katsayıları belli bir çevrim sayısına kadar geçerlidir. Diş dibinde ' ...
    'Y_NT,st = %s%s en çok 10³ çevrim için, temasta Z_NT,st = %s en çok 10⁵ çevrim için geçerlidir.'], ['The life ' ...
    'factors of the static check hold only up to a certain number of cycles. At the root Y_NT,st = %s%s holds up to ' ...
    '10³ cycles, in contact Z_NT,st = %s up to 10⁵ cycles.']), n(in.YNT_static), ring, n(in.ZNT_static));
if ~isempty(cyc)
    static = [static sprintf(say(' 20 saniyelik bir aşırı torkta çevrim sayısı %s olur (%s).', ...
        ' In an overtorque of 20 seconds there are %s (%s).'), cyc, rule)];
    if most > 1e3
        static = [static say([' Bu, diş dibi katsayısının geçerli olduğu sayıdan fazladır. Diş dibinin statik ' ...
            'kontrolü bu yüzden iyimserdir. Temas katsayısı bu çevrimlerde geçerlidir.'], [' This is more than the ' ...
            'root factor holds for. The static check of the root is therefore optimistic. The contact factor holds ' ...
            'for these cycles.'])];
    end
end
if planetary
    static = [static sprintf(say(' Halkanın temas katsayısı Z_NT,st,ring = %s alınır.', ...
        ' The contact factor of the ring is taken as Z_NT,st,ring = %s.'), n(in.ring_ZNT_static))];
end
c{end + 1} = static;

% what is not rated
v = '';
if isKey(V, names.v)
    v = sprintf(say(' Bu kademede çevre hızı %s m/s.', ' The pitch line speed of this stage is %s m/s.'), n(x(names.v)));
end
c{end + 1} = [say(['Yenme (scuffing), mikro çukurlaşma ve yanak kırılması bu adımda hesaplanmaz. Çevre hızı ' ...
    'yüksekse dişlileri yenme sınırlayabilir.'], ['Scuffing, micropitting and flank fracture are not calculated in ' ...
    'this step. At a high pitch line speed scuffing can become the limit of the gears.']) v ...
    say([' Çevre hızı sınırı bir yağlama kontrolü değildir. Torklarda kayıp hesaba katılmaz (verim 1).'], [' The ' ...
    'pitch line speed limit is not a lubrication check. The torques leave out the losses (efficiency 1).'])];

% the ring addendum and the post gap
if planetary
    c{end + 1} = say(['Bu adım halka dişliyi tam diş başı yüksekliğiyle hesaplar (diş ucu çapı d_r − 2·m). Bu ' ...
        'yükseklikte halkanın diş ucu, planetin diş dibi yuvarlatmasına değebilir. Bu adım bunu kontrol etmez. ' ...
        'Yapılacak halkanın diş ucu bu yüzden kısaltılır. “Parça modelleri” sayfası kısaltılmış ucu kullanır.'], ['This ' ...
        'step rates the ring with a full addendum (tip diameter d_r − 2·m). At this height the tip of the ring can ' ...
        'touch the root fillet of the planet. This step does not check it. The ring that is made therefore has a ' ...
        'shorter tip. The page “Part models” uses the shortened tip.']);
    if isKey(V, 'g_post,min')
        c{end + 1} = sprintf(say(['Taşıyıcı direğine en az %s mm boşluk bırakılır (g_post,min). Bu değer ' ...
            'uygulamanın seçimidir, bir standarttan gelmez. Planet sayısı ya da planetlerin çapı artınca boşluk ' ...
            'daralır. O zaman daha büyük ve daha ağır bir modül gerekir. Listedeki hiçbir modül yetmezse bu diş ' ...
            'sayıları çıkarılır. Seçilen tasarım bu değere duyarlıdır.'], ['At least %s mm are left for the carrier ' ...
            'post (g_post,min). This value is a choice of the app, not of a standard. With more or larger planets ' ...
            'the gap shrinks. A larger and heavier module is then needed. If no module of the list is enough, these ' ...
            'tooth counts are dropped. The selected design is sensitive to this value.']), n(x('g_post,min')));
    end
end

% the gear steel
if ~isempty(grade)
    core = '';
    if strcmp(grade, 'MQ')
        core = say(' Çekirdek sertliği en az 30 HRC olmalıdır.', ' The core hardness must be at least 30 HRC.');
    end
    if planetary
        who = say(['Güneş ve planetler bu değerleri alır. Nitrürlenmiş halkanın kendi değerleri vardır (σ_Hlim,ring ' ...
            've σ_Flim,ring).'], ['The sun and the planets take these values. The nitrided ring has its own ' ...
            '(σ_Hlim,ring and σ_Flim,ring).']);
    else
        who = say('Kademenin iki dişlisi de bu değerleri alır.', 'Both gears of the stage take these values.');
    end
    other = gbd.arch.gearSteels();
    other = other(~strcmp({other.grade}, grade));
    more = arrayfun(@(g) sprintf(say(' %s sınıfında aynı değerler %s ve %s MPa olur.', ...
        ' For grade %s the same values are %s and %s MPa.'), g.grade, n(g.sHlim), n(g.sFlim)), ...
        reshape(other, 1, []), 'UniformOutput', false);
    c{end + 1} = [sprintf(say(['Dişli çeliği girdisi, sementasyon çeliğinin kalite sınıfını seçer (ISO ' ...
        '6336-5:2016). %s sınıfında yanak dayanımı σ_Hlim = %s MPa, eğilme dayanımı σ_Flim = %s MPa olur.'], ['The ' ...
        'gear steel input selects the quality grade of the case-carburised steel (ISO 6336-5:2016). For grade %s ' ...
        'the flank strength is σ_Hlim = %s MPa and the bending strength σ_Flim = %s MPa.']), grade, n(in.f.sHlim1), n(in.f.sFlim1)) core ' ' ...
            '' who more{:}];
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
    s = sprintf(gbd.ui.byLang(lang, 'güneşte %s, planette %s, halkada %s', ...
        '%s load cycles of the sun, %s of the planet and %s of the ring'), n(c(1)), n(c(2)), n(c(3)));
    rule = gbd.ui.byLang(lang, 'güneşte N·(n_s − n_c)·20/60, planette n_p,rel·20/60, halkada N·n_c·20/60', ...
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

function s = share(life, in, part, lang)
% The share of the damage of the mission that its step of the highest torque does on the
% flank or at the root, the smallest one of the gears, rounded down, in percent.
[t, T] = deal(in.mission(:, 1), in.mission(:, 2));
[Z, a] = deal(life.Z, sqrt(T));
if strcmp(part, 'root')
    [Z, a] = deal(life.Y, T);
end
y = 1;
for k = 1:numel(Z)
    d = t ./ gbd.std.iso6336.lifeCycles(Z(k) * a, part, life.steel{k});
    y = min(y, sum(d(T == max(T(t > 0)))) / sum(d));
end
s = sprintf(gbd.ui.byLang(lang, '%%%s', '%s %%'), gbd.ui.fmt(floor(1000 * y) / 10, lang));
end

function needRows(V, rows)
% Error gbd:arch:cycles naming the rows of rows V does not hold.
missing = rows(~isKey(V, rows));
if ~isempty(missing)
    error('gbd:arch:cycles', 'The load cycles of the stage need the rows %s.', strjoin(missing, ', '));
end
end
