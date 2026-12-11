function [cause, headline] = resultCause(out, lang)
%RESULTCAUSE The cause the infinite values of a calculator's result are read with, and its main value.
%   cause = gbd.ui.resultCause(out) is gbd.ui.causeOf of the result's zero_load flag
%   (out.zero_load, the flag its checks' reasons take theirs from): 'zero_load' when the
%   load of the calculation is zero, 'unbounded' otherwise or when out has no such flag.
%   [cause, headline] = gbd.ui.resultCause(out, lang) also gives the value of the main
%   result out.headline as a reader sees it in lang, 'tr' or 'en': a finite value with
%   its unit (gbd.ui.fmt), an infinite one as ∞ with its unit and reason read with cause
%   (gbd.ui.valueText), and the word of its state (page_state_*) when it has no value.
%   The tool page (gbd.tools.CalcPage) and its exports (gbd.report.calcHtml,
%   gbd.report.calcSheet) take both from here, so they read an infinite value alike.

cause = gbd.ui.causeOf(isfield(out, 'zero_load') && out.zero_load);
if nargout < 2
    return
end
h = out.headline;
if isfinite(h.value)
    headline = strtrim([gbd.ui.fmt(h.value, lang) ' ' h.unit]);
elseif isinf(h.value)
    headline = gbd.ui.valueText(h.value, lang, 'Cause', cause, 'Unit', h.unit);
else
    headline = gbd.ui.str(['page_state_' h.state], lang);
end
end
