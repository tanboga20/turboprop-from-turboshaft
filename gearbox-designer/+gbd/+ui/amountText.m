function s = amountText(x, unit, lang, digits)
%AMOUNTTEXT A value with its unit, as a sentence or a cell holds it.
%   s = gbd.ui.amountText(x, unit, lang)   '78,7 kg', '%1,13' in Turkish and '1.13 %' in
%   English (gbd.ui.withUnit), '1,42 kat' for the unit ×, the number alone for '–' or '', '—' for NaN.
%   s = gbd.ui.amountText(..., digits)     at most that many significant digits, 4 by default;
%   whole numbers are written in full (gbd.ui.fmt).

if nargin < 4
    digits = 4;
end
if isempty(x) || ~isscalar(x) || isnan(x)
    s = '—';
    return
end
s = gbd.ui.fmt(x, lang, 'Significant', digits);
if strcmp(unit, '×')
    s = sprintf(gbd.ui.str('goalpage_times', lang), s);
else
    s = gbd.ui.withUnit(s, unit, lang);
end
end
