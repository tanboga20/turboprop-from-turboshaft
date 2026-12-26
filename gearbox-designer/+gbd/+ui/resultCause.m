function [cause, headline, line] = resultCause(out, lang)
%RESULTCAUSE The cause the infinite values of a calculator's result are read with, and its main value.
%   cause = gbd.ui.resultCause(out) is gbd.ui.causeOf of the result's zero_load flag
%   (out.zero_load, the flag its checks' reasons take theirs from): 'zero_load' when the
%   load of the calculation is zero, 'unbounded' otherwise or when out has no such flag.
%   [cause, headline] = gbd.ui.resultCause(out, lang) also gives the value of the main
%   result out.headline as a reader sees it in lang, 'tr' or 'en': a finite value with
%   three significant digits and its unit (gbd.ui.fmtShort, gbd.ui.withUnit; the unit '–'
%   of a pure number is left out), followed by its limit in words when the headline has one (its fields
%   limit and sense, gbd.calc.shared.headline: '1,29 (en az 1 olmalı)'); an infinite one as
%   ∞ with its unit and reason read with cause (gbd.ui.valueText); and the word of its
%   state (gbd.ui.stateWord) when it has no value.
%   [cause, headline, line] = gbd.ui.resultCause(out, lang) also gives the whole line of the
%   main result: its label and that value ('Dayanım payı: 1,29 (en az 1 olmalı)'), or the
%   sentence the headline has in their place (its fields line_tr and line_en).
%   The tool page (gbd.tools.CalcPage) and its exports (gbd.report.calcHtml,
%   gbd.report.calcSheet) take both from here, so they read an infinite value alike.

cause = gbd.ui.causeOf(isfield(out, 'zero_load') && out.zero_load);
if nargout < 2
    return
end
h = out.headline;
limit = [];
if isfield(h, 'limit') && isfinite(h.limit)
    limit = h.limit;
end
if isfinite(h.value)
    headline = gbd.ui.withUnit(gbd.ui.fmtShort(h.value, lang, limit), h.unit, lang);
    if ~isempty(limit)
        headline = sprintf(gbd.ui.str(['page_headline_' h.sense], lang), headline, ...
            gbd.ui.withUnit(gbd.ui.fmt(limit, lang), h.unit, lang));
    end
elseif isinf(h.value)
    headline = gbd.ui.valueText(h.value, lang, 'Cause', cause, 'Unit', h.unit);
else
    headline = gbd.ui.stateWord(h.state, lang);
end
line = [h.(['label_' lang]) ': ' headline];
if isfield(h, 'line_tr')
    line = h.(['line_' lang]);
end
end
