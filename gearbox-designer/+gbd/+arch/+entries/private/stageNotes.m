function [txt, floor] = stageNotes(txt, in, opt, module, checks)
%STAGENOTES The notes of a stage entry, with the sentence a stage on the floor of its search ends them with.
%   [txt, floor] = stageNotes(txt, in, opt, module, checks) returns the texts txt
%   (gbd.arch.entries.texts) of a stage entry with a sentence added after the notes the
%   architecture words, in Turkish and English, the numbers in the format of each, when
%   the stage sits on the floor of its search ranges: that the ranges, not its strength,
%   set its size. opt.floor (a field the options of the builder may have) gives the tooth
%   count that sizes the stage, a struct with name ('z_1'), value and min (the smallest
%   of its search range); module = {name, value} is the module of the stage ({'m_n',
%   s.mn}). The stage sits on the floor when value is min, the module is the smallest of
%   in.modules and each safety factor check of checks (those whose quantity starts with
%   S_H or S_F, rated and static) is above its minimum; floor is then true.
%   What the simplified rating leaves out and the basis of its fixed factors are
%   assumptions of the step: its guide states them (gearAssumptions).
%   Used by gbd.arch.entries.parallelStage and gbd.arch.entries.planetaryStage.

f = @(x, lang) gbd.ui.fmt(x, lang);
floor = false;
if ~isfield(opt, 'floor') || isempty(opt.floor)
    return
end
z = opt.floor;
rated = checks(startsWith({checks.quantity}, {'S_H', 'S_F'}));
if ~(z.value == z.min && module{2} == min(in.modules) && all([rated.value] > [rated.limit]))
    return
end
floor = true;
tr = sprintf(['Kademe arama aralıklarının tabanındadır: %s = %s aralığının, %s = %s mm modül ' ...
    'listesinin en küçüğüdür ve emniyet katsayıları en düşük değerlerinin üstündedir; ' ...
    'kademenin boyutunu dayanımı değil arama aralıkları belirler.'], z.name, f(z.value, 'tr'), ...
    module{1}, f(module{2}, 'tr'));
en = sprintf(['The stage sits on the floor of the search ranges: %s = %s is the smallest of ' ...
    'its range and %s = %s mm the smallest module of the list, while its safety factors are ' ...
    'above their minima; the search ranges, not its strength, set the size of the stage.'], ...
    z.name, f(z.value, 'en'), module{1}, f(module{2}, 'en'));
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
