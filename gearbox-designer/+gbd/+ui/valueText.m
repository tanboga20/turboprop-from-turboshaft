function s = valueText(x, lang, opts)
%VALUETEXT A value as a reader sees it: a number, or ∞ with the reason it is infinite.
%   s = gbd.ui.valueText(x, lang)               lang 'tr' or 'en'
%   s = gbd.ui.valueText(x, lang, Name, Value)
%
%   A finite value (or NaN) is gbd.ui.fmt(x, lang), followed by its unit when one is
%   given. An infinite value is never the text Inf: it is ∞ (or -∞), its unit, then in
%   parentheses the short reason of the dictionary (value_cause_<cause>):
%   '∞ (yük yok)', '∞ h (no load)', '-∞ (sınırsız)'. A vector is written as
%   gbd.ui.fmt writes it ([1,5 ∞]), with the reason once when an element is infinite.
%
%   Options:
%     'Cause'  'unbounded' (default) or 'zero_load': why the value is infinite. Only a
%              +Inf can come from a zero load (a safety or a life without load); a -Inf
%              always reads as unbounded.
%     'Unit'   the unit written after the number ('' by default: a table with a unit
%              column)
%     'Significant'  n  at most n significant digits (gbd.ui.fmt; 5 by default)
%
%   Every place that shows a checked value writes it with this function: the tool pages
%   (gbd.tools.CalcPage, gbd.tools.CheckTable). A check of such a value is not evaluated,
%   its reason from gbd.ui.notEvaluated.
%   Errors: gbd:ui:lang (lang not 'tr' or 'en'), gbd:ui:cause (an unknown cause).

arguments
    x {mustBeNumeric, mustBeReal}
    lang
    opts.Cause = 'unbounded'
    opts.Unit {mustBeTextScalar} = ''
    opts.Significant (1, 1) {mustBeInteger, mustBePositive} = 5
end
cause = signedCause(x, opts.Cause);
s = gbd.ui.fmt(x, lang, 'Significant', opts.Significant);
unit = char(opts.Unit);
if ~isempty(unit)
    s = [s ' ' unit];
end
if any(isinf(x(:)))
    s = sprintf('%s (%s)', s, gbd.ui.str(['value_cause_' cause], lang));
end
end
