function s = byLang(lang, tr, en)
%BYLANG The text of a language: tr when lang is 'tr', en otherwise.
%   s = byLang(lang, tr, en), used by the builders of gbd.arch.entries to write the guide of
%   an entry in both languages from one place.

if strcmp(lang, 'tr')
    s = tr;
else
    s = en;
end
end
