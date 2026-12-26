function s = fmtValue(x, lang)
%FMTVALUE A value [mm, µm, kg] as a sheet shows it.
%   s = gbd.cad.drw.fmtValue(x, lang), lang 'tr' (0,02) or 'en' (0.02): a zero before the
%   decimal sign, no zeros at the end, no sign between thousands, at most six decimals:
%   0.020 is 0,02 in Turkish, 1 is 1 and 1750 is 1750.
%   Errors: gbd:ui:lang (another language), gbd:drw:value (no finite number).
%
%   The zeros follow the millimetre rule of ASME Y14.5-2009, 1.6.1, as given by the example
%   guide at open-exam-prep.com/study-guides/asme-gdtp-technologist/ch1/drawing-standards-units
%   (read 2026-12-22). Thousands without a sign and the six decimals are assumptions of the
%   app: a point between thousands would read as a decimal sign, and no tolerance is finer.

if ~isnumeric(x) || ~isscalar(x) || ~isfinite(x)
    error('gbd:drw:value', 'The value of a sheet is a finite number.');
end
s = regexprep(sprintf('%.6f', x), '\.?0+$', '');
if strcmp(s, '-0')
    s = '0';
end
switch char(lang)
    case 'tr'
        s = strrep(s, '.', ',');
    case 'en'
    otherwise
        error('gbd:ui:lang', 'The language is ''tr'' or ''en''.');
end
end
