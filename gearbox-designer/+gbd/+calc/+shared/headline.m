function h = headline(label, value, unit, checks, limit)
%HEADLINE The headline of a calculator output: its main result and the overall state.
%   h = gbd.calc.shared.headline(label, value, unit, checks) has the fields label_tr,
%   label_en (from label, {tr, en}), value (NaN when value is empty), unit and state,
%   gbd.calc.shared.overallState(checks). An infinite value (a safety or a life without
%   load) has no bound: it is kept, so the page shows it as ∞ with its cause
%   (gbd.ui.valueText), and a state that would pass is not evaluated.
%   h = gbd.calc.shared.headline(label, value, unit, checks, {sense, limit}) also has the
%   fields limit and sense, 'min' (the value must be at least limit) or 'max' (at most):
%   the page writes them after the value, 'Dayanım payı: 1,29 (en az 1 olmalı)'
%   (gbd.ui.resultCause). Give them when the main result is judged by one limit. When the
%   value keeps its limit and the state is still 'finding', another check fails: the fields
%   line_tr and line_en then name the first of them with its value, and the page, the report
%   and the manual write this line in place of the label and the value.

state = gbd.calc.shared.overallState(checks);
if isempty(value)
    value = NaN;
elseif isinf(value) && strcmp(state, 'pass')
    state = 'not_evaluated';            % no bound: nothing is judged
end
h = struct('label_tr', label{1}, 'label_en', label{2}, 'value', value, 'unit', unit, ...
    'state', state);
if nargin > 4
    h.limit = limit{2};
    h.sense = limit{1};
    if strcmp(state, 'finding') && kept(value, limit)
        t = unmet(checks(strcmp({checks.state}, 'finding')));
        [h.line_tr, h.line_en] = t{:};
    end
end
end

function yes = kept(value, limit)
% Whether the value keeps its limit; also when one of the two is not known, or without bound.
yes = isnan(value) || isnan(limit{2}) || strcmp(limit{1}, 'min') && value >= limit{2} || ...
    strcmp(limit{1}, 'max') && value <= limit{2};
end

function t = unmet(failed)
% The line {tr, en} of the first of the checks failed: its name and its value with the limit.
c = failed(1);
args = {{c.label_tr, c.label_en}, {c.reason_tr, c.reason_en}};
if isscalar(failed)
    t = gbd.calc.shared.say('calc_headline_unmet', args{:});
else
    t = gbd.calc.shared.say('calc_headline_unmet_more', numel(failed), args{:});
end
t = strtrim(t);
end
