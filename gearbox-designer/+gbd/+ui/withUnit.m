function s = withUnit(s, unit, lang)
%WITHUNIT A written number with its unit, as the language writes it.
%   s = gbd.ui.withUnit(s, unit, lang) joins the number s (char, as gbd.ui.fmt writes it)
%   and its unit for lang 'tr' or 'en':
%     a unit           after a space: '12,5 mm'
%     a pure number    alone, its unit being '–', '-' or empty: '1,29'
%     '°'              at the number: '25°'
%     '%'              in Turkish before the number and after its sign: '%14,5', '-%14,5',
%                      '+%5,2'; in English after a space: '14.5 %', '-14.5 %'
%   Every value with its unit in one text is written by this function: the main result and
%   the checks of a calculator, the reports, the messages about an input.

unit = char(unit);
if any(strcmp(unit, {'', '–', '-'}))
    return
elseif strcmp(unit, '°')
    s = [s unit];
elseif strcmp(unit, '%') && strcmp(lang, 'tr')
    signs = '-−+±';
    k = double(~isempty(s) && any(s(1) == signs));     % the sign stays in front
    s = [s(1:k) '%' s(k + 1:end)];
else
    s = [s ' ' unit];
end
end
