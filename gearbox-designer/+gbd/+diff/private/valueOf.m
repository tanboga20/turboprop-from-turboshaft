function t = valueOf(c)
%VALUEOF The value of a check with its unit: three significant digits, more where rounding would
%   bring it to its limit or past it.
%   Shared by gbd.diff.chain, sentences, tables and datasets.

for digits = 3:8
    t = num(c.value, digits);
    shown = gbd.ui.parseNum(t{2}, 'en');
    if c.value == c.limit || shown ~= c.limit && (shown > c.limit) == (c.value > c.limit)
        break
    end
end
t = strcat(t, unitOf(c.unit));
end
