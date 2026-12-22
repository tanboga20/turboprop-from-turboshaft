function s = fmtNumbers(text, lang)
%FMTNUMBERS The numbers of a text written with a decimal point, in the format of a language.
%   s = gbd.ui.fmtNumbers(text, lang)    lang 'tr' or 'en'
%
%   A number is \d+(\.\d+)?(e[+-]?\d+)? next to no letter or digit on either side, so
%   names such as T700, LD-08, FE-06 or 4d723c5 stay as written. Each is written again
%   digit for digit, never rounded: the integer part grouped in threes from four digits
%   on, as gbd.ui.fmt does (Turkish 1.363,13, English 1,363.13), the decimals as written,
%   trailing zeros too (913.0 is 913,0 in Turkish), and an exponent as a power of ten
%   with superscript digits, without '+' or leading zeros (9.47e7 is 9,47×10⁷, 2.5e-3
%   2,5×10⁻³). Every other character stays. The FEA (T700) cards write their values and
%   analytic counterparts with it (gbd.fea.itemHtml); gbd.ui.fmt would round them and
%   drop their trailing zeros.
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

lang = checkLang(lang);
s = char(text);
[numbers, first, last] = regexp(s, '(?<![^\W_])(?<!\d\.)\d+(\.\d+)?(e[+-]?\d+)?(?![^\W_]|\.\d)', ...
    'match', 'start', 'end');
for k = numel(numbers):-1:1                 % from the end, so the earlier positions hold
    s = [s(1:first(k) - 1) localized(numbers{k}, lang) s(last(k) + 1:end)];
end
end

function s = localized(number, lang)
% One number as written ('1363.13', '9.47e7') with the separators of lang.
[mantissa, exponent] = strtok(number, 'e');
[whole, decimals] = strtok(mantissa, '.');
if strcmp(lang, 'tr')
    [group, point] = deal('.', ',');
else
    [group, point] = deal(',', '.');
end
lead = mod(numel(whole) - 1, 3) + 1;
s = [whole(1:lead) regexprep(whole(lead + 1:end), '(\d{3})', [group '$1'])];
if ~isempty(decimals)
    s = [s point decimals(2:end)];
end
if ~isempty(exponent)
    digits = regexprep(exponent(2:end), '^[+-]?0*(?=\d)', '');
    super = '⁰¹²³⁴⁵⁶⁷⁸⁹';
    s = [s '×10' repmat('⁻', 1, exponent(2) == '-') super(digits - '0' + 1)];
end
end
