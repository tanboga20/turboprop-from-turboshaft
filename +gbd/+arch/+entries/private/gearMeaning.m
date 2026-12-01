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
%   module = {name, value, below} gives, for a planetary stage, the next smaller module
%   the post gap allows sized at the stage's torque and speed (planetaryStage: a struct
%   with m, gears_ok and bearing, the reading of its planet bearing's checks), [] when
%   there is none. When its gears pass there, the planet bearing sets the module: the
%   texts say so with the bearing's reading and its levers, and name the governing gear
%   check as the gear check nearest its limit.

tr = strcmp(lang, 'tr');
n = @(x) gbd.ui.fmt(x, lang);
below = [];
if numel(module) > 2
    below = module{3};
end
bearing = ~isempty(below) && below.gears_ok;   % the planet bearing sets the module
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
    if hours
        value = gbd.ui.fmt(r.value, lang, 'Decimals', 0, 'Round', 'down');
    else
        value = gbd.ui.fmt(r.value, lang, 'Round', 'down');
    end
    reading = sprintf('%s = %s%s < %s%s', r.name, value, unit, gbd.ui.fmt(r.limit, lang, 'Round', 'up'), unit);
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s = %s mm bütün ölçütleri sağlayan ilk modüldür. Planet ' ...
        'boşluğunun izin verdiği en yakın küçük modül %s mm''de dişliler geçer ama planet rulmanı geçmez (%s): ' ...
        'bu kademenin modülünü planet rulmanı (layout.bearings) belirler. Ömrü yük sayısı C ile (daha uzun ya da ' ...
        'daha büyük makara; daha büyük bir planet buna yer açar) büyür, yükü ve devriyle düşer: daha çok planet ' ...
        'her rulmanın dişli yükünü, daha düşük bir taşıyıcı devri ve daha hafif bir planet merkezkaç yükünü ' ...
        'düşürür.'], ['%s = %s mm is the first module that meets every criterion. At the nearest smaller ' ...
        'module the post gap allows, %s mm, the gears pass but the planet bearing does not (%s): the planet ' ...
        'bearing (layout.bearings) sets the module of this stage. Its life grows with its load rating C (a ' ...
        'longer or larger roller, which a larger planet makes room for) and falls with its load and speed: more ' ...
        'planets lower the gear load on each bearing; a lower carrier speed and a lighter planet lower its ' ...
        'centrifugal load.']), name, n(m), n(below.m), reading);
elseif isempty(smaller)
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s = %s mm listenin en küçük modülüdür: kademe bu modülde bütün ' ...
        'ölçütleri sağlar ve daha küçüğüne inemez.'], ['%s = %s mm is the smallest module of the list: ' ...
        'the stage meets every criterion with it and cannot go smaller.']), name, n(m));
else
    c{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s = %s mm, bütün ölçütleri sağlayan ilk modüldür: listede ondan ' ...
        'küçük olanlar (en yakını %s mm) en az bir ölçütü sağlamaz.'], ['%s = %s mm is the first module ' ...
        'that meets every criterion: the smaller ones of the list (the nearest %s mm) fail at least one.']), ...
        name, n(m), n(smaller(end)));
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
