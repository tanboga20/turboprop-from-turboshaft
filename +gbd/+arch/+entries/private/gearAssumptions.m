function c = gearAssumptions(V, in, lang, kind, speed)
%GEARASSUMPTIONS The fixed assumptions of the rating of a gear stage, as its guide states them.
%   c = gearAssumptions(V, in, lang, kind, speed) is a cell row of texts in lang ('tr' or
%   'en'), the numbers in its format, for a stage of kind 'parallel' or 'planetary' whose
%   rows V holds (gbd.trace.guideValues) and which was rated with the legacy-form inputs
%   in. speed names the stage's pitch line speed row (v_1, v_sp). In turn:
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
%       the material conditions of the grade (gbd.arch.gearSteels); the ring as a rack
%       with a rim of at least 3.5 modules and Z_B = 1 of the planet in the internal mesh;
%     - the static life factors hold up to 10^3 cycles, while one LD-01 event (20 s) is
%       n·20/60 cycles of each gear of this stage;
%     - scuffing, micropitting and flank fracture not rated, the pitch line speed limit
%       no lubrication check, the torques lossless;
%     - a planetary stage: the ring cut with a full addendum, its start of active profile
%       not checked;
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
        '4. hassasiyet sınıfında, tasarlanmış diş başı rahatlatmasıyla üretildiği varsayılır (ISO ' ...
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
vals = strjoin(cellfun(@(k) n(x(k)), lim, 'UniformOutput', false), byLang(lang, ' ve ', ' and '));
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
        s = [s byLang(lang, ' Düz dişlide (ε_β = 0) etkisizdir: Z_B ve Z_D tek çift temas noktalarından gelir.', ...
            ' It has no effect on a spur stage (ε_β = 0): Z_B and Z_D come from the points of single pair contact.')];
    end
    c{end + 1} = s;
end

% K_A, K_γ, life
if tr
    s = sprintf(['K_A = %s tasarım torku T_design''a uygulanır: görev profili dışındaki yükler için bir ' ...
        'paydır (dişlilere görev profili uygulanmaz). Dişliler 10¹⁰ çevrimde derecelendirilir: Z_NT = ' ...
        '%s, Y_NT = %s.'], n(in.f.KA), n(in.f.ZNT), n(in.f.YNT));
else
    s = sprintf(['K_A = %s is applied to the design torque T_design: a margin for the loads outside the ' ...
        'mission (the mission profile is not applied to the gears). The gears are rated for 10¹⁰ ' ...
        'cycles: Z_NT = %s, Y_NT = %s.'], n(in.f.KA), n(in.f.ZNT), n(in.f.YNT));
end
if planetary && isKey(V, 'K_γ')
    s = [s sprintf(byLang(lang, ' K_γ = %s (AGMA 6123-C16 Tablo 7, seviye 3) yüzer bir güneş ve esnek bir çember jantı ister.', ...
        ' K_γ = %s (AGMA 6123-C16 Table 7, level 3) requires a floating sun and a flexible ring rim.'), n(x('K_γ')))];
end
c{end + 1} = s;

% Z_L Z_v Z_R
c{end + 1} = sprintf(byLang(lang, ['Z_L·Z_v·Z_R = Z_LvR = %s toplu bir kabuldür: yağdan, çevre hızından ve ' ...
    'yanak pürüzlülüğünden hesaplanmaz; seçilen tasarım bu değere duyarlıdır.'], ...
    ['Z_L·Z_v·Z_R = Z_LvR = %s is one lumped assumption: it is not computed from the oil, the pitch ' ...
    'line speed and the flank roughness; the selected design is sensitive to it.']), n(in.f.ZLvR));

% the root model and the material
core = '';
if strcmp(grade, 'MQ')
    core = byLang(lang, ' (çekirdek sertliği en az 30 HRC)', ' (a core hardness of at least 30 HRC)');
end
if tr
    s = sprintf(['Diş dibi modeli DIN 3990-3 yöntem C türünden, yükün diş ucuna geldiği bir modeldir ' ...
        '(Y_FS·Y_ε): ISO 53 A temel kremayeri (h_aP = 1·m_n, h_fP = 1,25·m_n, ρ_fP = 0,38·m_n), profil ' ...
        'kaydırması yok (x = 0), taşlama çentiği yok. Malzeme koşulları ISO 6336-5''in sementasyon ' ...
        'çeliği (Eh) %s sınıfınınkidir%s.'], grade, core);
    if planetary
        s = [s ' Çember kremayere yakın bir dişli olarak (z = 400) ve en az 3,5 modüllük bir jantla ' ...
            'hesaplanır; iç kavramada planetin Z_B''si 1 alınır.'];
    end
else
    s = sprintf(['The root model is of the DIN 3990-3 method C type, with the load at the tooth tip ' ...
        '(Y_FS·Y_ε): the ISO 53 A basic rack (h_aP = 1·m_n, h_fP = 1.25·m_n, ρ_fP = 0.38·m_n), no ' ...
        'profile shift (x = 0), no grinding notch. The material conditions are those of grade %s of ' ...
        'case-carburised steel (Eh) in ISO 6336-5%s.'], grade, core);
    if planetary
        s = [s ' The ring is taken as a gear close to a rack (z = 400) with a rim of at least 3.5 ' ...
            'modules; the planet takes Z_B = 1 in the internal mesh.'];
    end
end
c{end + 1} = s;

% the static check against the cycles of one LD-01 event
cyc = eventCycles(V, kind, lang);
if ~isempty(cyc)
    c{end + 1} = sprintf(byLang(lang, ['Statik kontroldeki Y_NT,st = %s (Z_NT,st = %s) en çok 10³ çevrime ' ...
        'kadar geçerlidir; oysa bir LD-01 olayı (20 s) bu kademede %s çevrimdir (n·20/60).'], ...
        ['The static check''s Y_NT,st = %s (Z_NT,st = %s) holds up to 10³ cycles, while one LD-01 ' ...
        'event (20 s) is %s in this stage (n·20/60).']), n(in.YNT_static), n(in.ZNT_static), cyc);
end

% what is not rated
v = '';
if isKey(V, speed)
    v = sprintf(byLang(lang, '; bu kademede %s = %s m/s', '; %s = %s m/s in this stage'), speed, n(x(speed)));
end
c{end + 1} = sprintf(byLang(lang, ['Yenme (scuffing), mikro çukurlaşma ve yanak kırılması derecelendirilmez. ' ...
    'Çevre hızı yüksek olduğunda (74–94 m/s mertebesinde%s) yenme belirleyici olabilir; çevre hızı ' ...
    'sınırı bir yağlama denetimi değildir. Torklar kayıpsızdır (verim 1).'], ...
    ['Scuffing, micropitting and flank fracture are not rated. At a high pitch line speed (of the ' ...
    'order of 74–94 m/s%s) scuffing can govern; the pitch line speed limit is no lubrication check. ' ...
    'The torques are lossless (efficiency 1).']), v);

% the ring addendum
if planetary
    c{end + 1} = byLang(lang, ['Çember tam diş başı yüksekliğiyle (diş başı çapı d_r − 2·m) kesilir ve aktif ' ...
        'profil başlangıcı denetlenmez: planetin diş başıyla girişim yapabilir; ayrıntılı tasarım ' ...
        'çember diş başını kısaltır (önceki projede 0,1·m_n).'], ...
        ['The ring is cut with a full addendum (tip diameter d_r − 2·m) and its start of active profile ' ...
        'is not checked: it may interfere with the planet tip; the detail design shortens the ring ' ...
        'addendum (by 0.1·m_n in the earlier project).']);
end

% the gear steel
if ~isempty(grade)
    if planetary
        who = byLang(lang, 'güneş ve planetler bu değerleri alır; nitrürlenmiş çember kendi değerlerini (σ_Hlim,ring, σ_Flim,ring) korur', ...
            'the sun and the planets take these values; the nitrided ring keeps its own (σ_Hlim,ring, σ_Flim,ring)');
    else
        who = byLang(lang, 'kademenin iki dişlisi bu değerleri alır', 'both gears of the stage take these values');
    end
    c{end + 1} = sprintf(byLang(lang, ['Dişli çeliği seçimi malzemenin kalite sınıfını belirler: σ_Hlim = %s ve ' ...
        'σ_Flim = %s MPa (sementasyon çeliği, ISO 6336-5:2016, %s sınıfı); %s.'], ...
        ['The gear steel choice sets the quality grade of the material: σ_Hlim = %s and σ_Flim = %s MPa ' ...
        '(case-carburised steel, ISO 6336-5:2016, grade %s); %s.']), n(in.f.sHlim1), n(in.f.sFlim1), grade, who);
end
end

function s = eventCycles(V, kind, lang)
% The load cycles of each gear of the stage in one LD-01 event of 20 s, as a text; ''
% when the rows of the speeds are missing.
s = '';
x = @(name) V(name).x;
n = @(c) gbd.ui.fmt(round(c), lang);
t = 20 / 60;                                % minutes of one event
if strcmp(kind, 'planetary')
    if ~all(isKey(V, {'N', 'n_s', 'n_c', 'n_p,rel'}))
        return
    end
    N = x('N');
    c = [N * (x('n_s') - x('n_c')), x('n_p,rel'), N * x('n_c')] * t;
    s = sprintf(byLang(lang, 'güneşte %s, planette %s, çemberde %s', '%s load cycles of the sun, %s of the planet and %s of the ring'), ...
        n(c(1)), n(c(2)), n(c(3)));
else
    if ~all(isKey(V, {'n_out', 'z_1', 'z_2'}))
        return
    end
    c = x('n_out') * [1, x('z_1') / x('z_2')] * t;
    s = sprintf(byLang(lang, 'pinyonda %s, çarkta %s', '%s load cycles of the pinion and %s of the gear'), n(c(1)), n(c(2)));
end
end
