function s = fmtShort(x, lang, limit)
%FMTSHORT A number of a sentence: three significant digits, more where they would mislead.
%   s = gbd.ui.fmtShort(x, lang)          x with at most three significant digits, its
%                                         integer part never rounded (gbd.ui.fmt):
%                                         1.5439 is 1,54 in Turkish and 1.54 in English,
%                                         5231.4 is 5.231
%   s = gbd.ui.fmtShort(x, lang, limit)   a value that is compared with limit: a digit is
%                                         added until the text stands on the same side of
%                                         limit as x does, so 1.198 against 1.2 reads
%                                         1,198 and not 1,2
%
%   The headline of a calculator and every sentence that gives a computed value write it
%   so; the tables keep the value with the digits of gbd.ui.fmt. A limit, a standard's
%   value and an input are no computed values: gbd.ui.fmt writes them in full.

if nargin < 3
    limit = [];
end
for n = 3:12
    s = gbd.ui.fmt(x, lang, 'Significant', n);
    if isempty(limit) || ~isscalar(x) || ~isfinite(x) || ~isfinite(limit) ...
            || sign(gbd.ui.parseNum(s, lang) - limit) == sign(x - limit)
        return
    end
end
end
