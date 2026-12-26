function s = num(x)
%NUM A number as a VBScript literal: ten significant digits and a decimal point, whatever
%   the locale.
%   s = gbd.cad.vbs.num(x), x a real number. Error gbd:cad:vbsNumber for NaN, Inf or anything
%   that is not one number, so that no script is written with a hole in it.

if ~(isnumeric(x) || islogical(x)) || ~isscalar(x) || ~isreal(x) || ~isfinite(x)
    error('gbd:cad:vbsNumber', 'A script needs a finite number here.');
end
s = sprintf('%.10g', x + 0);                  % + 0 makes a plain zero of -0
end
