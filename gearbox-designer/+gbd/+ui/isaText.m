function s = isaText(dT, num)
%ISATEXT A day ISA + dT [°C] as text: 'ISA+20 °C', and 'ISA−25 °C' below ISA.
%   s = gbd.ui.isaText(dT, num) with num the function that writes a number in the
%   language and rounding wanted (@(x) gbd.ui.fmt(x, lang), the f.num of a conflict
%   text). num writes dT itself, so its rounding applies to the signed value; a minus
%   sign becomes the sign of the offset, a true minus (−), never 'ISA+-25'.

t = num(dT);
if startsWith(t, {'-', '−'})
    s = ['ISA−' t(2:end) ' °C'];
else
    s = ['ISA+' t ' °C'];
end
end
