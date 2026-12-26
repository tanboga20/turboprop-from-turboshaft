function s = rateText(r, lang)
%RATETEXT A published rate or life in words.
%   s = gbd.failure.rateText(r, lang) for a row r of gbd.failure.data('removal_rates'): "0.06 per 1,000 hours",
%   "at most 0.031 per 1,000 hours" where the source gives an upper limit only, "5,627 – 13,303 hours".

switch char(r.unit)
    case '%'
        [unit, of] = deal('%', 'failure_unit_share');
    case 'h'
        [unit, of] = deal('–', 'failure_unit_h');
    otherwise
        [unit, of] = deal('–', 'failure_unit_removals');
end
x = [r.value, r.value_hi];
x = arrayfun(@(v) gbd.ui.amountText(v, unit, lang, 5), x(~isnan(x)), 'UniformOutput', false);
s = strjoin(x, ' – ');
if isnan(r.value)
    s = sprintf(gbd.ui.str('failure_rate_most', lang), s);
end
s = sprintf(gbd.ui.str(of, lang), s);
end
