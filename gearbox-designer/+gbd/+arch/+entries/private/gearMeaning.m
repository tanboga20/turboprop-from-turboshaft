function c = gearMeaning(V, checks, in, lang, module, floor, torque)
%GEARMEANING What the result of a gear stage means, as its guide says it.
%   c = gearMeaning(V, checks, in, lang, module, floor, torque) is a cell row of texts in
%   lang ('tr' or 'en') for a stage entry whose rows V holds (gbd.trace.guideValues) and
%   whose checks are checks: each check against its limit with its margin and the units
%   of its rows (gbd.trace.guideChecks); the check that governs and what moves it, a
%   static check named with the stage's torque symbol torque (T_design, T_s); for each
%   mesh the limit K_Hβ,lim of its face load factor against the K_Hβ used; the module the stage
%   takes (module = {name, value}) against the list in.modules, every smaller module
%   failing a criterion; and, when floor is true, that the search ranges set the size of
%   the stage (stageNotes).
%   module = {name, value, below, stage} gives, for a planetary stage, the next smaller
%   module the post gap allows sized at the stage's torque and speed
%   (gbd.arch.entries.smallerModule: m, gears_ok, gear and bearing; [] when there is
%   none) and the stage (planetaryStage: tag, its number as the rows of the entries two
%   planetary stages share carry it, '' for none, and output, false for a carrier that
%   drives a further stage). When the gears pass at that module, the planet bearing sets
%   the module: the texts say so with the bearing's reading, by the stage's row
%   (L_10,mis,1 for a stage with a number), and with the levers of the criterion that
%   fails there, its life (the load rating C, its load and n_p,rel) or its static safety
%   (the static load rating C_0 and its static load), the speed of the carrier among
%   them only for a carrier that is not the output, and for its life whether a wider
%   face lengthens it there, a wider face raising the centrifugal load too (said for a
%   carrier that is not the output, and wherever it shortens the life); they name the
%   governing gear check as the gear check nearest its limit. When the gears fail there
%   and the gear check furthest below its limit is not the check nearest its limit at the
%   stage's module, the texts name it beside that one. The levers of a plain planet
%   bearing are those of its film, mean pressure or temperature (plainMoves).

n = @(x) gbd.ui.fmt(x, lang);
below = [];
if numel(module) > 2
    below = module{3};
end
stage = struct('tag', '', 'output', true);
if numel(module) > 3
    stage = module{4};
end
bearing = ~isempty(below) && below.gears_ok;   % the planet bearing sets the module
q = '';
[c, k, margin] = gbd.trace.guideChecks(checks, lang, {}, 'Units', V);
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if bearing
        head = sprintf(gbd.ui.byLang(lang, 'Sınırına en yakın dişli kontrolü %s (pay %%%s).', ...
            'The gear check closest to its limit is %s (margin %s %%).'), q, pct);
    else
        head = sprintf(gbd.ui.byLang(lang, 'Sınırına en yakın kontrol %s (pay %%%s).', ...
            'The check closest to its limit is %s (margin %s %%).'), q, pct);
    end
    if endsWith(q, ',st')
        head = [head sprintf(gbd.ui.byLang(lang, ' Bu, kısa süreli torktaki (K_tr·%s) statik kontroldür.', ...
            ' This is the static check at the short-time torque (K_tr·%s).'), torque)];
    end
    c{end + 1} = [head ' ' moves(q, lang)];
end
for lim = {'K_Hβ,lim', 'K_Hβ,lim,sp', 'K_Hβ,lim,pr'}
    if isKey(V, lim{1}) && isKey(V, 'K_Hβ')
        y = V(lim{1}).x;
        s = V('K_Hβ').x;
        S_H = ['S_H' regexprep(lim{1}, '^K_Hβ,lim', '')];
        if y < s
            c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Yükün genişlik boyunca dağılımı için K_Hβ = %s varsayılır. ' ...
                '%s ise yalnız %s = %s değerine kadar yeterli olur.'], ['The spread of the load across the width is ' ...
                'assumed as K_Hβ = %s. But %s is sufficient only up to %s = %s.']), n(s), S_H, lim{1}, n(y)); %#ok<AGROW>
        else
            c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Yükün genişlik boyunca dağılımı için K_Hβ = %s varsayılır. ' ...
                'Gerçek değer %s = %s değerine kadar çıkarsa %s yine yeterli olur (pay %%%s).'], ['The spread of ' ...
                'the load across the width is assumed as K_Hβ = %s. If the real value rises to %s = %s, %s is still ' ...
                'sufficient (margin %s %%).']), n(s), lim{1}, n(y), S_H, ...
                gbd.ui.fmt(100 * (y / s - 1), lang, 'Significant', 2)); %#ok<AGROW>
        end
    end
end
[name, m] = module{1:2};
if isfield(in, 'chosen')                    % the module of a chosen design
    [~, ~, c{end + 1}] = chosenStage(in, lang, {name, m}, '', true, '');
    return
end
smaller = in.modules(in.modules < m);
if bearing
    r = below.bearing;
    hours = strcmp(r.unit, 'h');
    unit = '';
    if ~strcmp(r.unit, '–')
        unit = [' ' r.unit];
    end
    % the value rounded away from its limit, as the criterion fails (as gbd.arch.select.causes)
    [away, back, rel] = deal('down', 'up', '<');
    if strcmp(r.op, '<=')
        [away, back, rel] = deal('up', 'down', '>');
    end
    if hours
        value = gbd.ui.fmt(r.value, lang, 'Decimals', 0, 'Round', away);
    else
        value = gbd.ui.fmt(r.value, lang, 'Round', away);
    end
    symbol = r.name;
    if ~isempty(stage.tag)
        symbol = [r.name ',' stage.tag];
    end
    reading = sprintf('%s = %s%s %s %s%s', symbol, value, unit, rel, gbd.ui.fmt(r.limit, lang, 'Round', back), unit);
    plain = gbd.arch.stage.isPlain(in);
    if plain
        how = plainMoves(r.name, lang);
    else
        how = levers(r.name, stage, lang, below, in);
    end
    c{end + 1} = [sprintf(gbd.ui.byLang(lang, ['Bütün koşulları sağlayan ilk modül %s = %s mm. Planet boşluğunun ' ...
        'izin verdiği en yakın küçük modül %s mm. Onunla dişliler yeterlidir ama planet rulmanı yetmez (%s). Bu ' ...
        'kademenin modülünü planet rulmanı belirler (layout.bearings).'], ['The first module that meets every ' ...
        'condition is %s = %s mm. The nearest smaller module the planet gap allows is %s mm. With it the gears are ' ...
        'sufficient, but the planet bearing is not (%s). The planet bearing sets the module of this stage ' ...
        '(layout.bearings).']), name, n(m), ...
        n(below.m), reading) ' ' how];
    if plain
        c{end} = gbd.arch.entries.plainWords(c{end});
    end
elseif isempty(smaller)
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Kademenin modülü %s = %s mm, listedeki en küçük modüldür. Kademe ' ...
        'bütün koşulları bununla sağlar. Listede daha küçüğü yoktur.'], ['The module of the stage, %s = %s mm, is ' ...
        'the smallest of the list. The stage meets every condition with it. The list holds no smaller one.']), name, n(m));
else
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['Bütün koşulları sağlayan ilk modül %s = %s mm. Listedeki daha küçük ' ...
        'modüller en az bir koşulu sağlamaz (en yakını %s mm).'], ['The first module that meets every condition is ' ...
        '%s = %s mm. The smaller modules of the list fail at least one of them (the nearest is %s mm).']), ...
        name, n(m), n(smaller(end)));
    if ~isempty(below) && ~isempty(below.gear) && ~isempty(q) && ~strcmp(below.gear.name, q)
        c{end} = [c{end} ' ' failing(below, q, m, lang)];
    end
end
if floor
    c{end + 1} = gbd.ui.byLang(lang, ['Kademenin diş sayısı ve modülü, aranan aralıkların en küçüğüdür. Emniyet ' ...
        'katsayıları da sınırlarının üstündedir. Yani kademenin boyutunu dayanımı değil, arama aralıkları belirler. ' ...
        'Daha hafif bir kademe için aralıkların genişlemesi gerekir.'], ['The tooth count and the module of the ' ...
        'stage are the smallest of the ranges searched. Its safety factors are above their limits. So the search ' ...
        'ranges set the size of the stage, not its strength. A lighter stage needs wider ranges.']);
end
end

function s = levers(criterion, stage, lang, below, in)
% What moves the criterion of a planet bearing that sets the module of its stage, its
% life (L_10,mis, L_nm) or its static safety (s_0); for a carrier that is not the output
% (stage.output false) also the speed of the carrier, through the centrifugal load, its
% symbols tagged with the stage's number. below is the next smaller module
% (gbd.arch.entries.smallerModule), whose bearing loads F_c and F_gear tell whether a
% wider face lengthens the life: said for a carrier that is not the output, and for
% any carrier where a wider face shortens it (widerLengthens).
t = '';
if ~isempty(stage.tag)
    t = [',' stage.tag];
end
life = ~strcmp(criterion, 's_0');
rating = 'C';                               % the load rating of the criterion
if ~life
    rating = 'C_0';
    s = gbd.ui.byLang(lang, ['Rulmanın statik emniyet katsayısı, statik yük sayısı (C_0) büyüdükçe artar. Statik ' ...
        'yük büyüdükçe düşer (K_tr·F_gear ve k_os²·F_c).'], ['The static safety factor of the bearing grows with ' ...
        'its static load rating (C_0). It falls as the static load grows (K_tr·F_gear and k_os²·F_c).']);
else
    s = gbd.ui.byLang(lang, ['Rulmanın ömrü, yük sayısı (C) büyüdükçe uzar. Yük (P) ve planetin taşıyıcıya göre ' ...
        'devri (n_p,rel) büyüdükçe kısalır.'], ['The life of the bearing grows with its load rating (C). It falls ' ...
        'as its load (P) and the speed of the planet relative to the carrier (n_p,rel) grow.']);
end
s = [s ' ' sprintf(gbd.ui.byLang(lang, ['Daha geniş dişte makaralar uzar, daha büyük planette makaralar büyür. ' ...
    'İkisi de %s değerini büyütür. Planet sayısı artarsa her rulmana düşen dişli yükü azalır.'], ['A wider face ' ...
    'makes the rollers longer, a larger planet makes them larger. Both raise %s. With more planets the gear load on ' ...
    'each bearing falls.']), ...
    rating)];
if ~stage.output
    s = [s ' ' sprintf(gbd.ui.byLang(lang, ['Bu kademenin taşıyıcısı çıkış değildir, devri değişebilir. Merkezkaç ' ...
        'yükü bu devirle büyür: F_c%s = m_planet%s·r_c%s·ω_c%s²/1000 (r_c%s mm cinsinden). Aynı güneş dişliyle ' ...
        'toplam oranın daha büyük bir bölümü bu kademeye verilirse taşıyıcı yavaşlar. Ama planet ve r_c%s büyüdüğü ' ...
        'için F_c%s artar. Büyüyen makaralar %s değerini de artırır. Daha küçük bir bölüm ikisini de azaltır ' ...
        '(layout.bearings).'], ...
        ['The carrier of this stage is not the output, so its speed can change. The centrifugal load grows with ' ...
        'this speed: F_c%s = m_planet%s·r_c%s·ω_c%s²/1000 (r_c%s in mm). With the same sun, a larger share of the ' ...
        'total ratio in this stage slows the carrier. But the planet and r_c%s grow, so F_c%s rises. The larger ' ...
        'rollers raise %s too. A smaller share lowers both (layout.bearings).']), t, t, t, t, t, t, t, rating)];
end
if startsWith(criterion, 'L_nm')
    % how a wider face moves this life is not said: it carries more, but tilts and weighs more
    s = [s ' ' gbd.ui.byLang(lang, ['Bu ömrü pimin eğikliği, rulmanın boşluğu ve sıcak yağ da kısaltır. Hangisinin ' ...
        'ne kadar kısalttığı layout.bearings adımında yazar.'], ['The tilt of the pin, the clearance of the bearing ' ...
        'and the hot oil shorten this life too. The step layout.bearings says how much each of them takes.'])];
    return
end
if ~life || ~isfield(below, 'F_c')
    return
end
lengthens = widerLengthens(below.F_c, below.F_gear, in.mission);
if stage.output && lengthens
    return
end
n = @(x) gbd.ui.fmt(x, lang);
if lengthens
    verdict = gbd.ui.byLang(lang, 'uzatır', 'lengthens');
else
    verdict = gbd.ui.byLang(lang, 'kısaltır', 'shortens');
end
s = [s ' ' sprintf(gbd.ui.byLang(lang, ['Daha geniş bir diş merkezkaç yükünü de artırır, çünkü planetin kütlesi ' ...
    'büyür. Yük sayısı C, b^(7/9) ile büyür. F_c%s ise b ile büyür. Bu yüzden ömür, görev profilinin bir j adımında ' ...
    'ancak merkezkaç yükü küçükse uzar (F_c%s < √3,5·τ_j·F_gear%s ≈ 1,87·τ_j·F_gear%s). %s mm modülde F_c%s = %s N ' ...
    've F_gear%s = %s N. Bütün görev profili boyunca daha geniş bir diş burada ömrü %s.'], ['A wider face raises ' ...
    'the centrifugal load too, because the mass of the planet grows. The load rating C grows as b^(7/9), F_c%s as ' ...
    'b. In a step j of the mission profile the life therefore grows only while the centrifugal load is small (F_c%s ' ...
    '< √3.5·τ_j·F_gear%s ≈ 1.87·τ_j·F_gear%s). At the module of %s mm F_c%s = %s N and F_gear%s = %s N. Over the ' ...
    'whole mission profile a wider face %s the life here.']), t, t, t, t, n(below.m), t, ...
    n(below.F_c), t, n(below.F_gear), verdict)];
end

function tf = widerLengthens(F_c, F_gear, mission)
% Whether a wider face lengthens the mission life of a planet bearing whose centrifugal
% and gear loads are F_c and F_gear [N], over the mission steps [t_j τ_j] (rgb_inputs
% mission). The rating C goes as L_w^(7/9) (ISO 281) and the roller length L_w with the
% face width b, F_c as b (the masses of the planet and its rollers; r_c and ω_c do not
% move), F_gear not at all (legacy planet_bearing): d ln L_10,j/d ln b =
% 10/3·(7/9 − F_c²/P_j²), P_j = √((τ_j·F_gear)² + F_c²), in one step positive while
% F_c < √3.5·τ_j·F_gear. Over the mission (Palmgren-Miner) the steps weigh with their
% damage shares w_j ∝ t_j·P_j^(10/3): a wider face lengthens the life when
% Σ w_j·F_c²/P_j² < 7/9. true without a centrifugal load.
tf = true;
if ~(F_c > 0)
    return
end
P2 = (mission(:, 2) * F_gear).^2 + F_c^2;
w = mission(:, 1) .* P2.^(5/3);
tf = sum(w .* F_c^2 ./ P2) / sum(w) < 7/9;
end

function s = failing(below, q, m, lang)
% The gear check furthest below its limit at the next smaller module the post gap
% allows (below.gear), named beside q, the check nearest its limit at the module m.
r = below.gear;
reading = sprintf('%s = %s < %s', r.name, gbd.ui.fmt(r.value, lang, 'Round', 'down'), ...
    gbd.ui.fmt(r.limit, lang, 'Round', 'up'));
s = sprintf(gbd.ui.byLang(lang, ['%s mm modülde sınırına en yakın kontrol %s. Planet boşluğunun izin verdiği en ' ...
    'yakın küçük modülde (%s mm) ise en çok eksik kalan dişli kontrolü başkadır: %s.'], ['With the module of %s mm ' ...
    'the check closest to its limit is %s. With the nearest smaller module the planet gap allows (%s mm), another ' ...
    'gear check is furthest below its limit: %s.']), gbd.ui.fmt(m, lang), q, gbd.ui.fmt(below.m, lang), reading);
end

function s = moves(q, lang)
% What a user changes to move the governing check q.
if startsWith(q, 'S_H,pr')
    s = gbd.ui.byLang(lang, ['Bu, halka dişlinin çukurlaşma emniyet katsayısıdır. Daha büyük bir modül ve daha ' ...
        'geniş bir diş temas gerilmesini (σ_H,pr) düşürür. Daha dayanıklı bir halka malzemesi (σ_Hlim,ring) ' ...
        'katsayıyı doğrudan büyütür.'], ['This is the pitting safety factor of the ring. A larger module and a ' ...
        'wider face lower the contact stress (σ_H,pr). A stronger ring material (σ_Hlim,ring) raises the factor ' ...
        'directly.']);
elseif startsWith(q, 'S_H')
    s = gbd.ui.byLang(lang, ['Bu, çukurlaşma emniyet katsayısıdır. Diş genişliği aynı kalırsa taksimat çapıyla aynı ' ...
        'oranda büyür. Çapı diş sayısı ve modül belirler. Diş genişliğinin etkisi daha azdır, katsayı onun karekökü ' ...
        'kadar büyür. Temas gerilmesi √(T/(d²·b)) ile değişir. Daha dayanıklı bir çelik (σ_Hlim) ve daha düşük bir ' ...
        'K_Hβ de katsayıyı büyütür.'], ...
        ['This is the pitting safety factor. At the same face width it grows in proportion to the pitch diameter, ' ...
        'which the tooth count and the module set. The face width has less effect, the factor grows with its square ' ...
        'root. The contact stress varies with √(T/(d²·b)). A stronger steel (σ_Hlim) and a lower K_Hβ raise the ' ...
        'factor too.']);
elseif startsWith(q, 'S_F')
    s = gbd.ui.byLang(lang, ['Bu, diş dibi emniyet katsayısıdır. En etkili çare bir büyük modüldür, çünkü diş dibi ' ...
        'gerilmesi F_t/(b·m) ile değişir. Daha geniş bir diş ve daha dayanıklı bir çelik (σ_Flim) de katsayıyı büyütür.'], ...
        ['This is the tooth root safety factor. The most effective remedy is the next larger module, because the ' ...
        'tooth root stress varies with F_t/(b·m). A wider face and a stronger steel (σ_Flim) raise the factor too.']);
elseif startsWith(q, 'v_')
    s = gbd.ui.byLang(lang, ['Bu, çevre hızıdır. Taksimat çapıyla ve devirle orantılıdır. Diş sayısı ya da modülü ' ...
        'daha küçük bir dişli onu düşürür.'], ['This is the pitch line speed. It is proportional to the pitch ' ...
        'diameter and to the speed. A gear with fewer teeth or a smaller module lowers it.']);
elseif startsWith(q, 'g_post')
    s = gbd.ui.byLang(lang, ['Bu, komşu planetler arasında taşıyıcı direğine kalan boşluktur. Modülle birlikte ' ...
        'büyür. Daha az planet ya da daha büyük bir güneş dişli de yer açar.'], ['This is the gap for the carrier ' ...
        'post between neighbouring planets. It grows with the module. Fewer planets or a larger sun make room too.']);
else
    s = '';
end
end
