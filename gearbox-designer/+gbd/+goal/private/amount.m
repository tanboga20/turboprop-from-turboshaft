function s = amount(x, unit, lang, digits)
%AMOUNT A value with its unit as a sentence holds it: '%1,13' and '1.13 %', '78,5 kg'
%   (gbd.ui.amountText), '1,42 kat', with digits significant digits, 3 by default.
if nargin < 4
    digits = 3;
end
s = gbd.ui.amountText(x, unit, lang, digits);
end
