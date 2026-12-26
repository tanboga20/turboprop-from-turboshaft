function s = guideNumber(x, lang, opts)
%GUIDENUMBER A number of a trace guide as text, in the format of the guide's language.
%   s = gbd.trace.guideNumber(x, lang)
%   s = gbd.trace.guideNumber(x, lang, Name, Value)
%
%   x is a real scalar, lang 'tr' or 'en'. The number is written by gbd.ui.fmt (five
%   significant digits; Turkish 1.234,5, English 1,234.5), but for these cases:
%     - a value below 1e-3 in magnitude (not zero) is written as a mantissa times a
%       power of ten, 7,85·10⁻⁶ (7.85·10⁻⁶), where fmt would write 0,00000785;
%     - a value in percent ('Unit' '%') below 1e-9 in magnitude, the noise of a
%       floating-point difference, is written as 0 (a guide shows it; the row keeps
%       its value).
%   Options:
%     'Unit'    the unit of x (default ''): '%' for the rule above, and the unit the
%               option 'Attach' writes
%     'Attach'  true: the unit follows the number as the guide writes it: 15° (the
%               degree sign without a space), %0,22 in Turkish and 0.22 % in English, 12
%               N·m with a space; '' and '–' add nothing (default false)
%     'Plain'   true: an English number without its thousands separator (1240, not
%               1,240), for a number in the argument list of a function, where the
%               comma separates the arguments (min(0.5·1240, 700)); Turkish keeps its
%               separator, as its arguments are separated by '; ' (default false)
%   gbd.trace.guideCalc writes the values of its relations with it and
%   gbd.trace.guideChecks the values and limits of the checks.

arguments
    x (1, 1) double {mustBeReal}
    lang
    opts.Unit = ''
    opts.Attach (1, 1) logical = false
    opts.Plain (1, 1) logical = false
end
unit = char(opts.Unit);
if isinf(x)                                 % never a bare ∞: with its reason
    if opts.Attach && ~isempty(unit) && ~strcmp(unit, '–')
        s = gbd.ui.valueText(x, lang, 'Unit', unit);
    else
        s = gbd.ui.valueText(x, lang);
    end
    return
end
if strcmp(unit, '%') && abs(x) < 1e-9
    x = 0;
end
if x ~= 0 && isfinite(x) && abs(x) < 1e-3
    e = floor(log10(abs(x)));
    m = x / 10^e;
    if abs(round(m, 4)) >= 10                   % the mantissa rounds up to ten
        e = e + 1;
        m = x / 10^e;
    end
    s = [gbd.ui.fmt(m, lang) '·10' superscript(e)];
else
    s = gbd.ui.fmt(x, lang);
    if opts.Plain && ~strcmp(lang, 'tr')
        s = strrep(s, ',', '');
    end
end
if ~opts.Attach || isempty(unit) || strcmp(unit, '–')
    return
end
if strcmp(unit, '°')
    s = [s '°'];
elseif strcmp(unit, '%') && strcmp(lang, 'tr')
    s = ['%' s];
else
    s = [s ' ' unit];
end
end

function s = superscript(e)
% The exponent e in superscript characters.
digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';
t = sprintf('%d', abs(e));
s = digits(t - '0' + 1);
if e < 0
    s = ['⁻' s];
end
end
