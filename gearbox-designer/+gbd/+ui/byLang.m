function s = byLang(lang, tr, en)
%BYLANG The text of a language: tr when lang is 'tr', en otherwise.
%   s = gbd.ui.byLang(lang, tr, en)
%
%   The guides of the calculation trace are written in both languages from one place:
%   the builders and helpers of gbd.arch.entries, the shared entries
%   (gbd.arch.sharedEntries), the screening (gbd.arch.screen), the ranking
%   (gbd.arch.rank) and the check readings (gbd.trace.guideChecks) pick each text with
%   it. tr and en may be of any type (a text, a cell of texts).

if strcmp(lang, 'tr')
    s = tr;
else
    s = en;
end
end
