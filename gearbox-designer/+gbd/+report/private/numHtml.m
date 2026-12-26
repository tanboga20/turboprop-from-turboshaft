function s = numHtml(x, nf)
%NUMHTML A number as HTML with nf (pointText or the app's language format).
%   s = numHtml(x, nf): whole numbers in full, six significant digits in [0.001, 1e9),
%   else a power of ten with such a mantissa; NaN, a value not given, as a dash; an
%   infinite value as ∞ or -∞, never the text Inf (gbd.ui.fmt).
%   Shared by gbd.report.entryHtml and gbd.report.writeHtml (valueHtml).

if isnan(x)
    s = '—';
elseif isinf(x)
    s = gbd.ui.fmt(x, 'en');
elseif (x == round(x) && abs(x) < 1e15) || (abs(x) >= 1e-3 && abs(x) < 1e9)
    s = nf(x);
else
    t = regexp(sprintf('%.5e', x), '^(-?[\d.]+)e([+-])(\d+)$', 'tokens', 'once');
    expo = str2double(t{3});
    if t{2} == '-'
        expo = -expo;
    end
    s = sprintf('%s×10<sup>%s</sup>', nf(str2double(t{1})), strrep(sprintf('%d', expo), '-', '−'));
end
end
