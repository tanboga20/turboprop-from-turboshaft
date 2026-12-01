function c = gearMeaning(V, checks, in, lang, module, floor)
%GEARMEANING What the result of a gear stage means, as its guide says it.
%   c = gearMeaning(V, checks, in, lang, module, floor) is a cell row of texts in lang
%   ('tr' or 'en') for a stage entry whose rows V holds (gbd.trace.guideValues) and whose
%   checks are checks: each check against its limit with its margin
%   (gbd.trace.guideChecks); the check that governs and what moves it; for each mesh the
%   limit K_Hβ,lim of its face load factor against the K_Hβ used; the module the stage
%   takes (module = {name, value}) against the list in.modules, every smaller module
%   failing a criterion; and, when floor is true, that the search ranges set the size of
%   the stage (stageNotes).

tr = strcmp(lang, 'tr');
n = @(x) gbd.ui.fmt(x, lang);
[c, k, margin] = gbd.trace.guideChecks(checks, lang);
if k > 0
    q = checks(k).quantity;
    pct = gbd.ui.fmt(100 * margin, lang, 'Significant', 2);
    if tr
        head = sprintf('Belirleyici kontrol %s (pay %%%s): ', q, pct);
    else
        head = sprintf('The check that governs is %s (margin %s %%): ', q, pct);
    end
    if endsWith(q, ',st')
        head = [head byLang(lang, 'kısa süreli tork K_tr·T_design ile statik kontrol; ', ...
            'the static check at the short-time torque K_tr·T_design; ')];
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
                'tam S_H,min''e iner; K_Hβ''deki pay %%%s.'], lim{1}, n(y), n(s), mesh, pct); %#ok<AGROW>
        else
            c{end + 1} = sprintf(['%s = %s: were the face load factor this value instead of K_Hβ = %s, ' ...
                'S_H%s would just reach S_H,min; the margin in K_Hβ is %s %%.'], lim{1}, n(y), n(s), mesh, ...
                pct); %#ok<AGROW>
        end
    end
end
[name, m] = module{:};
smaller = in.modules(in.modules < m);
if isempty(smaller)
    c{end + 1} = sprintf(byLang(lang, ['%s = %s mm listenin en küçük modülüdür: kademe bu modülde bütün ' ...
        'ölçütleri sağlar ve daha küçüğüne inemez.'], ['%s = %s mm is the smallest module of the list: ' ...
        'the stage meets every criterion with it and cannot go smaller.']), name, n(m));
else
    c{end + 1} = sprintf(byLang(lang, ['%s = %s mm, bütün ölçütleri sağlayan ilk modüldür: listede ondan ' ...
        'küçük olanlar (en yakını %s mm) en az bir ölçütü sağlamaz.'], ['%s = %s mm is the first module ' ...
        'that meets every criterion: the smaller ones of the list (the nearest %s mm) fail at least one.']), ...
        name, n(m), n(smaller(end)));
end
if floor
    c{end + 1} = byLang(lang, ['Kademe arama aralıklarının tabanındadır: diş sayısı ve modül ' ...
        'aralıklarının en küçüğüdür ve emniyetler sınırlarının üstündedir; boyutunu dayanımı değil ' ...
        'arama aralıkları belirler, daha hafif bir kademe için aralıklar genişletilmelidir.'], ...
        ['The stage sits on the floor of the search ranges: its tooth count and module are the ' ...
        'smallest of their ranges and its safeties are above their limits; the ranges, not its ' ...
        'strength, set its size, and a lighter stage needs wider ranges.']);
end
end

function s = moves(q, lang)
% What a user changes to move the governing check q.
if startsWith(q, 'S_H,pr')
    s = byLang(lang, ['çemberin temas emniyeti; σ_H,pr modülle ve diş genişliğiyle düşer, çemberin ' ...
        'malzemesi (σ_Hlim,ring) de S_H,pr''yi doğrudan büyütür.'], ['the contact safety of the ring; ' ...
        'σ_H,pr falls with the module and the face width, and the ring material (σ_Hlim,ring) raises ' ...
        'S_H,pr directly.']);
elseif startsWith(q, 'S_H')
    s = byLang(lang, ['temas (çukurlaşma) emniyeti. σ_H, √(T/(d²·b)) ile değiştiğinden S_H bölüm ' ...
        'çapıyla (diş sayısı ya da modül) doğru orantılı, diş genişliğinin kareköküyle artar; σ_Hlim''i ' ...
        'yüksek bir çelik ve daha düşük bir K_Hβ de onu büyütür.'], ['the contact (pitting) safety. As ' ...
        'σ_H varies with √(T/(d²·b)), S_H grows in proportion to the pitch diameter (tooth count or ' ...
        'module) and with the square root of the face width; a steel of higher σ_Hlim and a lower K_Hβ ' ...
        'raise it too.']);
elseif startsWith(q, 'S_F')
    s = byLang(lang, ['diş dibi (eğilme) emniyeti. σ_F, F_t/(b·m) ile değiştiğinden en etkili çare bir ' ...
        'büyük modüldür; daha geniş bir diş ve σ_Flim''i yüksek bir çelik de onu büyütür.'], ['the tooth ' ...
        'root (bending) safety. As σ_F varies with F_t/(b·m), the most effective remedy is a larger ' ...
        'module; a wider face and a steel of higher σ_Flim raise it too.']);
elseif startsWith(q, 'v_')
    s = byLang(lang, ['çevre hızı. Hız bölüm çapıyla ve devirle orantılıdır; daha küçük bir dişli (diş ' ...
        'sayısı ya da modül) onu düşürür.'], ['the pitch line speed. It is proportional to the pitch ' ...
        'diameter and the speed; a smaller gear (tooth count or module) lowers it.']);
elseif startsWith(q, 'g_post')
    s = byLang(lang, ['komşu planetler arasındaki taşıyıcı direği boşluğu. Boşluk modülle büyür; daha ' ...
        'az planet ya da daha büyük bir güneş de yer açar.'], ['the gap for the carrier post between ' ...
        'neighbouring planets. It grows with the module; fewer planets or a larger sun make room too.']);
else
    s = byLang(lang, 'ölçütünün payı en küçük olan kontrol.', 'the check with the smallest margin.');
end
end
