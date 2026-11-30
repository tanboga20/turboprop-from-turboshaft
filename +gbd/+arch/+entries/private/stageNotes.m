function txt = stageNotes(txt, in, planets, opt, module, checks)
%STAGENOTES The notes of a stage entry, with the sentences every stage entry ends them with.
%   txt = stageNotes(txt, in, planets, opt, module, checks) returns the texts txt
%   (gbd.arch.entries.texts) of a stage entry with sentences added after the notes the
%   architecture words, in Turkish and English, the numbers in the format of each:
%     - what the simplified ISO 6336 leaves out and the basis of its fixed factors:
%       scuffing (ISO/TS 6336-20 and -21) and micropitting are not rated; K_v
%       (rgb_inputs.f.Kv) is a fixed value, which ISO 6336-1 method B gives only for
%       about accuracy grade 4 with designed tip relief, the resonance ratio not
%       computed; K_Hβ (rgb_inputs.f.KHb) is a fixed value that assumes lead
%       modification and, with planets true (a planetary stage), planets that align
%       themselves;
%     - when the stage sits on the floor of its search ranges, that the ranges, not its
%       strength, set its size: opt.floor (a field the options of the builder may have)
%       gives the tooth count that sizes the stage, a struct with name ('z_1'), value
%       and min (the smallest of its search range); module = {name, value} is the
%       module of the stage ({'m_n', s.mn}). The stage sits on the floor when value is
%       min, the module is the smallest of in.modules and each safety factor check of
%       checks (those whose quantity starts with S_H or S_F, rated and static) is above
%       its minimum.
%   Used by gbd.arch.entries.parallelStage and gbd.arch.entries.planetaryStage.

f = @(x, lang) gbd.ui.fmt(x, lang);
aligned = {'', ''};
if planets
    aligned = {' ve kendiliğinden hizalanan planetler', ' and planets that align themselves'};
end
tr = sprintf(['Kaynak aşınması (scuffing; ISO/TS 6336-20 ve ISO/TS 6336-21) ve mikro çukurlaşma ' ...
    'derecelendirilmez. K_v = %s sabit bir değerdir: ISO 6336-1 yöntem B''ye göre yalnız yaklaşık ' ...
    '4. hassasiyet sınıfında ve tasarlanmış diş başı rahatlatmasıyla tutar; rezonans oranı ' ...
    'hesaplanmaz. K_Hβ = %s sabit bir değerdir: diş yönü düzeltmesi%s varsayar.'], ...
    f(in.f.Kv, 'tr'), f(in.f.KHb, 'tr'), aligned{1});
en = sprintf(['Scuffing (ISO/TS 6336-20 and ISO/TS 6336-21) and micropitting are not rated. K_v = %s ' ...
    'is a fixed value: by ISO 6336-1 method B it holds only for about accuracy grade 4 with designed ' ...
    'tip relief; the resonance ratio is not computed. K_Hβ = %s is a fixed value: it assumes lead ' ...
    'modification%s.'], f(in.f.Kv, 'en'), f(in.f.KHb, 'en'), aligned{2});
if isfield(opt, 'floor') && ~isempty(opt.floor)
    z = opt.floor;
    rated = checks(startsWith({checks.quantity}, {'S_H', 'S_F'}));
    if z.value == z.min && module{2} == min(in.modules) && all([rated.value] > [rated.limit])
        tr = sprintf(['%s Kademe arama aralıklarının tabanındadır: %s = %s aralığının, %s = %s mm modül ' ...
            'listesinin en küçüğüdür ve emniyet katsayıları en düşük değerlerinin üstündedir; ' ...
            'kademenin boyutunu dayanımı değil arama aralıkları belirler.'], tr, z.name, f(z.value, 'tr'), ...
            module{1}, f(module{2}, 'tr'));
        en = sprintf(['%s The stage sits on the floor of the search ranges: %s = %s is the smallest of ' ...
            'its range and %s = %s mm the smallest module of the list, while its safety factors are ' ...
            'above their minima; the search ranges, not its strength, set the size of the stage.'], en, ...
            z.name, f(z.value, 'en'), module{1}, f(module{2}, 'en'));
    end
end
txt.note_tr = joined(txt.note_tr, tr);
txt.note_en = joined(txt.note_en, en);
end

function s = joined(note, more)
% The note with the sentences more after it; more alone for an empty note.
if isempty(note)
    s = more;
else
    s = [note ' ' more];
end
end
