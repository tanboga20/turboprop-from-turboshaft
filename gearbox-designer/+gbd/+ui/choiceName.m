function s = choiceName(id, c, lang)
%CHOICENAME The name of a choice of an input, as the drop-down of the app names it.
%   s = gbd.ui.choiceName(id, c, lang) is the name of choice c of input id in lang ('tr'
%   or 'en'): an architecture code with its short name (gbd.arch.genericName), a library
%   engine by its name, the others by their dictionary row choice_<id>_<c>
%   (data/strings); c itself when none of these names it. The conflict list
%   (gbd.ui.conflictHtml) and the readable text of the registry's reasons
%   (gbd.ui.readableText) write a choice with it.

T = gbd.ui.str(lang);
if strcmp(id, 'architecture') && ~strcmp(c, 'auto')
    s = gbd.arch.genericName(c, lang);
elseif isfield(T, ['choice_' id '_' c])
    s = T.(['choice_' id '_' c]);
else
    E = gbd.lib.engines();
    k = find(E.id == c, 1);
    s = c;
    if strcmp(id, 'engine_id') && ~isempty(k)
        s = char(E.(['name_' lang])(k));
    end
end
end
