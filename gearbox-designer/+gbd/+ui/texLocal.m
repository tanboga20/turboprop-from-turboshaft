function tex = texLocal(tex, lang)
%TEXLOCAL A LaTeX formula with the decimal separator of an interface language.
%   tex = gbd.ui.texLocal(tex, lang)    lang 'tr' or 'en'
%
%   In Turkish a point between two digits becomes {,}: a decimal comma, which the braces
%   keep from the space TeX puts after a comma (288.15 is drawn 288,15). Everything else
%   stays as written: whole numbers, the commas between arguments or in subscripts
%   (\max(a, b), M_{tip,max}, L_{10,100}). English keeps the formula as written. The
%   app draws the formula images of its trace from it and writes its formula tooltips
%   through it (gbd.ui.texText); the HTML report keeps the formulas as written, with a
%   decimal point.
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

lang = checkLang(lang);
tex = char(tex);
if strcmp(lang, 'tr')
    tex = regexprep(tex, '(?<=\d)\.(?=\d)', '{,}');
end
end
