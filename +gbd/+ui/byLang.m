function s = byLang(lang, tr, en)
%BYLANG The text of a language: tr when lang is 'tr', en otherwise.
%   s = gbd.ui.byLang(lang, tr, en)
%
%   The guides of the calculation trace are written in both languages from one place:
%   the builders of gbd.arch.entries, the screening (gbd.arch.screen) and the ranking
%   (gbd.arch.rank) pick each text with it. tr and en may be of any type (a text, a
%   cell of texts).

if strcmp(lang, 'tr')
    s = tr;
else
    s = en;
end
end
