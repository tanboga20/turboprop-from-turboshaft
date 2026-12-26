function t = short(x, limit)
%SHORT A computed value for a sentence, in both languages.
%   t = gbd.calc.shared.short(x)          {tr, en}: x with three significant digits
%   t = gbd.calc.shared.short(x, limit)   more digits where three would put it on the wrong
%                                         side of limit (gbd.ui.fmtShort)
%   For the arguments of gbd.calc.shared.say, which writes a plain number with five.

if nargin < 2
    limit = [];
end
t = {gbd.ui.fmtShort(x, 'tr', limit), gbd.ui.fmtShort(x, 'en', limit)};
end
