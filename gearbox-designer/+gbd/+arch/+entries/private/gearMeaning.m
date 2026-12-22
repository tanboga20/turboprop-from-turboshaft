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

tr = strcmp(lang, 'tr');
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
        head = sprintf(gbd.ui.byLang(lang, 'Sınırına en yakın dişli kontrolü %s (pay %%%s): ', ...
            'The gear check nearest its limit is %s (margin %s %%): '), q, pct);
    elseif tr
        head = sprintf('Belirleyici kontrol %s (pay %%%s): ', q, pct);
    else
        head = sprintf('The check that governs is %s (margin %s %%): ', q, pct);
    end
    if endsWith(q, ',st')
        head = [head sprintf(gbd.ui.byLang(lang, 'kısa süreli tork K_tr·%s ile statik kontrol; ', ...
            'the static check at the short-time torque K_tr·%s; '), torque)];
    end
    c{end + 1} = [head moves(q, lang)];
end
for lim = {'K_Hβ,lim', 'K_Hβ,lim,sp', 'K_Hβ,lim,pr'}
    if isKey(V, lim{1}) && isKey(V, 'K_Hβ')
        y = V(lim{1}).x;
        s = V('K_Hβ').x;
        mesh = regexprep(lim{1}, '^K_Hβ,lim', '');
        pct = gbd.ui.fmt(100 * (y / s - 1), lang, 'Significant', 2);
        if tr
            c{end + 1} = sprintf(['%s = %s: yüz yük katsayısı K_Hβ = %s yerine bu değere çıkarsa S_H%s ' ...
                'tam S_H,min''e iner; K_Hβ''daki pay %%%s.'], lim{1}, n(y), n(s), mesh, pct); %#ok<AGROW>
        else
            c{end + 1} = sprintf(['%s = %s: were the face load factor this value instead of K_Hβ = %s, ' ...
                'S_H%s would just reach S_H,min; the margin in K_Hβ is %s %%.'], lim{1}, n(y), n(s), mesh, ...
                pct); %#ok<AGROW>
        end
    end
end
[name, m] = module{1:2};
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
        how = [gbd.ui.byLang(lang, 'Bu ölçüt ', 'This criterion is ') plainMoves(r.name, lang)];
    else
        how = levers(r.name, stage, lang, below, in);
    end
    c{end + 1} = [sprintf(gbd.ui.byLang(lang, ['%s = %s mm bütün ölçütleri sağlayan ilk modüldür. Planet ' ...
        'boşluğunun izin verdiği en yakın küçük modül %s mm''de dişliler geçer ama planet rulmanı geçmez (%s): ' ...
        'bu kademenin modülünü planet rulmanı (layout.bearings) belirler.'], ['%s = %s mm is the first module ' ...
        'that meets every criterion. At the nearest smaller module the post gap allows, %s mm, the gears pass ' ...
        'but the planet bearing does not (%s): the planet bearing (layout.bearings) sets the module of this ' ...
        'stage.']), name, n(m), n(below.m), reading) ' ' how];
    if plain
        c{end} = gbd.arch.entries.plainWords(c{end});
    end
elseif isempty(smaller)
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s = %s mm listenin en küçük modülüdür: kademe bu modülde bütün ' ...
        'ölçütleri sağlar ve daha küçüğüne inemez.'], ['%s = %s mm is the smallest module of the list: ' ...
        'the stage meets every criterion with it and cannot go smaller.']), name, n(m));
else
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s = %s mm, bütün ölçütleri sağlayan ilk modüldür: listede ondan ' ...
        'küçük olanlar (en yakını %s mm) en az bir ölçütü sağlamaz.'], ['%s = %s mm is the first module ' ...
        'that meets every criterion: the smaller ones of the list (the nearest %s mm) fail at least one.']), ...
        name, n(m), n(smaller(end)));
    if ~isempty(below) && ~isempty(below.gear) && ~isempty(q) && ~strcmp(below.gear.name, q)
        c{end} = [c{end} ' ' failing(below, q, m, lang)];
    end
end
if floor
    c{end + 1} = gbd.ui.byLang(lang, ['Kademe arama aralıklarının tabanındadır: diş sayısı ve modül ' ...
        'aralıklarının en küçüğüdür ve emniyet katsayıları sınırlarının üstündedir; boyutunu dayanımı değil ' ...
        'arama aralıkları belirler, daha hafif bir kademe için aralıklar genişletilmelidir.'], ...
        ['The stage sits on the floor of the search ranges: its tooth count and module are the ' ...
        'smallest of their ranges and its safety factors are above their limits; the ranges, not its ' ...
        'strength, set its size, and a lighter stage needs wider ranges.']);
end
end

function s = levers(criterion, stage, lang, below, in)
% What moves the criterion of a planet bearing that sets the module of its stage, its
% life (L_10,mis) or its static safety (s_0); for a carrier that is not the output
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
if ~life
    s = gbd.ui.byLang(lang, ['Statik emniyeti, daha geniş bir dişin (daha uzun makaralar) ya da daha büyük bir ' ...
        'planetin (daha büyük makaralar) büyüttüğü statik yük sayısı C_0 ile büyür; K_tr·F_gear ve k_os²·F_c''den ' ...
        'gelen statik yüküyle düşer; daha çok planet her rulmanın dişli yükünü düşürür.'], ['Its static safety ' ...
        'grows with its static load rating C_0, which a wider face (longer rollers) or a larger planet (larger ' ...
        'rollers) raises, and falls with its static load, from K_tr·F_gear and k_os²·F_c; more planets lower the ' ...
        'gear load on each bearing.']);
else
    s = gbd.ui.byLang(lang, ['Ömrü, daha geniş bir dişin (daha uzun makaralar) ya da daha büyük bir planetin ' ...
        '(daha büyük makaralar) büyüttüğü yük sayısı C ile büyür; yükü P ve planetin taşıyıcıya göre devri ' ...
        'n_p,rel ile düşer; daha çok planet her rulmanın dişli yükünü düşürür.'], ['Its life grows with its load ' ...
        'rating C, which a wider face (longer rollers) or a larger planet (larger rollers) raises, and falls ' ...
        'with its load P and with the planet''s speed relative to the carrier n_p,rel; more planets lower the ' ...
        'gear load on each bearing.']);
end
if ~stage.output
    % the load rating of the criterion: C for the life, C_0 for the static safety
    rating = gbd.ui.byLang(lang, 'C''yi de', 'C');
    if ~life
        rating = gbd.ui.byLang(lang, 'C_0''ı da', 'C_0');
    end
    s = [s ' ' sprintf(gbd.ui.byLang(lang, ['Merkezkaç yükü F_c%s = m_planet%s·r_c%s·ω_c%s²/1000 (r_c%s mm cinsinden) ' ...
        'çıkış olmayan bu taşıyıcının devriyle büyür: belli bir güneşte oranın bu kademedeki payı büyüdükçe ' ...
        'taşıyıcı yavaşlar ama daha büyük planet ve r_c%s ile F_c%s büyür; planetin daha büyük makaraları %s ' ...
        'büyütür, daha küçük bir pay ikisini de küçültür (layout.bearings).'], ['Its centrifugal load ' ...
        'F_c%s = m_planet%s·r_c%s·ω_c%s²/1000 (r_c%s in mm) grows with the speed of this stage''s carrier, ' ...
        'which is not the output: at a given sun a larger share of the ratio in this stage slows the carrier ' ...
        'but raises F_c%s through the larger planet and r_c%s; the planet''s larger rollers raise %s too, and a ' ...
        'smaller share lowers both (layout.bearings).']), t, t, t, t, t, t, t, rating)];
end
if ~life || ~isfield(below, 'F_c')
    return
end
lengthens = widerLengthens(below.F_c, below.F_gear, in.mission);
if stage.output && lengthens
    return
end
n = @(x) gbd.ui.fmt(x, lang);
if strcmp(lang, 'tr')
    verdict = 'uzatır';
    if ~lengthens
        verdict = 'kısaltır';
    end
    s = [s ' ' sprintf(['Daha geniş bir diş merkezkaç yükünü de büyütür, çünkü planetin kütlesi diş ' ...
        'genişliği b ile büyür: C, b^(7/9) ile, F_c%s ise b ile büyür. Bu yüzden görevin bir j adımında daha ' ...
        'geniş bir diş ömrü ancak F_c%s < √3,5·τ_j·F_gear%s ≈ 1,87·τ_j·F_gear%s oldukça uzatır. %s mm''de ' ...
        'F_c%s = %s N ve F_gear%s = %s N; görev boyunca daha geniş bir diş burada ömrü %s.'], t, t, t, t, ...
        n(below.m), t, n(below.F_c), t, n(below.F_gear), verdict)];
else
    verdict = 'lengthens';
    if ~lengthens
        verdict = 'shortens';
    end
    s = [s ' ' sprintf(['A wider face raises the centrifugal load too, as the planet''s mass grows with the ' ...
        'face width b: C grows as b^(7/9), F_c%s as b. So in a step j of the mission a wider face lengthens ' ...
        'the life only while F_c%s < √3.5·τ_j·F_gear%s ≈ 1.87·τ_j·F_gear%s. At %s mm F_c%s = %s N and ' ...
        'F_gear%s = %s N: over the mission a wider face %s the life here.'], t, t, t, t, n(below.m), t, ...
        n(below.F_c), t, n(below.F_gear), verdict)];
end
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
if strcmp(lang, 'tr')
    s = sprintf(['Planet boşluğunun izin verdiği en yakın küçük modül %s mm''de sınırının en çok altında kalan ' ...
        'dişli kontrolü, %s mm''de sınırına en yakın kontrol olan %s değil, %s olur (%s).'], ...
        gbd.ui.fmt(below.m, lang), gbd.ui.fmt(m, lang), q, r.name, reading);
else
    s = sprintf(['At %s mm, the nearest smaller module the post gap allows, the gear check furthest below its ' ...
        'limit is %s (%s), not %s, the check nearest its limit at %s mm.'], gbd.ui.fmt(below.m, lang), r.name, ...
        reading, q, gbd.ui.fmt(m, lang));
end
end

function s = moves(q, lang)
% What a user changes to move the governing check q.
if startsWith(q, 'S_H,pr')
    s = gbd.ui.byLang(lang, ['çemberin temas emniyeti; σ_H,pr modülle ve diş genişliğiyle düşer, çemberin ' ...
        'malzemesi (σ_Hlim,ring) de S_H,pr''yi doğrudan büyütür.'], ['the contact safety of the ring; ' ...
        'σ_H,pr falls with the module and the face width, and the ring material (σ_Hlim,ring) raises ' ...
        'S_H,pr directly.']);
elseif startsWith(q, 'S_H')
    s = gbd.ui.byLang(lang, ['temas (çukurlaşma) emniyeti. σ_H, √(T/(d²·b)) ile değiştiğinden S_H bölüm ' ...
        'çapıyla (diş sayısı ya da modül) doğru orantılı, diş genişliğinin kareköküyle artar; σ_Hlim''i ' ...
        'yüksek bir çelik ve daha düşük bir K_Hβ de onu büyütür.'], ['the contact (pitting) safety. As ' ...
        'σ_H varies with √(T/(d²·b)), S_H grows in proportion to the pitch diameter (tooth count or ' ...
        'module) and with the square root of the face width; a steel of higher σ_Hlim and a lower K_Hβ ' ...
        'raise it too.']);
elseif startsWith(q, 'S_F')
    s = gbd.ui.byLang(lang, ['diş dibi (eğilme) emniyeti. σ_F, F_t/(b·m) ile değiştiğinden en etkili çare bir ' ...
        'büyük modüldür; daha geniş bir diş ve σ_Flim''i yüksek bir çelik de onu büyütür.'], ['the tooth ' ...
        'root (bending) safety. As σ_F varies with F_t/(b·m), the most effective remedy is a larger ' ...
        'module; a wider face and a steel of higher σ_Flim raise it too.']);
elseif startsWith(q, 'v_')
    s = gbd.ui.byLang(lang, ['çevre hızı. Hız bölüm çapıyla ve devirle orantılıdır; daha küçük bir dişli (diş ' ...
        'sayısı ya da modül) onu düşürür.'], ['the pitch line speed. It is proportional to the pitch ' ...
        'diameter and the speed; a smaller gear (tooth count or module) lowers it.']);
elseif startsWith(q, 'g_post')
    s = gbd.ui.byLang(lang, ['komşu planetler arasındaki taşıyıcı direği boşluğu. Boşluk modülle büyür; daha ' ...
        'az planet ya da daha büyük bir güneş de yer açar.'], ['the gap for the carrier post between ' ...
        'neighbouring planets. It grows with the module; fewer planets or a larger sun make room too.']);
else
    s = gbd.ui.byLang(lang, 'ölçütünün payı en küçük olan kontrol.', 'the check with the smallest margin.');
end
end
