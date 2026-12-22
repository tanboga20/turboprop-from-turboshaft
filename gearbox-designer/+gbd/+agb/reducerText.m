function t = reducerText(c)
%REDUCERTEXT One check of gbd.agb.coupling as a sentence in both languages {tr, en}.
%   t = gbd.agb.reducerText(c) for an element c of its checks: what was found and its limit
%   (dictionary rows agb_c_<code>), with more digits where three would hide the difference.

digits = 3;
while digits < 6 && strcmp(gbd.ui.fmt(c.value, 'en', 'Significant', digits), gbd.ui.fmt(c.limit, 'en', 'Significant', digits)) ...
        && c.value ~= c.limit
    digits = digits + 1;
end
q = @(x) {gbd.ui.fmt(x, 'tr', 'Significant', digits), gbd.ui.fmt(x, 'en', 'Significant', digits)};
[value, limit] = deal(c.value, c.limit);
if strcmp(c.code, 'bearing')                % in kN
    [value, limit] = deal(value / 1000, limit / 1000);
end
t = gbd.calc.shared.say(['agb_c_' c.code], q(value), q(limit));
end
