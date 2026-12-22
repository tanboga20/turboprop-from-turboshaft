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
%   (gbd.ui.resultCause). Give them when the main result is judged by one limit.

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
end
end
