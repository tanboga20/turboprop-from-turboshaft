function t = limitReason(value, limit, unit, sense)
%LIMITREASON The value of a check and its limit in a sentence, in both languages.
%   t = gbd.calc.shared.limitReason(value, limit, unit, sense) is the 1x2 cellstr {tr, en}
%   of the dictionary text calc_reason_<sense>, sense 'min' (the value must be at least
%   limit) or 'max' (at most): '1,54 çıktı, en az 1,2 olmalı.' The value has three
%   significant digits, more where they would hide on which side of the limit it stands
%   (gbd.ui.fmtShort), the limit all of its own (gbd.ui.fmt); both carry unit unless it is
%   that of a pure number ('–') or empty.

suffix = '';
if ~any(strcmp(unit, {'', '–', '-'}))
    suffix = [' ' unit];
end
both = @(f) {[f('tr') suffix], [f('en') suffix]};
t = gbd.calc.shared.say(['calc_reason_' sense], both(@(l) gbd.ui.fmtShort(value, l, limit)), ...
    both(@(l) gbd.ui.fmt(limit, l)));
end
