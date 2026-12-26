function x = parseNum(s, lang)
%PARSENUM A number typed in the format of an interface language: the inverse of gbd.ui.fmt.
%   x = gbd.ui.parseNum(s, lang)    lang 'tr' (1.703,5) or 'en' (1,703.5)
%
%   s holds an optional minus sign ('-' as typed or '−' as fmt writes it), digits and the separators of lang: Turkish groups
%   thousands with '.' and marks the decimals with ',', English the other way round. A
%   group separator must stand between groups of three digits, so '2.67' is no Turkish
%   number (NaN) and '1.375' is 1375 there. Grouping is optional (1703,5). Several
%   numbers separated by spaces, ';' or a comma followed by a space give a row vector,
%   brackets around them allowed: '3 4 5', '[3 4 5]', '3, 4, 5' (planet counts).
%   x is [] for blank text and NaN when the text is not a number in that format.
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

lang = checkLang(lang);
s = strrep(strtrim(char(s)), '−', '-');
if isempty(s)
    x = [];
    return
end
s = strtrim(regexprep(s, '^\[(.*)\]$', '$1'));
items = regexp(s, '\s*;\s*|,\s+|\s+', 'split');
if strcmp(lang, 'tr')
    [group, decimal] = deal('.', ',');
else
    [group, decimal] = deal(',', '.');
end
pattern = sprintf('^-?(\\d{1,3}(%s\\d{3})+|\\d+)?(%s\\d+)?$', ...
    regexptranslate('escape', group), regexptranslate('escape', decimal));
x = zeros(1, numel(items));
for k = 1:numel(items)
    t = items{k};
    if isempty(regexp(t, pattern, 'once')) || ~any(isstrprop(t, 'digit'))
        x = NaN;
        return
    end
    x(k) = str2double(strrep(strrep(t, group, ''), decimal, '.'));
end
end
