function s = fmt(x, lang, opts)
%FMT A number as text in the format of an interface language.
%   s = gbd.ui.fmt(x, lang)               lang 'tr' (1.703,5) or 'en' (1,703.5)
%   s = gbd.ui.fmt(x, lang, Name, Value)
%
%   By default x is written with at most five significant digits, never rounded in its
%   integer part, trailing zeros dropped and no exponent: 1703.5135 is 1.703,5 in
%   Turkish and 1,703.5 in English, 12345.678 is 12.346 and 2.68e-6 is 0,00000268. The
%   integer part is grouped in threes from four digits on (1.750, 22,000): Turkish
%   groups with '.' and marks the decimals with ',', English the other way round. A
%   vector is written in brackets with spaces between its elements ([3 4 5]); NaN as
%   such, Inf and -Inf as '∞' and '−∞' (never the text Inf: gbd.ui.valueText adds the
%   reason a reader needs), and a true minus sign, '−'
%   (gbd.ui.parseNum reads it back).
%
%   Options:
%     'Significant'  n   at most n significant digits instead of five
%     'Decimals'     d   exactly d decimals instead (60 is 60,00 for d = 2)
%     'Round'        'nearest' (default), 'down' or 'up': the direction of the
%                        rounding. An upper bound shown rounded down is never above the
%                        true one and a lower bound rounded up never below it, so a value
%                        entered as shown is allowed (gbd.params.Registry advice texts).
%                        A value already exact in the digits shown is not moved.
%
%   The texts of the interface write their numbers with this function (Registry
%   conflict messages, gbd.arch.m1.run and gbd.run messages, gbd.report.summaryText,
%   the app) and the reports; gbd.ui.parseNum reads them back. A file for a program keeps a
%   plain decimal point: the MATLAB script, the CSV and the XML files.
%   Errors: gbd:ui:lang (lang not 'tr' or 'en'), gbd:ui:fmt (unknown rounding).

arguments
    x {mustBeNumeric, mustBeReal}
    lang
    opts.Significant (1, 1) {mustBeInteger, mustBePositive} = 5
    opts.Decimals {mustBeScalarOrEmpty, mustBeInteger, mustBeNonnegative} = []
    opts.Round = 'nearest'
end
lang = checkLang(lang);
if ~any(strcmp(opts.Round, {'nearest', 'down', 'up'}))
    error('gbd:ui:fmt', 'Round must be ''nearest'', ''down'' or ''up''.');
end
if ~isscalar(x)
    parts = arrayfun(@(v) gbd.ui.fmt(v, lang, 'Significant', opts.Significant, ...
        'Decimals', opts.Decimals, 'Round', opts.Round), x(:).', 'UniformOutput', false);
    s = ['[' strjoin(parts, ' ') ']'];
    return
end
x = double(x);
if isnan(x)
    s = 'NaN';
    return
elseif isinf(x)
    s = '∞';
    if x < 0
        s = '−∞';
    end
    return
end
trim = isempty(opts.Decimals);
if ~trim
    d = opts.Decimals;
elseif x == round(x)
    d = 0;                                          % whole numbers in full
else
    d = max(0, opts.Significant - 1 - floor(log10(abs(x))));
end
plain = sprintf('%.*f', d, rounded(x, d, opts.Round));
if trim && any(plain == '.')
    plain = regexprep(plain, '\.?0+$', '');
end
s = localized(plain, lang);
end

function y = rounded(x, d, mode)
% x rounded to d decimals in the given direction; 'nearest' is left to sprintf.
y = x;
if strcmp(mode, 'nearest')
    return
end
z = x * 10^d;
if abs(z - round(z)) <= 1e-9 * max(1, abs(z))     % exact in d decimals but for binary error
    z = round(z);
end
if strcmp(mode, 'down')
    z = floor(z);
else
    z = ceil(z);
end
y = z / 10^d;
end

function s = localized(plain, lang)
% A plain number ('-1234.5') with the separators of lang ('−1.234,5' in Turkish).
negative = plain(1) == '-';
if negative
    plain = plain(2:end);
end
if all(plain == '0' | plain == '.')
    negative = false;                               % no negative zero
end
cut = find(plain == '.', 1);
if isempty(cut)
    whole = plain;
    frac = '';
else
    whole = plain(1:cut - 1);
    frac = plain(cut + 1:end);
end
if strcmp(lang, 'tr')
    [group, decimal] = deal('.', ',');
else
    [group, decimal] = deal(',', '.');
end
if numel(whole) > 3
    first = mod(numel(whole) - 1, 3) + 1;
    rest = cellstr(reshape(whole(first + 1:end), 3, []).').';
    whole = strjoin([{whole(1:first)}, rest], group);
end
s = whole;
if ~isempty(frac)
    s = [s decimal frac];
end
if negative
    s = ['−' s];
end
end
